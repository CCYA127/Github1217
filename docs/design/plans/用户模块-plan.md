# 用户模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 用户模块（CHG-02 接口授权、CHG-06 按钮权限）：为用户管理接口绑定 `user:list/create/assign/delete` 权限码，保持 `GET /api/v1/users/me` 仅登录；在 `/system/users` 页面落地“添加用户 / 分配角色 / 删除用户”的按钮级权限控制，处理跨模块加载角色列表（`role:list`）的 403 提示；修正 `/users/me` 端点函数命名遮蔽问题。

**Architecture:** 后端沿用 `User`（`lazy="selectin"` 加载 `roles`）+ `UserRepository` + `UserService` + `user/api.py`，只在 API 层追加 `require_permission` 依赖，不修改用户 CRUD/分配角色业务逻辑与表结构。前端 `app/src/pages/system/Users.tsx` 继续通过 `apiSystemService`/`mockSystemService` 访问数据，使用 `Permission`/`usePermission` 控制写操作入口；分配角色弹窗加载角色列表依赖 `role:list`，加载失败（403）时提示无权限而非空列表。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、5.2、6.1、6.2.1、6.3、6.4、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`；初始化数据见 `docs/design/plans/权限模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.1）**：
  - `GET /api/v1/users/search` → `user:list`
  - `GET /api/v1/users` → `user:list`
  - `GET /api/v1/users/{user_id}` → `user:list`
  - `GET /api/v1/users/{user_id}/roles` → `user:list`
  - `POST /api/v1/users` → `user:create`
  - `PUT /api/v1/users/{user_id}/roles` → `user:assign`
  - `DELETE /api/v1/users/{user_id}` → `user:delete`
  - `GET /api/v1/users/me` → **仅登录**（`Depends(get_current_user)`，无权限码）
- **请求/响应结构保持 V1 不变**：`UserCreate{username, email, password}`、`UserRead{id, username, email, is_active}`、`UserWithRolesRead{id, username, email, is_active, roles[]}`、`UserAssignRoles{role_ids}`、`RoleRead{id, code, name, description, permissions}`；成功响应统一 `ResponseSchema`，分页 `PageResult{items,total,page,page_size}`。
- **不修改业务逻辑**：不修改 `UserService`/`UserRepository` 的用户创建、角色分配、删除等既有逻辑；不修改表结构；`hashed_password` 不得出现在任何响应中。
- **端点函数命名遮蔽修复**：`src/modules/user/api.py` 中 `GET /users/me` 的端点函数当前命名为 `get_current_user`，与 `src/core/deps.py` 的依赖同名造成遮蔽；V2 将端点函数改名为不冲突的名称（如 `read_current_user`），路径、依赖与响应结构保持不变。
- **跨模块依赖（PRD 6.2 说明）**：用户管理“分配角色”弹窗需要加载角色列表（`GET /api/v1/roles/`），依赖 `role:list` 权限；若用户角色只有 `user:assign` 而无 `role:list`，后端返回 403，前端必须提示无权限而不是显示空角色列表。后端不做跨权限自动放行。
- **前端按钮权限（PRD 7.6）**：创建用户 → `user:create`；分配角色 → `user:assign`；删除用户 → `user:delete`；无权限时隐藏（不渲染），有权限保持 V1 行为；仅 `user:list` 用户可浏览列表/搜索/分页。
- **页面与菜单权限**：`/system/users` 路由需要 `user:list`；侧边栏“系统管理 → 用户管理”需要 `user:list`。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token，不退出登录；列表加载 403 显示无权限状态。
- **初始化数据边界**：`admin`/`operator` 演示账号、默认角色权限由 `init_data.py` 统一负责（归属 `权限模块-plan.md` 的 Task 1）；本模块只定义用户数据的期望并进行验收，不重复修改 `init_data.py`。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响；分配角色按钮在 Mock 模式下沿用现有隐藏逻辑（仅真实后端显示）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **`/users/me` 仅登录**：未携带 token 返回 401；普通登录用户（含 `operator`、仅 `user:list` 用户）均可访问并返回 `UserRead`（保持 V1 字段），不得要求 `user:list`；同时修复端点函数命名遮蔽（`from src.core.deps import get_current_user` 与端点函数同名导致可读性/维护风险）。
2. **写接口 403 且不改数据**：`operator` 或仅 `user:list` 用户调用 `POST /api/v1/users`、`PUT /api/v1/users/{id}/roles`、`DELETE /api/v1/users/{id}` → HTTP 200 + 业务码 403，且用户/角色关联数据未被修改。
3. **分配角色跨模块权限**：仅有 `user:assign` 而无 `role:list` 的用户打开分配角色弹窗时，加载角色列表返回 403；弹窗必须显示无权限提示（不得视为空列表、不得报未捕获错误）；同时 `GET /api/v1/users/{user_id}/roles` 仅需 `user:list`（不要求 `role:list`）。
4. **用户列表/详情脱敏**：所有用户接口响应均不包含 `hashed_password`；`GET /users/{user_id}` 返回 `UserWithRolesRead`；`GET /users/{user_id}/roles` 返回 `RoleRead[]`，无角色返回 `[]`。
5. **删除用户影响**：删除用户后 `user_roles` 关联随外键级联删除；被删除用户持有 token 时后续请求返回 401（由 `get_current_user` 校验用户不存在）。
6. **页面按钮隐藏与只读体验**：仅有 `user:list` 时列表正常浏览、搜索、分页，不显示“添加用户/分配角色/删除”入口且布局无异常；隐藏入口不替代后端校验。
7. **403 与 401 区分**：操作接口返回业务码 403 时页面提示“无权限执行该操作”并保留登录态；返回 401 时清除登录态跳 `/login`。
8. **创建用户后的角色分配**：`POST /users` 仅创建基础字段（用户名/邮箱/密码，不包含角色）；分配角色通过 `PUT /users/{id}/roles` 单独完成（需 `user:assign`）；新用户创建时 `is_active`、`is_superuser` 默认行为沿用既有 Service。
9. **Mock 模式**：Mock 用户为超管，用户管理页既有操作可用；不因权限改造导致页面报错。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 用户 CRUD 接口保护 | 列表/搜索/详情/用户角色查询/创建/分配角色/删除接口绑定权限码 |
| 当前用户基础信息 | `GET /users/me` 保持仅登录与原响应结构 |
| 用户管理页面 | `/system/users` 列表、搜索、分页、添加用户弹窗、分配角色弹窗、删除确认弹窗 |
| 按钮级权限 | 添加用户（`user:create`）、分配角色（`user:assign`）、删除（`user:delete`）；查看（`user:list`） |
| 跨模块配合 | 分配角色弹窗加载角色列表依赖 `role:list`；失败时提示无权限 |
| 静态原型 | `docs/design/prototypes/system/users.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 7 个受保护用户接口 + `/users/me` 的依赖绑定与端点函数重命名 | 用户编辑/重置密码/启用禁用接口（V2 无对应后端接口；`user:update` 为预留权限） |
| 用户管理页按钮权限、403 错误提示、分配角色弹窗加载失败处理 | 角色/权限 CRUD 与页面（角色/权限模块计划书） |
| 用户数据初始化期望验证（`admin`、可选 `operator` 演示账号） | `init_data.py` 实施（权限模块计划书 Task 1 统一负责） |
| 用户管理页静态原型与视角切换 | 组织/部门、数据权限、用户资料接口（`/profile` 为前端静态页） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/user/model.py` | `User(id, username unique, email unique, hashed_password, is_active, is_superuser, last_login, roles M:N selectin)` |
| `src/modules/user/api.py` | 8 个路由：POST `""`、GET `/search`、GET `/me`、GET `/{user_id}`、GET `""`、PUT `/{user_id}/roles`、GET `/{user_id}/roles`、DELETE `/{user_id}`；全部无权限依赖；`GET /me` 端点函数名为 `get_current_user`（与依赖同名） |
| `src/modules/user/schema.py` | `UserCreate{username,email,password}`、`UserRead{id,username,email,is_active}`、`UserWithRolesRead(+roles)`、`UserAssignRoles{role_ids}` |
| `src/modules/user/service.py` | 用户创建（bcrypt 密码哈希）、搜索分页、分配角色、删除等业务逻辑 |
| `app/src/pages/system/Users.tsx` | 用户列表（ID/用户名/邮箱/状态/操作）、搜索、分页（PAGE_SIZE=5）、统计卡片、添加用户弹窗、分配角色弹窗（仅真实后端显示按钮，加载 `/roles/` 与用户详情）、删除确认弹窗；按钮未做权限控制；错误仅 `console.error` |
| `app/src/services/api/system.ts`、`mock/system.ts` | 已有 `getUsers`、`createUser`、`deleteUser`、`assignUserRoles`、`getUser`、`getRoles` 等 |
| `src/core/deps.py` | `get_current_user` 已实现 JWT 解析 + 用户存在性 + `is_active` 校验 |
| `init_data.py` | 当前仅创建 `admin` 用户并关联 `admin` 角色；V2 由权限模块 Task 1 幂等改造，并可选创建 `operator/123456` 非超管演示账号 |

---

## 2. 架构设计

### 2.1 后端架构

```
user/api.py（API 层）
  ├─ POST   /users                     Depends(require_permission(user:create))
  ├─ GET    /users/search              Depends(require_permission(user:list))
  ├─ GET    /users/me                  Depends(get_current_user)          # 仅登录（端点函数改名）
  ├─ GET    /users/{user_id}           Depends(require_permission(user:list))
  ├─ GET    /users                     Depends(require_permission(user:list))
  ├─ PUT    /users/{user_id}/roles     Depends(require_permission(user:assign))
  ├─ GET    /users/{user_id}/roles     Depends(require_permission(user:list))
  └─ DELETE /users/{user_id}           Depends(require_permission(user:delete))
        │
        ▼
UserService（既有逻辑不变：create_user / search_page / get_user / get_user_with_roles / assign_roles / list_users / delete_user）
        │
        ▼
UserRepository（BaseRepository）
        │
        ▼
User ORM（users + user_roles + roles selectin）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/user/api.py` | 为 7 个受保护路由追加 `require_permission` 依赖；`GET /me` 保持 `Depends(get_current_user)` 并将端点函数重命名（如 `read_current_user`） | Task 1 |
| `src/modules/user/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/system/Users.tsx` | 按钮接入 `Permission`/`usePermission`；403 错误提示；分配角色弹窗加载失败（403）提示；保持现有列表/搜索/分页/弹窗行为 | Task 3 |
| `app/src/services/api/system.ts`/`mock/system.ts` | 既有方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/system/users.html` | 静态原型（管理员/只读视角） | Task 4 |

**路由顺序注意**：现有 `GET /users/search` 与 `GET /users/me` 定义在 `GET /users/{user_id}` 之前（FastAPI 按注册顺序匹配），V2 不调整路由顺序与路径，避免 `/search`、`/me` 被路径参数捕获。

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/users/search` | `user:list` | Query：`page`、`page_size`、`keyword`（用户名/邮箱等既有搜索字段） | `PageResult<UserRead>` | 分页搜索（用户管理页使用） |
| `GET /api/v1/users` | `user:list` | Query：`offset`（默认 0）、`limit`（默认 100） | `UserRead[]` | 列表（既有接口） |
| `GET /api/v1/users/{user_id}` | `user:list` | 路径参数 | `UserWithRolesRead`（含 `roles`） | 详情（分配角色弹窗回填已选角色） |
| `GET /api/v1/users/{user_id}/roles` | `user:list` | 路径参数 | `RoleRead[]`（无角色返回 `[]`） | 用户角色列表 |
| `POST /api/v1/users` | `user:create` | `{username, email, password}` | `UserRead` | 创建用户；不含角色；密码不明文返回 |
| `PUT /api/v1/users/{user_id}/roles` | `user:assign` | `{role_ids: int[]}` | `UserWithRolesRead` | 分配角色（覆盖式设置） |
| `DELETE /api/v1/users/{user_id}` | `user:delete` | 路径参数 | `bool`/`null`（沿用现有 `ResponseSchema`） | 删除用户；`user_roles` 级联删除 |
| `GET /api/v1/users/me` | 仅登录 | 无 | `UserRead{id,username,email,is_active}` | 保持 V1 不变；权限信息权威来源为 `/auth/me` |

`UserRead` 字段：`id`、`username`、`email`、`is_active`；`UserWithRolesRead` 追加 `roles: RoleRead[]`（`id/code/name/description/permissions`）；不得返回 `hashed_password`。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/system/Users.tsx` | 用户管理页 | 按钮权限包装、403 处理、弹窗加载失败提示 |
| `app/src/services/api/system.ts` | 真实后端调用：`getUsers`（`/users/search`）、`createUser`、`deleteUser`、`assignUserRoles`、`getUser`、`getRoles`（`/roles/`） | 无新增方法；依赖 `apiClient` 的 401/403 错误对象 |
| `app/src/services/mock/system.ts`、`services/system.ts` | Mock 实现与切换 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- “分配角色”按钮仅在非 Mock 模式且 `hasPermission('user:assign')` 时显示（沿用现有 `!USE_MOCK` 条件）。
- 点击“分配角色”时并行加载：`getRoles()`（需 `role:list`）与 `getUser(userId)`（需 `user:list`）。若 `getRoles()` 返回 403，弹窗内容区显示“无权限执行该操作（缺少角色查看权限）”，不显示空列表，不关闭弹窗；若 `getUser` 返回 403 同样提示。
- 用户列表、创建、删除、分配角色的 403 处理：显示提示，不清 token、不跳登录。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/system/users` | 用户管理 | `user:list` | 系统管理 → 用户管理：`user:list` | `docs/design/prototypes/system/users.html` |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v9_system.html` 基线。
- **原型内容**：标题区 + “添加用户”按钮；统计卡片（总用户数/活跃用户/停用用户）；搜索框；用户表格；分页；添加用户弹窗；分配角色弹窗；删除确认弹窗；无权限/加载/空/403 状态；顶部视角切换“管理员 / 运营人员 / 只读（仅 `user:list`）/ 仅 `user:assign`（演示角色加载 403）”。
- **交互**：内联用户/角色数据；搜索过滤、分页、弹窗打开/校验/保存、删除确认、视角切换（按权限隐藏按钮）；“仅 `user:assign`”视角下点击分配角色展示角色加载 403 提示。

### 3.3 用户管理页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 用户管理                                       [ + 添加用户 ]  │
│ 管理系统用户账号                                               │
├──────────────────────────────────────────────────────────────┤
│ ┌────────────┐ ┌────────────┐ ┌────────────┐                │
│ │ 总用户数    │ │ 活跃用户    │ │ 停用用户    │                │
│ │ 12         │ │ 10         │ │ 2          │                │
│ └────────────┘ └────────────┘ └────────────┘                │
│                                                              │
│ [ 🔍 搜索用户名、邮箱...                              ]       │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ ID   用户名      邮箱                  状态     操作        │ │
│ │ 1    admin      admin@example.com     [活跃]   🛡 🗑      │ │
│ │ 2    operator   operator@example.com  [活跃]   🛡 🗑      │ │
│ │ 3    张三        zhangsan@example.com [活跃]   🛡 🗑      │ │
│ │ 4    李四        lisi@example.com     [停用]   🛡 🗑      │ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-5 / 共12条                            < 1 2 3 >       │
└──────────────────────────────────────────────────────────────┘

添加用户弹窗：
┌──────────────────────────────────────────────┐
│ 添加用户                                       │
│ 用户名:   [________________]                  │
│ 邮箱:     [________________]                  │
│ 初始密码: [________________]                  │
│ 提示：创建后可点击“分配角色”授予角色             │
│                        [取消]  [创建]          │
└──────────────────────────────────────────────┘

分配角色弹窗：
┌──────────────────────────────────────────────┐
│ 分配角色                                       │
│ ☑ 管理员 (admin)                               │
│ ☐ 运营人员 (operator)                          │
│ ☐ 只读 (viewer)                                │
│ —— 加载失败（403）时显示：                         │
│ ⚠ 无权限执行该操作（缺少角色查看权限）              │
│                        [取消]  [保存]          │
└──────────────────────────────────────────────┘

删除确认弹窗：
┌──────────────────────────────────────────────┐
│ 确认删除                                       │
│ 确定要删除用户「张三」吗？此操作无法撤销。         │
│                        [取消]  [删除]          │
└──────────────────────────────────────────────┘
```

### 3.4 页面元素与字段说明

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “用户管理”；副标题“管理系统用户账号” |
| 添加用户按钮 | 文案“添加用户”；仅 `user:create` 时渲染；点击打开弹窗 |
| 统计卡片 | 总用户数（`total`）、活跃用户（当前页 `is_active=true` 计数，沿用现有逻辑）、停用用户（当前页停用计数） |
| 搜索框 | 占位“搜索用户名、邮箱...”；输入触发搜索并重置页码为 1（现有行为） |
| 表格列 | `ID`、`用户名`、`邮箱`、`状态`（Badge：活跃/停用）、`操作` |
| 操作列 | 分配角色（盾牌图标按钮，`title="分配角色"`，仅真实后端 + `user:assign` 显示）、删除（垃圾桶红色图标，`title="删除"`，仅 `user:delete` 显示）；无任何操作权限时隐藏操作列并保持表格布局 |
| 分页 | `Pagination` 组件，`PAGE_SIZE=5`，显示“显示 1-5 / 共 N 条” |
| 添加用户弹窗 | 字段：用户名（必填）、邮箱（必填、格式校验）、初始密码（必填、密码框）；错误行内红色提示；按钮“取消/创建（创建中...）”；成功后刷新列表 |
| 分配角色弹窗 | 角色复选列表（名称 + `(code)`）；打开时加载角色列表与用户已选角色；加载中显示加载态；403 显示无权限提示（不显示空列表）；按钮“取消/保存（保存中...）”；保存成功刷新列表 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除用户「用户名」吗？此操作无法撤销。”；按钮“取消/删除（红色）” |
| 空状态 | “暂无数据” |
| 加载态 | 表格“加载中...”行 |
| 无权限态 | 页面数据 403：显示“无权限执行该操作”；操作 403：Toast/提示条，保留当前列表 |
| 视角切换（原型） | 管理员：全部按钮；运营人员：“系统管理”分组保留（仅 4 个仅登录扩展子项可见），用户/角色/权限管理子项隐藏，访问 `/system/users` 显示 `/403`；只读（`user:list`）：无添加/分配角色/删除；仅 `user:assign`：可见分配角色但弹窗角色加载 403 |

### 3.5 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看用户列表/搜索/分页 | `user:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 添加用户 | `user:create` | 隐藏“添加用户”按钮；直接调 `POST /api/v1/users` 返回 403 |
| 分配角色 | `user:assign` | 隐藏分配角色按钮；直接调 `PUT /api/v1/users/{id}/roles` 返回 403 |
| 删除用户 | `user:delete` | 隐藏删除按钮；直接调 `DELETE /api/v1/users/{id}` 返回 403 |
| 分配角色弹窗加载角色列表 | `role:list`（跨模块） | 403 提示无权限，不显示空列表 |

### 3.6 页面交互流程

1. 进入 `/system/users` → `AuthGuard` 校验登录 + `user:list` → 请求 `GET /users/search?page=1&page_size=5&keyword=` → 展示列表/分页/统计卡片。
2. 添加用户：校验字段 → `POST /users` → 成功刷新列表；失败（如用户名/邮箱重复）显示后端 `message`。
3. 分配角色：`getRoles()` + `getUser(id)` → 勾选角色 → `PUT /users/{id}/roles` → 刷新列表；403 按 3.4 提示。
4. 删除用户：确认 → `DELETE /users/{id}` → 刷新列表；403 提示、401 跳登录。
5. 分页/搜索：重置页码与 `load()`；请求失败显示错误提示而不是空白。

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
        +checkPassword(password) bool
        +assignRoles(roleIds) void
    }
    class Role {
        +int id
        +string code
        +string name
        +string description
    }
    class UserRole {
        +int userId
        +int roleId
    }

    User "1" --> "*" Role : 拥有 (user_roles)
    UserRole ..> User : 关联
    UserRole ..> Role : 关联
```

> 说明：`UserRole` 为关联表概念对象，对应物理表 `user_roles`；`User` 的 `roles` 以 `lazy="selectin"` 加载。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    USERS {
        bigint id PK "主键，自增"
        varchar(50) username UK "用户名，唯一索引"
        varchar(100) email UK "邮箱，唯一索引"
        varchar(255) hashed_password "bcrypt 密码哈希"
        boolean is_active "是否启用，默认 true"
        boolean is_superuser "是否超级管理员，默认 false"
        datetime last_login "最后登录时间，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    ROLES {
        bigint id PK "主键，自增"
        varchar(100) code UK "角色编码"
        varchar(100) name "角色名称"
        varchar(200) description "角色描述，可空"
        datetime created_at
        datetime updated_at
    }
    USER_ROLES {
        bigint user_id PK,FK "用户ID → users.id ON DELETE CASCADE"
        bigint role_id PK,FK "角色ID → roles.id ON DELETE CASCADE"
    }

    USERS ||--o{ USER_ROLES : "拥有角色"
    ROLES ||--o{ USER_ROLES : "分配给用户"
```

### 4.3 数据字典

**表：`users`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `username` | VARCHAR(50) | 否 | — | UNIQUE, INDEX | 登录用户名 |
| `email` | VARCHAR(100) | 否 | — | UNIQUE, INDEX | 邮箱 |
| `hashed_password` | VARCHAR(255) | 否 | — | — | bcrypt 密码哈希；创建用户时由 `hash_password` 生成；不返回前端 |
| `is_active` | BOOLEAN | 否 | TRUE | — | 是否启用；禁用后登录与请求均被拒绝（401/10004） |
| `is_superuser` | BOOLEAN | 否 | FALSE | — | 是否超管；超管绕过权限码校验 |
| `last_login` | DATETIME | 是 | NULL | — | 最后登录时间 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`user_roles`（V2 无结构变更）**

| 字段 | 类型 | 空 | 键/约束 | 说明 |
|------|------|----|---------|------|
| `user_id` | BIGINT | 否 | PK, FK → `users.id` ON DELETE CASCADE | 用户 ID |
| `role_id` | BIGINT | 否 | PK, FK → `roles.id` ON DELETE CASCADE | 角色 ID |

**表：`roles`（用户模块只读）**

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| `id` | BIGINT | PK | 主键 |
| `code` | VARCHAR(100) | UNIQUE | 角色编码（`admin`/`operator`/自定义） |
| `name` | VARCHAR(100) | 非空 | 角色名称 |
| `description` | VARCHAR(200) | 可空 | 描述 |

### 4.4 约束、索引与 V2 变更

- 唯一索引：`users.username`、`users.email`、`roles.code`（既有）。
- 外键级联：删除用户自动删除 `user_roles` 关联；删除角色自动删除 `user_roles` 关联。
- 分配角色为覆盖式：`PUT /users/{id}/roles` 以 `role_ids` 集合替换该用户角色关联（既有 `assign_roles` 逻辑不改）。
- **V2 数据库变更：无 DDL**。仅 `init_data.py` 数据初始化（权限模块 Task 1 负责）：确保 `admin`（超管）关联 `admin` 角色；可选创建 `operator/123456`（非超管）关联 `operator` 角色；已有 `operator` 账号冲突跳过。
- 性能：`GET /users/search` 分页查询由 `BaseRepository.get_page` 完成；列表不强制加载角色（`UserRead` 不含 roles）；详情接口 `db.get(User)` + selectin 角色加载。

---

## 5. 实施计划（任务拆分）

### Task 1: 用户接口权限绑定与 `/users/me` 命名修复

**Files:**
- Modify: `src/modules/user/api.py`
- Test: `test/test_user_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.USER_LIST/CREATE/ASSIGN/DELETE`
- Produces: 7 个受保护用户接口权限绑定；`GET /users/me` 仅登录且端点函数改名（如 `read_current_user`）；响应结构不变

- [ ] **Step 1:** 在 `test/test_user_api.py` 编写失败测试：
  - `test_users_me_login_only`：无 token → 401；仅 `user:list` 用户、`operator`、`admin` 均可访问 `/users/me` → 200 且返回 `{id,username,email,is_active}`（不含 `hashed_password`）。
  - `test_list_endpoints_require_user_list`：无 token → 401；`operator` 调用 `/users/search`、`/users`、`/users/{id}`、`/users/{id}/roles` → 403；仅 `user:list` 账号 → 200。
  - `test_write_endpoints_forbidden_for_operator_and_readonly`：`operator`/仅 `user:list` 调用 `POST /users`、`PUT /users/{id}/roles`、`DELETE /users/{id}` → 业务码 403 且数据库用户数/角色关联未变。
  - `test_admin_crud_and_assign_roles`：`admin` 创建用户 → 分配角色（`role_ids`）→ 查询用户详情含角色 → 删除用户成功；响应结构保持 V1。
  - `test_deleted_user_token_401`：删除用户后其 token 访问任意受保护接口 → 401。
  运行 `pytest test/test_user_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/user/api.py`：7 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；`/me` 保持 `Depends(get_current_user)` 并将端点函数重命名为 `read_current_user`（import 的依赖 `get_current_user` 保持不变）；不修改 Service/Repository/Schema。
- [ ] **Step 3:** 运行 `pytest test/test_user_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 用户管理页按钮权限与 403 处理

**Files:**
- Modify: `app/src/pages/system/Users.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('user:create' | 'user:assign' | 'user:delete' | 'user:list')`；`apiSystemService.getRoles`/`getUser` 错误对象
- Produces: 按钮显隐；列表/弹窗 403 提示；原有功能行为不变

- [ ] **Step 1:** 用 `Permission`/`usePermission` 包装“添加用户”按钮与每行“分配角色”“删除”按钮：`user:create`、`user:assign`、`user:delete` 分别控制；无任何行操作权限时隐藏操作列；保留“分配角色仅在真实后端显示”的既有条件。
- [ ] **Step 2:** 增加错误处理：
  - 列表加载失败：`code === 403` 显示“无权限执行该操作”状态块；其他错误显示错误信息，不显示空白页。
  - 添加/删除/保存角色失败：`code === 403` 提示“无权限执行该操作”并保留当前数据；其他错误显示后端 `message`。
  - 分配角色弹窗：`getRoles()` 或 `getUser()` 返回 403 时显示无权限提示（如“无权限执行该操作（缺少角色查看权限）”），不将 `allRoles` 置为空列表展示，不抛出未处理 Promise 异常。
- [ ] **Step 3:** 手工验证（真实后端）：
  - `admin`：添加用户、分配角色、删除用户全部可用（AC-13 回归）。
  - 仅 `user:list`：可浏览/搜索/分页；无添加/分配角色/删除按钮；直接调用写接口 403 且数据未变（AC-18 同理）。
  - 仅有 `user:assign` 无 `role:list` 的自定义账号：分配角色弹窗提示无权限，非空列表。
  - `operator`：“系统管理”分组保留（4 个仅登录扩展子项可见），仅隐藏用户管理/角色管理/权限管理子项；直接访问 `/system/users` 显示 `/403`。
  - Mock 模式：页面正常打开与操作（AC-23 部分）。
- [ ] **Step 4:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 用户管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/system/users.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v9_system.html`、`app/src/pages/system/Users.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.6 规范
- Produces: 用户管理页静态 HTML+CSS+JS 原型（含 4 种权限视角）

- [ ] **Step 1:** 按 3.3 线框制作：标题区、统计卡片、搜索框、用户表格、分页、添加用户弹窗、分配角色弹窗、删除确认弹窗、空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联用户与角色数据、搜索过滤、分页、弹窗校验与模拟提交、视角切换（管理员/运营人员/只读/仅 `user:assign` 展示角色加载 403）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.4 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 用户模块验收与回归

**Files:**
- Test: 运行 `test/test_user_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物、`权限模块-plan.md` Task 1（初始化数据）
- Produces: AC-04、AC-05、AC-06、AC-10、AC-13（用户部分）、AC-17、AC-18（框架）验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`（`init_data.py` 生成）、仅 `user:list` 自定义用户、仅 `user:assign` 自定义用户分别验证 2.2 节接口清单与 3.5 节按钮矩阵。
- [ ] **Step 2:** 验证分配角色后目标用户下一次请求的权限立即生效（AC-10）；删除用户后被删除用户 token 请求返回 401；禁用用户返回 401。
- [ ] **Step 3:** 前端手工验证菜单/路由/按钮/弹窗 403 提示与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用用户受保护接口 | `GET /api/v1/users/search`、`POST /api/v1/users` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用用户接口 | 全部放行，用户 CRUD/分配角色正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权用户接口 | 仅 `user:list` 可查询列表/详情/用户角色；仅 `user:assign` 可分配角色 | Task 1/4 |
| AC-06 | 普通用户调用未授权接口 | `operator` 调用 `POST /api/v1/users` → 业务码 403 且用户数据未修改 | Task 1/4 |
| AC-10 | 用户角色变更即时生效 | 分配角色后目标用户下一次请求按新权限判定 | Task 1/4 |
| AC-13 | `admin` 原有用户接口回归 | 请求/响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 系统管理分组保留（4 个仅登录扩展子项可见），仅隐藏用户管理子项；直接访问 `/system/users` 显示 `/403` | Task 2/4（框架由前端权限控制模块提供） |
| AC-18 类似 | 仅 `user:list` 用户 | 可查看列表；无添加/分配角色/删除按钮 | Task 2/4 |

补充验收：
- `GET /api/v1/users/me` 仅登录、返回 `UserRead` 原结构，端点函数不再与依赖同名遮蔽。
- 所有用户接口响应不含 `hashed_password`。
- 分配角色弹窗在缺少 `role:list` 时提示无权限，不显示空列表。
- 用户管理页 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| USER-R-01 | `user/api.py` 中 `/users/me` 端点函数名与 `get_current_user` 依赖同名 | 代码可读性差、可能误用 | Task 1 重命名端点函数（路径/依赖/响应不变），并同步检查无其他模块同名遮蔽 |
| USER-R-02 | 当前用户管理页无编辑/启用禁用/重置密码入口（V1 缺失），但权限清单预留 `user:update` | 页面操作与权限项不完全对应 | 按 PRD R-03 保留 `user:update` 预留，不新增接口；页面不引入额外写操作 |
| USER-R-03 | 分配角色弹窗依赖 `role:list`，仅有 `user:assign` 的角色无法完成分配 | 跨模块权限依赖 | 前端提示无权限；文档/原型标注需同时授予 `role:list`；后端不自动放行（PRD 6.2 说明） |
| USER-R-04 | 当前页面错误仅 `console.error`，无用户提示 | 403/401 无反馈 | Task 2 增加错误提示；依赖 `ApiError.code` 契约 |
| USER-R-05 | 删除用户会删除其 `user_roles` 关联，且被删用户 token 立即失效 | 操作不可逆 | 删除确认弹窗已有说明；验收覆盖 AC-08 类场景 |
| USER-R-06 | `GET /users/{user_id}/roles` 返回 `RoleRead[]` 包含 `permissions` 字段，数据量较大 | 响应体积略增 | 保持 V1 结构不变；页面分配角色主要使用 `getRoles()` 全量列表与 `getUser()` 的 `roles` |
| USER-R-07 | 旧库可能存在 `operator` 演示账号冲突 | 演示账号不可用 | 由权限模块 `init_data.py` 跳过创建；验收可手工准备账号 |
| USER-R-08 | 列表统计卡片“活跃用户/停用用户”基于当前页而非全量 | 数字仅反映当前页 | 保持 V1 行为不扩范围；如需全量统计另行提需求 |
