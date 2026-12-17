# 前端权限控制模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 前端权限体系（CHG-04～CHG-07）：建立全局认证上下文（AuthContext）、统一的权限判断 Hook 与组件、扩展路由守卫与 `/403` 页面、更新 `apiClient` 的 401/403 业务码处理、按权限过滤侧边栏菜单，并配合各业务模块完成按钮/操作级权限接入，使前端菜单—路由—按钮与后端接口权限保持一致。

**Architecture:** 在 React 19 + TypeScript + Vite 的现有前端中新增 `contexts/AuthContext.tsx`、`hooks/usePermission.ts`、`components/Permission.tsx`、`pages/Forbidden.tsx`；改造 `App.tsx`（Provider 包裹、`/403` 路由、受保护路由声明 `requiredPermission`）、`components/AuthGuard.tsx`（登录态 + 页面权限 + 加载态）、`layouts/DashboardLayout.tsx`（菜单过滤 + 用户区读取上下文）、`services/api/client.ts`（业务码 401/403 区分与错误对象增强）。权限数据唯一来源为 `GET /api/v1/auth/me`；权限匹配规则（超管/`*`、精确、模块通配）与后端一致；前端权限控制仅用于体验优化，后端仍为最终裁决方。V2 不新增动态路由下发，采用“静态路由配置 + 权限码过滤”。

**Tech Stack:** React 19、TypeScript 5.9（`strict`、`noUnusedLocals`、`noUnusedParameters`）、Vite 7、React Router v7、Shadcn UI (Radix)、Tailwind CSS v4、Lucide React；静态原型原生 HTML + CSS + JavaScript；不引入新的状态管理库或测试运行器。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、5.2～5.4、7 章（7.1～7.6）、8.5、10.2、11.2、11.3；总体约定见 `docs/design/plans/总体架构-plan.md`；认证接口见 `docs/design/plans/认证模块-plan.md`；各页面按钮权限矩阵见各模块计划书。

---

## Global Constraints

- **认证上下文（PRD 7.1）**：`AuthContext` + `useAuth` 在 `AuthGuard` / `DashboardLayout` 外层提供，管理：`user`（来自 `/auth/me`）、`roles`、`permissions`（权限码集合）、`isSuperuser`、`loading`（是否正在校验/加载登录态）、`refreshUser()`、`logout()`。
- **权限匹配规则（PRD 7.2，与后端一致）**：
  1. 超级管理员（`isSuperuser = true` 或 `permissions` 含 `"*"`）→ `hasPermission(code)` 恒为 `true`；
  2. `permissions` 中存在与 `code` 完全相同的项 → `true`；
  3. `permissions` 中存在 `code` 所属模块的通配项 `<模块>:*`（`模块 = code` 第一个冒号之前的部分）→ `true`；
  4. 其他 → `false`。
- **权限判断工具（PRD 7.2）**：`usePermission()` 返回 `hasPermission(code: string): boolean` 与 `isSuperuser`；`<Permission code="agent:create">...</Permission>` 组件（可选 `fallback` 属性）无权限时不渲染子内容。
- **登录态加载（PRD 7.1）**：登录成功后先调用 `/auth/me` 加载权限信息再进入系统页面；刷新/重新进入时若有 token 先调用 `/auth/me` 校验并恢复上下文，加载期间展示加载态、不渲染受保护页面；`/auth/me` 返回 401 时清除 token 与用户信息并跳转 `/login`。
- **路由守卫（PRD 7.4）**：`AuthGuard` 扩展为同时判断登录态与页面所需权限：无 token/未认证 → `/login`（记录来源路径，登录后回跳）；已认证但无页面权限 → `/403`（不展示页面内容）；加载中 → 加载态展示。
- **`/403` 页面（PRD 7.4）**：展示“无权限访问”提示与“返回首页”操作；允许已登录用户访问。
- **API 客户端错误处理（PRD 7.3、CHG-07）**：
  - HTTP 401，或响应体 `code === 401` → 清除本地 token 与用户信息缓存；**单次**跳转 `/login`（并发多个 401 只跳转一次，防重复跳转/循环）；抛出带 `code = 401` 的认证错误。
  - HTTP 403，或响应体 `code === 403` → **不清除 token、不退出登录**；抛出带 `code = 403` 的错误对象，由页面/全局提示“无权限执行该操作”。
  - 其他 HTTP 错误保持现有处理：抛出错误。
  - 其他业务码（`code !== 200` 且存在）保持现有处理：抛出带后端 `message` 的错误。
  - 错误对象必须保留业务 `code`（`ApiError{code, message, status?}`）。
- **菜单级权限（PRD 7.5）**：侧边栏一级菜单与“系统管理”子菜单按权限表过滤；“系统管理”分组仅当至少一个子菜单项对当前用户可见时才显示，全部不可见时隐藏整个分组；菜单隐藏不等于拦截，直接输入 URL 由路由守卫与后端接口校验兜底；权限变更后前端在下次刷新/重新登录拉取 `/auth/me` 时更新菜单。
- **按钮级权限（PRD 7.6）**：各页面使用统一 `Permission` 组件/`usePermission` 控制操作入口，无权限时隐藏（不渲染），有权限保持 V1 行为；隐藏入口不得导致页面报错或布局异常；仅查看权限用户可正常浏览列表/详情；任何前端隐藏不能替代后端接口校验。
- **跨模块 403 提示（PRD 6.2）**：关联数据加载失败（403）应提示无权限（如“无权限执行该操作（缺少 XX 查看权限）”），不得视为空列表。
- **Mock 模式（PRD 7.1、AC-23）**：Mock 模式下提供等价 Mock 认证上下文数据（超管 `is_superuser: true`、`permissions: ["*"]`、`roles: [{id:1, code:"admin", name:"管理员"}]`），保证既有页面正常打开；Mock 模式不验证细粒度权限。
- **缓存清理**：退出登录、401、`/auth/me` 失败时清除 `localStorage` 中的 `access_token` 与 `user` 缓存（以及任何认证上下文内存状态）；403 不清理。
- **质量门禁**：`cd app && npm run lint`、`cd app && npm run build` 必须通过；TypeScript 严格模式无未使用变量/参数；不引入新依赖（不引入 Zustand/React Query/测试框架）。
- **不修改后端接口契约与业务逻辑**：前端只消费既有接口与 `/auth/me`；不改变各页面成功路径的数据字段（保持 snake_case）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL；不创建上述 `.tsx/.ts/.html` 文件。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **401/403 严格区分**：后端业务异常返回 HTTP 200 + 业务码；`apiClient` 必须先解析响应体再判断 `json.code`，不能只看 `res.ok`/HTTP 状态。业务码 403 时不得清 token、不得跳 `/login`；业务码 401（及 HTTP 401）时必须清 token、清用户缓存并跳 `/login`。
2. **并发 401 只跳一次**：同一时刻多个请求返回 401 时，跳转动作只发生一次；跳转锁在登录成功或页面重新进入 `/login` 后重置，避免后续正常登录后被旧锁影响；避免 401 → `/login` → 自动请求 → 401 的循环。
3. **`/auth/me` 加载期间不闪内容**：刷新页面或首次进入时 `loading = true`，`AuthGuard` 渲染加载态且不渲染 `Outlet`/子页面；`/auth/me` 成功后恢复上下文再渲染；`/auth/me` 401 时清登录态跳 `/login`；网络/500 失败时展示“加载失败 + 重试”，保留 token 不误跳登录。
4. **通配权限匹配边界**：`hasPermission("agent:create")` 在 `permissions` 含 `agent:*` 时为 `true`；`agent:*` 不得匹配 `agentx:list`、`agent`、`model:list`；`permissions` 含 `"*"` 或 `isSuperuser=true` 时恒为 `true`；空/非法 `code` 返回 `false`（与后端 fail-closed 一致）。
5. **路由权限映射完整性**：PRD 7.4 列出的全部受保护路由都必须声明正确 `requiredPermission`（含 `/agents/:id/edit` → `agent:update`、`/models/:id/test` → `model:list`、`/knowledge/:id/test` → `knowledge:list`、`/system/users` → `user:list` 等）；无权限直接输入 URL 必须进入 `/403`，不能闪现页面内容或渲染空壳。
6. **菜单过滤与分组显示**：一级菜单按 7.5 权限表过滤；“系统管理”分组按“至少一个子项可见才显示”规则计算。按 PRD 7.5，API 密钥/审计日志/告警规则/系统配置 4 个子项为“仅登录”，因此对任何已登录用户至少这 4 项可见，系统管理分组保持显示；仅有 `agent:list` 等无系统管理权限的用户只是看不到“用户管理/角色管理/权限管理”子项（不是隐藏整个分组）。菜单不显示的子项直接访问 URL 仍被守卫拦截。
7. **按钮隐藏后的页面稳定性**：仅有列表查看权限时，表格操作列/顶部新增按钮隐藏后不出现空列错位、JS 报错或未使用变量导致 `tsc` 失败；只读用户能正常查看列表/详情；写操作直接调接口仍 403。
8. **`/403` 页面可达性与退出**：已登录用户无页面权限可进入 `/403`；`/403` 页面提供“返回首页”回到 `/`；未登录用户访问 `/403` 仍应被 `AuthGuard` 重定向 `/login`（仅登录）。
9. **Mock 模式与真实后端切换**：`VITE_USE_MOCK=true` 时 Mock `authService.me()` 返回超管与 `["*"]`，`AuthContext` 正常初始化，既有页面可打开；真实后端下登录/刷新/退出/401/403 全链路按 PRD 行为；不因模式切换出现 `me()` 不存在或类型错误。
10. **来源路径回跳**：未登录访问受保护页面跳 `/login`，登录成功后回到原目标页（含查询参数），而不是总是回工作台；无效或指向 `/login` 的来源路径回退到 `/`。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 认证上下文 | 全局管理 `user`/`roles`/`permissions`/`isSuperuser`/`loading`、`refreshUser`、`logout`；应用启动有 token 时调用 `/auth/me` 恢复 |
| 权限判断 | `usePermission()` Hook、`<Permission>` 组件；超管/`*`、精确、模块通配规则 |
| 路由守卫 | `AuthGuard` 支持 `requiredPermission`；认证加载态；无权限跳 `/403`；来源路径记录 |
| 403 页面 | `/403` 无权限页（“无权限访问”+“返回首页”）；允许已登录用户访问 |
| 错误处理 | `api/client.ts` 保留业务 `code`；401 清登录态并单次跳转；403 不清 token 并提示 |
| 菜单过滤 | 侧边栏一级菜单/系统管理子菜单按 7.5 权限表过滤；分组按可见性显隐 |
| 用户区 | 侧边栏用户区显示 `/auth/me` 的用户名/邮箱/头像首字母（替代硬编码） |
| 按钮接入 | 提供统一组件/Hook，协调各业务页面按 7.6 矩阵接入按钮权限 |
| 静态原型 | `docs/design/prototypes/common/forbidden.html`、`docs/design/prototypes/common/layout-permission-states.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| AuthContext、usePermission、Permission、AuthGuard、Forbidden 页 | 刷新 token、服务端 token 黑名单、强制下线、多端互斥 |
| `api/client.ts` 401/403 业务码处理与 `ApiError` | 动态路由后端下发、按钮“禁用态”替代隐藏 |
| `App.tsx` 路由权限声明、Provider 包裹、`/403` 路由 | 各业务页面业务逻辑改动（仅按钮权限接入与 403 提示） |
| `DashboardLayout` 菜单过滤与用户区展示 | 新增业务页面/路由（保持现有路由表） |
| 各业务页面按钮权限接入指导与 7.6 矩阵落地检查 | Mock 模式细粒度权限验证（Mock 恒为超管） |
| 静态原型（403、权限视角对照）与手工验收清单 | 引入新依赖/测试运行器 |

### 1.3 现有基线

| 位置 | 现状 | 问题 |
|------|------|------|
| `app/src/App.tsx` | `BrowserRouter` + `Routes`；`/login` 独立；其余路由由 `AuthGuard` 包裹（未传权限）；无 `/403` 路由 | 无权限判断、无 AuthProvider |
| `app/src/components/AuthGuard.tsx` | 仅判断 `authService.isLoggedIn()`（localStorage token 是否存在），无则 `<Navigate to="/login" state={{ from: location }} replace />` | 不校验 token 有效性、不加载用户/权限、不处理页面权限与加载态 |
| `app/src/services/api/client.ts` | 注入 `Authorization: Bearer <token>`；仅 `res.status === 401` 时清 token 并 `window.location.href = '/login'`；业务码仅判断 `json.code !== 200 && !== 0` 抛 `Error` | 业务码 401 不跳转；业务码 403 与普通错误无法区分；并发 401 会多次跳转；错误对象无 `code` |
| `app/src/services/api/auth.ts`、`mock/auth.ts`、`auth.ts` | 有 `getCaptcha`/`login`/`logout`/`isLoggedIn`；无 `me()` | 无法获取角色/权限 |
| `app/src/pages/Login.tsx` | 登录成功直接 `navigate('/')`；已登录访问 `/login` 直接跳 `/` | 不加载 `/auth/me`，不回跳来源路径 |
| `app/src/layouts/DashboardLayout.tsx` | 菜单硬编码 8 个一级菜单 + 系统管理 7 个子项；用户区硬编码“管理员 / admin@example.com”；退出调用 `authService.logout()` 后跳 `/login` | 菜单不按权限过滤；用户信息不来自认证上下文 |
| `app/src/contexts/`、`app/src/hooks/usePermission.ts`、`app/src/components/Permission.tsx`、`app/src/pages/Forbidden.tsx` | 不存在 | 需新建 |
| `app/src/pages/` 各业务页面 | 操作按钮固定展示，无权限控制；错误多为 `console.error`/`alert`/`confirm` | 需按模块计划书接入权限与 403 提示 |
| `docs/design/prototypes/` | 目录不存在 | 需按各模块计划书创建静态原型 |

---

## 2. 架构设计

### 2.1 前端认证与权限架构图

```
┌─────────────────────────────────────────────────────────────────────┐
│                         App.tsx                                      │
│  <BrowserRouter>                                                     │
│    <AuthProvider>                       ← AuthContext（全局状态）     │
│      <Routes>                                                        │
│        /login              → Login（公开）                            │
│        /403                → AuthGuard(仅登录) → Forbidden            │
│        /*                  → AuthGuard(requiredPermission)            │
│                                 → DashboardLayout（菜单过滤/用户区）   │
│                                     → Outlet → 各业务页面             │
│      </Routes>                                                       │
│    </AuthProvider>                                                   │
│  </BrowserRouter>                                                    │
└─────────────────────────────────────────────────────────────────────┘

<AuthProvider> 状态与行为
  ├─ 初始化：tokenStorage.get() 存在 → loading=true → authService.me() → 写入 user/roles/permissions/isSuperuser
  │           无 token → loading=false，user=null
  ├─ refreshUser()：调用 authService.me()；401 → 清缓存；成功 → 更新上下文
  ├─ logout()：authService.logout()（清 token+user 缓存）→ 清空上下文 → 跳 /login
  └─ 导出 useAuth()：{ user, roles, permissions, isSuperuser, loading, refreshUser, logout }

usePermission() / <Permission code>
  ├─ 读取 AuthContext 的 isSuperuser / permissions
  ├─ 规则：超管或 permissions 含 "*" → true；精确匹配 → true；模块通配 `<module>:*` → true；否则 false
  └─ <Permission code="...">：false 时不渲染 children（可渲染 fallback）

api/client.ts（与 AuthContext 解耦，基于 localStorage + 事件）
  ├─ 请求：注入 Authorization: Bearer <token>（FormData 不设置 Content-Type）
  ├─ 响应处理：
  │   HTTP 401 或 json.code === 401 → 清 token/user 缓存 → 单次跳 /login（记录来源）→ 抛 ApiError(401)
  │   HTTP 403 或 json.code === 403 → 不清 token → 抛 ApiError(403, "无权限执行该操作")
  │   其他 HTTP 错误 → 抛 ApiError(status, message)
  │   其他业务码 ≠ 200/0 → 抛 ApiError(code, message)
  │   成功 → 返回 json.data（解包）
  └─ 错误对象：ApiError { code: number; message: string; status?: number }
```

### 2.2 文件清单与职责

| 文件/位置 | 职责 | 变更类型 |
|-----------|------|---------|
| `app/src/contexts/AuthContext.tsx` | 认证上下文 Provider 与 `useAuth`；启动恢复 `/auth/me`；`refreshUser`/`logout`；`loading` 状态；Mock/API 由 `authService` 自动切换 | 新建 |
| `app/src/hooks/usePermission.ts` | 封装 `hasPermission(code)` 与 `isSuperuser`；匹配规则单一实现；供菜单/路由/按钮复用 | 新建 |
| `app/src/components/Permission.tsx` | 内容级权限包装组件：`code` 必填、`children`、可选 `fallback`；无权限不渲染子内容 | 新建 |
| `app/src/pages/Forbidden.tsx` | `/403` 无权限页：锁形图标、标题“无权限访问”、说明文案、“返回首页”按钮 | 新建 |
| `app/src/components/AuthGuard.tsx` | 接收 `children` 与可选 `requiredPermission`；`loading` 时加载态；未认证跳 `/login`（携带来源路径）；已认证无权限跳 `/403`；均通过渲染 children | 修改 |
| `app/src/App.tsx` | 外层包裹 `AuthProvider`；新增 `/403` 路由；为全部受保护路由声明 `requiredPermission`（见 2.4） | 修改 |
| `app/src/layouts/DashboardLayout.tsx` | 一级菜单/系统管理子菜单按 `hasPermission` 过滤；系统管理分组按可见子项决定显隐；用户区读取 `useAuth().user`；退出调用 `logout()` | 修改 |
| `app/src/pages/Login.tsx` | 登录成功后等待 `refreshUser()` 完成再跳转来源路径或 `/`；已登录且上下文就绪时跳转；加载态 | 修改（与认证模块计划书协同） |
| `app/src/services/api/client.ts` | `ApiError` 类型/类；401/403 业务码与 HTTP 状态处理；并发 401 单次跳转；错误对象保留 `code` | 修改 |
| `app/src/services/api/auth.ts`、`mock/auth.ts`、`auth.ts` | 新增 `me()`（认证模块 Task 4 负责实现细节；本模块消费并定义 `MeResponse` 结构） | 修改（认证模块） |
| `app/src/pages/` 各业务页面 | 按 7.6 矩阵使用 `Permission`/`usePermission` 与 403 提示（见 2.6 与各模块计划书） | 修改 |
| `docs/design/prototypes/common/forbidden.html` | 403 页面静态原型 | 新建（实施阶段） |
| `docs/design/prototypes/common/layout-permission-states.html` | 管理员/运营人员/只读视角下的菜单与按钮权限对照原型 | 新建（实施阶段） |

### 2.3 核心接口与数据结构约定（实施阶段，非代码）

| 名称 | 结构/签名 | 说明 |
|------|----------|------|
| `MeResponse` | `{ id: number; username: string; email: string; is_active: boolean; is_superuser: boolean; roles: MeRole[]; permissions: string[] }`；`MeRole = { id: number; code: string; name: string }` | 与后端 `GET /auth/me` 一致，字段保持 snake_case |
| `AuthContextValue` | `{ user: MeResponse \| null; roles: MeRole[]; permissions: string[]; isSuperuser: boolean; loading: boolean; initError: string \| null; refreshUser: () => Promise<void>; logout: () => void }` | `permissions` 可为数组或 Set；`isSuperuser = user?.is_superuser === true \|\| permissions.includes("*")`；`initError` 记录 `/auth/me` 初始化时的非 401 错误（网络/500），供 `AuthGuard` 展示“加载失败 + 重试” |
| `useAuth()` | 返回 `AuthContextValue`；在 Provider 外调用抛出明确错误 | 仅供认证/权限层与页面消费 |
| `usePermission()` | 返回 `{ hasPermission: (code: string) => boolean; isSuperuser: boolean }` | 内部调用 `useAuth`；匹配规则见 Global Constraints |
| `Permission` 组件 | 属性：`code: string`（必填）、`children: React.ReactNode`、`fallback?: React.ReactNode` | `hasPermission(code)` 为 true 渲染 `children`，否则渲染 `fallback`（默认 `null`） |
| `AuthGuard` 属性 | `{ children: React.ReactNode; requiredPermission?: string }` | 不传 `requiredPermission` 表示仅登录 |
| `ApiError` | `{ code: number; message: string; status?: number }`（可由 `Error` 子类实现，保留 `instanceof Error` 兼容） | 调用方通过 `err instanceof ApiError` 或 `err.code` 区分 401/403 |
| 本地存储键 | `access_token`（JWT）、`user`（用户缓存）、`sessionStorage.login_redirect`（401/守卫记录的原路径，可选） | 401/退出时清除 `access_token`、`user` 与内存上下文；403 不清理 |

**`apiClient` 响应处理决策表（SHOULD 按此顺序）**：

1. 发送 fetch 请求（`Authorization` 注入；FormData 不设 `Content-Type`）。
2. 尝试解析 JSON（解析失败继续按 HTTP 状态处理）。
3. 若 `res.status === 401` 或 `json?.code === 401` → 进入 401 处理：清 `tokenStorage` 与 `localStorage.user`；若未处于“正在跳转登录”状态，记录当前路径到 `sessionStorage.login_redirect`（若当前不在 `/login`），`window.location.replace('/login')`；抛出 `ApiError(401, json?.message ?? '未登录或 token 已过期', 401)`。
4. 若 `res.status === 403` 或 `json?.code === 403` → 不清理任何本地状态；抛出 `ApiError(403, '无权限执行该操作' 或后端 message, 403)`。
5. 若 `!res.ok` → 抛出 `ApiError(res.status, json?.message ?? 'API Error: <status>', res.status)`。
6. 若 `json?.code !== undefined && json.code !== 200 && json.code !== 0` → 抛出 `ApiError(json.code, json.message || '请求失败')`。
7. 成功：返回 `json.data !== undefined ? json.data : json`。

- 并发 401 单次跳转：模块级布尔标记（如 `hasRedirectedToLogin`），首次触发跳转后置 true；登录成功时（`authService.login` 成功或 `AuthProvider` 初始化成功）重置为 false；跳转使用 `window.location.replace('/login')` 避免历史栈循环。
- `apiClient` 不直接依赖 React 上下文；`AuthProvider` 监听/读取本地缓存并在初始化时校验，保证 401 后刷新页面不残留旧上下文。

### 2.4 路由权限映射（PRD 7.4，完整表）

> `requiredPermission` 为 `undefined` 表示仅登录；`/login` 不包裹 `AuthGuard`；`/403` 包裹 `AuthGuard`（仅登录）。

| 路由 | 所需权限（`requiredPermission`） | 说明 |
|------|--------------------------------|------|
| `/login` | 公开（无 `AuthGuard`） | 登录页 |
| `/403` | 仅登录 | 无权限页 |
| `/`（工作台） | 仅登录 | 首页 |
| `/profile`、`/settings` | 仅登录 | 个人资料/设置 |
| `/agents`、`/agents/:id`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` | `agent:list` | Agent 查看类页面 |
| `/agents/create` | `agent:create` | 创建 Agent |
| `/agents/:id/edit` | `agent:update` | 编辑 Agent |
| `/models`、`/models/:id/test` | `model:list` | 模型查看/测试 |
| `/models/create` | `model:create` | 添加模型 |
| `/models/:id/edit` | `model:update` | 编辑模型 |
| `/models/providers` | `provider:list` | 供应商管理 |
| `/prompts`、`/prompts/:id/versions` | `prompt:list` | Prompt 列表/版本 |
| `/prompts/create` | `prompt:create` | 创建 Prompt |
| `/prompts/:id/edit` | `prompt:update` | 编辑 Prompt |
| `/knowledge`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test` | `knowledge:list` | 知识库查看/文档/分段/检索页 |
| `/knowledge/create` | `knowledge:create` | 创建知识库 |
| `/tools`、`/tools/:id` | `tool:list` | 工具查看/详情 |
| `/tools/create` | `tool:create` | 注册工具 |
| `/conversations`、`/conversations/:id` | 仅登录 | V2 无后端模块 |
| `/analytics`、`/analytics/costs`、`/analytics/evaluation` | 仅登录 | V2 无后端模块 |
| `/system/users` | `user:list` | 用户管理 |
| `/system/roles` | `role:list` | 角色管理 |
| `/system/permissions` | `permission:list` | 权限管理 |
| `/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` | 仅登录 | V2 无后端模块 |

> 说明：现有 `App.tsx` 中的通配路由 `*` 保持“页面开发中...”占位；不得因新增权限逻辑改变已存在路径。

**`AuthGuard` 行为顺序**：

1. 从 `useAuth()` 读取 `loading`、`user`、`initError`；若 `loading` 为 true → 渲染加载态（居中加载指示；不渲染 children）。
2. 若 `initError` 非空且 `user` 为空 → 渲染“加载失败”错误态 + “重试”按钮（调用 `refreshUser()`），**不清 token、不跳 `/login`、不渲染 children**。
3. 无 token 或 `user` 为空 → `<Navigate to="/login" state={{ from: location }} replace />`（未登录）。
4. 有 `requiredPermission` 且 `!hasPermission(requiredPermission)` → `<Navigate to="/403" replace />`（不展示页面内容）。
5. 否则渲染 `children`。

> 说明：`AuthGuard` 判断优先使用 `AuthContext` 的 `user`（来自 `/auth/me`），而不是仅看 `localStorage` token 是否存在；`authService.isLoggedIn()` 仅用于决定是否发起 `/auth/me`。若 `/auth/me` 返回 401，`AuthProvider` 清空用户并置 `loading=false`，`AuthGuard` 将导航到 `/login`；若 `/auth/me` 因网络/500 失败，则保留 token、记录 `initError` 并在 `AuthGuard` 展示“加载失败 + 重试”，不误跳登录页。

### 2.5 菜单权限映射（PRD 7.5）

| 菜单 | 所需权限 | 说明 |
|------|---------|------|
| 工作台（`/`） | 仅登录 | 始终显示（已登录） |
| Agent 管理（`/agents`） | `agent:list` | |
| 模型管理（`/models`） | `model:list` | 供应商页 `/models/providers` 由路由守卫按 `provider:list` 校验，不单独设菜单项 |
| Prompt 管理（`/prompts`） | `prompt:list` | |
| 知识库（`/knowledge`） | `knowledge:list` | |
| 工具管理（`/tools`） | `tool:list` | |
| 对话日志（`/conversations`） | 仅登录 | V2 无后端模块 |
| 数据统计（`/analytics`） | 仅登录 | V2 无后端模块 |
| 系统管理 → 用户管理（`/system/users`） | `user:list` | |
| 系统管理 → 角色管理（`/system/roles`） | `role:list` | |
| 系统管理 → 权限管理（`/system/permissions`） | `permission:list` | |
| 系统管理 → API 密钥（`/system/api-keys`） | 仅登录 | V2 无后端模块 |
| 系统管理 → 审计日志（`/system/audit`） | 仅登录 | V2 无后端模块 |
| 系统管理 → 告警规则（`/system/alerts`） | 仅登录 | V2 无后端模块 |
| 系统管理 → 系统配置（`/system/settings`） | 仅登录 | V2 无后端模块 |

**菜单过滤规则**：
- 一级菜单项声明 `permission?: string`（`undefined` 表示仅登录），渲染前经 `hasPermission` 过滤。
- 系统管理子菜单项同法过滤；过滤后 `visibleChildren.length === 0` 时不渲染“系统管理”分组标题与分组入口；否则仅渲染可见子项。
- 用户权限变更后，前端在下次刷新/重新登录拉取 `/auth/me` 时更新菜单（PRD R-07，V2 不做主动推送）。
- 菜单高亮/面包屑逻辑保持 V1；当前路由被隐藏菜单访问时由 `AuthGuard` 兜底。

### 2.6 按钮/操作级权限接入矩阵（PRD 7.6）

> 本表为跨模块验收总表；各页面实现细节见各模块计划书。统一使用 `Permission`/`usePermission`，无权限时隐藏（不渲染）。

| 页面 | 操作按钮 | 所需权限 |
|------|---------|---------|
| Agent 列表 | 新建 Agent | `agent:create` |
| Agent 列表/详情 | 编辑 / 删除 | `agent:update` / `agent:delete` |
| Agent 详情/版本/监控 | 启动、停止、发布、回滚 | `agent:operate` |
| 供应商页面（`/models/providers`） | 新建 / 编辑 / 删除 / 测试连接 | `provider:create` / `provider:update` / `provider:delete` / `provider:test` |
| 模型列表 | 添加模型 / 编辑 / 删除 | `model:create` / `model:update` / `model:delete` |
| Prompt 列表/详情（含编辑页/版本页） | 新建 / 编辑 / 删除 / 发布 / 回滚 | `prompt:create` / `prompt:update` / `prompt:delete` / `prompt:publish` |
| 知识库列表/详情 | 新建 / 编辑配置 / 删除 | `knowledge:create` / `knowledge:update` / `knowledge:delete` |
| 知识库文档页/详情文档 Tab | 上传文档 / 删除文档 / 重试 | `knowledge:document` |
| 知识库分段页/抽屉 | 编辑分段 / 删除分段 | `knowledge:segment` |
| 知识库测试页 | 执行检索测试 | `knowledge:test` |
| 工具列表/详情 | 注册 / 编辑 / 删除 / 启用、禁用 / 测试 | `tool:create` / `tool:update` / `tool:delete` / `tool:operate` / `tool:test` |
| 用户管理 | 创建用户 / 分配角色 / 删除用户 | `user:create` / `user:assign` / `user:delete` |
| 角色管理 | 创建角色 / 编辑 / 删除 / 分配权限 | `role:create` / `role:update` / `role:delete` / `role:assign` |
| 权限管理 | 创建权限 / 编辑 / 删除 | `permission:create` / `permission:update` / `permission:delete` |

**接入要求**：
- “无权限时隐藏”默认不渲染；如需保留占位可传 `fallback={null}`，但不得留下空白按钮/错位列。
- 列表页无任何行操作权限时隐藏操作列或对应单元格内容，表头/行结构保持稳定；卡片/按钮组隐藏后布局不塌陷。
- 仅查看权限用户可正常浏览列表/详情数据；所有写操作入口不可见。
- 任何前端隐藏均不能替代后端接口校验；越权直接调用接口必须返回 403（后端测试覆盖）。
- 关联数据加载 403（如分配角色加载角色列表、分配权限加载权限列表、模型创建加载供应商、Agent 创建加载模型/知识库/Prompt/工具）时显示无权限提示，不视为空列表（各模块计划书细化）。

### 2.7 认证状态机与交互时序

```
[启动/刷新]
  ├─ 无 token → loading=false，user=null → AuthGuard 跳 /login
  └─ 有 token → loading=true → authService.me()
        ├─ 成功(200) → 写入 user/roles/permissions/isSuperuser → loading=false → 渲染目标页
        ├─ 业务码/HTTP 401 → 清 token/user 缓存 → loading=false，user=null → AuthGuard 跳 /login（记录来源）
        └─ 其他错误（网络/500）→ 保留 token，loading=false，initError=错误信息，user=null → AuthGuard 渲染“加载失败 + 重试”（调用 refreshUser），不清 token、不跳 /login
[登录页]
  └─ 提交登录 → authService.login() 保存 token → refreshUser() 调 /auth/me
        ├─ 成功 → 跳转 location.state.from（或 sessionStorage.login_redirect）或 /
        └─ 失败(401) → 清 token、显示错误、刷新验证码；停留在 /login
[任意受保护请求]
  ├─ 401 → 清 token/user 缓存 → 单次跳 /login（并发 401 只跳一次）
  ├─ 403 → 保持登录态 → 页面/全局提示“无权限执行该操作”
  └─ 200 → 正常返回 data
[退出登录]
  └─ logout() → 清 token/user 缓存与内存上下文 → 跳 /login
```

**登录后回跳规则**：
- `AuthGuard` 未登录重定向时携带 `state.from = location`（pathname + search）。
- `apiClient` 因 401 强制跳转前，将当前 `pathname + search` 写入 `sessionStorage.login_redirect`（仅当不在 `/login`）。
- `Login.tsx` 登录成功后优先读取 `location.state?.from` 的 `pathname + search`，否则读取 `sessionStorage.login_redirect`（读取后清除），否则回 `/`；若来源为 `/login` 或非法路径则回 `/`。

---

## 3. UI 设计（页面设计）

### 3.1 页面/原型清单

| 原型文件 | 内容 | 说明 |
|----------|------|------|
| `docs/design/prototypes/common/forbidden.html` | `/403` 无权限页面（含已登录布局壳与独立布局两种展示、返回首页按钮） | 原生 HTML+CSS+JS，可离线打开 |
| `docs/design/prototypes/common/layout-permission-states.html` | 侧边栏 + 内容区权限视角对照：管理员 / 运营人员 / 只读（仅 `agent:list`）/ 自定义角色；演示菜单过滤、系统管理分组按“至少一个子项可见”规则显示（仅登录的 4 个扩展子项可见时分组保留，仅隐藏用户/角色/权限子项）、按钮隐藏、403 提示 | 使用纯前端数据与 JS 切换视角，不请求后端 |
| 各模块原型（`docs/design/prototypes/<module>/*.html`） | 各业务页面在管理员/只读等视角下的按钮显隐 | 见各模块计划书 |

### 3.2 403 无权限页设计

**布局线框**：

```
┌──────────────────────────────────────────────────────────────┐
│  [辰光 Agent 侧边栏（若保留主布局）]  │                          │
│                                     │   ┌────────────────┐   │
│  工作台                              │   │   [ 锁图标 ]    │   │
│  ...                                │   │                │   │
│                                     │   │  无权限访问     │   │
│                                     │   │                │   │
│                                     │   │ 您没有权限查看   │   │
│                                     │   │ 该页面，请联系   │   │
│                                     │   │ 管理员开通权限   │   │
│                                     │   │                │   │
│                                     │   │  [ 返回首页 ]   │   │
│                                     │   └────────────────┘   │
└──────────────────────────────────────────────────────────────┘
```

- **路由**：`/403`，由 `AuthGuard` 包裹（仅登录）；允许已登录用户访问（包括无任何业务权限的用户）。
- **元素**：锁形图标（Lucide `Lock` 或 `ShieldX`，尺寸约 48–64px，颜色 `#64748B` 或品牌色浅底圆形）；标题“无权限访问”；说明“您没有权限查看该页面，请联系管理员开通权限”；主按钮“返回首页”（跳转 `/`；使用主色 `#2563EB`）。
- **可选辅助**：“返回上一页”次按钮；“切换账号”/“退出登录”文字按钮（可选，调用 `logout()`）。
- **状态**：页面本身无数据请求；若用户无任何业务权限，`/` 工作台仍可访问（仅登录）。
- **布局**：在 `DashboardLayout` 内渲染（保留侧边栏/顶部面包屑）或独立居中布局均可；推荐保留 `DashboardLayout` 外壳以维持导航一致性，内容区居中展示 403 卡片。

### 3.3 权限视角对照原型（`layout-permission-states.html`）

需要展示以下视角（顶部切换按钮/下拉，原生 JS 切换）：

| 视角 | 模拟用户/权限 | 预期菜单 | 预期页面/按钮表现 |
|------|--------------|---------|------------------|
| 管理员 | `is_superuser: true`、`permissions: ["*"]` | 全部一级菜单 + 系统管理全部子项可见 | 页面按钮全部可见 |
| 运营人员 | `operator` 角色：业务 32 条权限（`provider`/`model`/`prompt`/`knowledge`/`tool`/`agent` 全量），无 `user:*`/`role:*`/`permission:*` | 工作台/Agent 管理/模型管理/Prompt 管理/知识库/工具管理/对话日志/数据统计可见；系统管理分组保持显示（因 4 个仅登录扩展子项可见），其中仅显示“API 密钥/审计日志/告警规则/系统配置”，隐藏“用户管理/角色管理/权限管理” | 业务页面按钮可见；`/system/users` 直接访问进入 `/403` |
| 只读（仅 `agent:list`） | `permissions: ["agent:list"]` | 工作台/Agent 管理/对话日志/数据统计/系统管理（仅登录子项）可见；模型/Prompt/知识库/工具隐藏；系统管理中的用户/角色/权限隐藏 | Agent 列表可看；无“新建/编辑/删除/启停/发布/回滚”按钮；直接访问 `/agents/create` 进入 `/403` |
| 自定义（通配 `agent:*`） | `permissions: ["agent:*"]` | Agent 管理可见；模型管理隐藏 | Agent 全部按钮可见；模型接口/页面无权限（AC-07 前端表现） |

> 说明：按 PRD 7.5，“系统管理 → API 密钥 / 审计日志 / 告警规则 / 系统配置”为“仅登录”，因此任何已登录用户都至少能看到这 4 个子项，系统管理分组对已登录用户通常可见；但若后续评审将扩展页隐藏，则“至少一个子项可见才显示分组”的规则必须保持。原型按 PRD 7.5 原样实现，并在注释中说明。

**内容区演示**：用 Agent 列表片段展示只读视角下表格操作列隐藏后的稳定布局；用 403 提示条（Toast）展示接口业务码 403 的提示样式；用加载遮罩展示 `auth/me` 校验中的加载态（不闪现内容）。

### 3.4 加载态与全局反馈

| 场景 | UI 表现 |
|------|---------|
| 应用启动/刷新校验 `/auth/me` | 全屏或内容区居中加载指示（旋转图标/骨架），不渲染 `DashboardLayout` 内容；文案可选“正在校验登录状态...” |
| 登录提交中 | 登录按钮禁用显示“登录中...”；验证码刷新中旋转 |
| 登录后拉取用户信息 | “正在加载用户权限...”加载态；成功后才跳转 |
| 业务码 403 | 页面内提示条/Toast：“无权限执行该操作”；保留当前数据与登录态；不跳 `/login` |
| 业务码 401 | 清理登录态并跳 `/login`；可显示“登录已失效，请重新登录”提示（可选） |
| 网络/500 错误 | 页面错误提示或空状态重试；不影响登录态（除非 401） |
| 菜单/按钮隐藏 | 直接不渲染，不保留禁用态；布局自然回流，无空白占位 |

---

## 4. 数据库设计

### 4.1 概念模型（类图）

> 本模块为前端模块，不拥有数据库表；以下类图为“前端认证与权限领域模型（内存/本地存储）”，用于表达概念模型与数据来源关系。

```mermaid
classDiagram
    class AuthContextState {
        +MeResponse user
        +list~MeRole~ roles
        +list~string~ permissions
        +bool isSuperuser
        +bool loading
        +refreshUser() void
        +logout() void
    }
    class MeResponse {
        +int id
        +string username
        +string email
        +bool is_active
        +bool is_superuser
        +list~MeRole~ roles
        +list~string~ permissions
    }
    class MeRole {
        +int id
        +string code
        +string name
    }
    class PermissionChecker {
        +hasPermission(code) bool
        +isSuperuser() bool
        +matchExact(code) bool
        +matchWildcard(code) bool
    }
    class RouteGuardRule {
        +string routePattern
        +string requiredPermission
        +bool loginOnly
    }
    class ApiError {
        +int code
        +string message
        +int status
    }
    class BrowserStorage {
        +string access_token
        +string user
        +string login_redirect
    }

    AuthContextState "1" --> "0..1" MeResponse : user
    MeResponse "1" --> "*" MeRole : roles
    PermissionChecker ..> AuthContextState : 读取 permissions/isSuperuser
    RouteGuardRule ..> PermissionChecker : 使用
    AuthContextState ..> BrowserStorage : 读取/清理 token 与缓存
    AuthContextState ..> ApiError : 401/403 处理
```

> 说明：`BrowserStorage` 为浏览器存储概念对象；`access_token` 与 `user` 存储于 `localStorage`，`login_redirect` 存储于 `sessionStorage`；均为非持久化数据库对象。

### 4.2 物理模型（ER 模型）

> 前端权限数据来自后端 `/auth/me`，只读依赖以下 RBAC 表；V2 无前端持久化表、无数据库结构变更。

```mermaid
erDiagram
    USERS {
        bigint id PK "用户ID"
        varchar(50) username "用户名"
        varchar(100) email "邮箱"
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

### 4.3 数据来源与本地存储字典

| 数据项 | 来源/存储 | 字段/示例 | 生命周期 |
|--------|----------|-----------|---------|
| 当前用户信息 | `GET /api/v1/auth/me` → `data` | `id`、`username`、`email`、`is_active`、`is_superuser`、`roles[{id,code,name}]`、`permissions[]` | 启动/登录时刷新；401/退出时清除 |
| 权限码集合 | `MeResponse.permissions` | `["*"]`（超管）或去重权限码（可含 `agent:*`） | 同上；V2 不做本地持久化权限缓存（可仅在内存） |
| 访问令牌 | `localStorage["access_token"]` | JWT 字符串 | 登录写入；401/退出清除 |
| 用户缓存 | `localStorage["user"]` | 用户对象 JSON（Mock 登录写入；真实模式由上下文维护） | 登录写入；401/退出清除 |
| 回跳路径 | `sessionStorage["login_redirect"]` | `pathname + search` | 401/守卫记录；登录成功读取后清除 |
| 角色列表 | `MeResponse.roles` | `[{id, code, name}]` | 与用户信息同生命周期 |

### 4.4 V2 数据库变更说明

- **无数据库变更**：不新增表、不修改表结构、无需 Alembic 迁移。
- 前端不直接访问数据库；所有权限数据来自 `/auth/me`，持久化仅使用浏览器 `localStorage`/`sessionStorage`（非数据库）。

---

## 5. 实施计划（任务拆分）

### Task 1: `apiClient` 错误处理与 `ApiError`

**Files:**
- Modify: `app/src/services/api/client.ts`
- Test: 手工验证（构建 + 浏览器/控制台模拟；不引入测试框架）

**Interfaces:**
- Consumes: `tokenStorage`（`access_token`）、`localStorage.user`
- Produces: `ApiError` 类型（`code`、`message`、`status?`）；`apiClient.get/post/put/delete` 错误语义；并发 401 单次跳转；403 不清登录态

- [ ] **Step 1:** 定义 `ApiError`（继承 `Error` 或等价实现，保留 `code`/`message`/`status`），并在响应处理中按 2.3 节决策表实现：
  - HTTP 401 或 `json.code === 401`：清除 `access_token` 与 `localStorage.user`；记录来源到 `sessionStorage.login_redirect`；单次 `window.location.replace('/login')`；抛 `ApiError(401, ...)`。
  - HTTP 403 或 `json.code === 403`：不清理 token/user；抛 `ApiError(403, '无权限执行该操作' 或后端 message, 403)`。
  - 其他 HTTP 错误与其他非 200 业务码保持现有抛出行为并保留 `code`/`status`。
  - 成功返回 `json.data`（保持现有自动解包行为；FormData 处理保持）。
- [ ] **Step 2:** 实现并发 401 防重入：模块级跳转标记；首次 401 才跳转；提供重置时机（登录成功/初始化成功时）以便下次会话可再次跳转；验证 2 个并发请求同时 401 只产生一次位置跳转。
- [ ] **Step 3:** 手工验证：
  - 使用浏览器控制台/临时页面模拟 401 业务码（HTTP 200 + `{code:401}`）→ 清 token、跳 `/login`；
  - 模拟 403 业务码（HTTP 200 + `{code:403}`）→ token 保留、无跳转、错误对象 `code === 403`；
  - 模拟 HTTP 401/403 → 行为一致；
  - 成功响应解包与 FormData 上传不受影响。
- [ ] **Step 4:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: `usePermission` 与 `<Permission>` 组件

**Files:**
- Create: `app/src/hooks/usePermission.ts`、`app/src/components/Permission.tsx`
- Consumes: `useAuth`（Task 3 提供；本任务可先按约定的上下文接口实现，联调后验证）
- Test: 手工验证 + 构建

**Interfaces:**
- Consumes: `AuthContextValue.permissions`、`isSuperuser`
- Produces: `usePermission(): { hasPermission(code: string): boolean; isSuperuser: boolean }`；`Permission` 组件（`code`、`children`、`fallback?`）

- [ ] **Step 1:** 实现 `hasPermission(code)` 纯逻辑（可与 Hook 同文件）：`isSuperuser` 或 `permissions.includes('*')` → true；精确匹配 → true；按第一个冒号取模块，检查 `<module>:*` → true；空/非字符串 → false；其他 → false。
- [ ] **Step 2:** 实现 `usePermission()` Hook：从 `useAuth()` 读取 `permissions` 与 `isSuperuser`（或 `permissions.includes('*')`），返回 `{ hasPermission, isSuperuser }`。
- [ ] **Step 3:** 实现 `Permission` 组件：`code` 字符串、`children` ReactNode、`fallback` 可选；`hasPermission(code)` 为 true 渲染 children，否则渲染 fallback（默认 null）。
- [ ] **Step 4:** 手工验证规则边界：`agent:*` 匹配 `agent:create`、不匹配 `agentx:list`/`model:list`/`agent`；`"*"` 与 `isSuperuser` 恒 true；空字符串 false；组件在无权限时不渲染子内容且不报错。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: `AuthContext` 认证上下文

**Files:**
- Create: `app/src/contexts/AuthContext.tsx`
- Consumes: `authService.me()`、`authService.logout()`（认证模块 Task 4）、`tokenStorage`
- Test: 手工验证（真实后端 + Mock）

**Interfaces:**
- Consumes: `MeResponse`（`api/auth.ts` 导出）、`tokenStorage`
- Produces: `AuthProvider`；`useAuth()` → `{ user, roles, permissions, isSuperuser, loading, initError, refreshUser, logout }`

- [ ] **Step 1:** 实现 `AuthProvider`：初始化时若 `tokenStorage.get()` 存在则 `loading=true` 并调用 `authService.me()`；成功写入 `user`/`roles`/`permissions`/`isSuperuser`、清空 `initError` 并 `loading=false`；无 token 直接 `loading=false`、`user=null`、`initError=null`；通过 `error.code === 401` 识别 `/auth/me` 401（`me()` 须由认证模块保证抛出带 `code=401` 的错误），清空状态与本地缓存并置 `loading=false`（单次跳转由 `apiClient` 负责，不重复重定向）；网络/非 401 错误时保留 token、`loading=false`、`user=null`、`initError=错误信息`（不误判为未登录，由 `AuthGuard` 展示“加载失败 + 重试”）。
- [ ] **Step 2:** 实现 `refreshUser()`：调用 `authService.me()` 更新上下文并清空 `initError`；401 时清空状态与本地缓存并标记认证错误供 `Login.tsx` 处理；网络/非 401 错误时设置 `initError`、保留 token 并抛出/标记错误供重试。
- [ ] **Step 3:** 实现 `logout()`：调用 `authService.logout()`（清除 `access_token` 与 `user`）、清空上下文状态、跳转 `/login`（由调用方或上下文执行，保持与现有退出行为一致）。
- [ ] **Step 4:** 导出 `useAuth()`；在 Provider 外使用抛出明确错误；确保 TypeScript 严格模式下无未使用变量。
- [ ] **Step 5:** 手工验证：
  - 真实后端：有 token 刷新页面 → 加载态 → `/auth/me` 成功恢复上下文；token 失效/伪造 → `/auth/me` 401 → 清登录态跳 `/login`；
  - Mock 模式：`mockAuthService.me()` 返回超管与 `["*"]`，上下文正常。
- [ ] **Step 6:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: `AuthGuard` 扩展、路由权限映射与 `/403` 页面

**Files:**
- Modify: `app/src/components/AuthGuard.tsx`、`app/src/App.tsx`
- Create: `app/src/pages/Forbidden.tsx`
- Consumes: `useAuth()`、`usePermission()`（Task 2/3）
- Test: 手工验证（Mock + 真实后端）

**Interfaces:**
- Consumes: `AuthGuard({ children, requiredPermission? })`；`hasPermission`
- Produces: `App.tsx` 中 `AuthProvider` 包裹、`/403` 路由、全部路由的 `requiredPermission` 声明（按 2.4 表）

- [ ] **Step 1:** 扩展 `AuthGuard`：读取 `useAuth()` 的 `loading`/`user`/`initError` 与 `usePermission().hasPermission`；`loading` → 渲染加载态；`initError && !user` → 渲染“加载失败”+“重试”（调用 `refreshUser()`，不跳登录、不清 token）；未认证 → `<Navigate to="/login" state={{ from: location }} replace />`；`requiredPermission` 存在且无权限 → `<Navigate to="/403" replace />`；均通过渲染 children。
- [ ] **Step 2:** 新建 `Forbidden.tsx`：居中卡片、锁形图标、标题“无权限访问”、说明文案、“返回首页”按钮（`navigate('/')`）；允许已登录用户访问；保持响应式 PC 布局。
- [ ] **Step 3:** 修改 `App.tsx`：用 `AuthProvider` 包裹 `Routes`；新增 `/403` 路由（位于 `DashboardLayout` 内或独立，`AuthGuard` 仅登录包裹）；按 2.4 表为每条路由的 `AuthGuard` 添加 `requiredPermission`；保留 `/login` 独立路由与现有通配占位。
- [ ] **Step 4:** 手工验证：
  - 未登录访问 `/agents` → `/login`，登录后回到 `/agents`（AC-14）；
  - 仅 `agent:list` 用户访问 `/models`、`/system/users`、`/agents/create` → `/403`（AC-17）；
  - 仅 `agent:list` 用户访问 `/agents`、`/agents/1`、`/agents/1/test`、`/agents/1/versions`、`/agents/1/monitor` → 正常渲染（AC-18）；
  - `/403` 的“返回首页”回到 `/`；已登录无权限用户可稳定停留在 `/403`；
  - 刷新页面时加载态期间不渲染受保护内容（AC-16）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 5: 侧边栏菜单过滤、用户区与登录回跳联动

**Files:**
- Modify: `app/src/layouts/DashboardLayout.tsx`、`app/src/pages/Login.tsx`（与认证模块计划书协同）
- Consumes: `useAuth()`、`usePermission()`、`AuthGuard` 的 `state.from`、`sessionStorage.login_redirect`
- Test: 手工验证（Mock + 真实后端）

**Interfaces:**
- Consumes: `hasPermission(code)`、`user.username`/`user.email`、`logout()`
- Produces: 菜单按 2.5 表过滤；系统管理分组按可见子项显隐；用户区真实数据；登录成功回跳来源路径

- [ ] **Step 1:** 在 `DashboardLayout.tsx` 为一级菜单项与系统管理子菜单项声明 `permission`（`undefined` 表示仅登录；按 2.5 表）；渲染前用 `hasPermission` 过滤；过滤后系统管理子项为空时隐藏“系统管理”分组标题与入口；保持面包屑与激活态逻辑。
- [ ] **Step 2:** 用户区改为读取 `useAuth().user`：显示 `username`/`email`（空则回退占位），头像 `AvatarFallback` 取用户名字符；下拉“退出登录”调用 `logout()`（清 token/用户缓存并跳 `/login`）；个人资料/账户设置入口保留。
- [ ] **Step 3:** 更新 `Login.tsx`：登录成功后调用 `refreshUser()`，成功后再跳转；目标路径优先 `location.state?.from`（`pathname + search`），其次 `sessionStorage.login_redirect`（读取后清除），否则 `/`；若目标为 `/login` 或无效则回 `/`；已登录（上下文已有 `user`）访问 `/login` 时跳转 `/` 或来源路径；登录/加载期间显示加载态并禁用提交。
- [ ] **Step 4:** 手工验证：
  - 管理员菜单全部可见；运营人员“系统管理”分组保留（仅显示 4 个仅登录扩展子项）、用户/角色/权限管理子项隐藏；仅 `agent:list` 仅显示工作台/Agent 管理/对话日志/数据统计/系统管理（仅登录子项），隐藏用户/角色/权限管理子项；AC-17；
  - 未登录访问 `/agents/1?tab=config` → `/login` → 登录后回到 `/agents/1?tab=config`；
  - 退出登录后清空上下文与本地缓存，返回 `/login`；再次访问受保护页被拦截（AC-22）；
  - 成功请求后侧边栏显示当前用户信息（AC-15）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 6: 各业务页面按钮权限接入与全局 403 提示协同

**Files:**
- Modify: 各业务页面（`app/src/pages/agent/*`、`model/*`、`prompt/*`、`knowledge/*`、`tool/*`、`system/Users.tsx`、`Roles.tsx`、`Permissions.tsx`）
- Consumes: `Permission`/`usePermission`、`ApiError.code`
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: 2.6 节按钮矩阵、各模块计划书的权限接入任务
- Produces: 全部页面按钮按权限隐藏；关联数据加载 403 提示；操作 403 提示“无权限执行该操作”

- [ ] **Step 1:** 对照 2.6 节矩阵逐页面核查接入情况：列表页新增/编辑/删除/启停/发布/回滚等入口、详情页操作、弹窗内提交按钮；未接入的页面按对应模块计划书补齐。
- [ ] **Step 2:** 核查无权限隐藏后的布局：表格操作列/按钮组/卡片入口隐藏后无空列错位、无空白占位；仅有查看权限的用户可正常浏览列表/详情。
- [ ] **Step 3:** 核查跨模块关联数据 403 处理：用户管理分配角色弹窗（`role:list`）、角色管理分配权限弹窗（`permission:list`）、模型创建供应商加载（`provider:list`）、Agent 创建关联列表（`model:list`/`knowledge:list`/`prompt:list`/`tool:list`/`provider:list`）均显示无权限提示而非空列表。
- [ ] **Step 4:** 统一 403 提示：各页面 catch 到 `ApiError.code === 403` 时显示“无权限执行该操作”（Toast 或页面内提示），保留当前数据与登录态；401 由 `apiClient` 统一跳登录，页面不重复处理。
- [ ] **Step 5:** 手工验证：
  - `admin` 全功能回归（AC-13）；
  - `operator` 登录：“系统管理”分组保留（显示 API 密钥/审计日志/告警规则/系统配置 4 个仅登录子项）、用户/角色/权限管理子项隐藏；直接访问 `/system/users` 显示 `/403`；业务模块按钮按权限显示（AC-17）；
  - 仅 `agent:list`：Agent 列表只读无操作按钮（AC-18）；
  - 角色权限变更后刷新页面，菜单/路由/按钮按新权限更新（AC-19）；
  - 业务码 403 提示且保留 token、不跳登录（AC-20）；
  - 业务码 401 清登录态跳 `/login`；并发 401 只跳一次（AC-21）。
- [ ] **Step 6:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 7: 前端权限静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/common/forbidden.html`、`docs/design/prototypes/common/layout-permission-states.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v*.html`（视觉变量参考）、`app/src/pages/Forbidden.tsx`、`app/src/layouts/DashboardLayout.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.4 规范
- Produces: 两个可离线打开的静态 HTML+CSS+JS 原型

- [ ] **Step 1:** 制作 `forbidden.html`：403 卡片（锁图标、标题、说明、返回首页按钮），可切换“带主布局外壳 / 独立居中”两种展示；无网络请求。
- [ ] **Step 2:** 制作 `layout-permission-states.html`：侧边栏 + 内容区示例，顶部视角切换（管理员/运营人员/只读/自定义通配 `agent:*`）；用内联权限数据演示菜单过滤、系统管理分组逻辑、按钮隐藏、403 提示条、加载遮罩；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.2～3.3 逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 8: 前端权限模块验收与回归

**Files:**
- Test: `cd app && npm run lint`、`cd app && npm run build`；手工执行 AC-14～AC-23；Mock/真实后端双模式

**Interfaces:**
- Consumes: Task 1～7 产物、后端认证/授权模块（`/auth/me`、401/403 契约）
- Produces: AC-14～AC-23 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `agent:list`、自定义通配 `agent:*` 账号在真实后端模式逐项验证 AC-14～AC-22。
- [ ] **Step 2:** 验证 Mock 模式（`VITE_USE_MOCK=true`）启动前端，Mock 超管身份正常进入各页面，既有功能不受影响（AC-23）。
- [ ] **Step 3:** 回归 `admin` 在 V1 各模块的主要功能（AC-13）；确认菜单/路由/按钮/弹窗隐藏无布局异常与 console 错误。
- [ ] **Step 4:** 记录验收结果与遗留问题；运行 lint/build 通过；按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-14 | 未登录访问任意受保护页面 | 跳转 `/login`；登录后回跳原页面（含查询参数） | Task 4/5 |
| AC-15 | 登录成功 | 先加载 `/auth/me` 再进入页面；侧边栏展示当前用户用户名/邮箱 | Task 3/5 |
| AC-16 | 刷新页面 | 重新拉取 `/auth/me` 恢复上下文；加载期间不闪现受保护内容 | Task 3/4 |
| AC-17 | 运营人员登录 | 菜单不显示用户/角色/权限管理及无权限模块；直接访问 `/system/users` 等显示 `/403`；已授权页面正常 | Task 5/6 |
| AC-18 | 仅拥有 `agent:list` 的用户进入 Agent 列表 | 可查看列表；不显示“新建/编辑/删除/启停/发布/回滚”按钮 | Task 2/4/6 |
| AC-19 | 用户角色权限变更后刷新页面 | 菜单、路由权限与按钮显隐按新权限更新 | Task 3/5/6 |
| AC-20 | 接口返回业务码 403 | 页面提示“无权限执行该操作”；本地 token 保留，不跳转登录页 | Task 1/6 |
| AC-21 | 接口返回业务码 401（token 过期） | 清除本地登录态并跳转 `/login`；并发多个 401 不重复跳转 | Task 1/5 |
| AC-22 | 退出登录 | 清除本地登录态并跳转 `/login`；再次访问受保护页面被拦截 | Task 3/5 |
| AC-23 | Mock 模式启动前端 | 以 Mock 超管身份正常进入各页面，既有功能不受影响 | Task 3/8 |

补充验收：
- 权限匹配规则与后端一致（超管/`*`、精确、模块通配 `模块:*`）；`agent:*` 不匹配 `agentx:list`。
- 路由权限映射覆盖 PRD 7.4 全部路由；无权限直接输入 URL 显示 `/403` 且不闪现页面内容。
- 菜单过滤与系统管理分组显隐符合 PRD 7.5；菜单隐藏后直接 URL 仍被拦截。
- 按钮隐藏后无布局异常/无 TS 编译错误；只读用户可正常浏览列表/详情。
- 关联数据加载 403 提示无权限，不视为空列表。
- `/403` 页面可访问且“返回首页”可用。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| FE-R-01 | 当前 `AuthGuard` 仅检查 `localStorage` token | token 过期仍进入页面，闪现受保护内容 | Task 4 改为基于 `/auth/me` 结果与加载态判断；AC-16 验证 |
| FE-R-02 | 当前 `apiClient` 仅处理 HTTP 401；业务码 401 不跳转、403 与普通错误无法区分 | token 过期不跳登录；无权限提示缺失 | Task 1 按决策表改造并保留 `ApiError.code`；AC-20/21 验证 |
| FE-R-03 | 并发 401 跳转防重入标记需在登录成功后重置 | 否则后续会话可能不再跳转 | Task 1 定义重置时机（登录成功/初始化成功）；验收覆盖连续两次 401 场景 |
| FE-R-04 | `AuthContext` 依赖认证模块的 `authService.me()` | 若 `me()` 未实现则无法联调 | 认证模块 Task 4 先实现 `me()`（Mock/API）；本模块按接口约定开发 |
| FE-R-05 | 页面按钮权限接入分散（9 个模块页面） | 容易遗漏导致与 PRD 7.6 不一致 | 2.6 节总表 + 各模块计划书 + Task 6 逐页核查；AC-18/19 验收 |
| FE-R-06 | 无前端测试运行器（Vitest/Jest 未引入） | 权限规则/401 防重入缺少自动化回归 | 按 PRD 10.3 仅要求 `npm run build`/`lint` 与手工验收；不引入新测试框架；在验收清单中逐项手工验证 |
| FE-R-07 | 403 提示展示方式（Toast/行内）不统一 | 体验不一致 | 统一文案“无权限执行该操作”；允许页面内提示块或全局 Toast；完成后在验收记录中说明 |
| FE-R-08 | “系统管理”分组含 4 个“仅登录”子项，导致该分组对任何已登录用户均可见 | 与“运营人员不见系统管理”的直觉描述存在差异 | 严格按 PRD 7.5 执行（仅登录子项可见）；评审如要求隐藏扩展页，需同步调整菜单表与用例 |
| FE-R-09 | Mock 模式用户为超管，无法演示细粒度权限 | Mock 下不验证权限差异 | 按 PRD R-04 执行；原型中用视角切换演示；真实后端验证 AC-14～AC-22 |
| FE-R-10 | 权限变更后前端需刷新/重新登录才更新菜单 | 体验时差 | 按 PRD R-07 接受；后端即时生效（AC-10）；可在验收说明中提示“重新登录/刷新生效” |
| FE-R-11 | 401 跳转使用 `window.location.replace` 会丢失 React 状态 | 来源路径通过 `sessionStorage` 兜底 | Task 1/5 约定 `sessionStorage.login_redirect`；登录成功清理；验证回跳带查询参数 |
| FE-R-12 | 现有页面大量使用 `console.error`/`alert`/`confirm` | 错误提示风格不统一 | 仅要求 403/401 与关键操作失败可见提示；不强行重构所有既有交互；各模块计划书按需补充 |
| FE-R-13 | 仅 `agent:list` 等只读用户访问列表页时，部分页面可能假定存在可编辑字段 | 隐藏按钮后渲染报错/布局异常 | Task 6 逐页检查空操作列/卡片布局；TypeScript 严格模式作为基础保障 |
