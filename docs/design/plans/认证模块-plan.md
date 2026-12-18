# 认证模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 补齐辰光 Agent 平台 V2 认证链路（CHG-01）：保持现有登录/验证码/JWT 能力不变，新增 `GET /api/v1/auth/me` 返回当前用户、角色与权限码，并完成前端登录态生命周期（登录、恢复、失效、退出）与登录页交互设计。

**Architecture:** 后端沿用 `AuthService(db, redis)` + `CaptchaService(redis)` + `UserRepository` 分层；登录只做身份认证并签发 JWT，`/auth/me` 通过 `get_current_user` 依赖读取当前用户（`roles` 与 `Role.permissions` 以 `lazy="selectin"` 立即加载），超级管理员固定返回 `permissions: ["*"]`，普通用户返回所有角色权限码去重后的原始值。前端在 `services/auth.ts` 增加 `me()`（Mock/API 双实现），登录成功后先拉取 `/auth/me` 再进入系统，退出时清理 token 与用户缓存；认证上下文、路由守卫与权限判定的通用框架由 `前端权限控制模块-plan.md` 负责。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、PyJWT（HS256）、bcrypt、fakeredis/Redis、loguru、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、React Router v7、Shadcn UI、Tailwind CSS v4。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 5 章（CHG-01）、4.3、4.4、4.5、8.1、10.1、10.2；架构基线 `docs/PROJECT_SPEC_V1.md`；总体约定见 `docs/design/plans/总体架构-plan.md`。

---

## Global Constraints

- **登录接口保持不变**：`POST /api/v1/auth/login`，请求体 `{ username, password, captcha_key, captcha_code }`；流程：验证码校验（Redis/fakeredis，键 `captcha:{uuid}`，TTL 300 秒，校验通过后删除）→ 查询用户 → 校验 `is_active` → bcrypt 校验密码 → 更新 `last_login` → 签发 JWT（HS256，30 分钟，`sub` 为用户 ID 字符串，`payload` 含 `sub`/`username`/`email`）。响应体 `{ access_token, token_type: "bearer" }`。
- **登录错误码**：`10001` 验证码不存在或已过期/错误、`10002` 用户不存在、`10003` 密码错误、`10004` 用户已被禁用（依据 PRD 5.1；当前代码中验证码错误使用 `10002` 与 PRD 冲突，见第 7 章风险项，实施时须统一为 `10001`）。
- **鉴权失败语义**：token 缺失/非法/过期、用户不存在、`is_active = false` → **HTTP 200 + 业务码 `401`**，文案沿用“未登录或 token 已过期”“用户不存在”“账号已被禁用”。为满足 PRD 4.5/AC-01，`oauth2_scheme` 配置 `auto_error=False`（缺失 token 不再由 FastAPI 直接返回 HTTP 401），统一在 `get_current_user` 内抛出 `BizException(code=401, ...)`。
- **公共白名单**：`POST /api/v1/auth/login`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`GET /health` 无需登录；`GET /api/v1/auth/me` 仅需登录、不要求权限码。
- **`/auth/me` 响应字段**：`id`（int）、`username`（string）、`email`（string）、`is_active`（bool）、`is_superuser`（bool）、`roles`（数组，元素仅含 `id`/`code`/`name`）、`permissions`（string[]，去重；超管固定 `["*"]`；普通用户为角色权限码原始值，可含 `模块:*`）。响应中不得出现 `hashed_password` 或任何敏感字段。
- **安全要求**：JWT 密钥从环境变量读取（PRD 5.4），不得硬编码于仓库；不得在日志/控制台输出 token 明文或验证码明文；密码哈希不得出现在任何接口响应中。
- **前端登录态**：登录成功先拉取 `/auth/me` 成功后再进入系统（原目标页或工作台）；刷新/重新进入时若有 token 先调用 `/auth/me` 恢复上下文，加载期间展示加载态、不渲染受保护内容；401 清 token 与用户缓存并跳 `/login`（可携带来源路径）；退出登录清本地 token 与用户缓存并跳 `/login`；并发 401 只跳转一次。
- **Mock 模式**：`authService` 提供等价 `me()`，返回 Mock 超管（`is_superuser: true`、`permissions: ["*"]`），保证既有页面正常使用。
- **兼容性**：现有 `GET /api/v1/users/me` 保留原返回结构（`UserRead`）不破坏既有调用；`/auth/me` 是权限信息权威来源。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程（双审查通过、用户指定提交信息）提交。

## Review Focus

1. **`/auth/me` 权限聚合准确性**：普通用户拥有多个角色时权限码必须去重；角色权限为通配形式（如 `agent:*`）时按原始字符串返回，不得展开；超级管理员无论是否分配角色均固定返回 `["*"]`。
2. **用户状态与 token 校验**：token 缺失、格式错误、签名非法、过期；token 有效但用户已删除或 `is_active=false` → 均返回 HTTP 200 + 业务码 401（不得返回 HTTP 401 或业务成功），不得泄露用户信息。
3. **响应脱敏**：`/auth/me`、`/users/me`、登录响应均不得包含 `hashed_password`；服务端日志不得打印 token/验证码明文（当前 `deps.py`、`auth/service.py`、`captcha/service.py` 存在 `print`/`logger.info` 明文输出，需在实施任务中清理）。
4. **验证码错误码一致性**：当前 `CaptchaService.verify_captcha` 对“验证码错误”抛 `10002`，与 PRD 5.1（验证码错误统一 `10001`）及 `AuthService` 的“用户不存在 `10002`”冲突；实施时须统一并通过测试锁定。
5. **前端登录跳转与回跳**：登录成功后不得直接 `navigate('/')` 跳过 `/auth/me`；`location.state.from` 存在时登录后回到原目标页；无来源时回工作台；直接访问 `/login` 且已登录时进入系统。
6. **并发 401 与退出登录**：多个请求同时返回 401 时只跳转一次 `/login`；退出登录同时清除 `access_token` 与用户缓存（`user` 等），再次访问受保护页面被 `AuthGuard` 拦截。
7. **JWT 密钥配置化**：当前 `src/utils/jwt_utils.py` 硬编码 `SECRET_KEY`，违反 PRD 5.4；实施时改为从环境变量/配置读取（保留 HS256 与 30 分钟有效期），并补充 `.env.example` 说明。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 验证码 | 生成 4 位图片验证码（UUID `key` + base64 图片），存储于 Redis/fakeredis 5 分钟；提供校验接口（白名单） |
| 登录认证 | 校验验证码 + 用户名 + 密码 + `is_active`；更新 `last_login`；签发 JWT |
| 当前用户 | 解析 JWT 得到用户；`GET /api/v1/auth/me` 返回用户、角色、权限码集合；`GET /api/v1/users/me` 保持基础信息 |
| 登录态生命周期 | 前端登录、刷新恢复、401 失效处理、退出登录、来源路径回跳、并发 401 防重入 |
| 登录页面 | `/login` 页面 UI、表单校验、验证码刷新、错误提示、登录中/加载态 |
| Mock 兼容 | Mock 模式下提供登录、验证码与 `/auth/me` 等价实现（超管） |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| `POST /api/v1/auth/login` 回归与错误码统一 | 刷新 token、token 黑名单、强制下线、多端登录互斥 |
| `GET /api/v1/auth/me` 新增（Schema、Service、API、测试） | 修改用户/角色/权限业务 CRUD（见用户/角色/权限模块计划书） |
| `GET/POST /api/v1/captcha` 白名单保持与安全清理 | 第三方认证（OAuth2、SSO、LDAP、企业微信/钉钉） |
| 前端 `authService.me()`、`apiAuthService`、`mockAuthService` | 前端权限判定 Hook、`Permission` 组件、菜单/按钮权限（见前端权限控制模块计划书） |
| `Login.tsx` 登录成功先加载 `/auth/me`、来源路径回跳、退出清理 | 个人资料/账户设置页面业务（见工作台模块计划书） |
| 登录页静态原型 `docs/design/prototypes/auth/login.html` | 智能助手相关认证入口（V3 占位，V2 不做） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/auth/api.py` | 仅 `POST /login`，注入 `AuthService` |
| `src/modules/auth/service.py` | 验证码校验 → 用户查询 → `is_active` → 密码校验 → 更新 `last_login` → 签发 JWT；含 token 明文日志 |
| `src/modules/auth/schema.py` | `LoginRequest`、`TokenResponse(access_token, token_type="bearer")` |
| `src/modules/captcha/` | GET 生成（`CaptchaRead{key,image}`）、POST 校验（`CaptchaVerifyRequest{key,code}`）；验证码错误当前抛 `10002` |
| `src/core/deps.py` | `get_current_user` 解析 JWT、查用户、校验 `is_active`；存在 token 明文 `print` |
| `src/utils/jwt_utils.py` | HS256，30 分钟，`sub` 为字符串；`SECRET_KEY` 硬编码 |
| `src/modules/user/api.py` | `GET /users/me` 使用 `get_current_user` 返回 `UserRead`（端点函数与依赖同名遮蔽，见用户模块计划书） |
| `app/src/App.tsx` | `/login` 独立于 `DashboardLayout`；受保护路由由 `AuthGuard` 包裹 |
| `app/src/pages/Login.tsx` | 已对接真实验证码 + 登录；Mock 模式前端自生成验证码；登录成功直接 `navigate('/')` |
| `app/src/services/api/auth.ts`、`mock/auth.ts`、`auth.ts` | 已有 `getCaptcha`/`login`/`logout`/`isLoggedIn`；尚无 `me()` |
| `app/src/components/AuthGuard.tsx` | 仅判断 `localStorage` 是否存在 token |
| `app/src/layouts/DashboardLayout.tsx` | 用户区硬编码“管理员 / admin@example.com”；退出调用 `authService.logout()` 后跳 `/login` |

---

## 2. 架构设计

### 2.1 后端组件与依赖关系

```
auth/api.py
  ├─ POST /auth/login ──> AuthService(db, redis)
  │                         ├─ CaptchaService(redis)  ── 校验验证码（Redis）
  │                         ├─ UserRepository(db)     ── 按 username 查询、更新 last_login
  │                         ├─ password_utils.verify_password
  │                         └─ jwt_utils.encode_jwt   ── 签发 HS256 token（30min）
  └─ GET /auth/me ──────> get_current_user（core/deps.py）
                            ├─ oauth2_scheme(auto_error=False) 提取 token（缺失 → BizException 401）
                            ├─ jwt_utils.verify_jwt
                            ├─ db.get(User, user_id)（roles selectin，Role.permissions selectin）
                            └─ AuthService.get_me(user)（聚合角色与权限码）

captcha/api.py（public）
  ├─ GET  /captcha ──> CaptchaService.create_captcha
  └─ POST /captcha ──> CaptchaService.verify_captcha
```

- 分层约束：API 层只做请求/响应封装与依赖注入；`/auth/me` 的聚合逻辑放在 `AuthService`（或 `auth/service.py` 的 `get_me(user)` 方法），不修改 `UserService` 既有业务；`AuthService` 直接接收已加载的用户对象，不额外查询数据库（保证鉴权额外查询 ≤ 2 条 SQL）。
- 新增文件/修改文件（实施阶段）：
  - 修改 `src/modules/auth/schema.py`：新增 `MeRoleRead`、`MeRead`（或等价命名，字段严格按 PRD 5.2）。
  - 修改 `src/modules/auth/service.py`：新增 `get_me(user)` 聚合方法；清理 token 明文日志。
  - 修改 `src/modules/auth/api.py`：新增 `GET /me` 路由（响应模型 `ResponseSchema[MeRead]`，依赖 `get_current_user`，不绑定权限码）。
  - 修改 `src/core/deps.py`：清理 token 明文 `print`；当 token 为 `None`（`oauth2_scheme` 配置 `auto_error=False` 时缺失 token）抛出 `BizException(code=401, message="未登录或 token 已过期")`，保证统一 HTTP 200 + 业务码 401。
  - 修改 `src/modules/captcha/service.py`：验证码错误业务码统一为 `10001`（与 PRD 5.1 对齐）；清理验证码明文 `print`。
  - 修改 `src/utils/jwt_utils.py`、`src/core/config.py`、`.env.example`：JWT 密钥改从环境变量读取（键名 `JWT_SECRET_KEY`，**无默认值**；缺失时启动/配置加载报错并提示在 `.env` 配置；`.env` 已被 `.gitignore` 忽略，`.env.example` 仅放占位符）；`oauth2_scheme` 改为 `OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login", auto_error=False)`。
  - 组织 `AuthService` 注入 `UserRepository` 既有结构保持不变；不新增 ORM 模型、不改表结构。

### 2.2 接口清单与契约

| 接口 | 鉴权 | 请求 | 成功响应 `data` | 错误 |
|------|------|------|-----------------|------|
| `POST /api/v1/auth/login` | 公共白名单 | `{username, password, captcha_key, captcha_code}` | `{access_token, token_type: "bearer"}` | 业务码 `10001` 验证码不存在/过期/错误；`10002` 用户不存在；`10003` 密码错误；`10004` 用户已被禁用 |
| `GET /api/v1/auth/me`（新增） | 仅登录 | 无（`Authorization: Bearer <token>`） | `{id, username, email, is_active, is_superuser, roles:[{id, code, name}], permissions:[...]}` | 业务码 `401`（未登录/token 非法或过期/用户不存在/账号已禁用） |
| `GET /api/v1/captcha` | 公共白名单 | 无 | `{key, image}`（`image` 为 `data:image/png;base64,...`） | — |
| `POST /api/v1/captcha` | 公共白名单 | `{key, code}` | `true` | 业务码 `10001`（不存在/过期/错误） |
| `GET /api/v1/users/me` | 仅登录（用户模块维护） | 无 | `UserRead{id, username, email, is_active}`（保持 V1 不变） | 业务码 `401` |

`GET /api/v1/auth/me` 字段定义：

| 字段 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `id` | int | 是 | 用户 ID |
| `username` | string | 是 | 用户名 |
| `email` | string | 是 | 邮箱 |
| `is_active` | bool | 是 | 是否启用 |
| `is_superuser` | bool | 是 | 是否超级管理员 |
| `roles` | array<object> | 是 | 元素仅含 `id`（int）、`code`（string）、`name`（string）；无角色时返回 `[]` |
| `permissions` | string[] | 是 | 超级管理员固定 `["*"]`；普通用户为所有角色关联权限码的去重集合（保留原始值，如 `agent:*`）；建议按字典序排序以保证测试稳定 |

> 聚合规则：取 `user.roles` 中每个角色的 `permissions`，收集 `permission.code` 并去重；`user.is_superuser = true` 时直接返回 `["*"]` 且不依赖角色数据；不得在响应中带出 `hashed_password`。

### 2.3 登录流程（保持 V1 流程，明确校验顺序）

1. 前端提交用户名、密码、`captcha_key`、`captcha_code`。
2. 后端校验验证码：Redis 中 `captcha:{key}` 不存在/过期 → `10001`；不区分大小写比较，不一致 → `10001`；校验成功后删除该 key（一次性使用）。
3. 按 `username` 查询用户：不存在 → `10002`。
4. 用户 `is_active = false` → `10004`。
5. bcrypt 校验密码：不匹配 → `10003`。
6. 更新 `last_login`（当前时间）。
7. 签发 JWT：`sub` 为用户 ID 字符串、`username`、`email`、`iat`、`exp`（当前 UTC + 30 分钟），HS256。
8. 返回 `{access_token, token_type: "bearer"}`。

### 2.4 前端架构与边界

| 文件/位置 | 职责 | 与相邻计划书边界 |
|-----------|------|------------------|
| `app/src/services/api/auth.ts` | 新增 `me(): Promise<MeResponse>`（调用 `GET /auth/me`，携带 `Authorization`）；`logout()` 清理 token 与 `user` 等用户缓存；`login()` 保持保存 token 并返回结果 | `me()` 数据源供 `AuthContext` 使用；`me()` 必须复用 `apiClient.get('/auth/me')` 或等价抛出带 `code=401` 的 `ApiError`（不得仅用现有不检查业务码的 `rawGet`），供 `AuthContext` 以 `error.code === 401` 区分 401 与网络/500 错误 |
| `app/src/services/mock/auth.ts` | 新增 `me()`：返回 `{id: 1, username, email, is_active: true, is_superuser: true, roles: [{id: 1, code: 'admin', name: '管理员'}], permissions: ['*']}`；`login` 保持存储 mock token 与用户信息；`logout` 清理缓存 | Mock 模式不验证细粒度权限 |
| `app/src/services/auth.ts` | 导出统一 `authService`（保持不变，自动切换 mock/api），补导出 `MeResponse` 等类型 | — |
| `app/src/pages/Login.tsx` | 登录流程：校验输入 → 调 `authService.login` → 调认证上下文 `refreshUser()`（内部请求 `/auth/me`）→ 成功后跳转 `location.state?.from` 或 `/`；失败显示错误并刷新验证码；已登录访问 `/login` 且上下文就绪时跳转 `/` | 认证上下文实现见前端权限控制模块计划书 |
| `app/src/contexts/AuthContext.tsx` | `user/roles/permissions/isSuperuser/loading/refreshUser/logout`；应用加载时有 token 先调用 `/auth/me` | **归属 `前端权限控制模块-plan.md`**，本模块只消费并定义登录/退出交互需求 |
| `app/src/components/AuthGuard.tsx` | 无 token/未认证 → `/login` 并记录 `state.from`；加载态；页面权限校验 | **归属 `前端权限控制模块-plan.md`** |
| `app/src/layouts/DashboardLayout.tsx` | 用户区显示 `user.username` / `user.email`，头像首字母取用户名首字；退出调用上下文 `logout()`（清 token 与用户缓存后跳 `/login`） | **归属 `前端权限控制模块-plan.md`**，本模块确认用户信息来源 |

- **Mock 与真实后端切换**：沿用 `USE_MOCK = import.meta.env.VITE_USE_MOCK !== 'false'`；Mock 下 `Login.tsx` 仍使用前端自生成验证码逻辑；真实后端下显示 `/captcha` 返回的 base64 图片。
- **Token 存储**：`localStorage` 键 `access_token`（既有 `tokenStorage`）；用户信息缓存键沿用 `user`（登出/401 时清除）。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 访问权限 | 说明 |
|------|------|---------|------|
| `/login` | 登录页（独立页面，无侧边栏） | 公开 | 已登录用户访问时跳转 `/`（或来源页） |
| `/403` | 无权限页 | 仅登录 | 由前端权限控制模块设计，本模块不重复定义 |
| `/` 等受保护页面 | — | 登录 + 页面权限 | 未登录访问被 `AuthGuard` 跳转 `/login` 并记录来源路径 |

### 3.2 静态原型设计规范

- **原型文件**：`docs/design/prototypes/auth/login.html`（原生 HTML + CSS + JavaScript，单文件可离线打开，无构建依赖、无后端请求）。
- **设计变量**：复用总体架构 3.2 设计系统（背景渐变浅蓝/白/浅紫；主色 `#2563EB`；圆角 8px；卡片阴影；系统无衬线字体）。
- **原型需覆盖的状态**（使用页面内按钮或 URL 参数切换，便于评审）：
  1. 默认登录态：Logo、标题“辰光 Agent”、副标题“企业级智能 Agent 管理平台”、登录卡片（用户名/密码/验证码输入、验证码图片区、刷新按钮、登录按钮）。
  2. 验证码刷新中/登录中：验证码区旋转图标；登录按钮禁用并显示“登录中...”。
  3. 校验错误：用户名/密码为空提示“请输入用户名和密码”；验证码为空提示“请输入验证码”。
  4. 登录失败：后端业务码 `10001`～`10004` 的错误提示条（红色浅底），并自动刷新验证码。
  5. 登录成功过渡：“正在加载用户权限...”加载态（对应 `/auth/me` 请求中），随后进入工作台或来源页面。
  6. 登录失效跳转：从受保护页面被 401 跳回 `/login` 时，展示轻提示“登录已失效，请重新登录”（可选文案），登录后回跳原路径。
- **交互脚本要求**：纯前端模拟验证码（4 位字符）、点击验证码图片或刷新按钮换图、表单提交模拟延迟与错误切换、不访问网络。

### 3.3 登录页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│                         （浅色渐变背景）                       │
│                                                              │
│                        ┌──────────────┐                      │
│                        │   [Bot 图标]  │                      │
│                        │  辰光 Agent   │                      │
│                        │ 企业级智能Agent │                     │
│                        └──────────────┘                      │
│              ┌────────────────────────────────┐              │
│              │ 登录                             │              │
│              │ 使用您的账户登录平台               │              │
│              │                                │              │
│              │ 用户名                          │              │
│              │ [👤 请输入用户名              ] │              │
│              │                                │              │
│              │ 密码                            │              │
│              │ [🔒 请输入密码                ] │              │
│              │                                │              │
│              │ 验证码                          │              │
│              │ [请输入验证码   ] [验证码图/刷新] │              │
│              │ 点击验证码图片可刷新              │              │
│              │                                │              │
│              │ [ 错误提示条（按需显示）        ] │              │
│              │                                │              │
│              │ [            登录              ] │              │
│              └────────────────────────────────┘              │
│                © 2025 辰光 Agent. All rights reserved.        │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 页面元素与交互定义

| 元素 | 类型 | 规则 |
|------|------|------|
| 用户名输入 | 文本框 | 必填；自动完成 `username`；登录中禁用 |
| 密码输入 | 密码框 | 必填；自动完成 `current-password`；登录中禁用 |
| 验证码输入 | 文本框 | 必填；最多 4 位；不区分大小写；自动完成关闭 |
| 验证码图片区 | 图片/占位 | 真实后端显示 `data:image/png;base64,...`；Mock 模式显示前端生成的 4 位字符（带删除线样式）；点击可刷新；加载中显示旋转图标 |
| 刷新按钮 | 图标按钮 | 重新调用 `getCaptcha()`；登录中禁用 |
| 错误提示条 | 提示条 | 浅红底 `#FEE2E2`、红字；显示校验错误或后端 `message`；登录失败后刷新验证码 |
| 登录按钮 | 主按钮 | 全宽；点击提交；加载中显示“登录中...”并禁用 |
| 登录成功过渡 | 全屏/卡片加载态 | 调用 `/auth/me` 期间显示“正在加载用户权限...”，成功后再跳转；`/auth/me` 失败按 401 失效处理 |
| 回跳逻辑 | 路由状态 | 读取 `location.state?.from`（`pathname + search`）；存在且非 `/login` 时回跳，否则跳 `/` |

### 3.5 登录态生命周期（PRD 5.3 落地）

| 场景 | 期望行为 | 负责位置 |
|------|----------|---------|
| 登录成功 | 保存 token；拉取 `/auth/me` 成功后再进入系统（原目标页或工作台） | `Login.tsx` + `AuthContext` |
| 刷新页面 / 重新进入 | 有 token 时调用 `/auth/me` 校验并恢复用户/权限；校验期间展示加载态，不渲染受保护内容 | `AuthContext` + `AuthGuard` |
| token 过期或非法 | 接口返回业务码 401；清除本地 token 与用户信息缓存，跳转 `/login`（携带原路径用于回跳） | `api/client.ts`（前端权限控制模块实现） |
| 账号被禁用 | 后续请求返回 401；前端同 token 失效处理 | 同上 |
| 退出登录 | 清除本地 token 与用户信息缓存，跳转 `/login`（V2 不做服务端 token 失效） | `AuthContext.logout()` / `DashboardLayout` |
| 并发 401 | 多个请求同时返回 401 时只跳转一次登录页 | `api/client.ts`（前端权限控制模块实现） |

### 3.6 侧边栏用户区

- 展示 `user.username`（主文本）与 `user.email`（次文本），头像使用用户名首字符作为 `AvatarFallback`；不再硬编码“管理员 / admin@example.com”。
- 下拉菜单：个人资料（`/profile`）、账户设置（`/settings`）、退出登录（红色文本，点击后清登录态跳 `/login`）。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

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
        +authenticate(password) bool
        +isEnabled() bool
    }
    class Role {
        +int id
        +string code
        +string name
        +string description
    }
    class Permission {
        +int id
        +string code
        +string name
        +string description
    }
    class AuthToken {
        +string access_token
        +string token_type
        +string sub
        +string username
        +string email
        +datetime iat
        +datetime exp
    }
    class CaptchaChallenge {
        +string key
        +string code
        +int ttlSeconds
        +verify(input) bool
    }
    class AuthContextState {
        +User user
        +list~Role~ roles
        +list~string~ permissions
        +bool isSuperuser
        +bool loading
    }

    User "1" --> "*" Role : 拥有 (user_roles)
    Role "*" --> "*" Permission : 拥有 (role_permissions)
    User ..> AuthToken : 登录签发
    User ..> CaptchaChallenge : 登录前校验
    AuthContextState ..> AuthToken : 解析/存储
    AuthContextState ..> User : 数据来自 GET /auth/me
```

> 说明：`AuthToken`、`CaptchaChallenge`、`AuthContextState` 为认证领域概念对象，不对应数据库表；JWT 为无状态令牌，验证码存储在 Redis/fakeredis。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    USERS {
        bigint id PK "主键，自增"
        varchar(50) username UK "用户名，唯一索引"
        varchar(100) email UK "邮箱，唯一索引"
        varchar(255) hashed_password "bcrypt 密码哈希，不返回前端"
        boolean is_active "是否启用，默认 true"
        boolean is_superuser "是否超级管理员，默认 false"
        datetime last_login "最后登录时间，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    ROLES {
        bigint id PK
        varchar(100) code UK "角色编码"
        varchar(100) name "角色名称"
        varchar(200) description "描述"
        datetime created_at
        datetime updated_at
    }
    PERMISSIONS {
        bigint id PK
        varchar(100) code UK "权限编码"
        varchar(100) name "权限名称"
        varchar(200) description "描述"
        datetime created_at
        datetime updated_at
    }
    USER_ROLES {
        bigint user_id PK,FK "用户ID → users.id，级联删除"
        bigint role_id PK,FK "角色ID → roles.id，级联删除"
    }
    ROLE_PERMISSIONS {
        bigint role_id PK,FK "角色ID → roles.id，级联删除"
        bigint permission_id PK,FK "权限ID → permissions.id，级联删除"
    }

    USERS ||--o{ USER_ROLES : "拥有角色"
    ROLES ||--o{ USER_ROLES : "分配给用户"
    ROLES ||--o{ ROLE_PERMISSIONS : "拥有权限"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "授予角色"
```

### 4.3 数据字典

**表：`users`（用户表，V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `username` | VARCHAR(50) | 否 | — | UNIQUE, INDEX | 登录用户名 |
| `email` | VARCHAR(100) | 否 | — | UNIQUE, INDEX | 邮箱 |
| `hashed_password` | VARCHAR(255) | 否 | — | — | bcrypt 密码哈希，禁止出现在响应 |
| `is_active` | BOOLEAN | 否 | TRUE | — | 是否启用；false 时登录/请求均返回 401/10004 |
| `is_superuser` | BOOLEAN | 否 | FALSE | — | 超级管理员，绕过权限码校验，`/auth/me` 返回 `["*"]` |
| `last_login` | DATETIME | 是 | NULL | — | 最后登录时间，登录成功时更新 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`roles` / `permissions` / `user_roles` / `role_permissions`（认证只读关联）**

| 表 | 关键字段 | 说明 |
|----|---------|------|
| `roles` | `id` PK、`code` UNIQUE、`name`、`description` | 角色（`admin`、`operator` 等） |
| `permissions` | `id` PK、`code` UNIQUE、`name`、`description` | 权限码（如 `agent:list`、`agent:*`） |
| `user_roles` | `user_id` PK/FK、`role_id` PK/FK | 用户—角色多对多，级联删除 |
| `role_permissions` | `role_id` PK/FK、`permission_id` PK/FK | 角色—权限多对多，级联删除 |

**非关系型数据（Redis/fakeredis）**

| 键模式 | 值 | TTL | 说明 |
|--------|----|-----|------|
| `captcha:{uuid}` | 4 位验证码字符串 | 300 秒 | 校验通过后立即删除（一次性） |

**JWT 载荷（无状态）**

| 字段 | 类型 | 说明 |
|------|------|------|
| `sub` | string | 用户 ID 字符串（解析时转 int） |
| `username` | string | 用户名（非敏感） |
| `email` | string | 邮箱（非敏感） |
| `iat` | datetime | 签发时间（UTC） |
| `exp` | datetime | 过期时间（UTC，签发 + 30 分钟） |

**前端本地存储（localStorage）**

| 键 | 内容 | 清理时机 |
|----|------|---------|
| `access_token` | JWT 字符串 | 401 / 退出登录 |
| `user` | 用户信息缓存（Mock 登录写入；真实模式可由认证上下文维护） | 401 / 退出登录 |

### 4.4 约束、索引与策略

- `users.username`、`users.email` 唯一索引；`roles.code`、`permissions.code` 唯一索引（既有定义）。
- `user_roles`、`role_permissions` 复合主键防重复；外键 `ON DELETE CASCADE`。
- V2 不新增表、不新增列、不修改索引；无需 Alembic 迁移。
- 认证读取路径：`db.get(User, user_id)` 触发 `roles` selectin 加载与 `permissions` selectin 加载，共 2 条额外查询（满足 PRD 4.3 性能要求）。
- 超级管理员判定仅依据 `users.is_superuser = true`；不通过权限码 `*` 赋值（`/auth/me` 返回的 `["*"]` 仅作为前端超管语义的标识）。

---

## 5. 实施计划（任务拆分）

### Task 1: 认证契约核对与安全基线清理

**Files:**
- Modify: `src/utils/jwt_utils.py`、`src/core/config.py`、`.env.example`
- Modify: `src/core/deps.py`、`src/modules/auth/service.py`、`src/modules/captcha/service.py`
- Test: `test/test_jwt.py`（扩展）

**Interfaces:**
- Consumes: `get_settings()`（`src/core/config.py`）；`BizException`
- Produces: `JWT_SECRET_KEY` 必填配置项（环境变量读取，HS256 与 30 分钟有效期不变）；`oauth2_scheme(auto_error=False)` 与 `get_current_user` 统一缺失 token 返回 HTTP 200 + 业务码 401；验证码错误统一业务码 `10001`；去除 token/验证码明文输出

- [ ] **Step 1:** 在 `test/test_jwt.py` 增加失败测试：使用环境变量密钥编码/解码成功，修改环境变量后旧 token 校验失败；未配置 `JWT_SECRET_KEY` 时配置加载/启动报错；未携带 token 调用既有仅登录接口（如 `GET /api/v1/users/me`）→ **HTTP 200 + 业务码 401**（非 HTTP 401）；验证码错误场景返回业务码 `10001`（在 `test/` 新增认证测试中覆盖）。同时处理既有固定 token 用例：`test/test_jwt.py::test_my_token` 使用旧硬编码密钥签发的固定 token，密钥切换后必然失败，需改为使用测试环境变量密钥动态签发 token（或删除该固定用例并补等价的可控断言）。
- [ ] **Step 2:** 修改 `src/core/config.py` 增加必填 `JWT_SECRET_KEY` 配置项（无默认值；缺失时给出明确报错提示在 `.env` 中配置随机密钥）；`.env.example` 仅放占位符占位；`src/utils/jwt_utils.py` 改为从 `get_settings()` 读取密钥，保持 `encode_jwt`/`verify_jwt` 函数签名与 payload 字段不变；将 `oauth2_scheme` 改为 `auto_error=False`。
- [ ] **Step 3:** 清理 `src/core/deps.py` 的 token 明文 `print`、`src/modules/auth/service.py` 的 token 明文 `logger.info`、`src/modules/captcha/service.py` 的验证码明文 `print`；在 `get_current_user` 中对 `token is None`（缺失/格式错误）抛出 `BizException(code=401, message="未登录或 token 已过期")`；日志仅保留必要审计信息（user_id、结果）。
- [ ] **Step 4:** 修改 `src/modules/captcha/service.py`：验证码不存在/过期/错误统一抛 `BizException(code=10001, message="验证码不存在或已过期")`（错误文案可保留“验证码错误”但 code 必须为 `10001`，与 PRD 5.1 一致）。
- [ ] **Step 5:** 运行 `pytest test/test_jwt.py -v` 与新增认证测试至通过；确认全量 `pytest -v` 无回归。
- [ ] **Step 6:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 新增 `GET /api/v1/auth/me`

**Files:**
- Modify: `src/modules/auth/schema.py`、`src/modules/auth/service.py`、`src/modules/auth/api.py`
- Test: `test/test_auth_me.py`（新建）

**Interfaces:**
- Consumes: `get_current_user`（`src/core/deps.py`）；`User.roles`、`Role.permissions`（`lazy="selectin"`）
- Produces: `MeRoleRead{id, code, name}`；`MeRead{id, username, email, is_active, is_superuser, roles, permissions}`；路由 `GET /api/v1/auth/me`（响应 `ResponseSchema[MeRead]`，仅登录依赖，无权限码依赖）；`AuthService.get_me(user)`（只读聚合，不新增 SQL）

- [ ] **Step 1:** 在 `test/test_auth_me.py` 编写失败测试：
  - `test_me_requires_login`：无 token 调用 → HTTP 200、业务码 401。
  - `test_me_superuser_returns_wildcard`：超管 token → 业务码 200，`permissions == ["*"]`，`roles` 含 `{id, code: "admin", name}`。
  - `test_me_normal_user_dedup_and_wildcard_raw`：普通用户多角色（含 `agent:*` 与重复 `agent:list`）→ `permissions` 去重且保留 `agent:*` 原样。
  - `test_me_response_has_no_password_hash`：响应 JSON 不含 `hashed_password`。
  - `test_me_inactive_user_401`、`test_me_unknown_user_401`：禁用/已删除用户持有效 token → 业务码 401。
  运行 `pytest test/test_auth_me.py -v` 确认失败（路由不存在）。
- [ ] **Step 2:** 在 `src/modules/auth/schema.py` 新增 `MeRoleRead`、`MeRead`（字段与上表一致，`roles` 默认 `[]`，`permissions` 默认 `[]`）。
- [ ] **Step 3:** 在 `src/modules/auth/service.py` 新增 `get_me(user) -> MeRead`：超管返回 `permissions=["*"]`；普通用户遍历 `user.roles` 聚合 `permissions[*].code` 去重排序；`roles` 仅映射 `id/code/name`。
- [ ] **Step 4:** 在 `src/modules/auth/api.py` 新增 `GET /me` 路由：`current_user = Depends(get_current_user)`，调用 `svc.get_me(current_user)`，返回 `ResponseSchema(data=...)`；不追加 `require_permission`。
- [ ] **Step 5:** 运行 `pytest test/test_auth_me.py -v` 至全部通过；运行 `pytest -v` 确认无回归。
- [ ] **Step 6:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 登录与验证码全流程回归测试

**Files:**
- Test: `test/test_auth_login.py`（新建或合并至 `test/test_auth_me.py`）
- Read/Verify: `src/modules/auth/service.py`、`src/modules/captcha/service.py`、`src/core/deps.py`

**Interfaces:**
- Consumes: `POST /api/v1/auth/login`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`GET /health`
- Produces: 登录成功/失败路径与错误码测试；白名单免登录测试；禁用用户 token 测试

- [ ] **Step 1:** 编写测试：`test_login_success_returns_token`（先 `GET /captcha` 获取 `key/image`，再登录成功返回 `access_token` 与 `token_type=bearer`，`last_login` 更新）；`test_login_wrong_captcha_10001`；`test_login_expired_captcha_10001`；`test_login_unknown_user_10002`；`test_login_wrong_password_10003`；`test_login_inactive_user_10004`；`test_captcha_is_single_use`（同验证码第二次校验失败 `10001`）。
- [ ] **Step 2:** 编写白名单测试：未登录访问 `GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login` 均正常返回（非 401）；未登录访问其他 `/api/v1/**` 返回业务码 401。
- [ ] **Step 3:** 运行 `pytest test/test_auth_login.py -v`；若失败，仅修复本模块范围内逻辑（不修改用户 CRUD/业务模块），直至全部通过。
- [ ] **Step 4:** 运行全量 `pytest -v` 并记录结果。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 前端认证服务与 Mock 实现

**Files:**
- Modify: `app/src/services/api/auth.ts`、`app/src/services/mock/auth.ts`、`app/src/services/auth.ts`

**Interfaces:**
- Consumes: `apiClient`/`fetch`（按现有 `rawGet` 方式或复用 `apiClient.get('/auth/me')`）；`tokenStorage`
- Produces: `MeResponse` 类型（字段同 `/auth/me`）；`apiAuthService.me()`；`mockAuthService.me()`（超管 + `["*"]`）；`logout()` 同时清理 `access_token` 与 `user`

- [ ] **Step 1:** 在 `app/src/services/api/auth.ts` 定义并导出 `MeRole`、`MeResponse` 类型（字段名保持后端 snake_case：`is_active`、`is_superuser`、`roles{id,code,name}`、`permissions`），新增 `me()` 方法调用 `GET /auth/me`：复用 `apiClient.get('/auth/me')`（推荐）或等价实现，确保 HTTP 200 + 业务码 401 时抛出 `ApiError{code: 401}`、网络/500 错误抛出非 401 错误；请求头注入 `Authorization: Bearer <token>`；401 的全局清缓存/单次跳转由 `apiClient` 负责，`AuthContext` 仅清理内存状态，避免双重重定向。
- [ ] **Step 2:** 在 `app/src/services/mock/auth.ts` 新增 `me()`：返回 Mock 管理员用户（`id: 1`、`username` 取自当前登录缓存或 `admin`、`email`、`is_active: true`、`is_superuser: true`、`roles: [{id:1, code:'admin', name:'管理员'}]`、`permissions: ['*']`）。
- [ ] **Step 3:** 更新 `app/src/services/auth.ts` 导出类型；确认 `apiAuthService.logout` 与 `mockAuthService.logout` 清理 `access_token` 与 `user`。
- [ ] **Step 4:** 运行 `cd app && npm run lint` 与 `cd app && npm run build`，确认通过。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 5: 登录页接入认证上下文与登录态生命周期

**Files:**
- Modify: `app/src/pages/Login.tsx`、`app/src/layouts/DashboardLayout.tsx`（退出逻辑与用户区数据来源，菜单过滤由前端权限控制模块任务完成）
- Consume: `app/src/contexts/AuthContext.tsx`（由 `前端权限控制模块-plan.md` 的 Task 提供）；`app/src/components/AuthGuard.tsx`

**Interfaces:**
- Consumes: `useAuth()` 的 `refreshUser()`、`logout()`、`user`、`loading`
- Produces: 登录成功后先 `refreshUser()` 再跳转；来源路径回跳；退出清理登录态；侧边栏展示真实用户信息

- [ ] **Step 1:** 修改 `Login.tsx`：提交成功后等待 `authService.login` 返回 token，再调用 `refreshUser()`（内部请求 `/auth/me`），成功后 `navigate(from, { replace: true })`（`from` 取 `location.state?.from` 的 `pathname + search`，无则 `/`）；`/auth/me` 失败时按 401 处理并显示错误；登录失败刷新验证码。
- [ ] **Step 2:** 修改 `Login.tsx`：已登录且存在有效 `user` 时直接跳转 `/`（或来源页）；登录中/加载用户信息期间展示加载态，避免重复提交。
- [ ] **Step 3:** 修改 `DashboardLayout.tsx` 用户区：使用 `useAuth()` 的 `user` 显示用户名/邮箱与头像首字母；退出登录调用 `logout()`（清 token 与用户缓存并跳 `/login`）。
- [ ] **Step 4:** 手工验证（Mock 模式 + 真实后端模式）：AC-14 未登录访问受保护页跳 `/login` 且登录后回跳；AC-15 登录后先加载用户信息再进入页面且侧边栏显示当前用户；AC-16 刷新页面恢复上下文且不闪现受保护内容；AC-21 401 清登录态跳登录；AC-22 退出登录后再次访问被拦截。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过。
- [ ] **Step 6:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 6: 登录页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/auth/login.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v*.html`（视觉变量参考）、`app/src/pages/Login.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.4 页面规范
- Produces: 可离线打开的登录页 HTML+CSS+JS 静态原型（覆盖 3.2 中 6 种状态）

- [ ] **Step 1:** 按 3.3 线框创建设计原型：Logo/标题区、登录卡片、用户名/密码/验证码输入、验证码图片区与刷新按钮、错误提示条、登录按钮、版权信息。
- [ ] **Step 2:** 用原生 JavaScript 实现状态演示：验证码随机 4 位生成与点击刷新、空值校验提示、模拟登录失败（按 10001/10002/10003/10004 切换文案）、“登录中...”与“正在加载用户权限...”过渡态；不发起网络请求。
- [ ] **Step 3:** 在浏览器直接打开原型，逐项核对 3.2 的 6 种状态与 3.4 交互表；确认无控制台错误、PC 1280×720 及以上布局正常。
- [ ] **Step 4:** 记录原型评审意见并修订；原型文件仅作为设计参考，不引入构建依赖。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 7: 认证模块验收与回归

**Files:**
- Test: 运行 `test/` 全量 + 手工验收清单
- Read: `docs/prd/PROJECT_SPEC_V2.md` 第 10 章

**Interfaces:**
- Consumes: Task 1～6 产物
- Produces: AC-02、AC-03、AC-08、AC-09、AC-14、AC-15、AC-16、AC-21、AC-22、AC-23 的认证部分验收记录

- [ ] **Step 1:** 运行 `pytest -v`，确认认证相关测试与既有测试全部通过。
- [ ] **Step 2:** 真实后端模式验证：使用 `admin/123456` 登录 → `/auth/me` 返回超管与 `["*"]`；使用 `operator/123456` 登录 → `/auth/me` 返回 `operator` 角色与权限码；禁用用户与过期 token 返回 401。
- [ ] **Step 3:** Mock 模式验证：`VITE_USE_MOCK=true` 启动前端，登录后 Mock 认证上下文为超管，各既有页面正常打开（AC-23）。
- [ ] **Step 4:** 按 Task 1～6 的验收点记录结果，遗留问题登记到第 7 章风险表。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 关联测试/验证 |
|------|--------|---------|--------------|
| AC-02 | 白名单接口未登录可访问 | `GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login` 正常返回；其他 `/api/v1/**` 返回业务码 401 | Task 3 |
| AC-03 | 登录后调用 `/auth/me` | 返回用户信息、角色列表、去重权限码集合；超管 `["*"]`；不返回 `hashed_password` | Task 2 |
| AC-08 | 禁用账号持有效 token | 请求返回业务码 401 | Task 2/3 |
| AC-09 | token 过期/伪造 | 请求返回业务码 401 | Task 2/3 |
| AC-14 | 未登录访问受保护页面 | 跳转 `/login` 并记录来源路径；登录后回跳原页面 | Task 5 手工验证 |
| AC-15 | 登录成功 | 先加载 `/auth/me` 再进入页面；侧边栏显示当前用户信息 | Task 5 手工验证 |
| AC-16 | 刷新页面 | 重新拉取 `/auth/me` 恢复上下文；加载期间不闪现受保护内容 | Task 5 手工验证 |
| AC-21 | 业务码 401 | 清除本地登录态并跳转 `/login`；并发 401 不重复跳转 | Task 5 手工验证（客户端逻辑由前端权限控制模块实现） |
| AC-22 | 退出登录 | 清除本地 token 与用户缓存并跳转 `/login`；再次访问受保护页被拦截 | Task 5 手工验证 |
| AC-23 | Mock 模式 | Mock 超管身份正常进入既有页面 | Task 7 手工验证 |

补充验收：
- 登录错误码 `10001`（验证码不存在/过期/错误）、`10002`（用户不存在）、`10003`（密码错误）、`10004`（用户已被禁用）与 PRD 5.1 一致。
- 服务端日志不包含 token、验证码明文与密码哈希。
- JWT 密钥来自环境变量配置；HS256 与 30 分钟有效期保持。

---

## 7. 风险与待确认项

| 编号 | 事项 | 现状/影响 | 处理建议 |
|------|------|----------|---------|
| AUTH-R-01 | 当前 `CaptchaService.verify_captcha` 对验证码错误返回业务码 `10002`，与 PRD 5.1（验证码错误 `10001`）及登录“用户不存在 `10002`”冲突 | 前端错误提示可能错乱，测试断言与 PRD 不一致 | 实施 Task 1 统一为 `10001`；若产品坚持沿用旧码，需在 PRD 修订记录中确认 |
| AUTH-R-02 | 当前 `src/utils/jwt_utils.py` 硬编码 `SECRET_KEY`，违反 PRD 5.4“JWT 密钥从环境变量读取” | 安全隐患；轮换密钥需改代码 | 实施 Task 1 改为必填配置项 `JWT_SECRET_KEY`（无默认值，缺失即报错提示配置 `.env`）；`.env` 由本地生成随机密钥且已被 `.gitignore` 忽略；`.env.example` 仅放占位符；测试通过环境变量注入测试密钥 |
| AUTH-R-03 | 当前 `deps.py`、`auth/service.py`、`captcha/service.py` 存在 token/验证码明文打印 | 日志泄露凭据 | 实施 Task 1 清理明文输出，仅保留必要审计字段 |
| AUTH-R-04 | 当前 `oauth2_scheme` 在 token 缺失时由 FastAPI 返回 HTTP 401，与 PRD 4.5/AC-01 的“HTTP 200 + 业务码 401”不一致 | 若不改造将无法通过 AC-01；测试断言口径不统一 | 实施 Task 1 将 `oauth2_scheme` 改为 `auto_error=False`，由 `get_current_user` 对缺失/格式错误 token 统一抛 `BizException(code=401)`，输出 HTTP 200 + 业务码 401；测试统一断言 HTTP 200 + `code == 401`，不再接受 HTTP 401 作为通过条件 |
| AUTH-R-05 | 登录成功后的 `/auth/me` 失败处理 | 可能停留在登录页或出现半登录态 | Task 5 明确：`/auth/me` 失败按 401 清理本地 token 并提示错误，不进入系统 |
| AUTH-R-06 | 并发多个 401 的跳转去重实现位置 | 与前端权限控制模块共享 `api/client.ts` | 由 `前端权限控制模块-plan.md` 统一实现单例跳转标记；本模块仅消费 |
| AUTH-R-07 | 旧数据库中 `admin` 用户可能未关联 `admin` 角色 | 超管通过 `is_superuser` 仍放行；`/auth/me` 的 `roles` 可能为空数组 | `权限模块-plan.md` 的 `init_data.py` 幂等修正；`/auth/me` 不因 roles 为空报错 |
| AUTH-R-08 | 示例原型与真实登录页的验证码呈现差异（Mock 显示字符 vs 真实图片） | 仅影响 Mock 演示 | 原型中同时标注两种验证码形态；真实页面沿用现有逻辑 |
