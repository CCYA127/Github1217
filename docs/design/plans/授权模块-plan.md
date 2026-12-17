# 授权模块（后端统一鉴权）— 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 落地辰光 Agent 平台 V2 的接口级授权链路（CHG-02、CHG-03 的判定部分）：在现有 `get_current_user` 基础上提供可复用的 `require_permission(code)` 依赖与集中权限码常量，统一实现“登录校验 → 用户状态校验 → 超级管理员放行 → 权限聚合 → 精确/通配匹配 → 403”的判定规则，并确保全部受保护接口显式绑定权限码、白名单与仅登录接口边界清晰。

**Architecture:** 纯后端跨模块机制，位于 `src/core/deps.py` 与新建 `src/core/permissions.py`。各业务模块保持既有 API → Service → Repository → Model 分层与业务逻辑不变，只在 `api.py` 路由上通过 `Depends(require_permission(PermissionCode.XXX))` 追加权限依赖。权限判定为无状态、无缓存：每次请求从 `get_current_user` 已加载的 `User.roles` 与 `Role.permissions`（`lazy="selectin"`）聚合权限码；超级管理员直接放行；权限码不通过请求参数决定；无权限时记录审计日志并抛出业务码 403 的 `BizException`。不新增/修改数据库表。

**Tech Stack:** Python 3.13、FastAPI（依赖注入）、SQLAlchemy 2.0 async（selectin 关系加载）、Pydantic v2、loguru、pytest + pytest-asyncio。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4 章（4.1～4.5）、第 6 章（6.1、6.2）、8.1、8.2、10.1、11.1；总体约定见 `docs/design/plans/总体架构-plan.md`。

---

## Global Constraints

- **判定顺序（PRD 4.3）**：① 登录校验（解析 `Authorization: Bearer <token>`；缺失/非法/过期 → 业务码 `401`）→ ② 用户校验（用户不存在或 `is_active = false` → `401`）→ ③ `is_superuser = true` 直接放行 → ④ 聚合用户所有角色关联权限码（去重）→ ⑤ 精确匹配或同模块通配 `<模块>:*` 匹配则放行，否则 `403` 业务码。
- **公共白名单**：`GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login`。
- **仅登录**：`GET /api/v1/users/me`、`GET /api/v1/auth/me` 仅要求登录，不绑定权限码。
- **其余 `/api/v1/**` 接口全部受保护**：必须显式绑定权限码；新增/修改接口必须同步声明对应权限码并在权限清单登记。
- **权限码格式**：`<模块>:<操作>`，全小写、冒号分隔；模块为 `user`、`role`、`permission`、`provider`、`model`、`prompt`、`knowledge`、`tool`、`agent`；操作含 `list`、`create`、`update`、`delete`、`assign`、`operate`、`publish`、`test`、`document`、`segment`。
- **通配权限**：`<模块>:*` 仅匹配同模块权限码（如 `agent:*` 匹配 `agent:list`，不匹配 `agentx:list` 或 `agent`）；超级管理员不依赖权限码 `*`，仅由 `users.is_superuser = true` 决定。
- **错误语义**：403 消息固定为“无权限执行该操作”；响应体不暴露权限码清单或内部结构；401 统一以 **HTTP 200 + 业务码 401** 返回（含未携带 token 与格式错误场景，通过 `oauth2_scheme(auto_error=False)` 交由 `get_current_user` 抛出 `BizException(401)`），文案沿用“未登录或 token 已过期”“用户不存在”“账号已被禁用”。
- **审计日志**：拒绝访问时记录用户 ID、请求路径、所需权限码；不记录 token 明文。
- **生效时机**：角色权限、用户角色变更在下一次请求即生效；V2 不做服务端权限缓存。
- **性能**：权限判定不引入额外网络调用；单次鉴权复用 `selectin` 加载，权限判定本身不新增 SQL；整体鉴权额外查询控制在 2 条 `selectin` 关系加载以内（用户本身由 `get_current_user` 的 `db.get` 加载）。
- **安全**：所需权限码来自服务端路由常量，禁止从请求参数/请求体/请求头读取；不得修改各模块 Service/Repository 既有业务逻辑；不引入新的安全漏洞。
- **本批次只交付计划文档**：不编写任何源码或 SQL；`src/core/permissions.py`、测试文件等均为实施阶段目标文件。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **通配匹配边界**：`agent:*` 必须匹配 `agent:list`、`agent:create`、`agent:operate` 等全部 `agent:` 权限码，但不得匹配 `agentx:list`、`agent` 或 `agent:*:foo`；实现按首个冒号拆分模块名比较，而不是简单前缀匹配。
2. **超级管理员放行边界**：`is_superuser = true` 即使没有任何角色、`permissions` 为空也必须全部放行；`is_superuser = false` 的用户即使角色权限包含字符串 `*`（异常数据）也不应被当作超管放行（除非该权限码精确为接口声明值）。
3. **401 优先于 403**：未登录、token 缺失/过期/伪造、用户已删除或 `is_active=false` 时必须返回 HTTP 200 + 业务码 401（而非 403，亦非 HTTP 401），不得因角色权限被放行。
4. **参数不可控权限**：权限码必须由路由声明，任何请求参数/路径参数/请求头/请求体均不得影响“所需权限码”的取值；不存在“传入 `code=...` 绕过校验”的可能。
5. **漏绑路由**：`/api/v1/**` 中除 4 项白名单与 2 个仅登录接口外，其余 **72 个**接口必须绑定 `require_permission`；任何路由漏绑都是权限绕过。自动化路由扫描测试覆盖全部 74 个受保护接口（72 个权限码接口 + 2 个仅登录接口），并分别断言：72 个带权限码、2 个只带登录依赖且不带权限码。
6. **403 响应不泄露内部信息**：响应 `message` 固定“无权限执行该操作”，不返回权限码列表、角色名或数据库信息；日志中记录用户 ID/路径/所需权限码用于审计。
7. **权限变更即时生效**：修改角色权限（`PUT /roles/{id}/permissions`）或用户角色（`PUT /users/{id}/roles`）后，不重启服务、不清缓存，下一次请求即按新权限判定。
8. **权限提交格式与异常数据**：权限码大小写、空格、空字符串等异常数据不得导致判定异常放行；无角色/无权限用户默认拒绝（fail-closed）。

---

## 1. 模块概述与范围

### 1.1 模块定位

授权模块是 V2 的“横向底座”，不提供面向用户的独立页面或数据表，而是为 9 个业务/管理模块的 API 路由提供统一的权限依赖与判定逻辑：

| 能力 | 说明 |
|------|------|
| 权限码常量 | 集中定义 46 条细粒度权限码（9 个模块），避免各接口散落硬编码字符串 |
| 权限依赖工厂 | `require_permission(code)`：完成登录校验（复用 `get_current_user`）→ 权限判定 → 不通过抛 403 |
| 权限判定函数 | 聚合用户角色权限、精确匹配、模块通配匹配、超管放行 |
| 白名单边界 | 明确 4 项公共接口与 2 项仅登录接口，其余全部受保护 |
| 路由绑定治理 | 提供 72 个权限码接口的映射清单与覆盖测试（另 2 个仅登录接口单独校验），防止漏绑 |
| 审计日志 | 拒绝访问时记录用户 ID、路径、所需权限码 |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| `src/core/permissions.py` 权限码常量 | 用户/角色/权限业务 CRUD 与页面（见用户/角色/权限模块计划书） |
| `src/core/deps.py` 的 `require_permission`、权限判定辅助函数 | 登录与 `/auth/me` 实现（见认证模块计划书） |
| 72 个权限码接口的权限绑定核对与覆盖测试（含 2 个仅登录接口的边界校验） | `init_data.py` 权限数据初始化（见权限模块计划书） |
| 401/403 业务码、审计日志、性能约束 | 前端认证上下文、菜单/按钮权限控制（见前端权限控制模块计划书） |
| 权限变更即时生效的验证 | 数据权限、行级/字段级权限、组织/部门、权限审批流 |
| 跨模块关联数据加载权限依赖说明 | 第三方认证、刷新 token、服务端 token 黑名单 |

### 1.3 现有基线

| 位置 | 现状 | 问题 |
|------|------|------|
| `src/core/deps.py` | 仅 `get_current_user`（JWT 解析 + 查用户 + `is_active` + 返回 User） | 无权限码校验；仅 2 个接口（`GET /users/me`、知识库上传文档）使用它 |
| `src/modules/*/api.py` | 76 个 `/api/v1` 路由；除上述 2 个外均无登录依赖 | P-01/P-02：匿名可增删改业务数据 |
| `src/core/` | 无权限码集中定义文件 | 硬编码风险 |
| `src/modules/user/model.py`、`role/model.py` | `User.roles`（`selectin`）、`Role.permissions`（`selectin`）已配置 | 关系数据可直接用于权限聚合 |
| `init_data.py` | 已有 `user:list`、`user:create`、`user:update`、`user:delete`、`role:list`、`role:assign`、`permission:list`、`agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*` 等部分权限 | P-06：权限清单不完整；通配记录存在但无匹配逻辑 |

---

## 2. 架构设计

### 2.1 授权请求处理链路

```
HTTP 请求
  │  Authorization: Bearer <JWT>
  ▼
FastAPI 依赖注入
  ├─ Depends(get_current_user)                       [src/core/deps.py]
  │     1. oauth2_scheme 提取 token（缺失/格式错 → 401）
  │     2. verify_jwt(token) 解析 sub → int(user_id)（失败/过期 → 401）
  │     3. db.get(User, user_id)（不存在 → 401）
  │     4. user.is_active == false → 401
  │     5. 返回 User（roles: selectin 自动加载；roles.permissions: selectin 自动加载）
  │
  ├─ Depends(require_permission(code))               [src/core/deps.py]
  │     code 为路由声明常量（PermissionCode.XXX）
  │     1. current_user 来自 get_current_user（oauth2_scheme(auto_error=False)；token 缺失/非法/过期/用户禁用均抛 BizException 401 → HTTP 200 + 业务码 401）
  │     2. current_user.is_superuser == true → 放行
  │     3. codes = 聚合 current_user.roles[*].permissions[*].code（去重 set）
  │     4. has_permission(codes, code)：
  │          精确匹配 code ∈ codes
  │          或模块通配 f"{module}:*" ∈ codes（module = code 首个冒号前部分）
  │     5. 不通过：
  │          logger.warning(用户 ID、请求路径、所需权限码)
  │          raise BizException(code=403, message="无权限执行该操作")
  │
  ▼
路由处理函数（api.py）→ Service → Repository → DB
  ▼
ResponseSchema{code: 200, message: "success", data: ...}
```

**为什么不做全局中间件**：PRD 6.1 要求“在现有 `src/core/deps.py` 的 `get_current_user` 基础上，新增可复用的权限校验依赖工厂”“鉴权在 API 层通过依赖注入完成”，同时白名单与仅登录接口需要按路由声明灵活区分；依赖注入使每个路由的权限码显式可见、可测试、可审计，并自动出现在 FastAPI OpenAPI 依赖中。

### 2.2 组件与文件职责

| 文件 | 职责 | 变更 |
|------|------|------|
| `src/core/permissions.py`（新建） | 定义 `PermissionCode` 常量（46 条细粒度权限码，9 个模块分组）；可附模块通配说明；不包含业务逻辑 | 新建 |
| `src/core/deps.py` | 保留 `get_current_user` 行为不变；新增 `require_permission(code)` 依赖工厂；新增纯函数 `collect_permission_codes(user)` 与 `has_permission(codes, code)`（或等价命名） | 修改 |
| `src/modules/user/api.py`、`role/api.py`、`permission/api.py`、`provider/api.py`、`model/api.py`、`prompt/api.py`、`knowledge/api.py`、`tool/api.py`、`agent/api.py` | 路由参数追加 `Depends(require_permission(PermissionCode.XXX))`；`/users/me` 保持仅登录；`/users/me` 端点函数改名消除命名遮蔽 | 修改（由各模块计划书任务实施） |
| `src/core/exceptions.py` | 复用 `BizException(code=403, message=...)` 与全局异常处理器（HTTP 200 + 业务码） | 不修改 |
| `init_data.py` | 权限清单与默认角色权限（由权限模块计划书负责） | 不在此模块修改 |

### 2.3 关键接口定义（实施阶段的函数契约，非代码）

| 名称 | 位置 | 签名/返回值 | 说明 |
|------|------|------------|------|
| `PermissionCode` | `src/core/permissions.py` | 分组常量：`USER_LIST = "user:list"`、`USER_CREATE = "user:create"`、`USER_UPDATE = "user:update"`、`USER_DELETE = "user:delete"`、`USER_ASSIGN = "user:assign"`；`ROLE_*`（5）；`PERMISSION_*`（4）；`PROVIDER_LIST/CREATE/UPDATE/DELETE/TEST`；`MODEL_LIST/CREATE/UPDATE/DELETE`；`PROMPT_LIST/CREATE/UPDATE/DELETE/PUBLISH`；`KNOWLEDGE_LIST/CREATE/UPDATE/DELETE/DOCUMENT/SEGMENT/TEST`；`TOOL_LIST/CREATE/UPDATE/DELETE/OPERATE/TEST`；`AGENT_LIST/CREATE/UPDATE/DELETE/OPERATE` | 常量值必须与 PRD 6.3 完全一致；`user:update` 为预留项 |
| `collect_permission_codes(user)` | `src/core/deps.py` | 输入 `User`（需已加载 `roles` 与 `permissions`）；返回 `set[str]`（去重权限码） | 不查数据库；只读关系属性 |
| `has_permission(codes, required)` | `src/core/deps.py` | 输入权限码集合与路由所需权限码；返回 `bool` | 精确匹配或 `module:*` 匹配；空值/非法值返回 `False`（fail-closed） |
| `require_permission(code: str)` | `src/core/deps.py` | 返回 FastAPI 依赖可调用对象（接收 `request: Request`、`current_user: User = Depends(get_current_user)`）；无返回值，不通过抛 `BizException(403, "无权限执行该操作")` | `code` 为必填路由常量；禁止从请求读取 |
| `get_current_user(token, db)` | `src/core/deps.py` | 返回 `User`；token 缺失（`oauth2_scheme(auto_error=False)`）/非法/过期/用户不存在/禁用时统一抛 `BizException(code=401, ...)` → HTTP 200 + 业务码 401 | 清理 token 明文 `print`；改造缺失 token 的 401 形态（与认证模块 Task 1 协同） |

实现要点：
- `require_permission` 内不调用 `db` 查询；`current_user.roles` 与每个 `role.permissions` 由 `lazy="selectin"` 已加载，避免额外 SQL。
- 聚合时跳过 `None` 或空字符串权限码；对字符串做 `strip()` 后比较（防御异常数据），但不改变权限码大小写语义（权限码统一小写）。
- 判断通配时以 `required` 的模块部分（第一个 `:` 之前）拼 `<module>:*` 精确比较，避免前缀误匹配。
- 日志：`logger.warning("权限校验失败 user_id={} path={} required={}", current_user.id, request.url.path, code)`；不打印 token。
- 403 响应体由 `BizException` 全局处理器输出 `{"code": 403, "message": "无权限执行该操作", "data": null}`（HTTP 200）。
- 对于 `GET /api/v1/auth/me` 与 `GET /api/v1/users/me`，路由仅依赖 `get_current_user`，不调用 `require_permission`。

### 2.4 白名单、仅登录与受保护接口边界

| 分类 | 接口 | 依赖 |
|------|------|------|
| 白名单（4 项，含 `/health`；即 `/api/v1/**` 3 项 + `/health` 1 项） | `GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login` | 无登录依赖、无权限依赖 |
| 仅登录（2） | `GET /api/v1/users/me`、`GET /api/v1/auth/me` | `Depends(get_current_user)`，无权限码 |
| 受保护（72） | 下表全部接口 | `Depends(get_current_user)` + `Depends(require_permission(<code>))` |

> 说明：路由归属与参数保持不变；`GET /api/v1/roles/` 末尾斜杠等既有路径差异沿用现有定义（PRD R-06）。

### 2.5 接口与权限码映射（受保护 72 项，PRD 6.2）

#### 用户 / 角色 / 权限

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/users/search` | `user:list` |
| `GET /api/v1/users` | `user:list` |
| `GET /api/v1/users/{user_id}` | `user:list` |
| `GET /api/v1/users/{user_id}/roles` | `user:list` |
| `POST /api/v1/users` | `user:create` |
| `PUT /api/v1/users/{user_id}/roles` | `user:assign` |
| `DELETE /api/v1/users/{user_id}` | `user:delete` |
| `GET /api/v1/roles/search` | `role:list` |
| `GET /api/v1/roles/` | `role:list` |
| `GET /api/v1/roles/{role_id}` | `role:list` |
| `POST /api/v1/roles` | `role:create` |
| `PUT /api/v1/roles/{role_id}` | `role:update` |
| `DELETE /api/v1/roles/{role_id}` | `role:delete` |
| `PUT /api/v1/roles/{role_id}/permissions` | `role:assign` |
| `GET /api/v1/permissions/search` | `permission:list` |
| `GET /api/v1/permissions/` | `permission:list` |
| `GET /api/v1/permissions/{permission_id}` | `permission:list` |
| `POST /api/v1/permissions` | `permission:create` |
| `PUT /api/v1/permissions/{permission_id}` | `permission:update` |
| `DELETE /api/v1/permissions/{permission_id}` | `permission:delete` |

#### 模型供应商 / 模型

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/providers` | `provider:list` |
| `GET /api/v1/providers/{provider_id}` | `provider:list` |
| `POST /api/v1/providers` | `provider:create` |
| `PUT /api/v1/providers/{provider_id}` | `provider:update` |
| `DELETE /api/v1/providers/{provider_id}` | `provider:delete` |
| `POST /api/v1/providers/{provider_id}/test` | `provider:test` |
| `GET /api/v1/models` | `model:list` |
| `GET /api/v1/models/{model_id}` | `model:list` |
| `POST /api/v1/models` | `model:create` |
| `PUT /api/v1/models/{model_id}` | `model:update` |
| `DELETE /api/v1/models/{model_id}` | `model:delete` |

#### Prompt

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/prompts` | `prompt:list` |
| `GET /api/v1/prompts/{prompt_id}` | `prompt:list` |
| `GET /api/v1/prompts/{prompt_id}/versions` | `prompt:list` |
| `POST /api/v1/prompts` | `prompt:create` |
| `PUT /api/v1/prompts/{prompt_id}` | `prompt:update` |
| `DELETE /api/v1/prompts/{prompt_id}` | `prompt:delete` |
| `POST /api/v1/prompts/{prompt_id}/publish` | `prompt:publish` |
| `POST /api/v1/prompts/{prompt_id}/rollback` | `prompt:publish` |

#### 知识库

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/knowledge-bases` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/documents` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/segments` | `knowledge:list` |
| `POST /api/v1/knowledge-bases` | `knowledge:create` |
| `PUT /api/v1/knowledge-bases/{kb_id}` | `knowledge:update` |
| `PUT /api/v1/knowledge-bases/{kb_id}/config` | `knowledge:update` |
| `DELETE /api/v1/knowledge-bases/{kb_id}` | `knowledge:delete` |
| `POST /api/v1/knowledge-bases/{kb_id}/documents` | `knowledge:document` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | `knowledge:document` |
| `POST /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | `knowledge:document` |
| `PUT /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `POST /api/v1/knowledge-bases/{kb_id}/retrieval-test` | `knowledge:test` |

#### 工具 / Agent

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/tools` | `tool:list` |
| `GET /api/v1/tools/{tool_id}` | `tool:list` |
| `POST /api/v1/tools` | `tool:create` |
| `PUT /api/v1/tools/{tool_id}` | `tool:update` |
| `DELETE /api/v1/tools/{tool_id}` | `tool:delete` |
| `POST /api/v1/tools/{tool_id}/enable` | `tool:operate` |
| `POST /api/v1/tools/{tool_id}/disable` | `tool:operate` |
| `POST /api/v1/tools/{tool_id}/test` | `tool:test` |
| `GET /api/v1/agents` | `agent:list` |
| `GET /api/v1/agents/{agent_id}` | `agent:list` |
| `GET /api/v1/agents/{agent_id}/versions` | `agent:list` |
| `POST /api/v1/agents` | `agent:create` |
| `PUT /api/v1/agents/{agent_id}` | `agent:update` |
| `DELETE /api/v1/agents/{agent_id}` | `agent:delete` |
| `POST /api/v1/agents/{agent_id}/start` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/stop` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/publish` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/rollback` | `agent:operate` |

> 重点提醒：知识库上传文档 `POST /api/v1/knowledge-bases/{kb_id}/documents` 现有代码已引用 `get_current_user`，V2 需在保留登录校验的基础上补充 `knowledge:document` 权限校验。
>
> 跨模块依赖：页面/弹窗加载关联数据时也受对应模块 `list` 权限约束。例如用户管理“分配角色”依赖 `role:list`、角色管理“分配权限”依赖 `permission:list`、模型创建依赖 `provider:list`、Agent 创建页依赖 `model:list`、`knowledge:list`、`prompt:list`、`tool:list`（加载供应商下拉时还需 `provider:list`）。后端不做跨权限自动放行；前端在关联数据加载失败（403）时应提示无权限而不是视为空列表。

### 2.6 权限聚合与判定规则细化

| 输入情形 | 判定结果 |
|----------|---------|
| `is_superuser = true` | 放行（不检查权限码） |
| `is_superuser = false`，无角色或角色无权限 | 拒绝（403） |
| 用户权限集合含与 `required` 完全相同的字符串 | 放行 |
| 用户权限集合含 `<module>:*`，且 `required` 以 `<module>:` 开头（按首个冒号取模块） | 放行 |
| 用户权限集合仅含其他模块通配（如 `model:*`）调用 `agent:list` | 拒绝（403） |
| `required` 为空、`None` 或非字符串 | 拒绝（403，fail-closed） |
| 权限集合含 `agent:*`，请求 `agent`、`agentx:list`、`agent:list:extra` | 均拒绝（403） |

### 2.7 审计日志规范

- 记录时机：仅权限不足（403）时记录；401 场景由 `get_current_user` 既有日志/异常处理负责。
- 字段：时间、用户 ID、用户名（可选）、HTTP 方法、请求路径、所需权限码。
- 禁止记录：JWT token、请求体中的敏感字段、密码、完整权限清单（日志可记录用户已拥有的权限码数量而非全量，或仅在 DEBUG 级别记录）。
- 日志级别：`WARNING`；使用 loguru。

---

## 3. UI 设计（页面设计）

授权模块**没有独立业务页面**（无菜单、无路由）；其“UI 设计”体现为后端鉴权结果到前端界面的错误契约与提示规范，并配一个静态交互原型演示 401/403/关联数据 403 的界面表现：`docs/design/prototypes/common/authorization-errors.html`（原生 HTML+CSS+JS，可离线打开；具体页面实现见 `前端权限控制模块-plan.md`）。

### 3.1 鉴权结果与 UI 行为映射

| 后端结果 | 前端感知 | UI 行为 |
|----------|---------|---------|
| HTTP 200 + 业务码 401（后端统一规范；前端对 HTTP 401 亦作兼容处理） | 未登录或登录失效 | 清除本地 token 与用户缓存；单次跳转 `/login`（携带来源路径）；登录后回跳 |
| HTTP 200 + 业务码 403 | 已登录但无权限 | 保留 token 与登录态；页面/全局提示“无权限执行该操作”；可显示短暂 Toast 或行内提示；不跳转登录页 |
| HTTP 200 + 业务码 200 | 正常 | 正常渲染数据/执行操作 |
| 关联数据加载返回 403（如分配角色弹窗加载角色列表失败） | 无权限查看关联数据 | 弹窗内显示“无权限执行该操作/缺少查看权限”，不将失败视为空列表，不抛出未处理异常 |

### 3.2 无权限反馈线框（示意）

```
┌───────────────────────────────────────────────────────────┐
│  页面/弹窗顶部                                              │
│  ┌─────────────────────────────────────────────────────┐  │
│  │ ⚠ 无权限执行该操作                                  │  │
│  └─────────────────────────────────────────────────────┘  │
│                                                           │
│  或（直接访问无权限页面 /403）：                             │
│  ┌─────────────────────────────────────────────────────┐  │
│  │                    [ 锁图标 ]                        │  │
│  │                  无权限访问                          │  │
│  │  您没有权限查看该页面，请联系管理员开通权限            │  │
│  │              [ 返回首页 ]                            │  │
│  └─────────────────────────────────────────────────────┘  │
└───────────────────────────────────────────────────────────┘
```

- 403 提示不包含内部权限码、角色名或技术细节。
- 具体 `/403` 页面与布局由 `前端权限控制模块-plan.md` 与原型 `docs/design/prototypes/common/forbidden.html` 定义。

### 3.3 原型文件与交付说明

- 本模块原型文件：`docs/design/prototypes/common/authorization-errors.html`（原生 HTML+CSS+JS 单文件，可离线打开、无后端请求）。
- 原型需覆盖的状态/场景：
  1. 未登录/登录失效：触发业务码 401 → 清登录态并跳转 `/login`（含轻提示“登录已失效，请重新登录”）；
  2. 已登录无权限：业务码 403 → 页面/弹窗内提示“无权限执行该操作”，保留登录态不跳转；
  3. 直接访问无权限页面：展示 `/403` 无权限页（锁图标、标题、说明、返回首页）；
  4. 关联数据加载 403（如分配角色弹窗加载角色列表失败）：弹窗内无权限提示，不显示空列表；
  5. 业务成功 200：正常数据展示作为对照。
- 原型顶部提供场景切换按钮（401 / 403 / 403 页面 / 关联 403 / 正常），用内联 JS 切换静态状态；与 `docs/design/prototypes/common/layout-permission-states.html`（前端权限控制模块）共享设计变量。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class User {
        +int id
        +string username
        +bool is_active
        +bool is_superuser
    }
    class Role {
        +int id
        +string code
        +string name
    }
    class Permission {
        +int id
        +string code
        +string name
    }
    class PermissionCode {
        +string value
        +string module
        +string action
        +isWildcard() bool
    }
    class AuthorizationRule {
        +string requiredCode
        +evaluate(user, codes) bool
    }
    class AuditEvent {
        +int userId
        +string path
        +string requiredCode
        +datetime occurredAt
    }

    User "1" --> "*" Role : user_roles
    Role "*" --> "*" Permission : role_permissions
    Permission ..> PermissionCode : 对应
    AuthorizationRule ..> PermissionCode : 声明所需权限
    AuthorizationRule ..> User : 判定对象
    AuthorizationRule ..> AuditEvent : 拒绝时记录
```

> 说明：`PermissionCode`、`AuthorizationRule`、`AuditEvent` 为授权领域概念对象，不对应数据库表；`AuditEvent` 在 V2 仅输出到日志，不落库（审计日志页面为前端 Mock，PRD R-05）。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    USERS {
        bigint id PK "用户ID"
        varchar(50) username "用户名"
        boolean is_active "是否启用"
        boolean is_superuser "是否超级管理员"
    }
    ROLES {
        bigint id PK "角色ID"
        varchar(100) code UK "角色编码"
        varchar(100) name "角色名称"
    }
    PERMISSIONS {
        bigint id PK "权限ID"
        varchar(100) code UK "权限编码 模块:操作 或 模块:*"
        varchar(100) name "权限名称"
    }
    USER_ROLES {
        bigint user_id PK,FK "用户ID → users.id CASCADE"
        bigint role_id PK,FK "角色ID → roles.id CASCADE"
    }
    ROLE_PERMISSIONS {
        bigint role_id PK,FK "角色ID → roles.id CASCADE"
        bigint permission_id PK,FK "权限ID → permissions.id CASCADE"
    }

    USERS ||--o{ USER_ROLES : "拥有"
    ROLES ||--o{ USER_ROLES : "分配"
    ROLES ||--o{ ROLE_PERMISSIONS : "拥有"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "关联"
```

### 4.3 数据字典（授权读取视图）

| 表.字段 | 类型 | 授权模块用途 | 约束 |
|---------|------|-------------|------|
| `users.id` | BIGINT PK | 权限判定主体标识（来自 JWT `sub`） | 主键 |
| `users.is_active` | BOOLEAN | `false` → 401（先于权限判定） | 默认 TRUE |
| `users.is_superuser` | BOOLEAN | `true` → 直接放行 | 默认 FALSE |
| `user_roles.user_id` | BIGINT PK/FK | 关联用户角色 | → `users.id` ON DELETE CASCADE |
| `user_roles.role_id` | BIGINT PK/FK | 关联用户角色 | → `roles.id` ON DELETE CASCADE |
| `role_permissions.role_id` | BIGINT PK/FK | 角色权限集合 | → `roles.id` ON DELETE CASCADE |
| `role_permissions.permission_id` | BIGINT PK/FK | 角色权限集合 | → `permissions.id` ON DELETE CASCADE |
| `permissions.code` | VARCHAR(100) UNIQUE | 权限码匹配（精确/通配） | 唯一索引；值如 `agent:list`、`agent:*` |

### 4.4 查询路径、索引与 V2 变更

- **查询路径**：`db.get(User, user_id)`（1 条 SQL）→ `selectin` 加载 `user.roles`（1 条）→ `selectin` 加载关联角色的 `permissions`（1 条）；`require_permission` 仅遍历内存对象，不产生新 SQL。
- **索引**：`users.username/email` 唯一索引、`roles.code` 唯一索引、`permissions.code` 唯一索引、`user_roles(user_id, role_id)` 与 `role_permissions(role_id, permission_id)` 复合主键（均为既有定义）。
- **缓存**：无服务端权限缓存；不新增 Redis 权限缓存键（保证权限变更下一次请求生效）。
- **V2 数据库变更**：**无**。不新增表、不修改列/索引、无需 Alembic 迁移；权限数据初始化由 `权限模块-plan.md` 负责。

---

## 5. 实施计划（任务拆分）

> 任务执行顺序：Task 1 → Task 2 → Task 3 → 各模块计划书的“路由绑定”任务 → Task 4 → Task 5（原型）→ Task 6（验收）。Task 1/2 是本模块核心；Task 3 提供覆盖测试与绑定核对；各 API 文件的具体修改由对应模块计划书与总体架构 Task 3 协同完成。

### Task 1: 权限码常量与判定辅助函数

**Files:**
- Create: `src/core/permissions.py`
- Modify: `src/core/deps.py`（新增辅助函数，暂不改路由）
- Test: `test/test_permission_rules.py`（新建）

**Interfaces:**
- Consumes: `User`（`roles`、`Role.permissions` 已配置 selectin）、`Permission`
- Produces: `PermissionCode`（46 条常量，9 个模块）；`collect_permission_codes(user) -> set[str]`；`has_permission(codes: set[str], required: str) -> bool`

- [ ] **Step 1:** 在 `test/test_permission_rules.py` 编写失败测试：
  - `test_permission_code_catalog_matches_prd`：`PermissionCode` 常量数量为 46，且 9 个模块的权限码集合与 PRD 6.3 完全一致（包含预留 `user:update`）。
  - `test_exact_match`：`{"agent:list"}` 匹配 `agent:list`。
  - `test_wildcard_match_same_module`：`{"agent:*"}` 匹配 `agent:list`、`agent:create`、`agent:operate`。
  - `test_wildcard_not_cross_module`：`{"agent:*"}` 不匹配 `model:list`、`agentx:list`、`agent`、`agent:*:foo`。
  - `test_empty_or_invalid_required_denied`：空字符串/`None`/非字符串 → 不通过。
  - `test_collect_codes_dedup`：多角色含重复权限码 → 去重。
  运行 `pytest test/test_permission_rules.py -v` 确认失败。
- [ ] **Step 2:** 新建 `src/core/permissions.py`，按 PRD 6.3 定义 `PermissionCode`（`user` 5、`role` 5、`permission` 4、`provider` 5、`model` 4、`prompt` 5、`knowledge` 7、`tool` 6、`agent` 5，共 46 条）。
- [ ] **Step 3:** 在 `src/core/deps.py` 实现 `collect_permission_codes(user)`（跳过空值、去重）与 `has_permission(codes, required)`（精确 + 按首个冒号取模块的 `module:*` 通配；非法输入返回 `False`）。
- [ ] **Step 4:** 运行 `pytest test/test_permission_rules.py -v` 至全部通过；确认未修改任何既有行为。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: `require_permission` 依赖与 403 行为

**Files:**
- Modify: `src/core/deps.py`
- Test: `test/test_rbac_authorization.py`（新建）

**Interfaces:**
- Consumes: `get_current_user`、`collect_permission_codes`、`has_permission`（Task 1）、`BizException`、`loguru.logger`
- Produces: `require_permission(code: str)` 依赖工厂；403 业务码；审计日志

- [ ] **Step 1:** 在 `test/test_rbac_authorization.py` 编写失败测试（先用临时测试路由或对任一已绑定接口断言）：
  - `test_missing_token_401`：无 `Authorization` → **HTTP 200 + 业务码 401**（明确断言非 HTTP 401；依赖认证模块 Task 1 的 `auto_error=False`）。
  - `test_invalid_or_expired_token_401`：伪造/过期 token → 业务码 401。
  - `test_disabled_user_401`：`is_active=false` 持有效 token → 业务码 401。
  - `test_superuser_bypass`：`is_superuser=true`、无角色 → 放行。
  - `test_user_with_permission_200`：角色含精确权限码 → 放行。
  - `test_user_without_permission_403`：角色不含所需权限码 → HTTP 200 + 业务码 403 + message=“无权限执行该操作”。
  - `test_wildcard_permission`：`agent:*` 放行 Agent 接口、拒绝模型接口。
  - `test_permission_change_takes_effect_next_request`：修改角色权限后下一次请求结果变化。
  - `test_no_extra_query_in_permission_check`：权限判定阶段不新增 SQL（对比仅 `get_current_user` 与加权限依赖的查询条数一致，或监听 SQL 条数断言 ≤ 既有关联加载数）。
  运行 `pytest test/test_rbac_authorization.py -v` 确认失败。
- [ ] **Step 2:** 在 `src/core/deps.py` 实现 `require_permission(code)`：依赖 `Request` 与 `get_current_user`；超管放行；聚合权限集合；`has_permission` 判定；失败时记录日志（用户 ID、路径、所需权限码）并抛 `BizException(code=403, message="无权限执行该操作")`；同时与认证模块 Task 1 对齐：`oauth2_scheme(auto_error=False)` + `get_current_user` 缺失 token 抛 `BizException(401)`，确保所有未登录响应为 HTTP 200 + 业务码 401。
- [ ] **Step 3:** 运行 `pytest test/test_rbac_authorization.py -v` 至全部通过。
- [ ] **Step 4:** 验证 403 响应不包含权限码清单（断言响应 `data` 为 `None`、`message` 固定）；验证日志包含用户 ID、路径、所需权限码且不含 token。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 路由绑定治理与覆盖测试

**Files:**
- Test: `test/test_rbac_route_coverage.py`（新建）
- Read/Verify: `src/modules/*/api.py`（9 个模块）
- Modify: 各模块 `api.py` 的权限依赖（与各模块计划书绑定任务保持一致；若按模块计划书分开实施，本任务负责最终核对）

**Interfaces:**
- Consumes: `require_permission`、`PermissionCode`（Task 1/2）
- Produces: 72 个权限码接口绑定完整；2 个仅登录接口仅绑定登录依赖（不绑权限码）；白名单 4 项；路由覆盖测试

- [ ] **Step 1:** 编写路由覆盖测试 `test_rbac_route_coverage.py`：枚举 `app.routes` 中 `/api/v1/**` 路由（含路径、方法），断言：
  - `/api/v1/**` 白名单 3 项（`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login`）不包含 `get_current_user`/`require_permission` 依赖；`/api/v1` 之外的 `GET /health` 单独枚举断言无登录/权限依赖（白名单合计 4 项）；
  - `/api/v1/users/me` 与 `/api/v1/auth/me` 依赖登录且不依赖权限码；
  - 其余全部路由（72 个）具有权限码依赖，且权限码与第 2.5 节映射表一致；
  - 每个路由声明的权限码均在 `PermissionCode` 常量中存在。
  运行 `pytest test/test_rbac_route_coverage.py -v` 确认失败并输出漏绑/错绑清单。
- [ ] **Step 2:** 按第 2.5 节映射表完成/核对 9 个模块 `api.py` 的依赖绑定；特别处理：
  - `knowledge/api.py` 上传文档：保留 `get_current_user`，追加 `require_permission(PermissionCode.KNOWLEDGE_DOCUMENT)`；
  - `user/api.py`：`/users/me` 仅登录；将端点函数 `get_current_user` 改名为不遮蔽依赖的名字（由用户模块计划书协同）；
  - `role/api.py` 保持 `GET /roles/` 路径不变。
- [ ] **Step 3:** 运行 `pytest test/test_rbac_route_coverage.py -v` 至全部通过。
- [ ] **Step 4:** 抽查 9 个模块各至少 1 个接口的 OpenAPI 依赖展示（`/openapi.json` 中可见权限依赖）并记录。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 审计日志与安全加固

**Files:**
- Modify: `src/core/deps.py`
- Test: `test/test_rbac_authorization.py`（扩展）

**Interfaces:**
- Consumes: `loguru`、`logging` 测试捕获（caplog 或 loguru sink）
- Produces: 403 审计日志字段规范；无敏感信息泄露

- [ ] **Step 1:** 编写失败测试：触发 403 后日志包含 `user_id`、请求路径、所需权限码；日志不出现 token 字符串。
- [ ] **Step 2:** 在 `require_permission` 中按 2.7 节实现结构化 WARNING 日志；确认 401 路径不记录 token（配合认证模块 Task 1 清理 `deps.py` 的明文 `print`）。
- [ ] **Step 3:** 运行 `pytest test/test_rbac_authorization.py -v` 至通过；确认响应体 `data` 为 `None` 且 `message` 固定。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 5: 授权错误交互静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/common/authorization-errors.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v9_system.html`（视觉变量参考）、`app/src/services/api/client.ts`、`app/src/pages/Forbidden.tsx`（前端权限控制模块 Task 4 产物）

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.1～3.3 规范
- Produces: 可离线打开的静态 HTML+CSS+JS 原型，覆盖 401 跳转、403 提示、`/403` 页面联动、关联数据 403、正常状态

- [ ] **Step 1:** 按 3.2 线框与 3.3 场景清单制作原型：顶部场景切换（401 / 403 / 403 页面 / 关联数据 403 / 正常）；页面/弹窗内提示条样式统一为“⚠ 无权限执行该操作”，不暴露内部权限码。
- [ ] **Step 2:** 用原生 JavaScript 实现场景切换与静态状态演示（如 401 场景展示清登录态并跳 `/login` 的示意、403 场景保留登录态并展示提示条、关联数据 403 展示弹窗内提示而非空列表）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.1 映射表与 3.3 场景逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 6: 授权模块验收与回归

**Files:**
- Test: 运行 `test/` 全量；手工验证 9 个模块代表性接口

**Interfaces:**
- Consumes: Task 1～5 产物、各模块路由绑定
- Produces: AC-01、AC-02、AC-04～AC-10、AC-13 的验收记录

- [ ] **Step 1:** 准备测试数据：`admin`（超管、`admin` 角色）、`operator`（`operator` 角色，业务权限 32 条）、自定义用户（仅含 `agent:list`）与自定义角色（含 `agent:*`）。（可由 `init_data.py` 与测试夹具创建。）
- [ ] **Step 2:** 逐项验证：
  - AC-01：未登录调用 `GET /api/v1/agents`、`POST /api/v1/users` → HTTP 200 + 业务码 401，无数据泄露；
  - AC-02：白名单 4 项未登录正常返回；
  - AC-04：`admin` 调用任意受保护接口放行；
  - AC-05：`operator` 调用已授权业务接口返回正常数据；
  - AC-06：`operator` 调用 `POST /api/v1/users` → 业务码 403 且用户数据未变化；
  - AC-07：自建角色含 `agent:*` → 全部 Agent 接口放行，模型接口 403；
  - AC-08/AC-09：禁用用户/过期或伪造 token → 401；
  - AC-10：修改角色权限/用户角色后不重启服务，下一次请求按新权限判定；
  - AC-13：`admin` 调用既有业务接口的请求参数与成功响应结构与 V1 一致。
- [ ] **Step 3:** 运行全量 `pytest -v` 并记录；失败项登记风险。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用任一受保护接口 | HTTP 200 + 业务码 401，无数据泄露 | Task 2/6 |
| AC-02 | 白名单接口未登录调用 | 正常返回（`/health`、获取验证码、登录） | Task 3/6 |
| AC-04 | 超级管理员调用任意受保护接口 | 放行 | Task 2/6 |
| AC-05 | 普通用户调用已授权接口 | 放行，返回正常业务数据 | Task 2/6 |
| AC-06 | 普通用户调用未授权接口 | HTTP 200 + 业务码 403，业务数据未修改 | Task 2/6 |
| AC-07 | 角色拥有通配权限 `agent:*` | 全部 Agent 接口放行；未授权的模型接口 403 | Task 1/2/6 |
| AC-08 | 禁用账号持有效 token | 业务码 401 | Task 2/6 |
| AC-09 | token 过期/伪造 | 业务码 401 | Task 2/6 |
| AC-10 | 角色权限/用户角色变更 | 下一次请求即按新权限判定 | Task 2/6 |
| AC-13 | `admin` 调用原有业务接口 | 请求参数、成功响应结构与 V1 一致 | Task 6 |

补充验收：
- 74 个受保护接口（72 权限码接口 + 2 仅登录接口）覆盖测试全部通过，无漏绑路由。
- 403 响应 `message` 固定“无权限执行该操作”，不返回权限码清单；日志记录用户 ID、路径、所需权限码且不含 token。
- 权限判定不新增 SQL；无服务端权限缓存。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| AUTHZ-R-01 | 现状 `oauth2_scheme` 在 token 缺失时由 FastAPI 返回 HTTP 401，与 PRD AC-01（HTTP 200 + 业务码 401）不一致 | 不改造将无法通过 AC-01 | 已确定按 PRD 统一：Task 2 协同认证模块 Task 1 将 `oauth2_scheme` 改为 `auto_error=False`，由 `get_current_user` 对缺失/格式错误 token 抛 `BizException(401)`；测试固定断言 HTTP 200 + `code == 401`；前端 `apiClient` 仍兼容处理 HTTP 401 作为防御 |
| AUTHZ-R-02 | 既有数据库可能存在拼接不规范权限码（大小写/空格/空串） | 可能导致判定异常或放行 | `has_permission` 对空值 fail-closed、对字符串 `strip` 后比较；`init_data.py` 修正默认权限码 |
| AUTHZ-R-03 | 既有 `agent:*` 等通配权限记录与新细粒度权限并存 | 角色权限集合可能同时包含两类 | 判定同时支持精确与通配；`init_data.py` 兼容旧库并保留通配记录有效 |
| AUTHZ-R-04 | 单次鉴权 SQL 数口径（用户查询 + 角色 + 权限 = 3 条，其中 2 条为 selectin 关系加载） | 若评审按“额外不超过 2 条”严格计数存在口径差异 | 复用既有 `lazy="selectin"` 不再增加查询；测试以“权限判定阶段 0 新增 SQL”与“总查询数不超过 3 条（含用户查询）”记录口径，评审确认 |
| AUTHZ-R-05 | `GET /users/me` 端点函数与依赖同名遮蔽 | 代码可读性与潜在误用 | 由用户模块计划书 Task 重命名端点函数（路径与依赖不变） |
| AUTHZ-R-06 | 路由覆盖测试对 FastAPI 依赖树的解析方式 | 不同 FastAPI 版本 `route.dependant` 结构可能不同 | 实施时以当前 FastAPI 版本的 `route.dependant.dependencies` 递归检查，测试失败时打印缺失路由 |
| AUTHZ-R-07 | 权限变更后前端菜单不立即刷新（需刷新/重新登录） | 用户体验时差 | PRD R-07 已接受；后端即时生效 |
| AUTHZ-R-08 | `user:update` 为预留权限码，无对应接口 | 角色分配时可勾选但无接口生效 | 按 PRD R-03 保留并纳入 `admin` 角色 |
