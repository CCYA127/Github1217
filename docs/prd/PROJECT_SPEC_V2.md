# 辰光 Agent 平台 — 产品需求文档（PRD）V2.0

| 项目 | 内容 |
|------|------|
| 文档名称 | 辰光 Agent 平台产品需求文档 V2.0 |
| 文档版本 | V2.0 |
| 编制日期 | 2026-12-17 |
| 前置基线 | `docs/PROJECT_SPEC_V1.md`（V1，项目说明书） |
| 文档状态 | 待人工评审（自审已完成，见附录 C） |
| 本期主题 | RBAC 模块：认证补齐 + 授权链路补全 |

---

## 1. 文档说明

### 1.1 目的

本文档是辰光 Agent 平台 V2 版本的需求基线，用于统一产品、设计、开发、测试对本期需求的理解。V2 在 V1 已交付功能的基础上，新增 **RBAC（基于角色的访问控制）模块**的完整需求，并将 **智能助手** 列为 V3 规划占位。

### 1.2 与 V1 文档的关系

- `docs/PROJECT_SPEC_V1.md`（V1）保留为历史基线，记录项目架构、已实现模块与开发约定。
- 本文档（V2）取代 V1 作为当前需求基线；V1 中的架构说明、技术栈、开发约定仍然有效，本文档不重复展开，仅在涉及 V2 变更时引用或覆盖。
- **对 V1 开发状态的修正**：V1 中“RBAC 模块（用户/角色/权限/认证/验证码）✅ 已实现”仅指**数据模型、管理 CRUD 与登录认证**已实现；**授权（权限校验）链路并未实现**。V2 的核心工作即补齐授权链路。

### 1.3 修订记录

| 版本 | 日期 | 作者 | 变更摘要 |
|------|------|------|----------|
| V1.0 | 2026-03-20 | — | 项目基础架构、RBAC 基础模块与业务模块初版 |
| V2.0 | 2026-12-17 | 系统分析 | 新增 RBAC 模块完整需求（认证补齐 + 接口级授权 + 前端菜单/按钮级权限控制）；新增智能助手 V3 规划占位；更新现状基线与验收标准 |

### 1.4 术语表

| 术语 | 说明 |
|------|------|
| 认证（Authentication） | 验证用户身份的过程，本平台即“登录”：验证码 + 用户名/密码 → JWT token |
| 授权（Authorization） | 判断已认证用户是否有权对某资源执行某操作的过程 |
| RBAC | Role-Based Access Control，基于角色的访问控制；本平台采用 RBAC1 模型：用户—角色—权限 |
| 权限码 | 标识一项具体操作权限的字符串，格式为 `模块:操作` |
| 通配权限 | `模块:*` 形式的权限码，匹配该模块下所有权限 |
| 超级管理员 | `is_superuser = true` 的用户，拥有绕过权限码校验的全部权限 |
| 受保护接口 | 除公共白名单外，需要登录且校验权限的业务接口 |

### 1.5 目标读者

产品经理、系统分析员、前后端开发工程师、测试工程师、项目评审人。

---

## 2. 项目背景与现状基线

### 2.1 项目概述

辰光 Agent 平台是一个企业级 AI Agent 管理平台，提供 Agent 全生命周期管理、知识库（RAG）管理、Prompt 工程、模型与供应商管理、工具编排、对话日志、数据统计、系统管理等能力。技术架构保持 V1 约定：

- 后端：Python 3.13 + FastAPI（异步），位于 `src/`
- 前端：React 19 + TypeScript + Vite，位于 `app/`
- 数据层：SQLAlchemy 2.0 异步 ORM；本地开发使用 SQLite（`chenguang.db`），缓存使用 fakeredis，可选 Docker 提供 MySQL/Redis/MinIO
- 统一响应格式：`{"code": 200, "message": "success", "data": ...}`；业务异常返回 HTTP 200 + 非 200 业务码（`BizException`）

### 2.2 V1 已交付基线（截至 2026-12-17）

| 能力域 | 现状 | 说明 |
|--------|------|------|
| 登录认证 | ✅ 已实现 | `POST /api/v1/auth/login`：验证码校验 → 用户/密码校验 → JWT（HS256，30 分钟）签发；`get_current_user` 可解析 token |
| 用户/角色/权限管理 | ✅ 已实现（后端 + 前端） | 用户、角色、权限 CRUD；`user_roles`、`role_permissions` M:N 关系；给用户分配角色、给角色分配权限 |
| 业务模块后端 | ✅ 已实现 | provider、model、prompt、knowledge、tool、agent 的 CRUD 及业务操作接口 |
| 前端页面 | ✅ 已实现 | 各业务模块与系统管理页面；登录页、`AuthGuard`、API 客户端 token 注入、Mock/API 切换 |
| 接口鉴权（授权） | ❌ 未实现 | 76 个后端路由中仅 2 个接口使用 `get_current_user`（`GET /users/me`、知识库上传文档），无任何权限码校验 |
| 前端权限控制 | ❌ 未实现 | `AuthGuard` 仅判断 localStorage 是否存在 token；无当前用户权限加载、无菜单过滤、无按钮级控制 |

### 2.3 现状问题清单

| 编号 | 问题 | 影响 |
|------|------|------|
| P-01 | 绝大多数业务接口无需登录即可访问 | 任意匿名用户可增删改业务数据 |
| P-02 | 无接口级权限码校验，已分配的“角色—权限”数据未被使用 | 权限管理形同虚设，无法实现最小权限原则 |
| P-03 | 缺少返回当前用户完整角色与权限的接口 | 前端无法获知当前用户能做什么 |
| P-04 | 前端菜单与操作按钮固定展示，不随权限变化 | 无权限用户可见/可点无效入口，体验与安全性均不足 |
| P-05 | `BizException` 返回 HTTP 200 + 业务码，但前端 `apiClient` 仅对 HTTP 401 跳转登录 | token 过期时不会自动跳转登录页 |
| P-06 | 初始化权限数据不完整且通配权限（`模块:*`）无匹配逻辑 | 角色权限无法覆盖全部接口 |
| P-07 | `GET /users/me` 仅返回基础信息，不含角色/权限 | 个人资料接口无法支撑权限判定 |

### 2.4 本期目标

1. **认证闭环**：登录、当前用户信息（含角色与权限）、登录态失效处理、退出登录全链路可用。
2. **授权落地**：所有业务接口统一执行“登录校验 + 权限码校验”，超级管理员与通配权限规则生效。
3. **前端感知权限**：菜单、路由、操作按钮按权限控制；无权限时给出清晰反馈，后端仍是最终裁决方。
4. **可维护**：权限码集中定义、权限判定逻辑统一复用、初始化数据幂等且兼容既有数据。

**成功标准**：使用仅有“运营人员”角色的账号登录，只能看到并调用业务模块中授权的功能，无法访问用户/角色/权限管理等系统管理接口与页面；使用 `admin` 登录后，V1 全部功能回归通过。

---

## 3. 版本范围

### 3.1 V2 范围内（In Scope）

| 编号 | 需求项 | 说明 |
|------|--------|------|
| CHG-01 | 认证链路补齐 | 新增 `GET /api/v1/auth/me`；登录态加载与失效处理；前端认证上下文 |
| CHG-02 | 后端接口级授权 | 统一权限校验依赖；全部受保护接口绑定权限码；公共白名单明确 |
| CHG-03 | 权限模型与初始化数据 | 权限码规范、通配匹配、超管放行；补全权限清单与默认角色权限；`init_data.py` 幂等初始化 |
| CHG-04 | 前端认证上下文与路由守卫 | 登录后拉取当前用户权限；`AuthGuard` 校验登录态并做页面权限判断；新增 403 无权限页 |
| CHG-05 | 前端菜单级权限控制 | 侧边栏一级菜单、系统管理子菜单按权限过滤 |
| CHG-06 | 前端按钮/操作级权限控制 | 提供统一的权限判断 Hook / 组件；各页面操作按钮按权限显隐 |
| CHG-07 | 错误处理适配 | API 客户端统一处理业务码 401/403；403 不退出登录、给出提示 |
| CHG-08 | 测试与验收 | 后端鉴权测试用例、前端手工验收清单、V1 功能回归 |

### 3.2 V2 非目标（Out of Scope）

- **智能助手**的任何设计、开发与联调（仅保留 V3 规划占位，见第 9 章）。
- 组织/部门、数据权限、行级/字段级权限、权限申请与审批流。
- 第三方认证（OAuth2、SSO、LDAP、企业微信/钉钉等）、刷新 token、服务端 token 黑名单/强制下线、多端登录互斥。
- 动态路由后端下发（前端静态路由配置 + 权限码过滤即可满足本期）。
- 修改各业务模块的 CRUD 业务逻辑与数据模型（仅追加鉴权依赖）。
- 为仅有前端 Mock 的模块（对话日志、数据统计、API 密钥、审计日志、告警规则、系统配置）新增后端实现；本期这些页面仅要求“登录后可访问”，不做权限码校验。
- 数据库表结构变更（复用现有用户/角色/权限表）。

### 3.3 范围边界说明

| 模块 | V2 后端接口鉴权 | V2 前端页面权限 |
|------|----------------|----------------|
| 认证、用户、角色、权限 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 |
| 供应商、模型、Prompt、知识库、工具、Agent | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 |
| 工作台、个人资料、个人设置 | 无后端模块，登录即可 | 登录即可 |
| 对话日志、数据统计 | 无后端模块 | 登录即可 |
| 系统管理扩展（API 密钥、审计日志、告警规则、系统配置） | 无后端模块 | 登录即可 |

---

## 4. RBAC 总体设计

### 4.1 权限模型

沿用现有 RBAC1 数据结构，**不新增表、不修改表结构**：

```
Users ──M:N──> Roles ──M:N──> Permissions
       (user_roles)     (role_permissions)
```

| 表 | 关键字段 | 说明 |
|----|---------|------|
| `users` | `id`, `username`, `email`, `hashed_password`, `is_active`, `is_superuser`, `last_login` | 用户 |
| `roles` | `id`, `code`, `name`, `description` | 角色 |
| `permissions` | `id`, `code`（唯一）, `name`, `description` | 权限项 |
| `user_roles` | `user_id`, `role_id`（复合主键，级联删除） | 用户—角色关联 |
| `role_permissions` | `role_id`, `permission_id`（复合主键，级联删除） | 角色—权限关联 |

### 4.2 权限码规范

- 格式：`<模块>:<操作>`，全小写，冒号分隔。
- 模块取值：`user`、`role`、`permission`、`provider`、`model`、`prompt`、`knowledge`、`tool`、`agent`。
- 操作取值：
  - 通用：`list`（查看列表/详情）、`create`（新增）、`update`（修改）、`delete`（删除）
  - 特殊：`assign`（分配关联）、`operate`（状态/发布等运营操作）、`publish`（发布/回滚）、`test`（连接/检索/调用测试）、`document`（文档管理）、`segment`（分段管理）
- 通配权限：`<模块>:*`，匹配该模块下所有权限码（如 `agent:*` 覆盖 `agent:list`、`agent:create` 等）。
- 全局超级权限仅由 `users.is_superuser = true` 表达，不通过权限码 `*` 分配。
- 权限码统一在代码常量/初始化数据中维护，避免各接口散落硬编码字符串。
- 权限记录由权限管理页维护；**新建权限记录不会自动保护任何接口**，接口所需权限码必须由代码在路由上显式声明并绑定。

### 4.3 权限判定规则

对每个受保护请求，按以下顺序判定：

1. **登录校验**：从 `Authorization: Bearer <token>` 解析 JWT；token 缺失、非法、过期 → 业务码 `401`。
2. **用户校验**：按 `user_id` 查询用户；用户不存在或 `is_active = false` → 业务码 `401`。
3. **超级管理员放行**：`is_superuser = true` → 直接放行（不再校验权限码）。
4. **权限聚合**：取用户所有角色关联的权限码集合（去重）。
5. **权限匹配**：存在与接口所需权限码完全相同的权限码，或存在同模块通配权限 `<模块>:*` → 放行；否则 → 业务码 `403`。
6. **权限变更生效时机**：角色权限、用户角色的变更在**下一次请求**即生效（V2 不做服务端权限缓存）。

**说明**：
- 无权限时记录日志（用户 ID、请求路径、所需权限码），便于审计排查；响应消息不暴露内部权限码清单。
- 权限查询使用现有的 `lazy="selectin"` 立即加载，单次请求额外查询应控制在 2 条 SQL 以内（用户及角色/权限加载）。

### 4.4 公共白名单

以下接口无需登录即可访问：

| 接口 | 说明 |
|------|------|
| `GET /health` | 健康检查 |
| `GET /api/v1/captcha` | 获取验证码图片 |
| `POST /api/v1/captcha` | 验证码校验（登录流程内部接口，保持公开兼容） |
| `POST /api/v1/auth/login` | 用户登录 |

除白名单外的所有 `/api/v1/**` 接口均要求登录并校验对应权限码。

### 4.5 鉴权错误码

沿用项目“业务异常返回 HTTP 200 + 业务码”的约定：

| 业务码 | 场景 | 提示文案 |
|--------|------|----------|
| 401 | 未携带 token、token 非法/过期、用户不存在、账号已禁用 | “未登录或 token 已过期” / “账号已被禁用”（沿用现有文案） |
| 403 | 已登录但缺少接口所需权限 | “无权限执行该操作” |

前端需根据响应体中的 `code` 字段（而非仅 HTTP 状态码）区分 401 与 403。

---

## 5. 认证需求（CHG-01）

### 5.1 登录（保留现有能力）

`POST /api/v1/auth/login`

- 请求体不变：`{ username, password, captcha_key, captcha_code }`
- 流程不变：校验验证码（Redis/fakeredis，5 分钟有效）→ 查询用户 → 校验 `is_active` → bcrypt 校验密码 → 更新 `last_login` → 签发 JWT（HS256，30 分钟，`sub` 为用户 ID 字符串）。
- 响应体不变：`{ access_token, token_type: "bearer" }`。
- 错误码沿用：`10001` 验证码不存在或已过期/错误、`10002` 用户不存在、`10003` 密码错误、`10004` 用户已被禁用。

### 5.2 获取当前用户信息（新增）

`GET /api/v1/auth/me`

- 鉴权：仅需登录（不要求额外权限码）。
- 用途：前端在登录成功后、页面刷新/重新进入应用时拉取当前用户信息，作为认证上下文与权限判定的数据源。
- 响应 `data` 结构：

```json
{
  "id": 1,
  "username": "admin",
  "email": "admin@example.com",
  "is_active": true,
  "is_superuser": true,
  "roles": [
    { "id": 1, "code": "admin", "name": "管理员" }
  ],
  "permissions": ["*"]
}
```

字段说明：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | int | 用户 ID |
| `username` | string | 用户名 |
| `email` | string | 邮箱 |
| `is_active` | bool | 是否启用 |
| `is_superuser` | bool | 是否超级管理员 |
| `roles` | array | 角色列表（`id`、`code`、`name`） |
| `permissions` | string[] | 去重后的权限码集合；**超级管理员固定返回 `["*"]`**；普通用户返回其所有角色的权限码原始值（可能包含 `模块:*` 通配形式），前端需支持精确匹配与通配匹配 |

补充约定：
- 现有 `GET /api/v1/users/me` 保留并保持原返回结构（`UserRead`），不破坏已有调用；权限信息的权威来源为 `GET /api/v1/auth/me`。
- Mock 模式下 `authService` 需提供等价的 `me` 方法：返回 Mock 管理员用户，`is_superuser: true`、`permissions: ["*"]`，保证 Mock 模式既有页面可正常使用。

### 5.3 登录态生命周期

| 场景 | 期望行为 |
|------|----------|
| 登录成功 | 保存 token；拉取 `/auth/me` 成功后再进入系统（进入原目标页或工作台） |
| 刷新页面 / 重新进入 | 有 token 时调用 `/auth/me` 校验并恢复用户/权限信息；校验期间展示加载态，不渲染受保护内容 |
| token 过期或非法 | 接口返回业务码 401；清除本地 token 与用户信息缓存，跳转 `/login`（可携带原路径用于登录后回跳） |
| 账号被禁用 | 后续请求返回 401；前端同 token 失效处理 |
| 退出登录 | 清除本地 token 与用户信息缓存，跳转 `/login`（V2 不做服务端 token 失效） |
| 并发 401 | 多个请求同时返回 401 时只跳转一次登录页，避免重复跳转/循环 |

### 5.4 安全要求

- JWT 密钥从环境变量读取（沿用现有配置），不得硬编码于仓库。
- 密码哈希与其他敏感字段（`hashed_password`）不得出现在任何接口响应中。
- 前端权限控制仅用于体验优化，所有权限判定的最终执行方为后端。

---

## 6. 授权需求（CHG-02、CHG-03）

### 6.1 后端统一鉴权实现要求

- 在现有 `src/core/deps.py` 的 `get_current_user` 基础上，新增可复用的权限校验依赖工厂，例如 `require_permission(code: str)`，职责为：完成登录校验（复用 `get_current_user`）→ 读取用户角色与权限 → 按 4.3 规则判定 → 不通过抛出业务码 403 的 `BizException`。
- 所有受保护接口（除 4.4 白名单）必须显式绑定所需权限码；禁止仅依赖前端隐藏或仅校验登录。
- 新增/修改接口时必须同步声明对应权限码，并在权限清单中登记。
- 不修改各模块 Service/Repository 的既有业务逻辑；鉴权在 API 层通过依赖注入完成。
- 接口的请求参数与成功响应结构保持 V1 定义不变。

### 6.2 接口与权限码映射（受保护接口清单）

#### 6.2.1 用户 / 角色 / 权限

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
| `GET /api/v1/users/me` | 仅登录 |
| `GET /api/v1/auth/me` | 仅登录 |

#### 6.2.2 模型供应商 / 模型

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

#### 6.2.3 Prompt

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

#### 6.2.4 知识库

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
| `POST /api/v1/knowledge-bases/{kb_id}/documents`（上传） | `knowledge:document` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | `knowledge:document` |
| `POST /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | `knowledge:document` |
| `PUT /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `POST /api/v1/knowledge-bases/{kb_id}/retrieval-test` | `knowledge:test` |

#### 6.2.5 工具 / Agent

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

> 说明：知识库上传文档接口现有代码已引用 `get_current_user`，V2 需在此基础上补充 `knowledge:document` 权限校验。
>
> **跨模块依赖**：页面/弹窗加载关联数据时也受对应模块的 `list` 权限约束。例如用户管理页“分配角色”需加载角色列表（依赖 `role:list`）、Agent 创建页需加载模型/知识库/Prompt/工具列表（依赖 `model:list`、`knowledge:list`、`prompt:list`、`tool:list`）。若某业务角色需要执行此类操作，应同时授予相应查看权限；后端不做跨权限自动放行，前端在关联数据加载失败（403）时应提示无权限而不是视为空列表。

### 6.3 权限初始清单

初始化数据需包含以下权限码（名称与描述可按现有数据保持中文）：

| 模块 | 权限码 | 名称 |
|------|--------|------|
| 用户 | `user:list` | 查看用户 |
| 用户 | `user:create` | 创建用户 |
| 用户 | `user:update` | 修改用户（预留：当前无对应接口，保留权限项供后续使用） |
| 用户 | `user:delete` | 删除用户 |
| 用户 | `user:assign` | 分配用户角色 |
| 角色 | `role:list` | 查看角色 |
| 角色 | `role:create` | 创建角色 |
| 角色 | `role:update` | 修改角色 |
| 角色 | `role:delete` | 删除角色 |
| 角色 | `role:assign` | 分配角色权限 |
| 权限 | `permission:list` | 查看权限 |
| 权限 | `permission:create` | 创建权限 |
| 权限 | `permission:update` | 修改权限 |
| 权限 | `permission:delete` | 删除权限 |
| 供应商 | `provider:list` | 查看模型供应商 |
| 供应商 | `provider:create` | 创建模型供应商 |
| 供应商 | `provider:update` | 修改模型供应商 |
| 供应商 | `provider:delete` | 删除模型供应商 |
| 供应商 | `provider:test` | 测试供应商连接 |
| 模型 | `model:list` | 查看模型 |
| 模型 | `model:create` | 添加模型 |
| 模型 | `model:update` | 修改模型 |
| 模型 | `model:delete` | 删除模型 |
| Prompt | `prompt:list` | 查看 Prompt |
| Prompt | `prompt:create` | 创建 Prompt |
| Prompt | `prompt:update` | 修改 Prompt |
| Prompt | `prompt:delete` | 删除 Prompt |
| Prompt | `prompt:publish` | 发布/回滚 Prompt |
| 知识库 | `knowledge:list` | 查看知识库/文档/分段 |
| 知识库 | `knowledge:create` | 创建知识库 |
| 知识库 | `knowledge:update` | 修改知识库及配置 |
| 知识库 | `knowledge:delete` | 删除知识库 |
| 知识库 | `knowledge:document` | 管理知识库文档（上传/删除/重试） |
| 知识库 | `knowledge:segment` | 管理知识库分段（编辑/删除） |
| 知识库 | `knowledge:test` | 知识库检索测试 |
| 工具 | `tool:list` | 查看工具 |
| 工具 | `tool:create` | 注册工具 |
| 工具 | `tool:update` | 修改工具 |
| 工具 | `tool:delete` | 删除工具 |
| 工具 | `tool:operate` | 启用/禁用工具 |
| 工具 | `tool:test` | 测试工具 |
| Agent | `agent:list` | 查看 Agent |
| Agent | `agent:create` | 创建 Agent |
| Agent | `agent:update` | 修改 Agent |
| Agent | `agent:delete` | 删除 Agent |
| Agent | `agent:operate` | 启动/停止/发布/回滚 Agent |

通配兼容：新库初始化仅创建细粒度权限码，不主动创建通配权限记录；既有数据库中已存在的 `模块:*` 权限记录（如 `agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*`）保留有效，权限校验按 4.3 规则支持通配匹配。

### 6.4 默认角色与初始化数据

| 角色 | 角色编码 | 初始权限 |
|------|---------|---------|
| 管理员 | `admin` | 全部细粒度权限码（6.3 全部权限项） |
| 运营人员 | `operator` | 授予 6.3 中 `provider`、`model`、`prompt`、`knowledge`、`tool`、`agent` 模块的全部细粒度权限码；**不含** `user:*`、`role:*`、`permission:*` |

初始化要求：

1. `init_data.py` 执行后：`admin` 用户（`is_superuser = true`）关联 `admin` 角色；`admin` 角色拥有全部权限；`operator` 角色拥有上述业务权限。
2. 初始化必须**幂等**：重复执行不产生重复权限、不覆盖用户自定义角色/权限、不删除已有数据；已存在的权限记录按 `code` 补齐/更新名称与描述。
3. 兼容已有数据库：对已执行过 V1 初始化的数据库，再次执行 `init_data.py` 后应补齐缺失权限码并修正 `admin`/`operator` 默认角色的权限集合；保留其他自定义角色及其权限。
4. 演示账号保持 `admin` / `123456`；建议在初始化数据中补充一个运营人员演示账号（如 `operator` / `123456`，关联 `operator` 角色、非超管），便于验收权限隔离。该演示账号为建议项，若与既有账号冲突则跳过创建。

---

## 7. 前端需求（CHG-04 ～ CHG-07）

### 7.1 认证上下文（全局状态）

新增统一认证上下文（如 `AuthContext` + `useAuth`，或等价模块），在 `AuthGuard` / `DashboardLayout` 外层提供，管理：

- `user`：当前用户信息（来自 `/auth/me`）
- `roles`：角色列表
- `permissions`：权限码集合
- `isSuperuser`：是否超级管理员
- `loading`：是否正在校验/加载登录态
- `refreshUser()`：重新拉取 `/auth/me`
- `logout()`：清除登录态并跳转登录页

要求：

1. 登录成功后先调用 `/auth/me` 加载权限信息，再进入系统页面。
2. 应用加载（刷新）时若本地存在 token，先调用 `/auth/me` 校验并恢复上下文；加载期间展示加载态，不渲染受保护页面。
3. `/auth/me` 返回 401 时按登录失效处理：清除 token 与用户信息，跳转 `/login`。
4. 侧边栏用户区显示当前用户信息（用户名/邮箱），不再硬编码为“管理员 / admin@example.com”。
5. Mock 模式下提供等价的 Mock 认证上下文数据（超管 + `permissions: ["*"]`），保证 Mock 模式既有页面正常打开。

### 7.2 权限判断工具

提供统一的权限判断能力，供菜单、路由、按钮复用：

- `usePermission()` Hook：返回 `hasPermission(code: string): boolean`（以及 `isSuperuser`）。
- `<Permission code="agent:create">...</Permission>` 组件（或内容级封装）：无权限时不渲染子内容。

匹配规则（与后端一致）：

1. 超级管理员（`isSuperuser = true` 或 `permissions` 含 `"*"`）→ 恒为 `true`。
2. `permissions` 中存在与 `code` 完全相同的项 → `true`。
3. `permissions` 中存在 `code` 所属模块的通配项 `<模块>:*` → `true`（例如 `agent:*` 匹配 `agent:create`）。
4. 其他 → `false`。

### 7.3 API 客户端错误处理（CHG-07）

更新 `app/src/services/api/client.ts` 的响应处理：

| 条件 | 行为 |
|------|------|
| HTTP 401，或响应体 `code === 401` | 清除本地 token 与用户信息缓存；单次跳转 `/login`（防重复跳转）；抛出认证错误 |
| HTTP 403，或响应体 `code === 403` | **不清除 token、不退出登录**；抛出带 `code = 403` 的错误对象，由页面/全局提示“无权限执行该操作” |
| 其他 HTTP 错误 | 保持现有处理：抛出错误 |
| 其他业务码（`code !== 200` 且存在） | 保持现有处理：抛出带后端 `message` 的错误 |

要求：错误对象需保留业务 `code`，便于调用方/全局拦截器区分 401 与 403。

### 7.4 路由守卫与页面权限（CHG-04）

1. `AuthGuard` 扩展为同时判断登录态与页面所需权限：
   - 无 token / 未认证 → 跳转 `/login`（记录来源路径）。
   - 已认证且无页面权限 → 跳转 `/403` 无权限页（或渲染无权限提示，不展示页面内容）。
   - 加载中 → 展示加载态。
2. 新增 `/403` 无权限页面：展示“无权限访问”提示与“返回首页”操作，允许已登录用户访问。
3. 页面入口权限映射（访问对应路由所需的最低权限）：

| 路由 | 所需权限 |
|------|---------|
| `/`（工作台） | 仅登录 |
| `/profile`、`/settings` | 仅登录 |
| `/agents`、`/agents/:id`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` | `agent:list` |
| `/agents/create` | `agent:create` |
| `/agents/:id/edit` | `agent:update` |
| `/models`、`/models/:id/test` | `model:list` |
| `/models/create` | `model:create` |
| `/models/:id/edit` | `model:update` |
| `/models/providers` | `provider:list` |
| `/prompts`、`/prompts/:id/versions` | `prompt:list` |
| `/prompts/create` | `prompt:create` |
| `/prompts/:id/edit` | `prompt:update` |
| `/knowledge`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test` | `knowledge:list` |
| `/knowledge/create` | `knowledge:create` |
| `/tools`、`/tools/:id` | `tool:list` |
| `/tools/create` | `tool:create` |
| `/conversations`、`/conversations/:id` | 仅登录（V2 无后端模块） |
| `/analytics`、`/analytics/costs`、`/analytics/evaluation` | 仅登录（V2 无后端模块） |
| `/system/users` | `user:list` |
| `/system/roles` | `role:list` |
| `/system/permissions` | `permission:list` |
| `/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` | 仅登录（V2 无后端模块） |

> 说明：页面内更细的操作权限（新增/编辑/删除/发布等）由按钮级控制与后端接口校验共同保证。

### 7.5 菜单级权限控制（CHG-05）

侧边栏菜单项声明所需权限，按当前用户权限过滤：

| 菜单 | 所需权限 |
|------|---------|
| 工作台 | 仅登录 |
| Agent 管理 | `agent:list` |
| 模型管理 | `model:list`（供应商页 `/models/providers` 由路由守卫按 `provider:list` 校验，不单独设菜单项） |
| Prompt 管理 | `prompt:list` |
| 知识库 | `knowledge:list` |
| 工具管理 | `tool:list` |
| 对话日志 | 仅登录 |
| 数据统计 | 仅登录 |
| 系统管理 → 用户管理 | `user:list` |
| 系统管理 → 角色管理 | `role:list` |
| 系统管理 → 权限管理 | `permission:list` |
| 系统管理 → API 密钥 / 审计日志 / 告警规则 / 系统配置 | 仅登录 |

要求：

- “系统管理”分组：仅当至少一个子菜单项对当前用户可见时才显示；所有子项均无权限时隐藏整个分组。
- 用户权限变更后，前端在下次刷新/重新登录拉取 `/auth/me` 时更新菜单（后端接口权限即时生效）。
- 菜单隐藏不等于拦截，直接输入 URL 仍由 7.4 路由守卫与后端接口校验兜底。

### 7.6 按钮/操作级权限控制（CHG-06）

各页面使用统一的 `Permission` 组件 / `usePermission` Hook 控制操作入口，**无权限时隐藏**（不渲染），有权限时保持 V1 原行为：

| 页面 | 操作按钮 | 所需权限 |
|------|---------|---------|
| Agent 列表 | 新建 Agent | `agent:create` |
| Agent 详情 | 编辑 / 删除 | `agent:update` / `agent:delete` |
| Agent 详情/版本/监控 | 启动、停止、发布、回滚 | `agent:operate` |
| 供应商页面 | 新建 / 编辑 / 删除 / 测试连接 | `provider:create` / `provider:update` / `provider:delete` / `provider:test` |
| 模型列表 | 添加模型 / 编辑 / 删除 | `model:create` / `model:update` / `model:delete` |
| Prompt 列表/详情 | 新建 / 编辑 / 删除 / 发布 / 回滚 | `prompt:create` / `prompt:update` / `prompt:delete` / `prompt:publish` |
| 知识库列表/详情 | 新建 / 编辑配置 / 删除 | `knowledge:create` / `knowledge:update` / `knowledge:delete` |
| 知识库文档页 | 上传文档 / 删除文档 / 重试 | `knowledge:document` |
| 知识库分段页 | 编辑分段 / 删除分段 | `knowledge:segment` |
| 知识库测试页 | 执行检索测试 | `knowledge:test` |
| 工具列表/详情 | 注册 / 编辑 / 删除 / 启用、禁用 / 测试 | `tool:create` / `tool:update` / `tool:delete` / `tool:operate` / `tool:test` |
| 用户管理 | 创建用户 / 分配角色 / 删除用户 | `user:create` / `user:assign` / `user:delete` |
| 角色管理 | 创建角色 / 编辑 / 删除 / 分配权限 | `role:create` / `role:update` / `role:delete` / `role:assign` |
| 权限管理 | 创建权限 / 编辑 / 删除 | `permission:create` / `permission:update` / `permission:delete` |

要求：

- 列表/表单页面中因无权限而不可见的入口，不得导致页面报错或布局异常。
- 用户若仅有查看权限，应能正常浏览列表/详情数据，只是看不到写操作入口。
- 任何前端按钮隐藏均不能替代后端接口校验（越权直接调用接口必须返回 403）。

---

## 8. 非功能需求

### 8.1 安全性

- 所有受保护接口必须经过后端登录与权限校验；公共白名单仅包含 4.4 所列接口。
- 鉴权失败响应不暴露权限清单、数据库结构等内部信息；拒绝访问需记录日志（用户 ID、路径、所需权限码）。
- 不引入新的安全漏洞：权限码不得由请求参数直接决定校验目标（服务端按路由声明固定权限码）。
- 敏感配置继续通过环境变量管理。

### 8.2 性能

- 单次请求鉴权额外数据库查询不超过 2 条（复用 `selectin` 加载）；本地开发环境应满足现有页面交互无明显卡顿。
- 不引入额外网络调用（不依赖外部权限服务）。
- 前端 `/auth/me` 仅在登录后与应用加载时调用，不做高频轮询。

### 8.3 兼容性

- 现有接口路径、请求体、成功响应结构保持兼容；仅新增 `/auth/me` 与鉴权错误（业务码 401/403）。
- 现有前端页面在 `admin`（超管）账号下行为与 V1 保持一致。
- Mock 模式（`VITE_USE_MOCK=true`）保持可用，不因权限改造导致页面无法加载。
- 数据库无需结构迁移；已有数据库执行 `init_data.py` 即可补齐权限数据。

### 8.4 可维护性

- 权限码集中定义（如常量模块/枚举），接口依赖声明清晰可查。
- 权限判定逻辑单一实现，菜单、路由、按钮、接口复用同一套权限码语义。
- 新增业务模块时按“权限码登记 → 接口绑定 → 前端配置 → 初始化数据”流程扩展。

### 8.5 可用性

- 无权限时展示明确提示（无权限页或“无权限执行该操作”），不出现空白页或静默失败。
- 登录态校验期间展示加载态，避免受保护页面闪现。
- 401 自动跳转登录页并保留来源路径（登录后回跳）。

---

## 9. 智能助手（V3 规划占位）

> 本章节仅记录规划占位，**不做详细需求，不纳入 V2 设计、开发、测试与验收范围**。

- **定位**：平台内置的智能助手能力，作为 V3 版本候选需求。
- **范围**：具体目标用户、业务场景、交互形态（入口位置、对话/任务形式）、与平台 Agent/知识库/工具的集成方式、数据模型、接口与权限要求，统一在 V3 需求阶段单独调研并形成需求文档。
- **V2 约束**：
  - V2 不实现智能助手相关页面、接口、数据表与权限码。
  - V2 的 RBAC 模型需保持可扩展：后续可通过新增权限码（如 `assistant:*`）接入授权体系，无需修改现有用户—角色—权限模型与权限判定逻辑。
  - V2 的“智能助手”不在菜单、路由、接口中预留占位入口，避免误导用户。

---

## 10. 验收标准

### 10.1 后端验收标准

| 编号 | 验收项 | 预期结果 |
|------|--------|---------|
| AC-01 | 未登录调用任一受保护接口（如 `GET /api/v1/agents`、`POST /api/v1/users`） | HTTP 200，业务码 `401`，无数据泄露 |
| AC-02 | 公共白名单接口在未登录时调用 | 正常返回（健康检查、获取验证码、登录） |
| AC-03 | 正确账号密码 + 验证码登录 | 返回 `access_token`；携带 token 调用 `GET /api/v1/auth/me` 返回用户信息、角色列表、权限码集合 |
| AC-04 | 超级管理员（`admin`）调用任意受保护接口 | 放行（无需逐项分配权限码） |
| AC-05 | 普通用户调用其角色拥有的权限对应接口 | 放行，返回正常业务数据 |
| AC-06 | 普通用户调用其角色未授权的接口（如运营人员调用 `POST /api/v1/users`） | HTTP 200，业务码 `403`，业务数据未被修改 |
| AC-07 | 角色拥有通配权限 `agent:*` | 可调用全部 `agent:*` 操作接口；不可调用 `model:*` 接口（除非另有授权） |
| AC-08 | 禁用账号（`is_active=false`）持有有效 token | 请求返回业务码 `401` |
| AC-09 | token 过期/伪造 | 请求返回业务码 `401` |
| AC-10 | 角色权限/用户角色变更后 | 下一次请求即按新权限判定（无需重启服务） |
| AC-11 | 执行 `init_data.py` 两次 | 无重复权限记录；默认角色权限集合正确；不删除已有自定义角色/数据 |
| AC-12 | 初始化后的角色权限 | `admin` 角色含全部权限；`operator` 角色含业务模块权限、不含 `user:*`/`role:*`/`permission:*` |
| AC-13 | 原有业务接口以 `admin` 调用 | 请求参数、成功响应结构与 V1 完全一致，V1 功能回归通过 |

### 10.2 前端验收标准

| 编号 | 验收项 | 预期结果 |
|------|--------|---------|
| AC-14 | 未登录访问任意受保护页面 | 跳转 `/login`；登录后回跳原页面 |
| AC-15 | 登录成功 | 加载当前用户信息与权限后再进入页面；侧边栏展示当前用户信息 |
| AC-16 | 刷新页面 | 重新拉取 `/auth/me`，权限上下文恢复；加载期间不闪现受保护内容 |
| AC-17 | 运营人员登录 | 菜单不显示用户管理/角色管理/权限管理及无权限业务模块；直接访问 `/system/users` 等显示 `/403` 无权限页；工作台/已授权业务模块可正常访问 |
| AC-18 | 仅拥有 `agent:list` 的用户进入 Agent 列表 | 可查看列表；不显示“新建/编辑/删除/启停/发布/回滚”等操作按钮 |
| AC-19 | 用户角色权限变更后刷新页面 | 菜单、路由权限与按钮显隐按新权限更新 |
| AC-20 | 接口返回业务码 403 | 页面提示“无权限执行该操作”；本地 token 保留，不跳转登录页 |
| AC-21 |接口返回业务码 401（token 过期） | 清除本地登录态并跳转 `/login`；并发多个 401 不重复跳转 |
| AC-22 | 退出登录 | 清除本地登录态并跳转 `/login`；再次访问受保护页面被拦截 |
| AC-23 | Mock 模式启动前端 | 以 Mock 超管身份正常进入各页面，既有功能不受影响 |

### 10.3 测试要求

1. **后端 pytest**：覆盖登录、`/auth/me`、公共白名单、401/403、超管放行、通配权限匹配、禁用用户、权限变更即时生效；至少对用户、角色、权限、Agent、模型、Prompt、知识库、工具各选取代表性接口验证。异步测试使用 `@pytest.mark.asyncio`。
2. **前端**：`npm run build` 与 `npm run lint` 通过；按 10.2 手工验收清单执行；Mock 与真实后端两种模式均验证。
3. **回归**：以 `admin` 账号回归 V1 各模块主要功能，确保无破坏。
4. **数据初始化验证**：在全新数据库与已有 V1 数据两种场景分别验证 `init_data.py` 幂等性。

---

## 11. 影响范围与实施约束（开发参考）

### 11.1 后端涉及范围

| 文件/位置 | 变更内容 |
|-----------|---------|
| `src/core/deps.py` | 保留 `get_current_user`；新增权限校验依赖（如 `require_permission(code)`）与权限判定逻辑 |
| `src/modules/auth/api.py`、`service.py`、`schema.py` | 新增 `GET /auth/me` 及响应 Schema；汇总角色与权限码 |
| `src/modules/*/api.py`（user、role、permission、provider、model、prompt、knowledge、tool、agent） | 为受保护接口绑定权限码依赖 |
| `src/modules/user/api.py` | `/users/me` 保持仅登录；其他接口补充权限码；注意现有 `get_current_user` 命名遮蔽问题（建议调整端点函数名避免歧义） |
| `init_data.py` | 补全权限定义、默认角色权限集合、幂等初始化逻辑、可选运营演示账号 |
| 测试目录 `test/` | 新增鉴权相关测试用例 |
| 数据库 | 无表结构变更，无需 Alembic 迁移 |

### 11.2 前端涉及范围

| 文件/位置 | 变更内容 |
|-----------|---------|
| `app/src/services/auth.ts`、`api/auth.ts`、`mock/auth.ts` | 新增当前用户信息（`/auth/me`）接口及 Mock 实现；登出清理用户信息 |
| 新增认证上下文与权限工具（如 `contexts/AuthContext.tsx`、`hooks/usePermission.ts`、`components/Permission.tsx`） | 用户/权限状态管理、权限判断 Hook、按钮包装组件 |
| `app/src/services/api/client.ts` | 业务码 401/403 处理与错误对象增强 |
| `app/src/components/AuthGuard.tsx` | 扩展登录态校验、权限校验、加载态；新增页面权限映射 |
| `app/src/App.tsx` | 接入认证上下文提供者；新增 `/403` 路由；受保护路由声明所需权限 |
| `app/src/layouts/DashboardLayout.tsx` | 菜单按权限过滤；用户信息改为读取认证上下文 |
| `app/src/pages/Login.tsx` | 登录后拉取 `/auth/me` 再跳转；支持来源路径回跳 |
| 各业务页面（agent/model/prompt/knowledge/tool/system 的用户/角色/权限/供应商） | 操作按钮接入权限控制；处理 403 提示 |
| 新增 403 页面 | `app/src/pages/Forbidden.tsx`（或等价命名） |

### 11.3 开发约束

- 遵循 `CLAUDE.md` / `AGENTS.md` 既有约定：后端 PEP 8、类型提示、`ResponseSchema`、`BizException`、Service/Repository 分层；前端 TypeScript 严格模式、`strict`/`noUnusedLocals`/`noUnusedParameters`、服务单例、snake_case API 字段。
- 保持接口响应结构与前端 `apiClient` 自动解包 `data` 的约定一致。
- 不修改 V1 业务数据模型与既有业务规则。
- `start.bat` 如有改动必须保持 GBK + CRLF（本期预计无需改动）。

---

## 12. 风险与待评审确认项

| 编号 | 事项 | 本版处理 | 影响 |
|------|------|---------|------|
| R-01 | 运营人员默认权限范围（业务模块全部权限，不含系统管理） | 按 6.4 默认设计 | 若需更细粒度，可在权限管理页调整角色权限 |
| R-02 | 无权限操作入口采用“隐藏”而非“禁用” | 按 7.6 默认隐藏 | 交互更简洁；变更需同步调整前端组件 |
| R-03 | `user:update` 权限为预留项，当前无对应接口 | 保留权限项 | 后续新增用户编辑接口时直接复用 |
| R-04 | 前端 Mock 模式权限策略（Mock 用户为超管） | 保持 Mock 易用性 | Mock 模式不验证细粒度权限，仅真实后端模式验收 |
| R-05 | 仅前端 Mock 的模块（对话日志、数据统计、系统管理扩展页）本期不做权限码 | 登录即可访问 | 后续后端实现这些模块时再补充权限码与前端控制 |
| R-06 | 业务模块现有接口字段/权限命名差异（如 `GET /roles/` 末尾斜杠） | 沿用现有路由定义，不调整路径 | 避免破坏兼容性 |
| R-07 | 权限变更与前端界面生效存在“刷新后生效”的时差 | 后端即时生效；前端下次加载 `/auth/me` 更新 | 可接受；如有需要后续增加主动刷新 |

---

## 13. 交付物清单

| 交付物 | 路径 | 说明 |
|--------|------|------|
| 需求文档（本文档） | `docs/prd/PROJECT_SPEC_V2.md` | V2 需求基线 |
| 后端实现与测试 | `src/`、`test/`、`init_data.py` | 按第 5～8、10、11 章实现 |
| 前端实现 | `app/src/` | 按第 7、10、11 章实现 |
| 评审记录 | 本文档附录 C | 自审 + 人工评审 |

---

## 附录 A：权限码速查表

| 模块 | 权限码列表 |
|------|-----------|
| 用户 | `user:list`、`user:create`、`user:update`（预留）、`user:delete`、`user:assign` |
| 角色 | `role:list`、`role:create`、`role:update`、`role:delete`、`role:assign` |
| 权限 | `permission:list`、`permission:create`、`permission:update`、`permission:delete` |
| 供应商 | `provider:list`、`provider:create`、`provider:update`、`provider:delete`、`provider:test` |
| 模型 | `model:list`、`model:create`、`model:update`、`model:delete` |
| Prompt | `prompt:list`、`prompt:create`、`prompt:update`、`prompt:delete`、`prompt:publish` |
| 知识库 | `knowledge:list`、`knowledge:create`、`knowledge:update`、`knowledge:delete`、`knowledge:document`、`knowledge:segment`、`knowledge:test` |
| 工具 | `tool:list`、`tool:create`、`tool:update`、`tool:delete`、`tool:operate`、`tool:test` |
| Agent | `agent:list`、`agent:create`、`agent:update`、`agent:delete`、`agent:operate` |

通配规则：`模块:*` 匹配该模块全部权限码；超级管理员由 `is_superuser` 标识，固定返回 `permissions: ["*"]`。

## 附录 B：参考文档

- `docs/PROJECT_SPEC_V1.md`（V1 项目说明书）
- `app/docs/00-架构总览.md` ～ `app/docs/10-API接口规范.md`
- `CLAUDE.md` / `AGENTS.md`（开发规范与命令）
- `docs/design/ui/ChenguangAgentDesign.md`（UI 设计说明）

## 附录 C：评审记录

### C.1 自审（编制人 / 系统分析）

| 检查项 | 结论 | 说明 |
|--------|------|------|
| 需求范围是否明确（含非目标） | 通过 | 第 3 章明确 V2 范围、非目标与模块边界 |
| 是否覆盖认证与授权两个用例 | 通过 | 认证补齐见第 5 章；接口级授权见第 6 章；前端权限控制见第 7 章 |
| 是否与现有代码基线一致 | 通过 | 权限码与路由逐一对照 `src/modules/*/api.py` 现有 76 个路由整理 |
| 权限清单与接口映射是否无遗漏 | 通过 | 6.2 覆盖全部受保护接口；白名单见 4.4 |
| 验收标准是否可测试 | 通过 | 第 10 章逐条给出可验证步骤与预期结果 |
| 是否保持向后兼容 | 通过 | 不修改表结构、不改变既有接口请求/成功响应结构、保留 V1 功能 |
| 智能助手边界是否清晰 | 通过 | 第 9 章仅作 V3 规划占位，不纳入 V2 交付 |
| 风险与待确认项是否列出 | 通过 | 第 12 章列出 7 项默认决策供评审确认 |

自审结论：**通过，提交人工评审。**

自审发现并已修正的事项：
1. 移除 `/auth/me` 响应中现有 User 表不存在的 `nickname` 字段，避免实现歧义。
2. 统一“模型管理”菜单权限判定为 `model:list`，消除 `model:list` / `provider:list` 二选一的模糊表述；供应商页由路由守卫按 `provider:list` 校验。
3. 明确新库初始化不创建通配权限记录、既有通配记录保留生效；细化 `operator` 默认角色授予的权限范围。
4. 补充跨模块权限依赖说明（分配角色、Agent 创建页等关联数据加载所需 `list` 权限）。
5. 明确“新建权限记录不会自动保护接口，接口权限码必须由代码绑定”。
6. 逐项核对接口映射：现有 76 个路由 = 3 个白名单（登录、验证码获取/校验）+ 73 个受保护路由，加新增 `/auth/me` 共 74 个受保护接口，均已在 6.2 列出；另 `/health` 为白名单。

### C.2 人工评审

| 评审人 | 日期 | 结论（通过 / 需修改） | 意见 |
|--------|------|----------------------|------|
| （待填写） | （待填写） | （待填写） | （待填写） |
