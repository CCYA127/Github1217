# 辰光 Agent 平台 V2 — 总体架构与实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 以 `docs/prd/PROJECT_SPEC_V2.md` 为需求基线，为辰光 Agent 平台 V2（RBAC 认证补齐 + 授权链路补全）的每个模块产出独立计划书，覆盖架构设计、UI 页面原型设计、数据库概念模型（类图）与物理模型（ER 模型）及可执行的实施任务。本批次交付物仅限计划文档，**不编写任何源码、HTML/CSS/JS 原型文件或 SQL 脚本**。

**Architecture:** 前后端分离。前端为 React 19 + TypeScript + Vite 的 PC Web 单页应用（仅 PC，不含移动端/鸿蒙/Android/iOS 与微信小程序）；后端为 Python 3.13 + FastAPI + SQLAlchemy 2.0 异步 ORM + Pydantic v2；数据层沿用 SQLite（本地开发）/ MySQL（可选 Docker）+ fakeredis（本地缓存）+ MinIO（文件存储）。V2 不新增、不修改数据库表结构：认证在现有 `users` 与 `/auth/login` 基础上新增 `/auth/me` 并补齐登录态生命周期；授权在现有 `users → roles → permissions` 多对多模型上，通过 API 层 `require_permission(code)` 依赖统一实施接口级权限码校验；前端通过 `/auth/me` 建立认证上下文并做菜单、路由、按钮三级权限感知。

**Tech Stack:** React 19、TypeScript 5.9（`strict`、`noUnusedLocals`、`noUnusedParameters`）、Vite 7、React Router v7、Shadcn UI (Radix UI)、Tailwind CSS v4、Lucide React；Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pydantic-settings、PyJWT、bcrypt、loguru、pytest + pytest-asyncio；静态原型采用原生 HTML + CSS + JavaScript（无构建依赖，可直接在浏览器打开）。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md`（V2 需求基线）；`docs/PROJECT_SPEC_V1.md`（V1 架构基线，原 `docs/PROJECT_SPEC.md` 已迁移）；全量整合基线见 `docs/prd/PROJECT_SPEC_V3.md`（章节对应见其 1.2）；`app/docs/00-架构总览.md` ～ `10-API接口规范.md`（前端模块基线）；`docs/design/ui/ChenguangAgentDesign.md`（UI 设计基线）。

---

## Global Constraints

- **统一响应格式**：`{"code": 200, "message": "success", "data": ...}`；业务异常返回 HTTP 200 + 非 200 业务码（`BizException`）。
- **登录契约不变**：`POST /api/v1/auth/login`，请求体 `{ username, password, captcha_key, captcha_code }`；验证码 Redis/fakeredis 5 分钟有效；bcrypt 校验密码；成功后更新 `last_login` 并签发 JWT（HS256，30 分钟，`sub` 为用户 ID 字符串）；响应 `{ access_token, token_type: "bearer" }`；错误码 `10001` 验证码不存在/过期/错误、`10002` 用户不存在、`10003` 密码错误、`10004` 用户已被禁用。（基线说明：当前 `CaptchaService.verify_captcha` 对验证码错误返回 `10002`，实施时按 PRD 统一为 `10001`，详见 `认证模块-plan.md` AUTH-R-01。）
- **公共白名单（4 项）**：`GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login`。除白名单外所有 `/api/v1/**` 接口均要求登录并校验权限码；`GET /api/v1/users/me` 与 `GET /api/v1/auth/me` 仅要求登录、不要求权限码。
- **权限码规范**：`<模块>:<操作>`，全小写、冒号分隔；模块取值 `user`、`role`、`permission`、`provider`、`model`、`prompt`、`knowledge`、`tool`、`agent`；通配权限 `<模块>:*` 匹配该模块全部权限码；超级权限仅由 `users.is_superuser = true` 表达，不通过权限码 `*` 分配。
- **权限判定顺序**：JWT 解析（失败 401）→ 用户存在且 `is_active`（否则 401）→ 超级管理员放行 → 聚合用户所有角色的权限码（去重）→ 精确匹配或同模块通配匹配（否则 403）。
- **错误码语义**：业务码 `401` = 未登录/token 非法或过期/用户不存在/账号已禁用，统一以 **HTTP 200 + 业务码 401** 返回（通过 `oauth2_scheme(auto_error=False)` 让缺失 token 进入 `get_current_user` 抛出 `BizException(401)`）；业务码 `403` = 已登录但缺少接口所需权限，提示“无权限执行该操作”。前端必须依据响应体 `code` 字段（而非仅 HTTP 状态码）区分 401 与 403。**本计划书各模块验收表中的“401”均指 HTTP 200 + 业务码 401**（前端 `apiClient` 对 HTTP 401 仅作防御性兼容处理）。
- **生效时机与性能**：角色权限、用户角色的变更在**下一次请求**即生效，V2 不做服务端权限缓存；单次请求鉴权额外数据库查询不超过 2 条（复用 `lazy="selectin"`）。
- **数据模型冻结**：V2 不新增表、不修改表结构、无需 Alembic 迁移；不修改各业务模块 Service/Repository 的既有业务逻辑，鉴权只在 API 层通过依赖注入追加；既有接口的请求参数与成功响应结构保持 V1 定义不变。
- **初始化数据**：`init_data.py` 必须幂等；`admin`/`123456` 演示账号保留；`admin` 角色拥有 6.3 全部细粒度权限，`operator` 角色仅拥有业务模块（`provider`/`model`/`prompt`/`knowledge`/`tool`/`agent`）全部细粒度权限、不含 `user:*`/`role:*`/`permission:*`；新库不创建 `模块:*` 通配权限记录，既有库中的通配记录保留有效。
- **范围边界**：仅 PC Web（React）；无移动端、无鸿蒙/Android/iOS、无微信小程序。对话日志、数据统计、API 密钥、审计日志、告警规则、系统配置在 V2 无后端模块，前端页面仅要求“登录后可访问”，不做权限码校验。智能助手仅作为 V3 规划占位，V2 不设计、不开发、不预留入口。
- **前端质量门禁**：`cd app && npm run lint` 与 `cd app && npm run build` 必须通过；Mock 模式（`VITE_USE_MOCK=true`）保持可用，Mock 当前用户为超管（`is_superuser: true`、`permissions: ["*"]`）。
- **后端测试约定**：pytest + pytest-asyncio；异步测试使用 `@pytest.mark.asyncio`；无全局 pytest 配置文件。
- **交付约束（本批次）**：只创建 `docs/design/plans/*-plan.md` 文档；不创建或修改任何 `.py`、`.ts`、`.tsx`、`.html`、`.css`、`.js`、`.sql` 文件；不修改 `start.bat`（若未来必须修改，必须保持 GBK + CRLF）。
- **提交规范**：所有实施提交须经项目流程 `/rongchuang-review-commit-push`（并行双审查通过后，由用户指定提交信息再提交并推送）。

## Review Focus

1. **401 与 403 混淆**：后端权限不足必须以业务码 403 返回且不破坏登录态；前端收到业务码 403 时不得清除 token 或跳转 `/login`，收到 401 时必须清除登录态并只跳转一次 `/login`（并发 401 防重入）。
2. **通配权限边界**：`agent:*` 必须匹配 `agent:list`/`agent:create` 等全部 `agent:` 权限码，但不得匹配 `agentx:list` 或 `agent`；普通用户未被授予 `model:*` 时调用模型接口必须 403。
3. **异常用户态**：持有有效 token 但用户已删除或 `is_active=false`、token 被伪造/过期时，所有受保护接口均返回业务码 401，不得泄露数据。
4. **`/auth/me` 契约**：超级管理员固定返回 `permissions: ["*"]`；普通用户返回其所有角色权限码原始值的去重集合（可含 `模块:*`）；`roles` 仅含 `id`/`code`/`name`；任何响应不得出现 `hashed_password`。
5. **路由覆盖完整性**：74 个受保护接口 = **72 个权限码接口 + 2 个仅登录接口**（`GET /api/v1/users/me`、`GET /api/v1/auth/me`）。除 4 项白名单与 2 个仅登录接口外，其余 72 个接口必须显式声明 `require_permission` 权限码；漏绑定的路由等同于权限绕过；路由覆盖测试需同时断言 72 个带权限码、2 个仅带登录依赖且不带权限码。
6. **跨模块关联数据加载 403**：用户管理“分配角色”需 `role:list`、角色管理“分配权限”需 `permission:list`、模型创建需 `provider:list`、Agent 创建需 `model:list`/`prompt:list`/`knowledge:list`/`tool:list`；关联数据加载失败（403）必须提示无权限，不能静默视为空列表。
7. **初始化幂等与兼容**：在全新库与已有 V1 数据的库上连续执行两次 `init_data.py`，不得产生重复权限记录或重复关联，不得删除/覆盖用户自定义角色与数据，并补齐缺失权限码与默认角色权限集合。
8. **Mock 模式与真实后端一致性**：Mock 模式提供 `/auth/me` 等价实现（超管 + `["*"]`），既有页面正常打开；真实后端模式下路由守卫在 `/auth/me` 校验完成前展示加载态、不渲染受保护内容。
9. **按钮隐藏不越权**：前端按权限隐藏写操作入口后，直接调用对应接口仍必须被后端以 403 拒绝；只读用户可正常浏览列表/详情，隐藏入口不得造成页面报错或布局异常。

---

## 1. 项目背景、目标与范围

### 1.1 背景

辰光 Agent 平台 V1 已交付登录认证（验证码 + 用户名密码 + JWT）、用户/角色/权限管理 CRUD 与各业务模块（Provider、Model、Prompt、Knowledge、Tool、Agent）的 CRUD 接口及前端页面。但 V1 存在以下问题（详见 PRD 2.3）：

- 76 个后端路由中仅 2 个使用 `get_current_user`，绝大多数业务接口可匿名访问（P-01）。
- 角色—权限数据已建模但未参与任何接口校验（P-02）。
- 缺少返回当前用户角色/权限的接口，前端无法感知权限（P-03、P-07）。
- 前端菜单/按钮固定展示，不随权限变化（P-04）。
- 前端 `apiClient` 仅对 HTTP 401 跳转登录，未按业务码处理 401/403（P-05）。
- 初始化权限数据不完整且无通配匹配逻辑（P-06）。

### 1.2 V2 目标

1. **认证闭环**：登录、`GET /api/v1/auth/me`、登录态恢复、失效处理、退出登录全链路可用。
2. **授权落地**：全部受保护接口统一执行“登录校验 + 权限码校验”，超级管理员与通配权限规则生效。
3. **前端感知权限**：菜单、路由、操作按钮按权限控制；无权限时给出清晰反馈；后端仍是最终裁决方。
4. **可维护**：权限码集中定义、权限判定逻辑统一复用、初始化数据幂等且兼容既有数据。

**成功标准**：使用仅有 `operator`（运营人员）角色的账号登录，只能看到并调用业务模块中授权的功能，无法访问用户/角色/权限管理等系统管理接口与页面；使用 `admin` 登录后，V1 全部功能回归通过。

### 1.3 范围与非目标

| 类别 | 内容 |
|------|------|
| V2 范围内 | CHG-01 认证链路补齐；CHG-02 后端接口级授权；CHG-03 权限模型与初始化数据；CHG-04 前端认证上下文与路由守卫；CHG-05 前端菜单级权限控制；CHG-06 前端按钮/操作级权限控制；CHG-07 错误处理适配；CHG-08 测试与验收 |
| V2 非目标 | 智能助手（仅 V3 规划占位）；组织/部门、数据权限、行级/字段级权限、权限申请与审批流；OAuth2/SSO/LDAP/企业微信/钉钉等第三方认证、刷新 token、服务端 token 黑名单、多端互斥；动态路由后端下发；修改业务 CRUD 逻辑与数据模型；为仅 Mock 模块（对话日志、数据统计、API 密钥、审计日志、告警规则、系统配置）新增后端实现；数据库表结构变更 |

### 1.4 模块边界矩阵

| 模块 | V2 后端接口鉴权 | V2 前端页面权限 | 独立计划书 |
|------|----------------|----------------|-----------|
| 认证（含验证码） | ✅ 白名单 + 仅登录 | ✅ 登录页 + 认证上下文 | `认证模块-plan.md` |
| 授权（后端统一鉴权机制） | ✅ 权限判定核心 | — | `授权模块-plan.md` |
| 用户 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `用户模块-plan.md` |
| 角色 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `角色模块-plan.md` |
| 权限 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `权限模块-plan.md` |
| 模型供应商 | ✅ 接口级权限码校验 | ✅ 路由 + 按钮 | `模型供应商模块-plan.md` |
| 模型 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `模型模块-plan.md` |
| Prompt | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `Prompt模块-plan.md` |
| 知识库 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `知识库模块-plan.md` |
| 工具 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `工具模块-plan.md` |
| Agent | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | `Agent模块-plan.md` |
| 前端权限控制（跨模块） | — | ✅ 认证上下文/守卫/菜单/按钮/403 | `前端权限控制模块-plan.md` |
| 工作台、个人资料、个人设置 | 无后端模块，登录即可 | 登录即可 | `工作台模块-plan.md` |
| 对话日志、数据统计 | 无后端模块 | 登录即可 | `对话日志模块-plan.md`、`数据统计模块-plan.md` |
| 系统管理扩展（API 密钥、审计日志、告警规则、系统配置） | 无后端模块 | 登录即可 | `系统管理扩展模块-plan.md` |

---

## 2. 总体架构设计

### 2.1 系统总体架构（前后端分离）

```
┌────────────────────────────────────────────────────────────────────┐
│                        PC Web 浏览器（仅 PC）                        │
│   React 19 + TypeScript + Vite + React Router v7 + Tailwind v4     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ 页面层 pages/  （工作台 / Agent / 模型 / Prompt / 知识库 /     │  │
│  │               工具 / 对话日志 / 数据统计 / 系统管理 / 登录 / 403）│  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 认证与权限层  AuthContext · usePermission · <Permission> ·     │  │
│  │              AuthGuard（登录态 + 页面权限）· DashboardLayout   │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 数据服务层 services/   Mock 实现 ←→ API 实现（VITE_USE_MOCK）  │  │
│  │              api/client.ts：token 注入 · 401/403 业务码处理    │  │
│  └──────────────────────────────────────────────────────────────┘  │
└───────────────────────────────┬────────────────────────────────────┘
                                │ HTTPS/HTTP JSON
                                │ Authorization: Bearer <JWT>
                                ▼
┌────────────────────────────────────────────────────────────────────┐
│                   FastAPI 后端（/api/v1 统一前缀）                   │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ API 层 api.py  路由 · 参数校验 · Depends(require_permission)  │  │
│  │   ┌───────────────┬───────────────┬───────────────────────┐  │  │
│  │   │ 公共白名单 4 项 │ 仅登录 2 项    │ 受保护 72 项（权限码） │  │  │
│  │   └───────────────┴───────────────┴───────────────────────┘  │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 依赖层 core/deps.py  get_current_user · require_permission    │  │
│  │ 常量层 core/permissions.py  权限码集中定义                     │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ Service 层 service.py  业务逻辑（V2 不改动既有逻辑）           │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ Repository 层 repository.py  BaseRepository 通用 CRUD/分页     │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ ORM Model 层 model.py  SQLAlchemy 2.0 异步映射                │  │
│  └──────────────────────────────────────────────────────────────┘  │
└───────────────┬───────────────────────────┬────────────────────────┘
                │                           │
                ▼                           ▼
   ┌─────────────────────────┐   ┌──────────────────────────────┐
   │ SQLite（本地 chenguang.db）│   │ fakeredis（内存，验证码）      │
   │ 或 MySQL（Docker 可选）    │   │ MinIO（文档对象存储，可选）     │
   └─────────────────────────┘   └──────────────────────────────┘
```

### 2.2 后端架构

#### 2.2.1 分层与目录

| 层 | 位置 | 职责 | V2 变更 |
|----|------|------|---------|
| 应用工厂 | `src/main.py` | 创建 FastAPI 实例、注册中间件/异常处理器/路由、lifespan | 无（路由已在 11 个模块注册：user、captcha、auth、permission、role、provider、model、prompt、knowledge、tool、agent） |
| 核心依赖 | `src/core/deps.py` | `get_db`、`get_current_user`、`PageParams`、新增 `require_permission(code)` 与权限判定 | **修改**：新增权限依赖工厂与判定逻辑；保留 `get_current_user` 行为 |
| 权限常量 | `src/core/permissions.py`（新建） | 集中定义 9 个模块的细粒度权限码常量（如 `PermissionCode.AGENT_CREATE`） | **新建**（仅常量，不含业务逻辑） |
| 认证模块 | `src/modules/auth/` | 登录、新增 `/auth/me` | 新增路由与响应 Schema |
| 验证码模块 | `src/modules/captcha/` | 验证码生成/校验（Redis 5 分钟） | 保持公开白名单 |
| RBAC 管理 | `src/modules/user/`、`role/`、`permission/` | 用户/角色/权限 CRUD 与分配 | 仅 API 层追加权限依赖；`/users/me` 保持仅登录；修复端点函数命名遮蔽 |
| 业务模块 | `src/modules/provider/`、`model/`、`prompt/`、`knowledge/`、`tool/`、`agent/` | CRUD、测试、发布/回滚、文档/分段等 | 仅 API 层追加权限依赖 |
| 异常与响应 | `src/core/exceptions.py`、`base_schema.py` | `BizException` → HTTP 200 + 业务码；`ResponseSchema`/`PageResult` | 复用，不改变格式 |
| 初始化 | `init_data.py` | 权限清单、默认角色权限、演示账号、演示业务数据 | **修改**：补齐权限、幂等 upsert、默认角色权限修正、可选运营演示账号 |

#### 2.2.2 受保护请求的统一处理链路

```
请求 → LoggingMiddleware（记录耗时）
     → FastAPI 路由匹配
     → Depends(get_current_user)：
         1) oauth2_scheme 提取 Authorization: Bearer <token>（缺失/格式错误 → 业务码 401）
         2) verify_jwt(token) 解析 payload，取 sub 作为 user_id（失败/过期/伪造 → 业务码 401）
         3) db.get(User, user_id)（用户不存在 → 401；is_active=false → 401）
         4) 返回 User（roles 为 selectin 立即加载）
     → Depends(require_permission(code))：
         5) is_superuser=true → 放行
         6) 聚合 user.roles[*].permissions[*].code 为集合（去重）
         7) 存在精确 code 或同模块通配 `<module>:*` → 放行
         8) 否则记录日志（用户 ID、请求路径、所需权限码）→ 抛 BizException(403, "无权限执行该操作")
     → 路由处理函数 → Service → Repository → 数据库
     → 返回 ResponseSchema{code:200, message:"success", data}
```

关键设计约束：

- 权限码由**服务端路由声明**固定，禁止从请求参数、请求头、请求体中读取“所需权限码”。
- 403 响应体不暴露权限码清单、数据库结构等内部信息；详细原因仅写入服务端日志。
- 权限查询复用 `User.roles`（`lazy="selectin"`）与 `Role.permissions`（`lazy="selectin"`），单次请求额外 SQL 控制在 2 条以内。
- 不在服务端缓存权限结果，确保角色权限/用户角色变更在**下一次请求**立即生效。
- 新增/修改接口时必须同步声明权限码，并在 `init_data.py` 权限清单中登记。

#### 2.2.3 接口总表（V2 权限绑定总览）

> 下表与 PRD 6.2 一致，是各模块计划书与验收测试的单一对照源。完整字段与 Schema 见各模块计划书。

**公共白名单（无需登录，4 项，含 `/health`；即 `/api/v1/**` 3 项 + `/health` 1 项）**

| 接口 | 说明 |
|------|------|
| `GET /health` | 健康检查（不在 `/api/v1` 下） |
| `GET /api/v1/captcha` | 获取验证码图片 |
| `POST /api/v1/captcha` | 校验验证码（登录流程内部接口，保持公开兼容） |
| `POST /api/v1/auth/login` | 用户登录 |

**仅登录（不要求权限码，2 项）**

| 接口 | 说明 |
|------|------|
| `GET /api/v1/users/me` | 当前登录用户基础信息（V1 `UserRead`，保留） |
| `GET /api/v1/auth/me` | 当前用户信息 + 角色 + 权限码（V2 新增，权威权限来源） |

**受保护接口（72 项）**

| 模块 | 权限码 | 接口 |
|------|--------|------|
| 用户 | `user:list` | `GET /api/v1/users/search`、`GET /api/v1/users`、`GET /api/v1/users/{user_id}`、`GET /api/v1/users/{user_id}/roles` |
| 用户 | `user:create` | `POST /api/v1/users` |
| 用户 | `user:assign` | `PUT /api/v1/users/{user_id}/roles` |
| 用户 | `user:delete` | `DELETE /api/v1/users/{user_id}` |
| 角色 | `role:list` | `GET /api/v1/roles/search`、`GET /api/v1/roles/`、`GET /api/v1/roles/{role_id}` |
| 角色 | `role:create` | `POST /api/v1/roles` |
| 角色 | `role:update` | `PUT /api/v1/roles/{role_id}` |
| 角色 | `role:delete` | `DELETE /api/v1/roles/{role_id}` |
| 角色 | `role:assign` | `PUT /api/v1/roles/{role_id}/permissions` |
| 权限 | `permission:list` | `GET /api/v1/permissions/search`、`GET /api/v1/permissions/`、`GET /api/v1/permissions/{permission_id}` |
| 权限 | `permission:create` | `POST /api/v1/permissions` |
| 权限 | `permission:update` | `PUT /api/v1/permissions/{permission_id}` |
| 权限 | `permission:delete` | `DELETE /api/v1/permissions/{permission_id}` |
| 供应商 | `provider:list` | `GET /api/v1/providers`、`GET /api/v1/providers/{provider_id}` |
| 供应商 | `provider:create` | `POST /api/v1/providers` |
| 供应商 | `provider:update` | `PUT /api/v1/providers/{provider_id}` |
| 供应商 | `provider:delete` | `DELETE /api/v1/providers/{provider_id}` |
| 供应商 | `provider:test` | `POST /api/v1/providers/{provider_id}/test` |
| 模型 | `model:list` | `GET /api/v1/models`、`GET /api/v1/models/{model_id}` |
| 模型 | `model:create` | `POST /api/v1/models` |
| 模型 | `model:update` | `PUT /api/v1/models/{model_id}` |
| 模型 | `model:delete` | `DELETE /api/v1/models/{model_id}` |
| Prompt | `prompt:list` | `GET /api/v1/prompts`、`GET /api/v1/prompts/{prompt_id}`、`GET /api/v1/prompts/{prompt_id}/versions` |
| Prompt | `prompt:create` | `POST /api/v1/prompts` |
| Prompt | `prompt:update` | `PUT /api/v1/prompts/{prompt_id}` |
| Prompt | `prompt:delete` | `DELETE /api/v1/prompts/{prompt_id}` |
| Prompt | `prompt:publish` | `POST /api/v1/prompts/{prompt_id}/publish`、`POST /api/v1/prompts/{prompt_id}/rollback` |
| 知识库 | `knowledge:list` | `GET /api/v1/knowledge-bases`、`GET .../{kb_id}`、`GET .../{kb_id}/documents`、`GET .../{kb_id}/documents/{doc_id}/segments`、`GET .../{kb_id}/segments` |
| 知识库 | `knowledge:create` | `POST /api/v1/knowledge-bases` |
| 知识库 | `knowledge:update` | `PUT .../{kb_id}`、`PUT .../{kb_id}/config` |
| 知识库 | `knowledge:delete` | `DELETE .../{kb_id}` |
| 知识库 | `knowledge:document` | `POST .../{kb_id}/documents`、`DELETE .../{kb_id}/documents/{doc_id}`、`POST .../{kb_id}/documents/{doc_id}/retry` |
| 知识库 | `knowledge:segment` | `PUT .../{kb_id}/segments/{seg_id}`、`DELETE .../{kb_id}/segments/{seg_id}` |
| 知识库 | `knowledge:test` | `POST .../{kb_id}/retrieval-test` |
| 工具 | `tool:list` | `GET /api/v1/tools`、`GET /api/v1/tools/{tool_id}` |
| 工具 | `tool:create` | `POST /api/v1/tools` |
| 工具 | `tool:update` | `PUT /api/v1/tools/{tool_id}` |
| 工具 | `tool:delete` | `DELETE /api/v1/tools/{tool_id}` |
| 工具 | `tool:operate` | `POST /api/v1/tools/{tool_id}/enable`、`POST /api/v1/tools/{tool_id}/disable` |
| 工具 | `tool:test` | `POST /api/v1/tools/{tool_id}/test` |
| Agent | `agent:list` | `GET /api/v1/agents`、`GET /api/v1/agents/{agent_id}`、`GET /api/v1/agents/{agent_id}/versions` |
| Agent | `agent:create` | `POST /api/v1/agents` |
| Agent | `agent:update` | `PUT /api/v1/agents/{agent_id}` |
| Agent | `agent:delete` | `DELETE /api/v1/agents/{agent_id}` |
| Agent | `agent:operate` | `POST /api/v1/agents/{agent_id}/start`、`POST .../stop`、`POST .../publish`、`POST .../rollback` |

> 计数：白名单 4 + 权限码接口 72 + 仅登录接口 2 = 78 个接口（其中 `/api/v1/**` 共 77 个，V1 原有 76 个 + 新增 `/auth/me` 1 个；另 `/health` 1 个）。与 PRD 附录 C 的“74 个受保护接口”口径一致：74 = 72 个权限码接口 + 2 个仅登录接口（`GET /api/v1/users/me`、`GET /api/v1/auth/me`）。

### 2.3 前端架构

#### 2.3.1 技术栈与目录职责

| 目录/文件 | 职责 | V2 变更 |
|-----------|------|---------|
| `app/src/App.tsx` | 路由定义；外层包裹 AuthProvider；新增 `/403`；受保护路由声明所需权限 | 修改 |
| `app/src/contexts/AuthContext.tsx`（新建） | 当前用户、角色、权限集合、`isSuperuser`、`loading`、`refreshUser`、`logout` | 新建 |
| `app/src/hooks/usePermission.ts`（新建） | `hasPermission(code)` 与 `isSuperuser`；统一权限匹配规则 | 新建 |
| `app/src/components/Permission.tsx`（新建） | `<Permission code="...">` 内容级权限包装，无权限不渲染子内容 | 新建 |
| `app/src/components/AuthGuard.tsx` | 登录态校验 + 页面权限校验 + 加载态；无权限去 `/403` | 修改 |
| `app/src/pages/Forbidden.tsx`（新建） | `/403` 无权限页，展示“无权限访问”与“返回首页” | 新建 |
| `app/src/layouts/DashboardLayout.tsx` | 侧边栏菜单按权限过滤；“系统管理”分组按子项可见性显示；用户区读取认证上下文 | 修改 |
| `app/src/pages/Login.tsx` | 登录成功后先加载 `/auth/me` 再跳转；支持来源路径回跳 | 修改 |
| `app/src/services/api/client.ts` | 业务码 401/403 区分处理、错误对象保留 `code`、并发 401 单次跳转 | 修改 |
| `app/src/services/auth.ts`、`api/auth.ts`、`mock/auth.ts` | 新增 `me()`；登出清理用户缓存；Mock 返回超管 + `["*"]` | 修改 |
| `app/src/services/` 各业务服务 | 既有 Mock/API 双实现保持不变；页面通过 `usePermission`/`Permission` 接入按钮显隐 | 页面层修改 |
| 业务页面（agent/model/prompt/knowledge/tool/system/…） | 操作按钮按 7.6 权限矩阵接入权限控制；处理 403 提示 | 修改 |

#### 2.3.2 前端权限模型

- **认证上下文**：`AuthContext` 在 `AuthGuard` / `DashboardLayout` 外层提供，状态包括 `user`（`/auth/me` 返回）、`roles`、`permissions`（字符串集合）、`isSuperuser`、`loading`、`refreshUser()`、`logout()`。
- **权限匹配规则**（与后端一致）：
  1. `isSuperuser = true` 或 `permissions` 含 `"*"` → 恒为 `true`。
  2. `permissions` 存在与 `code` 完全相同的项 → `true`。
  3. `permissions` 存在 `code` 所属模块的通配项 `<模块>:*` → `true`（例如 `agent:*` 匹配 `agent:create`）。
  4. 其他 → `false`。
- **路由守卫**：`AuthGuard` 接收页面所需权限（可选）；无 token/未认证 → `/login`（记录来源路径）；已认证但无页面权限 → `/403`；加载中 → 加载态，不渲染受保护内容。
- **菜单过滤**：侧边栏一级菜单与“系统管理”子菜单按 7.5 权限表过滤；“系统管理”分组仅当至少一个子菜单可见时显示。
- **按钮级控制**：按 7.6 权限矩阵使用 `Permission` 组件/`usePermission` 包裹操作入口；无权限时隐藏（不渲染）；隐藏后页面不得报错或布局异常。
- **数据服务层**：继续使用 `VITE_USE_MOCK` 在 `mock/` 与 `api/` 实现间切换；页面不直接引用 Mock 数据。

#### 2.3.3 路由与页面权限总览

| 路由 | 所需权限 | 所属计划书 |
|------|---------|-----------|
| `/login` | 公开 | 认证模块 |
| `/403` | 仅登录 | 前端权限控制模块 |
| `/`、`/profile`、`/settings` | 仅登录 | 工作台模块 |
| `/agents`、`/agents/:id`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` | `agent:list` | Agent模块 |
| `/agents/create` | `agent:create` | Agent模块 |
| `/agents/:id/edit` | `agent:update` | Agent模块 |
| `/models`、`/models/:id/test` | `model:list` | 模型模块 |
| `/models/create` | `model:create` | 模型模块 |
| `/models/:id/edit` | `model:update` | 模型模块 |
| `/models/providers` | `provider:list` | 模型供应商模块 |
| `/prompts`、`/prompts/:id/versions` | `prompt:list` | Prompt模块 |
| `/prompts/create` | `prompt:create` | Prompt模块 |
| `/prompts/:id/edit` | `prompt:update` | Prompt模块 |
| `/knowledge`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test` | `knowledge:list` | 知识库模块 |
| `/knowledge/create` | `knowledge:create` | 知识库模块 |
| `/tools`、`/tools/:id` | `tool:list` | 工具模块 |
| `/tools/create` | `tool:create` | 工具模块 |
| `/conversations`、`/conversations/:id` | 仅登录 | 对话日志模块 |
| `/analytics`、`/analytics/costs`、`/analytics/evaluation` | 仅登录 | 数据统计模块 |
| `/system/users` | `user:list` | 用户模块 |
| `/system/roles` | `role:list` | 角色模块 |
| `/system/permissions` | `permission:list` | 权限模块 |
| `/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` | 仅登录 | 系统管理扩展模块 |

#### 2.3.4 前端错误处理契约（CHG-07）

| 条件 | 行为 |
|------|------|
| HTTP 401，或响应体 `code === 401` | 清除本地 token 与用户信息缓存；单次跳转 `/login`（防重复跳转，并发 401 只跳一次）；抛出带 `code = 401` 的认证错误 |
| HTTP 403，或响应体 `code === 403` | **不清除 token、不退出登录**；抛出带 `code = 403` 的错误对象，由页面/全局提示“无权限执行该操作” |
| 其他 HTTP 错误 | 保持现有处理：抛出错误 |
| 其他业务码（`code !== 200` 且存在） | 保持现有处理：抛出带后端 `message` 的错误 |

错误对象必须保留业务 `code`（建议类型 `ApiError`，字段 `code: number`、`message: string`、`status?: number`），供调用方区分 401 与 403。

### 2.4 数据层与运行环境

| 组件 | 本地开发 | 可选 Docker 服务 | V2 变更 |
|------|---------|------------------|---------|
| 数据库 | SQLite `sqlite+aiosqlite:///./chenguang.db` | MySQL（`docker/docker-compose.yaml`） | 无表结构变更；无 Alembic 迁移 |
| 缓存 | fakeredis（内存实现，接口与 Redis 一致） | Redis | 复用验证码存储（键 `captcha:{uuid}`，TTL 300 秒） |
| 对象存储 | MinIO（文档上传） | MinIO | 复用，不新增桶结构 |
| 迁移 | `bootstrap_db.py` 建库；Alembic 可用 | 同左 | V2 不新增迁移 |

### 2.5 工时与里程碑建议（以周为单位）

| 阶段 | 周次 | 交付内容 | 关联计划书 |
|------|------|---------|-----------|
| M0 设计评审 | 第 1 周 | 本批计划书评审通过、接口/权限码/数据库契约冻结 | 全部计划书 |
| M1 认证与授权底座 | 第 2 周 | `/auth/me`、`require_permission`、权限常量、白名单与 401/403 处理、路由绑定与 pytest 用例 | 认证、授权、权限 |
| M2 RBAC 与业务模块后端 | 第 3 周 | 用户/角色/权限/供应商/模型/Prompt/知识库/工具/Agent 接口绑定与测试、`init_data.py` 幂等改造 | 用户、角色、权限、模型供应商、模型、Prompt、知识库、工具、Agent |
| M3 前端认证与权限框架 | 第 4 周 | AuthContext、usePermission、Permission、AuthGuard、/403、apiClient 401/403、菜单过滤、登录流程 | 前端权限控制、认证 |
| M4 前端页面按钮接入与原型 | 第 5 周 | 各业务页面按钮级权限接入、403 提示、静态原型 HTML+CSS+JS 评审 | 各模块计划书 UI 部分 |
| M5 回归与验收 | 第 6 周 | AC-01～AC-23 全量验收、Mock/真实后端双模式验证、V1 回归 | 总体 + 各模块 |

---

## 3. UI 设计体系与静态原型规范

### 3.1 原型设计工具与交付形态

- **工具链**：原型设计工具选型为**原生 HTML + CSS + JavaScript 手写静态原型**（可先用 Figma/Axure 等原型工具产出结构草图，再转为静态 HTML），不依赖 React 构建、不依赖后端接口、不引入 npm 依赖；每个 HTML 文件可双击在浏览器直接打开；数据以内联 JSON/JS 常量模拟，交互（菜单折叠、搜索、分页、弹窗、Tab、权限视角切换）用原生 JavaScript 实现。
- **存放位置**：V2 原型统一输出到 `docs/design/prototypes/<module>/`（见各模块计划书）；`docs/ui/v1_dashboard.html` ～ `v9_system.html` 作为 V1 视觉基线参考，不覆盖原文件。
- **页面完整性**：每个模块原型至少覆盖：默认态、加载态、空状态、错误/403 提示态、无权限视角（管理员 / 只读或受限权限视角；含业务模块差异时提供运营人员视角）。运营人员拥有 6 个业务模块全部权限，其在业务模块中的表现等价于“该模块全权限视角”，可由管理员视角或全权限视角代表；原型须至少体现只读/受限权限下按钮隐藏与 403 提示的差异。
- **与真实前端关系**：原型只表达布局、信息层级、组件语义与交互；实现时以 `app/src/pages/` 的 React 页面落地，视觉变量（颜色、间距、圆角、字体）保持一致。

### 3.2 设计系统（依据 `docs/design/ui/ChenguangAgentDesign.md` 与现有 `docs/ui/*.html` 基线）

| 维度 | 规范 |
|------|------|
| 主色/侧边栏 | `#0F172A`（深色侧边栏）、侧栏文字 `#CBD5E1`、激活 `#2563EB` |
| 页面背景/卡片/边框 | 主背景 `#F1F5F9`、卡片 `#FFFFFF`、边框 `#E2E8F0` |
| 文本 | 主文本 `#1E293B`、次要文本 `#64748B` |
| 语义色 | 成功 `#10B981`、警告 `#F59E0B`、危险 `#EF4444`、强调 `#2563EB`、强调浅底 `#DBEAFE` |
| 圆角 | 大 `8px`、中 `6px`、小 `4px` |
| 字体/字号 | 系统无衬线字体（Inter 优先回落系统字体）；正文 14px/1.6；页面标题 24px/700；辅助文字 12–13px |
| 布局 | 侧边栏宽 240px；顶部面包屑栏高 56px；内容区内边距 24px；桌面内容最大宽度 1200px（列表页可自适应）；仅 PC（最小推荐 1280×720） |
| 组件 | 卡片有 1px 边框与轻阴影；表格固定表头、行 hover `#F8FAFC`；状态用 Badge（成功/警告/危险/默认）；危险操作按钮红色文字、二次确认弹窗；表单 Blur/实时校验；加载用骨架或旋转图标 |
| 可访问性 | 正文对比度满足 WCAG AA ≥ 4.5:1；语义化标签 `header/nav/main/section`；支持 `prefers-reduced-motion` |

> 设计基线说明：本计划采用 `docs/ui/v1_dashboard.html` ～ `v9_system.html` 与现有默认 React 页面一致的深色侧边栏/蓝色主色变量（`#0F172A` / `#2563EB`）；`docs/design/ui/ChenguangAgentDesign.md` 中的 `#2C3E50` / `#EFA47F` 配色作为历史设计参考。原型视觉以 `docs/ui/*.html` 为基线，实际实现以 `app/src/pages/` 现有 React 组件（Shadcn UI + Tailwind CSS v4）为准。

### 3.3 公共布局与组件

- **DashboardLayout**：左侧 240px 侧边栏（Logo、平台功能菜单、系统管理子菜单、底部用户区）；顶部面包屑；主内容 `<Outlet />`。
- **用户区**：显示 `/auth/me` 的用户名/邮箱与头像首字母；下拉菜单含个人资料、账户设置、退出登录。
- **菜单与权限**：按 7.5 权限表过滤；系统管理分组至少一个子项可见才显示；无权限菜单项不渲染。（说明：系统管理下的 API 密钥/审计日志/告警规则/系统配置为“仅登录”子项，因此已登录用户通常仍会看到该分组，仅用户管理/角色管理/权限管理子项按权限码隐藏。）
- **403 页面**：居中展示锁形图标、标题“无权限访问”、说明“您没有权限查看该页面，请联系管理员开通权限”，提供“返回首页”按钮；允许已登录用户访问。
- **加载态**：认证校验期间显示居中加载指示，不渲染受保护内容，避免内容闪现。
- **错误提示**：403 用 Toast/页面内提示“无权限执行该操作”，不跳登录；401 清空登录态并跳 `/login`（携带来源路径）。
- **二次确认**：删除类操作统一使用确认弹窗（标题 + 影响说明 + 取消/确认删除）。

### 3.4 原型文件清单（后续实施交付物）

| 模块 | 原型文件 | 覆盖页面 |
|------|---------|---------|
| 认证 | `docs/design/prototypes/auth/login.html` | 登录页（默认/验证码刷新/错误/登录中/跳转中） |
| 授权 | `docs/design/prototypes/common/authorization-errors.html` | 401 跳转 / 403 提示 / `/403` 页联动 / 关联数据 403 / 正常状态（UI 契约演示） |
| 前端权限控制 | `docs/design/prototypes/common/forbidden.html`、`docs/design/prototypes/common/layout-permission-states.html` | 403 页、侧边栏菜单权限视角切换（管理员/运营人员/只读）、按钮隐藏对照 |
| 工作台 | `docs/design/prototypes/dashboard/dashboard.html` | 工作台、个人资料、个人设置 |
| Agent | `docs/design/prototypes/agent/agents.html` | 列表、创建/编辑、详情、测试、版本、监控 |
| 模型供应商 | `docs/design/prototypes/provider/providers.html` | 供应商列表与配置表单、测试连接 |
| 模型 | `docs/design/prototypes/model/models.html` | 模型列表、添加/编辑、测试 |
| Prompt | `docs/design/prototypes/prompt/prompts.html` | 列表、创建/编辑、版本 |
| 知识库 | `docs/design/prototypes/knowledge/knowledge.html` | 列表、创建、详情、文档、分段、检索测试 |
| 工具 | `docs/design/prototypes/tool/tools.html` | 列表、注册、详情/测试 |
| 用户 | `docs/design/prototypes/system/users.html` | 用户管理（列表、创建、分配角色、删除） |
| 角色 | `docs/design/prototypes/system/roles.html` | 角色管理（列表、创建/编辑、分配权限、删除） |
| 权限 | `docs/design/prototypes/system/permissions.html` | 权限管理（列表、创建/编辑、删除） |
| 系统管理扩展 | `docs/design/prototypes/system/extension.html` | API 密钥、审计日志、告警规则、系统配置 |
| 对话日志 | `docs/design/prototypes/conversation/conversations.html` | 列表、详情/链路追踪 |
| 数据统计 | `docs/design/prototypes/analytics/analytics.html` | 用量统计、费用分析、效果评估 |

> 本批次只定义原型设计要求与验收项，**不创建上述 HTML/CSS/JS 文件**。

---

## 4. 数据库总体设计

### 4.1 设计原则与全局约定

1. **不新增、不修改表结构**：V2 复用 V1 已建立的 15 张表（5 张 RBAC 表 + 10 张业务表，其中 `prompt_versions`、`documents`、`segments`、`agent_versions` 为版本/子表），无 Alembic 迁移。
2. **主键与审计字段**：所有实体继承 `BaseModel`，含 `id`（BIGINT 自增，SQLite 变体为 INTEGER）、`created_at`（DATETIME，服务端默认当前时间）、`updated_at`（DATETIME，服务端默认当前时间并随更新刷新）。
3. **命名**：表名小写下划线复数；外键列 `<实体>_id`；关联表使用复合主键（天然防重复）。
4. **JSON/枚举**：复杂配置以 JSON 存储（`tags`、`variables`、`config`、`function_definition`）；状态/类型为字符串枚举，取值在数据字典中列明。
5. **删除策略**：用户—角色、角色—权限关联表为 `ON DELETE CASCADE`；知识库删除级联文档与分段；Prompt/Agent 删除级联其版本；供应商删除级联模型（`models.provider_id` CASCADE）；Agent 引用的模型删除时 `model_id` 置空（`SET NULL`）。
6. **字符集/引擎（MySQL）**：InnoDB，`utf8mb4`；SQLite 本地开发按同样逻辑结构建表。

### 4.2 概念模型（全局类图）

```mermaid
classDiagram
    class User {
        +int id
        +string username
        +string email
        +string hashed_password
        +bool is_active
        +bool is_superuser
        +datetime last_login
        +datetime created_at
        +datetime updated_at
        +login(password) bool
        +hasPermission(code) bool
    }
    class Role {
        +int id
        +string code
        +string name
        +string description
        +datetime created_at
        +datetime updated_at
    }
    class Permission {
        +int id
        +string code
        +string name
        +string description
        +datetime created_at
        +datetime updated_at
    }
    class ModelProvider {
        +int id
        +string name
        +string type
        +string status
        +string endpoint
        +string api_key
        +string description
    }
    class LLMModel {
        +int id
        +string name
        +string model_id
        +int provider_id
        +string capabilities
        +int context_length
        +string status
        +decimal input_price
        +decimal output_price
        +string currency
        +bool is_default
        +string description
    }
    class Prompt {
        +int id
        +string name
        +string description
        +string category
        +json tags
        +text content
        +json variables
        +string version
        +string status
        +string created_by
    }
    class PromptVersion {
        +int id
        +int prompt_id
        +string version
        +text content
        +string changelog
        +bool is_current
        +string published_by
        +datetime published_at
    }
    class KnowledgeBase {
        +int id
        +string name
        +string description
        +string status
        +int document_count
        +int segment_count
        +string embedding_model
        +string chunk_method
        +int chunk_size
        +int chunk_overlap
        +string retrieval_strategy
        +int top_k
        +float similarity_threshold
        +string created_by
    }
    class Document {
        +int id
        +int knowledge_base_id
        +string file_name
        +string file_type
        +string file_size
        +string minio_path
        +string status
        +int segment_count
        +int word_count
        +string error_message
        +string uploaded_by
        +datetime processed_at
    }
    class Segment {
        +int id
        +int knowledge_base_id
        +int document_id
        +int position
        +text content
        +int word_count
        +int token_count
        +int hit_count
    }
    class Tool {
        +int id
        +string name
        +string description
        +string type
        +string status
        +json config
        +json function_definition
        +int call_count_7d
        +decimal success_rate
        +int avg_latency
        +string created_by
    }
    class Agent {
        +int id
        +string name
        +string description
        +string type
        +string status
        +int model_id
        +json config
        +decimal success_rate
        +int call_count_7d
        +string version
        +string created_by
        +start() void
        +stop() void
        +publish(changelog) AgentVersion
        +rollback(versionId) void
    }
    class AgentVersion {
        +int id
        +int agent_id
        +string version
        +json config
        +string changelog
        +bool is_current
        +string published_by
        +datetime published_at
    }

    User "1" --> "*" Role : 拥有 (user_roles)
    Role "*" --> "*" Permission : 拥有 (role_permissions)
    ModelProvider "1" --> "*" LLMModel : 提供
    LLMModel "0..1" --> "*" Agent : 被引用 (model_id, SET NULL)
    Prompt "1" *-- "*" PromptVersion : 版本快照
    KnowledgeBase "1" *-- "*" Document : 包含
    Document "1" *-- "*" Segment : 切分为
    KnowledgeBase "1" --> "*" Segment : 冗余归属
    Agent "1" *-- "*" AgentVersion : 版本快照
    Prompt "0..1" --> "*" Agent : 通过 config.prompt 引用
    KnowledgeBase "0..*" --> "*" Agent : 通过 config.rag 引用
    Tool "0..*" --> "*" Agent : 通过 config.tools 引用
```

### 4.3 物理模型（全局 ER 模型）

```mermaid
erDiagram
    USERS {
        bigint id PK "主键，自增"
        varchar(50) username UK "用户名"
        varchar(100) email UK "邮箱"
        varchar(255) hashed_password "bcrypt 密码哈希"
        boolean is_active "是否启用，默认 true"
        boolean is_superuser "是否超级管理员，默认 false"
        datetime last_login "最后登录时间"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    ROLES {
        bigint id PK
        varchar(100) code UK "角色编码"
        varchar(100) name "角色名称"
        varchar(200) description "角色描述"
        datetime created_at
        datetime updated_at
    }
    PERMISSIONS {
        bigint id PK
        varchar(100) code UK "权限编码 模块:操作"
        varchar(100) name "权限名称"
        varchar(200) description "权限描述"
        datetime created_at
        datetime updated_at
    }
    USER_ROLES {
        bigint user_id PK,FK "用户ID，级联删除"
        bigint role_id PK,FK "角色ID，级联删除"
    }
    ROLE_PERMISSIONS {
        bigint role_id PK,FK "角色ID，级联删除"
        bigint permission_id PK,FK "权限ID，级联删除"
    }
    MODEL_PROVIDERS {
        bigint id PK
        varchar(100) name "供应商名称"
        varchar(50) type "openai/anthropic/aliyun/azure/local/custom"
        varchar(50) status "connected/disconnected/error"
        varchar(500) endpoint "API 端点"
        text api_key "API 密钥"
        varchar(500) description "描述"
        datetime created_at
        datetime updated_at
    }
    MODELS {
        bigint id PK
        varchar(100) name "模型显示名"
        varchar(100) model_id UK "模型标识符"
        bigint provider_id FK "供应商ID，级联删除"
        varchar(500) capabilities "能力标签，逗号分隔"
        integer context_length "上下文窗口"
        varchar(50) status "available/unavailable/rate_limited"
        decimal input_price "输入价格/1K tokens"
        decimal output_price "输出价格/1K tokens"
        varchar(10) currency "货币单位"
        boolean is_default "是否默认模型"
        text description "描述"
        datetime created_at
        datetime updated_at
    }
    PROMPTS {
        bigint id PK
        varchar(200) name "名称"
        varchar(500) description "描述"
        varchar(50) category "分类"
        json tags "标签数组"
        text content "Prompt 正文"
        json variables "变量定义数组"
        varchar(50) version "当前版本"
        varchar(50) status "draft/published"
        varchar(100) created_by "创建者"
        datetime created_at
        datetime updated_at
    }
    PROMPT_VERSIONS {
        bigint id PK
        bigint prompt_id FK "所属 Prompt，级联删除"
        varchar(50) version "版本号"
        text content "版本内容快照"
        varchar(500) changelog "变更说明"
        boolean is_current "是否当前版本"
        varchar(100) published_by "发布者"
        datetime published_at "发布时间"
        datetime created_at
        datetime updated_at
    }
    KNOWLEDGE_BASES {
        bigint id PK
        varchar(200) name "知识库名称"
        varchar(500) description "描述"
        varchar(50) status "ready/indexing/error/empty"
        integer document_count "文档数量"
        integer segment_count "分段数量"
        varchar(100) embedding_model "向量化模型"
        varchar(20) chunk_method "fixed/sentence/paragraph"
        integer chunk_size "分段大小 tokens"
        integer chunk_overlap "重叠 tokens"
        varchar(20) retrieval_strategy "vector/fulltext/hybrid"
        integer top_k "返回结果数"
        float similarity_threshold "相似度阈值"
        varchar(100) created_by "创建者"
        datetime created_at
        datetime updated_at
    }
    DOCUMENTS {
        bigint id PK
        bigint knowledge_base_id FK "所属知识库，级联删除"
        varchar(500) file_name "文件名"
        varchar(50) file_type "pdf/docx/md/txt/html/csv"
        varchar(50) file_size "文件大小"
        varchar(1000) minio_path "MinIO 路径"
        varchar(50) status "pending/processing/completed/failed"
        integer segment_count "分段数"
        integer word_count "字数"
        text error_message "错误信息"
        varchar(100) uploaded_by "上传者"
        datetime processed_at "处理完成时间"
        datetime created_at
        datetime updated_at
    }
    SEGMENTS {
        bigint id PK
        bigint knowledge_base_id FK "所属知识库，级联删除"
        bigint document_id FK "所属文档，级联删除"
        integer position "文档内位置序号"
        text content "分段内容"
        integer word_count "字数"
        integer token_count "Token 数"
        integer hit_count "命中次数"
        datetime created_at
        datetime updated_at
    }
    TOOLS {
        bigint id PK
        varchar(200) name UK "工具名称"
        text description "描述"
        varchar(50) type "builtin/http_api/custom_function"
        varchar(50) status "enabled/disabled/error"
        json config "工具配置"
        json function_definition "Function Calling 定义"
        integer call_count_7d "近7天调用次数"
        decimal success_rate "成功率 %"
        integer avg_latency "平均延迟 ms"
        varchar(100) created_by "创建者"
        datetime created_at
        datetime updated_at
    }
    AGENTS {
        bigint id PK
        varchar(200) name "Agent 名称"
        text description "描述"
        varchar(50) type "conversation/tool/analysis/creative/workflow"
        varchar(50) status "active/inactive/error/draft"
        bigint model_id FK "关联模型，删除置空"
        json config "Agent 完整配置"
        decimal success_rate "成功率 %"
        integer call_count_7d "近7天调用次数"
        varchar(50) version "当前版本号"
        varchar(100) created_by "创建者"
        datetime created_at
        datetime updated_at
    }
    AGENT_VERSIONS {
        bigint id PK
        bigint agent_id FK "所属 Agent，级联删除"
        varchar(50) version "版本号"
        json config "配置快照"
        varchar(500) changelog "变更说明"
        boolean is_current "是否当前版本"
        varchar(100) published_by "发布者"
        datetime published_at "发布时间"
        datetime created_at
        datetime updated_at
    }

    USERS ||--o{ USER_ROLES : "拥有"
    ROLES ||--o{ USER_ROLES : "分配给"
    ROLES ||--o{ ROLE_PERMISSIONS : "拥有"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "授予"
    MODEL_PROVIDERS ||--o{ MODELS : "提供"
    MODELS |o--o{ AGENTS : "被引用(model_id)"
    PROMPTS ||--o{ PROMPT_VERSIONS : "版本"
    KNOWLEDGE_BASES ||--o{ DOCUMENTS : "包含"
    KNOWLEDGE_BASES ||--o{ SEGMENTS : "归属"
    DOCUMENTS ||--o{ SEGMENTS : "切分"
    TOOLS ||--o{ AGENTS : "config.tools 逻辑引用"
    PROMPTS ||--o{ AGENTS : "config.prompt 逻辑引用"
    KNOWLEDGE_BASES ||--o{ AGENTS : "config.rag 逻辑引用"
    AGENTS ||--o{ AGENT_VERSIONS : "版本"
```

### 4.4 物理表清单

| 序号 | 表名 | 中文名 | 所属模块计划书 | V2 变更 |
|------|------|--------|---------------|---------|
| 1 | `users` | 用户表 | 认证模块 / 用户模块 | 无结构变更 |
| 2 | `roles` | 角色表 | 角色模块 | 无结构变更 |
| 3 | `permissions` | 权限表 | 权限模块 | 无结构变更（数据补齐） |
| 4 | `user_roles` | 用户角色关联表 | 用户模块 | 无结构变更（数据补齐） |
| 5 | `role_permissions` | 角色权限关联表 | 角色模块 / 权限模块 | 无结构变更（数据修正） |
| 6 | `model_providers` | 模型供应商表 | 模型供应商模块 | 无结构变更 |
| 7 | `models` | 大语言模型表 | 模型模块 | 无结构变更 |
| 8 | `prompts` | Prompt 模板表 | Prompt模块 | 无结构变更 |
| 9 | `prompt_versions` | Prompt 版本表 | Prompt模块 | 无结构变更 |
| 10 | `knowledge_bases` | 知识库表 | 知识库模块 | 无结构变更 |
| 11 | `documents` | 文档表 | 知识库模块 | 无结构变更 |
| 12 | `segments` | 文档分段表 | 知识库模块 | 无结构变更 |
| 13 | `tools` | 工具表 | 工具模块 | 无结构变更 |
| 14 | `agents` | Agent 表 | Agent模块 | 无结构变更 |
| 15 | `agent_versions` | Agent 版本表 | Agent模块 | 无结构变更 |

> 注：共 15 个物理表（5 张 RBAC 表含 2 张关联表 + 10 张业务表）；各模块计划书给出本模块表的字段级数据字典。V2 初始化数据修改范围：`permissions` 补齐 46 条细粒度权限、`roles` 补齐 `admin`/`operator` 默认角色、`role_permissions` 修正默认角色权限、`user_roles` 保证 `admin` 关联 `admin` 角色、可选新增 `operator` 演示账号。

### 4.5 初始化数据（全局约定）

- 权限清单与角色默认权限的权威定义见 `权限模块-plan.md` 第 2.3 节与第 2.4 节；`init_data.py` 的修改由 `权限模块-plan.md` 统一负责，其他模块计划书只定义期望数据并进行验收。
- 初始化必须幂等：权限按 `code` upsert（不存在则插入，存在则更新名称/描述）；默认角色按 `code` upsert；`role_permissions` 按集合差量修正，不删除用户自定义角色/权限，不覆盖用户手工调整过的非默认角色；新库不插入 `模块:*` 通配权限记录。
- 演示账号：`admin` / `123456`（`is_superuser = true`，关联 `admin` 角色）；可选 `operator` / `123456`（非超管，关联 `operator` 角色，账号已存在则跳过创建）。

---

## 5. 模块计划书索引与依赖关系

| 序号 | 计划书 | 模块/范围 | 主要 CHG | 前置依赖 |
|------|--------|-----------|---------|---------|
| 0 | `总体架构-plan.md`（本文档） | 总体架构、UI 规范、全局数据库、索引 | 全部 | — |
| 1 | `认证模块-plan.md` | 登录、验证码、`/auth/me`、登录态、Login 页 | CHG-01 | 总体架构 |
| 2 | `授权模块-plan.md` | `require_permission`、权限判定、白名单、权限常量、路由绑定治理 | CHG-02、CHG-03 | 总体架构、认证模块 |
| 3 | `权限模块-plan.md` | 权限管理 CRUD、权限清单、默认角色权限、`init_data.py` | CHG-03 | 授权模块 |
| 4 | `用户模块-plan.md` | 用户 CRUD、分配角色、用户管理页 | CHG-02、CHG-06 | 授权模块、角色模块（页面加载角色列表） |
| 5 | `角色模块-plan.md` | 角色 CRUD、分配权限、角色管理页 | CHG-02、CHG-06 | 授权模块、权限模块 |
| 6 | `模型供应商模块-plan.md` | 供应商 CRUD、连接测试、供应商页 | CHG-02、CHG-06 | 授权模块 |
| 7 | `模型模块-plan.md` | 模型 CRUD、模型列表/创建/测试页 | CHG-02、CHG-06 | 授权模块、模型供应商模块 |
| 8 | `Prompt模块-plan.md` | Prompt CRUD、版本发布/回滚、相关页面 | CHG-02、CHG-06 | 授权模块 |
| 9 | `知识库模块-plan.md` | 知识库、文档、分段、检索测试及页面 | CHG-02、CHG-06 | 授权模块 |
| 10 | `工具模块-plan.md` | 工具 CRUD、启停、测试及页面 | CHG-02、CHG-06 | 授权模块 |
| 11 | `Agent模块-plan.md` | Agent CRUD、启停、发布/回滚、版本及页面 | CHG-02、CHG-06 | 授权模块、模型/Prompt/知识库/工具模块（关联数据加载） |
| 12 | `前端权限控制模块-plan.md` | AuthContext、usePermission、Permission、AuthGuard、/403、apiClient 401/403、菜单过滤、按钮接入总表 | CHG-04～CHG-07 | 认证模块、各页面模块 |
| 13 | `系统管理扩展模块-plan.md` | API 密钥、审计日志、告警规则、系统配置（仅登录，Mock 页面） | CHG-04、CHG-05 | 前端权限控制模块 |
| 14 | `工作台模块-plan.md` | 工作台、个人资料、个人设置（仅登录） | CHG-04、CHG-05 | 前端权限控制模块、认证模块 |
| 15 | `对话日志模块-plan.md` | 对话日志列表/详情（仅登录，Mock 页面） | CHG-04、CHG-05 | 前端权限控制模块 |
| 16 | `数据统计模块-plan.md` | 用量统计/费用分析/效果评估（仅登录，Mock 页面） | CHG-04、CHG-05 | 前端权限控制模块 |

**建议实施顺序（按依赖波次）**：

1. 波次 1（底座）：总体架构 → 认证模块 → 授权模块 → 权限模块。
2. 波次 2（后端业务接口）：用户模块、角色模块、模型供应商模块 → 模型模块、Prompt模块、知识库模块、工具模块 → Agent模块。
3. 波次 3（前端框架与页面）：前端权限控制模块 → 各业务模块页面按钮接入 → 工作台/对话日志/数据统计/系统管理扩展页面回归。
4. 波次 4（原型与验收）：各模块静态原型制作与评审 → AC-01～AC-23 全量验收。

---

## 6. 总体实施任务

### Task 1: 设计基线与契约冻结（总体）

**Files:**
- Read: `docs/prd/PROJECT_SPEC_V2.md`、`docs/PROJECT_SPEC_V1.md`、`src/main.py`、`src/core/deps.py`、`app/src/App.tsx`、`app/src/layouts/DashboardLayout.tsx`
- Output: `docs/design/plans/` 下全部模块计划书

**Interfaces:**
- Consumes: PRD 第 4～7、10、11 章确定的权限码、接口映射、路由权限表、验收标准
- Produces: 各模块计划书的接口契约、权限码常量命名、数据库字段约定、原型文件清单

- [ ] **Step 1:** 逐份核对模块计划书与 PRD 章节：CHG-01～CHG-08、74 个受保护接口（72 个权限码接口 + 2 个仅登录接口）、46 条细粒度权限码、路由权限表、按钮权限矩阵是否均有对应任务。
- [ ] **Step 2:** 核对跨模块依赖登记：用户分配角色→`role:list`；角色分配权限→`permission:list`；模型创建→`provider:list`；Agent 创建→`model:list`/`prompt:list`/`knowledge:list`/`tool:list`（必要时另需 `provider:list` 加载供应商）；前端 403 提示要求。
- [ ] **Step 3:** 在评审记录中登记待确认项（PRD 第 12 章 R-01～R-07、计划书风险项），由评审人确认后冻结契约。
- [ ] **Step 4:** 确认本批次无源码/原型代码/SQL 文件变更（`git status --short` 仅包含 Markdown 文档：`docs/design/plans/` 下的计划书与 `.claude/` 流程配置，不含 `.py`/`.ts`/`.tsx`/`.html`/`.css`/`.js`/`.sql` 文件）。
- [ ] **Step 5:** 按项目流程提交：执行 `rongchuang-review-commit-push`，并行双审查通过后由用户指定提交信息提交并推送。

### Task 2: 后端授权底座与权限常量

**Files:**
- Create: `src/core/permissions.py`
- Modify: `src/core/deps.py`
- Test: `test/test_rbac_authorization.py`

**Interfaces:**
- Consumes: `get_current_user`、`BizException`、`User`（`roles` + `Role.permissions` selectin）
- Produces: `require_permission(code: str)` 依赖工厂；权限判定函数（精确 + 模块通配 + 超管放行）；`PermissionCode` 常量集合（9 模块 46 条）；判定不通过抛 `BizException(403, "无权限执行该操作")` 并记录日志

- [ ] **Step 1:** 在 `test/test_rbac_authorization.py` 编写失败测试：无 token 访问 `GET /api/v1/agents` → 业务码 401；`operator` 调用 `POST /api/v1/users` → 业务码 403；超管 → 200；通配 `agent:*` → 200 且调用 `model:*` 接口 403；禁用用户/伪造 token → 401。运行 `pytest test/test_rbac_authorization.py -v` 确认失败。
- [ ] **Step 2:** 新建 `src/core/permissions.py`，按 PRD 6.3 定义 46 个权限码常量（`user` 5、`role` 5、`permission` 4、`provider` 5、`model` 4、`prompt` 5、`knowledge` 7、`tool` 6、`agent` 5；其中 `user:update` 为预留项）。
- [ ] **Step 3:** 在 `src/core/deps.py` 实现 `require_permission(code)`：依赖 `get_current_user`；超管直接放行；聚合 `user.roles[*].permissions[*].code` 去重；精确匹配或 `<module>:*` 匹配放行；否则记录日志（用户 ID、请求路径、所需权限码）并抛出 403 `BizException`；不访问请求参数。
- [ ] **Step 4:** 运行 Step 1 测试至通过；补充“权限变更下一次请求生效”测试（修改角色权限后不重启服务，重发请求结果即时变化）。
- [ ] **Step 5:** 静态检查所有 `/api/v1` 路由依赖，登记尚未绑定的路由清单（供 Task 3 与各模块任务修复）；确认白名单 4 项与仅登录 2 项不受影响。
- [ ] **Step 6:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 全量接口权限绑定与路由覆盖校验

**Files:**
- Modify: `src/modules/user/api.py`、`role/api.py`、`permission/api.py`、`provider/api.py`、`model/api.py`、`prompt/api.py`、`knowledge/api.py`、`tool/api.py`、`agent/api.py`
- Test: `test/test_rbac_route_coverage.py`

**Interfaces:**
- Consumes: `require_permission(code)` 与 `PermissionCode` 常量（Task 2）
- Produces: 72 个权限码接口的 `require_permission` 绑定 + 2 个仅登录接口的登录依赖（共 74 个受保护接口）；`/users/me` 端点函数去命名遮蔽（依赖保持不变）

- [ ] **Step 1:** 编写路由覆盖测试：枚举 `app.routes` 中全部 `/api/v1/**` 路由（其中 `/api/v1/**` 白名单 3 项：`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login`；`/api/v1` 之外的 `GET /health` 单独枚举断言），断言白名单 4 项均无登录依赖、仅登录 2 项（`/users/me`、`/auth/me`）使用登录依赖且无权限码依赖、其余 72 个路由均携带权限码依赖；运行 `pytest test/test_rbac_route_coverage.py -v` 确认失败（列出漏绑路由）。
- [ ] **Step 2:** 按 PRD 6.2 与各模块计划书的接口映射表逐模块在路由上绑定 `Depends(require_permission(PermissionCode.XXX))`；仅登录接口绑定 `Depends(get_current_user)`；知识库上传文档在现有 `get_current_user` 基础上追加 `knowledge:document`；`user/api.py` 的 `/users/me` 端点函数改名为不遮蔽依赖的名字。
- [ ] **Step 3:** 运行路由覆盖测试至通过；对 9 个模块各选至少 1 个受保护接口验证 401/403/200（`operator` 与 `admin` 双账号）。
- [ ] **Step 4:** 运行全量后端测试 `pytest -v`，确认既有测试无回归。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 前端认证与权限框架

**Files:**
- Create: `app/src/contexts/AuthContext.tsx`、`app/src/hooks/usePermission.ts`、`app/src/components/Permission.tsx`、`app/src/pages/Forbidden.tsx`
- Modify: `app/src/App.tsx`、`app/src/components/AuthGuard.tsx`、`app/src/layouts/DashboardLayout.tsx`、`app/src/pages/Login.tsx`、`app/src/services/api/client.ts`、`app/src/services/auth.ts`、`app/src/services/api/auth.ts`、`app/src/services/mock/auth.ts`
- Test: `app/src/components/__checks__/permission-checklist.md`（手工验收记录，不引入测试运行器）

**Interfaces:**
- Consumes: `GET /api/v1/auth/me` 响应结构（`id`、`username`、`email`、`is_active`、`is_superuser`、`roles[{id,code,name}]`、`permissions[]`）、`tokenStorage`
- Produces: `AuthContext`（`user`/`roles`/`permissions`/`isSuperuser`/`loading`/`refreshUser`/`logout`）；`usePermission()` → `{ hasPermission(code), isSuperuser }`；`<Permission code>`；`AuthGuard` 的 `requiredPermission` 属性；`ApiError{code,message}`

- [ ] **Step 1:** 按 `前端权限控制模块-plan.md` 先实现 `api/client.ts` 的 401/403 业务码处理（401 清缓存并防重复跳 `/login`；403 保留 token 并抛出带 `code=403` 的错误），验证并发 401 只产生一次跳转。
- [ ] **Step 2:** 实现 `AuthContext` 与 `usePermission`/`Permission`，匹配规则与后端一致（超管/`*`、精确、模块通配）。
- [ ] **Step 3:** 改造 `AuthGuard` 支持 `requiredPermission` 与加载态；新增 `/403` 路由与 `Forbidden` 页面；按 7.4 路由权限表为全部受保护路由声明所需权限。
- [ ] **Step 4:** 改造 `DashboardLayout` 菜单过滤与用户区展示（读取认证上下文）；改造 `Login` 登录成功后先 `refreshUser()` 再跳转来源路径；登出同时清理 token 与用户缓存。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build`，均须通过；在 Mock 模式与真实后端模式分别手工执行 AC-14～AC-23。
- [ ] **Step 6:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 5: 各模块界面按钮权限接入与静态原型

**Files:**
- Modify: 各业务页面组件（`app/src/pages/agent/*`、`model/*`、`prompt/*`、`knowledge/*`、`tool/*`、`system/Users.tsx`、`system/Roles.tsx`、`system/Permissions.tsx` 等）
- Create（后续实施阶段）: `docs/design/prototypes/<module>/*.html` 等静态原型（见 3.4 清单）

**Interfaces:**
- Consumes: `usePermission`、`Permission` 组件（Task 4）；后端 403/401 错误契约
- Produces: 按 PRD 7.6 的按钮显隐接入；关联数据 403 提示；16 个模块原型分组、17 个静态 HTML+CSS+JS 原型文件

- [ ] **Step 1:** 按各模块计划书的「按钮/操作权限控制」表逐页面接入 `Permission` 组件或 `usePermission`，无权限时隐藏入口且不破坏布局；仅查看权限用户可正常浏览列表/详情。
- [ ] **Step 2:** 为“分配角色”“分配权限”“模型创建”“Agent 创建”等关联数据加载处增加 403 无权限提示，不将失败视为空列表。
- [ ] **Step 3:** 按 3.4 清单制作/更新静态原型（HTML+CSS+JS，可离线打开，支持管理员/只读或受限权限视角切换；运营人员在业务模块等价于全权限视角，可按 3.1 说明由管理员/全权限视角代表），并逐页对照 PRD 7.4～7.6 检查菜单、页面、按钮权限。
- [ ] **Step 4:** 回归真实后端：`operator` 账号登录后确认“系统管理”分组保留（显示 API 密钥/审计日志/告警规则/系统配置 4 个仅登录子项）、用户管理/角色管理/权限管理子项隐藏；直接访问 `/system/users` 显示 `/403`；业务模块按钮按权限显隐且越权接口 403；`admin` 账号全功能回归。
- [ ] **Step 5:** 运行 `cd app && npm run lint`、`cd app && npm run build` 并执行 AC-14～AC-23 手工清单，全部通过后按项目流程提交。

### Task 6: 初始化数据与回归验收

**Files:**
- Modify: `init_data.py`（由 `权限模块-plan.md` 负责实现细节）
- Test: `test/test_init_data.py` 或等价测试文件

**Interfaces:**
- Consumes: PRD 6.3 权限清单、6.4 默认角色与初始化要求
- Produces: 幂等的权限/角色/关联/演示账号初始化；全新库与 V1 旧库两种场景验证结果

- [ ] **Step 1:** 按 `权限模块-plan.md` 改造 `init_data.py`：权限按 `code` upsert、`admin`/`operator` 角色 upsert、默认角色权限集合修正（`admin` 全量 46 条；`operator` 为 6 个业务模块 32 条细粒度权限）、`admin` 用户关联 `admin` 角色、可选 `operator` 演示账号（冲突跳过）。
- [ ] **Step 2:** 在全新临时库上执行 `python init_data.py` 两次，断言权限无重复、默认角色权限集合正确、新库无通配权限记录。
- [ ] **Step 3:** 在已有 V1 数据的库副本上执行两次，断言补齐缺失权限、修正 `admin`/`operator` 权限集合、不删除自定义角色与业务数据、既有通配记录仍有效。
- [ ] **Step 4:** 按 AC-01～AC-23 逐项验收（后端 API 测试 + 前端手工清单 + Mock/真实后端双模式 + `admin` 回归），记录结果。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 7. 总体验收标准（AC-01～AC-23 索引）

| 编号 | 验收项 | 负责计划书 |
|------|--------|-----------|
| AC-01 | 未登录调用任一受保护接口 → HTTP 200 + 业务码 401，无数据泄露 | 授权模块 |
| AC-02 | 公共白名单接口未登录可正常返回 | 授权模块、认证模块 |
| AC-03 | 登录后携带 token 调用 `/auth/me` 返回用户、角色、权限码 | 认证模块 |
| AC-04 | 超级管理员调用任意受保护接口放行 | 授权模块 |
| AC-05 | 普通用户调用已授权接口放行并返回正常数据 | 授权模块、各业务模块 |
| AC-06 | 普通用户调用未授权接口 → 业务码 403，业务数据未修改 | 授权模块、各业务模块 |
| AC-07 | 通配权限 `agent:*` 覆盖全部 Agent 操作，不覆盖 `model:*` | 授权模块 |
| AC-08 | 禁用账号持有效 token → 业务码 401 | 授权模块、认证模块 |
| AC-09 | token 过期/伪造 → 业务码 401 | 授权模块、认证模块 |
| AC-10 | 角色权限/用户角色变更后下一次请求即生效 | 授权模块、角色模块、用户模块 |
| AC-11 | `init_data.py` 执行两次幂等，无重复、不删自定义数据 | 权限模块 |
| AC-12 | 初始化后 `admin` 全权限、`operator` 仅业务权限 | 权限模块 |
| AC-13 | `admin` 调用原有业务接口请求/响应与 V1 一致，回归通过 | 各业务模块、总体 |
| AC-14 | 未登录访问受保护页面 → `/login`，登录后回跳原页面 | 前端权限控制、认证 |
| AC-15 | 登录成功先加载用户/权限再进入页面；侧边栏显示当前用户 | 认证、前端权限控制 |
| AC-16 | 刷新页面重新拉取 `/auth/me`，加载期间不闪现受保护内容 | 前端权限控制 |
| AC-17 | 运营人员登录菜单/路由/按钮按权限收敛；直接访问无权限页显示 `/403` | 前端权限控制、各模块 |
| AC-18 | 仅有 `agent:list` 时 Agent 列表可看、操作按钮全隐藏 | Agent模块、前端权限控制 |
| AC-19 | 权限变更后刷新页面，菜单/路由/按钮按新权限更新 | 前端权限控制、各模块 |
| AC-20 | 接口业务码 403 提示“无权限执行该操作”，保留 token 不跳登录 | 前端权限控制 |
| AC-21 | 接口业务码 401 清除登录态跳 `/login`；并发 401 不重复跳转 | 前端权限控制、认证 |
| AC-22 | 退出登录清除登录态跳 `/login`；再访问受保护页被拦截 | 认证、前端权限控制 |
| AC-23 | Mock 模式以 Mock 超管正常进入各页面，既有功能不受影响 | 前端权限控制、各模块 |

### 测试要求

1. **后端 pytest**：覆盖登录、`/auth/me`、白名单、401/403、超管放行、通配匹配、禁用用户、权限变更即时生效；用户、角色、权限、Agent、模型、Prompt、知识库、工具各选代表性接口；异步测试使用 `@pytest.mark.asyncio`。
2. **前端**：`npm run build` 与 `npm run lint` 通过；按 10.2 手工验收清单执行；Mock 与真实后端两种模式均验证。
3. **回归**：以 `admin` 账号回归 V1 各模块主要功能。
4. **数据初始化**：全新库与已有 V1 数据两种场景分别验证 `init_data.py` 幂等性。

---

## 8. 风险与待评审确认项

| 编号 | 事项 | 本版处理 | 影响 |
|------|------|---------|------|
| R-01 | 运营人员默认权限范围（业务模块全部权限，不含系统管理） | 按 PRD 6.4 默认设计 | 如需更细粒度，可在权限管理页调整角色权限 |
| R-02 | 无权限操作入口采用“隐藏”而非“禁用” | 按 PRD 7.6 默认隐藏 | 交互更简洁；变更需同步调整前端组件 |
| R-03 | `user:update` 为预留权限项，当前无对应接口 | 保留权限项并纳入 `admin` 角色 | 后续新增用户编辑接口时直接复用 |
| R-04 | 前端 Mock 模式权限策略（Mock 用户为超管） | 保持 Mock 易用性 | Mock 模式不验证细粒度权限，仅真实后端模式验收 |
| R-05 | 仅前端 Mock 的模块（对话日志、数据统计、系统管理扩展页）本期不做权限码 | 登录即可访问 | 后续后端实现这些模块时再补充权限码与前端控制 |
| R-06 | 业务模块既有接口字段/路径差异（如 `GET /roles/` 末尾斜杠） | 沿用现有路由定义，不调整路径 | 避免破坏兼容性 |
| R-07 | 权限变更与前端界面生效存在“刷新后生效”时差 | 后端即时生效；前端下次加载 `/auth/me` 更新 | 可接受；如有需要后续增加主动刷新 |
| R-08 | 旧库 `init_data.py` 中 `operator` 演示账号与既有账号冲突 | 冲突则跳过创建，不修改既有账号 | 验收时可手工创建或忽略 |
| R-09 | 现有 `operator` 角色权限集合与 V2 目标不一致（V1 可能为通配权限） | `init_data.py` 修正默认角色权限集合；保留既有通配权限记录有效 | 需在旧库副本上验证 AC-11/AC-12 |
| R-10 | 前端页面按钮接入工作量大、页面分散 | 由 `前端权限控制模块-plan.md` 提供统一 Hook/组件与 7.6 矩阵，各模块计划书按表实施 | 需逐页回归，避免遗漏 |
| R-11 | 静态原型数量多（16 个模块原型分组 / 17 个原型文件） | 统一设计变量与组件规范，原型纯静态可离线打开 | 原型仅用于评审与还原对照，不作为生产代码 |

---

## 9. 计划书自审记录

| 检查项 | 结论 | 说明 |
|--------|------|------|
| 是否覆盖 PRD V2 全部 CHG-01～CHG-08 | 通过 | 认证/授权/权限/各业务/前端权限计划均有对应任务 |
| 接口覆盖是否完整 | 通过 | 白名单 4 + 权限码接口 72 + 仅登录接口 2 = 78 个接口（`/api/v1/**` 77 个 + `/health` 1 个）；与 PRD“74 个受保护接口”口径一致（74 = 72 权限码 + 2 仅登录） |
| 权限清单是否完整 | 通过 | 9 个模块 46 条细粒度权限码（`user:update` 预留），与 PRD 6.3 一致 |
| 数据库设计是否满足“概念模型 + 物理模型” | 通过 | 全局类图（Mermaid classDiagram）+ 全局 ER 模型（Mermaid erDiagram）+ 各模块字段级数据字典 |
| UI 设计是否满足“静态 HTML+CSS+JS 原型” | 通过 | 定义原型工具链、设计变量、页面/组件规范、16 个模块原型分组 / 17 个原型文件清单与验收要求 |
| 是否遵守“不编写代码” | 通过 | 本批次只产出 Markdown 计划书，不含源码/原型代码/SQL |
| 模块计划书命名与位置 | 通过 | 全部位于 `docs/design/plans/`，命名为 `<模块名称>-plan.md` |
