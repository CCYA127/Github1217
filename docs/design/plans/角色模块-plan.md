# 角色模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 角色模块（CHG-02 接口授权、CHG-06 按钮权限）：为角色管理接口绑定 `role:list/create/update/delete/assign` 权限码；在 `/system/roles` 页面落地“创建角色 / 编辑 / 删除 / 分配权限”按钮级权限控制；处理分配权限弹窗加载权限列表（跨模块依赖 `permission:list`）的 403 提示。

**Architecture:** 后端沿用 `Role`（`permissions` 以 `lazy="selectin"` 加载）+ `role_permissions` 关联表 + `RoleRepository` + `RoleService` + `role/api.py`，只在 API 层追加 `require_permission` 依赖，不修改角色 CRUD/分配权限业务逻辑与表结构。前端 `app/src/pages/system/Roles.tsx` 继续通过 `apiSystemService`/`mockSystemService` 访问数据，使用 `Permission`/`usePermission` 控制写操作入口；分配权限弹窗加载权限列表依赖 `permission:list`，加载失败（403）时提示无权限而非空列表。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4.1～4.3、6.1、6.2.1、6.3、6.4、7.4～7.6、8、10、12 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`；默认角色与权限初始化见 `docs/design/plans/权限模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.1）**：
  - `GET /api/v1/roles/search` → `role:list`
  - `GET /api/v1/roles/` → `role:list`（保持末尾斜杠路径不变，PRD R-06）
  - `GET /api/v1/roles/{role_id}` → `role:list`
  - `POST /api/v1/roles` → `role:create`
  - `PUT /api/v1/roles/{role_id}` → `role:update`
  - `DELETE /api/v1/roles/{role_id}` → `role:delete`
  - `PUT /api/v1/roles/{role_id}/permissions` → `role:assign`
- **请求/响应结构保持 V1 不变**：`RoleCreate{code, name, description?}`、`RoleUpdate{name?, description?}`、`RoleAssignPermissions{permission_ids: int[]}`、`RoleRead{id, code, name, description, permissions: PermissionRead[]}`；成功响应统一 `ResponseSchema`，分页 `PageResult{items,total,page,page_size}`。
- **不修改业务逻辑**：不修改 `RoleService`/`RoleRepository` 既有创建、更新、删除、分配权限逻辑；不修改表结构；不改变 `GET /roles/` 路径。
- **角色编码不可变**：现有 `RoleUpdate` 仅含 `name`/`description`；`code` 创建后不可修改（前端编辑弹窗编码禁用，保持现有行为）。
- **初始化数据边界**：`admin`、`operator` 默认角色及默认权限集合由 `init_data.py` 统一负责（归属 `权限模块-plan.md` Task 1）；本模块只定义期望数据并验收，不重复修改 `init_data.py`。
- **跨模块依赖（PRD 6.2 说明）**：角色管理“分配权限”弹窗需加载全量权限列表（`GET /api/v1/permissions/`），依赖 `permission:list` 权限；若用户仅有 `role:assign` 而无 `permission:list`，后端返回 403，前端须提示无权限而不是显示空权限列表。后端不做跨权限自动放行。
- **前端按钮权限（PRD 7.6）**：创建角色 → `role:create`；编辑 → `role:update`；删除 → `role:delete`；分配权限 → `role:assign`；查看列表/搜索/分页 → `role:list`；无权限时隐藏（不渲染），有权限保持 V1 行为；仅查看权限用户可浏览列表/详情。
- **页面与菜单权限**：`/system/roles` 路由需要 `role:list`；侧边栏“系统管理 → 角色管理”需要 `role:list`。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响；分配权限按钮沿用“仅真实后端显示”的现有逻辑。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **列出接口与路径兼容**：`GET /api/v1/roles/`（末尾斜杠）与 `GET /api/v1/roles/search`、`GET /api/v1/roles/{role_id}` 的路由注册顺序保持不变，避免 `/search` 被 `{role_id}` 捕获；权限绑定后响应结构保持 `RoleRead[]`/`PageResult<RoleRead>`。
2. **写接口 403 且不改数据**：`operator` 或仅 `role:list` 用户调用 `POST /roles`、`PUT /roles/{id}`、`DELETE /roles/{id}`、`PUT /roles/{id}/permissions` → HTTP 200 + 业务码 403，且角色/角色权限关联数据未被修改。
3. **分配权限跨模块依赖**：仅有 `role:assign` 而无 `permission:list` 的用户打开“分配权限”弹窗时，`GET /permissions/` 返回 403；弹窗必须显示无权限提示而非“暂无权限数据”空态，不得出现未捕获异常；`PUT /roles/{id}/permissions` 本身仅校验 `role:assign`。
4. **默认角色保护边界**：`admin`/`operator` 是初始化默认角色，V2 不新增“禁止删除内置角色”业务规则（不修改既有 Service 逻辑），但页面删除确认需提示影响（删除后关联 `user_roles`/`role_permissions` 级联删除）；风险与后续优化项登记。
5. **角色权限变更即时生效**：`PUT /roles/{id}/permissions` 修改后，该角色下用户的下一次请求立即按新权限判定（无服务端缓存，AC-10）。
6. **角色删除的级联影响**：删除角色时 `role_permissions` 与 `user_roles` 中的关联行随外键级联删除；被移除角色的用户下一次请求立即失去对应权限；页面二次确认需说明。
7. **权限集合去重与覆盖式分配**：`PUT /roles/{id}/permissions` 的 `permission_ids` 为覆盖式集合，重复 id 不应产生重复关联（`role_permissions` 复合主键天然防重复）；空数组表示清空该角色权限。
8. **页面按钮隐藏与只读体验**：仅有 `role:list` 时列表正常浏览、搜索、分页，不显示“创建角色/编辑/分配权限/删除”入口且布局无异常；按钮隐藏不替代后端校验。
9. **403 与 401 区分**：操作返回业务码 403 时页面提示“无权限执行该操作”并保留登录态；返回 401 时清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，角色管理页既有操作可用；不因权限改造导致页面报错。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 角色 CRUD 接口保护 | 搜索/列表/详情/创建/更新/删除/分配权限接口绑定权限码 |
| 角色管理页面 | `/system/roles` 列表、搜索、分页、创建/编辑弹窗、分配权限弹窗、删除确认弹窗 |
| 按钮级权限 | 创建（`role:create`）、编辑（`role:update`）、删除（`role:delete`）、分配权限（`role:assign`）；查看（`role:list`） |
| 跨模块配合 | 分配权限弹窗加载权限列表依赖 `permission:list`；失败提示无权限 |
| 默认角色数据验收 | `admin` 角色含全部 46 条细粒度权限；`operator` 角色含 32 条业务权限（由权限模块初始化） |
| 静态原型 | `docs/design/prototypes/system/roles.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 7 个角色接口的 `require_permission` 绑定与后端测试 | 权限 CRUD、权限清单与 `init_data.py` 改造（权限模块计划书） |
| 角色管理页按钮权限、403 提示、分配权限弹窗加载失败处理 | 用户管理页分配角色（用户模块计划书） |
| 角色管理页静态原型与视角切换 | 组织/部门、权限继承、内置角色保护新规则、审批流 |
| 角色权限变更即时生效与级联删除验收 | 角色数据模型/表结构变更 |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/role/model.py` | `Role(id, code unique, name, description, permissions M:N selectin)`；关联表 `role_permissions(role_id, permission_id)` 复合主键、级联删除；关联表 `user_roles(user_id, role_id)` 复合主键、级联删除 |
| `src/modules/role/api.py` | 7 个路由：GET `/search`、POST `""`、GET `/{role_id}`、GET `/`、PUT `/{role_id}`、DELETE `/{role_id}`、PUT `/{role_id}/permissions`；均无鉴权依赖 |
| `src/modules/role/schema.py` | `RoleCreate{code,name,description?}`、`RoleUpdate{name?,description?}`、`RoleRead{id,code,name,description,permissions[]}`、`RoleAssignPermissions{permission_ids}` |
| `src/modules/role/service.py` | 角色创建/更新/删除/列表/分配权限业务逻辑 |
| `app/src/pages/system/Roles.tsx` | 角色列表（ID/编码/名称/描述/权限数/操作）、搜索、分页（PAGE_SIZE=5）、统计卡片（角色总数/当前页权限总数）、创建/编辑角色弹窗、分配权限弹窗（仅真实后端显示，`getPermissions()` 加载全量权限）、删除确认弹窗；按钮未做权限控制；错误仅 `console.error` |
| `app/src/services/api/system.ts`、`mock/system.ts` | 已有 `searchRoles`、`getRoles`、`createRole`、`updateRole`、`deleteRole`、`assignRolePermissions`、`getPermissions` |
| `init_data.py` | 当前 `ROLE_DEFS` 有 `admin`、`operator`；`operator` 权限为 `user:list`/`role:list`/`permission:list`（V2 由权限模块 Task 1 修正为业务 32 条） |

---

## 2. 架构设计

### 2.1 后端架构

```
role/api.py（API 层）
  ├─ GET    /roles/search                  Depends(require_permission(role:list))
  ├─ POST   /roles                         Depends(require_permission(role:create))
  ├─ GET    /roles/{role_id}               Depends(require_permission(role:list))
  ├─ GET    /roles/                        Depends(require_permission(role:list))
  ├─ PUT    /roles/{role_id}               Depends(require_permission(role:update))
  ├─ DELETE /roles/{role_id}               Depends(require_permission(role:delete))
  └─ PUT    /roles/{role_id}/permissions   Depends(require_permission(role:assign))
        │
        ▼
RoleService（既有逻辑不变：create_role / update_role / delete_role / list_roles / search_page / assign_permissions）
        │
        ▼
RoleRepository（BaseRepository）
        │
        ▼
Role ORM（roles + role_permissions + permissions selectin）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/role/api.py` | 7 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/role/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/system/Roles.tsx` | 按钮接入 `Permission`/`usePermission`；403 错误提示；分配权限弹窗加载失败（403）提示；保持列表/搜索/分页/弹窗行为 | Task 2 |
| `app/src/services/api/system.ts`/`mock/system.ts` | 既有方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/system/roles.html` | 静态原型（管理员/只读/仅 `role:assign` 视角） | Task 3 |

**路由顺序注意**：`GET /roles/search` 定义在 `GET /roles/{role_id}` 之前，`GET /roles/` 独立定义，V2 不调整注册顺序；`/roles/` 末尾斜杠沿用现有定义（PRD R-06），前端 `apiSystemService` 既有调用路径不变。

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/roles/search` | `role:list` | Query：`page`、`page_size`、`keyword`（按 `code`/`name`/`description` 既有搜索字段） | `PageResult<RoleRead>` | 分页搜索（角色管理页使用） |
| `GET /api/v1/roles/` | `role:list` | 无 | `RoleRead[]` | 全量角色列表（用户分配角色弹窗使用，需 `role:list`） |
| `GET /api/v1/roles/{role_id}` | `role:list` | 路径参数 | `RoleRead`（含 `permissions`） | 详情 |
| `POST /api/v1/roles` | `role:create` | `{code, name, description?}` | `RoleRead` | 创建角色；`code` 唯一 |
| `PUT /api/v1/roles/{role_id}` | `role:update` | `{name?, description?}` | `RoleRead` | 更新名称/描述；`code` 不可改 |
| `DELETE /api/v1/roles/{role_id}` | `role:delete` | 路径参数 | `null`（`ResponseSchema`） | 删除角色并级联删除关联 |
| `PUT /api/v1/roles/{role_id}/permissions` | `role:assign` | `{permission_ids: int[]}` | `RoleRead` | 覆盖式分配权限 |

`RoleRead` 字段：`id`（int）、`code`（string）、`name`（string）、`description`（string | null）、`permissions: PermissionRead[]`（每个元素含 `id`、`code`、`name`、`description`）。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/system/Roles.tsx` | 角色管理页 | 按钮权限包装、403 处理、弹窗加载失败提示 |
| `app/src/services/api/system.ts` | 真实后端调用：`searchRoles`、`getRoles`（`/roles/`）、`createRole`、`updateRole`、`deleteRole`、`assignRolePermissions`、`getPermissions`（`/permissions/`） | 无新增方法；依赖 `apiClient` 的 401/403 错误对象 |
| `app/src/services/mock/system.ts`、`services/system.ts` | Mock 实现与切换 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- “分配权限”按钮仅在非 Mock 模式且 `hasPermission('role:assign')` 时显示（沿用现有 `!USE_MOCK` 条件）。
- 点击“分配权限”时加载 `getPermissions()`（需 `permission:list`）；若返回 403，弹窗内容区显示“无权限执行该操作（缺少权限查看权限）”，不显示“暂无权限数据”空态，不关闭弹窗；用户已选权限来自当前行 `role.permissions`（无需额外请求）。
- 角色列表、创建、更新、删除、分配权限的 403 处理：显示提示，不清 token、不跳登录。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/system/roles` | 角色管理 | `role:list` | 系统管理 → 角色管理：`role:list` | `docs/design/prototypes/system/roles.html` |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v9_system.html` 基线。
- **原型内容**：标题区 + “创建角色”按钮；统计卡片（角色总数/当前页权限总数）；搜索框；角色表格；分页；创建/编辑角色弹窗；分配权限弹窗；删除确认弹窗；无权限/加载/空/403 状态；顶部视角切换“管理员 / 运营人员 / 只读（仅 `role:list`）/ 仅 `role:assign`（演示权限加载 403）”。
- **交互**：内联角色与权限数据；搜索过滤、分页、表单校验（编码必填且编辑禁用）、分配权限复选与分组展示（按模块分组更佳，可选）、删除确认、视角切换隐藏无权限按钮；仅 `role:assign` 视角展示权限列表 403 提示。

### 3.3 角色管理页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 角色管理                                       [ + 创建角色 ]  │
│ 管理系统角色和权限分配                                          │
├──────────────────────────────────────────────────────────────┤
│ ┌────────────────────┐ ┌────────────────────┐                │
│ │ 角色总数            │ │ 当前页权限总数       │                │
│ │ 3                  │ │ 83                 │                │
│ └────────────────────┘ └────────────────────┘                │
│                                                              │
│ [ 🔍 搜索角色名称、编码...                            ]       │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ ID  编码        名称       描述         权限数  操作        │ │
│ │ 1  [admin]     管理员     系统管理员…   46    ✏ 分配权限 🗑 │ │
│ │ 2  [operator]  运营人员   日常业务…     32    ✏ 分配权限 🗑 │ │
│ │ 3  [viewer]    只读      仅查看…        5    ✏ 分配权限 🗑 │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-5 / 共3条                             < 1 >           │
└──────────────────────────────────────────────────────────────┘

创建/编辑角色弹窗：
┌──────────────────────────────────────────────┐
│ 创建角色（或 编辑角色）                         │
│ 角色编码: [如 admin] （编辑时禁用）             │
│ 角色名称: [如 管理员]                           │
│ 描述:     [可选]                               │
│                        [取消]  [保存]          │
└──────────────────────────────────────────────┘

分配权限弹窗：
┌──────────────────────────────────────────────┐
│ 分配权限 — 运营人员                             │
│ ┌──────────────────────────────────────────┐ │
│ │ ☑ 查看模型供应商 (provider:list)           │ │
│ │ ☑ 创建模型供应商 (provider:create)         │ │
│ │ ☑ 查看模型 (model:list)                    │ │
│ │ ...（可滚动，按模块分组）                    │ │
│ └──────────────────────────────────────────┘ │
│ 加载失败（403）时：⚠ 无权限执行该操作（缺少权限查看权限）│
│                        [取消]  [保存]          │
└──────────────────────────────────────────────┘

删除确认弹窗：
┌──────────────────────────────────────────────┐
│ 确认删除                                       │
│ 确定要删除角色「运营人员」吗？此操作无法撤销。     │
│ 删除后该角色关联的用户将失去对应权限。            │
│                        [取消]  [删除]          │
└──────────────────────────────────────────────┘
```

### 3.4 页面元素与字段说明

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “角色管理”；副标题“管理系统角色和权限分配” |
| 创建角色按钮 | 文案“创建角色”；仅 `role:create` 时渲染；点击打开弹窗 |
| 统计卡片 | 角色总数（`total`）、当前页权限总数（当前页各角色 `permissions.length` 之和，沿用现有逻辑） |
| 搜索框 | 占位“搜索角色名称、编码...”；输入触发搜索并重置页码为 1（现有行为） |
| 表格列 | `ID`、`编码`（Badge outline）、`名称`、`描述`（为空显示 `-`）、`权限数`、`操作` |
| 操作列 | 编辑（铅笔图标，`title="编辑"`，`role:update`）、分配权限（文字按钮，仅真实后端 + `role:assign`）、删除（垃圾桶红色图标，`title="删除"`，`role:delete`）；无任何操作权限时隐藏操作列并保持表格布局 |
| 分页 | `Pagination` 组件，`PAGE_SIZE=5`，显示“显示 1-5 / 共 N 条” |
| 创建/编辑角色弹窗 | 字段：角色编码（创建必填、编辑禁用；占位“如: admin”）、角色名称（必填）、描述（可选）；错误行内红色提示；按钮“取消/保存（保存中...）”；成功后刷新列表 |
| 分配权限弹窗 | 标题“分配权限 — 角色名”；权限复选列表（名称 + `(code)`），打开时 `getPermissions()` 加载全量权限并以 `role.permissions` 回填；加载中显示加载态；403 显示无权限提示；空列表显示“暂无权限数据”（仅加载成功且确实为空时）；按钮“取消/保存（保存中...）”；保存成功刷新列表 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除角色「名称」吗？此操作无法撤销。”并补充“删除后该角色关联的用户将失去对应权限。”；按钮“取消/删除（红色）” |
| 空状态 | “暂无数据” |
| 加载态 | 表格“加载中...”行；弹窗按钮禁用/加载指示 |
| 无权限态 | 页面数据 403：显示“无权限执行该操作”；操作 403：Toast/提示条，保留当前列表 |
| 视角切换（原型） | 管理员：全部按钮；只读（`role:list`）：无创建/编辑/分配权限/删除；仅 `role:assign`：可见分配权限但权限加载 403 提示；运营人员：“系统管理”分组保留（仅 4 个仅登录扩展子项可见），用户/角色/权限管理子项隐藏，访问 `/system/roles` 显示 `/403` |

### 3.5 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看角色列表/搜索/分页/详情 | `role:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 创建角色 | `role:create` | 隐藏“创建角色”按钮；直接调 `POST /api/v1/roles` 返回 403 |
| 编辑角色 | `role:update` | 隐藏编辑入口；直接调 `PUT /api/v1/roles/{id}` 返回 403 |
| 删除角色 | `role:delete` | 隐藏删除入口；直接调 `DELETE /api/v1/roles/{id}` 返回 403 |
| 分配权限 | `role:assign` | 隐藏分配权限入口；直接调 `PUT /api/v1/roles/{id}/permissions` 返回 403 |
| 分配权限弹窗加载权限列表 | `permission:list`（跨模块） | 403 提示无权限，不显示空列表 |

### 3.6 页面交互流程

1. 进入 `/system/roles` → `AuthGuard` 校验登录 + `role:list` → 请求 `GET /roles/search?page=1&page_size=5&keyword=` → 展示列表/分页/统计卡片。
2. 创建/编辑角色：校验字段 → `POST /roles` 或 `PUT /roles/{id}` → 刷新列表；编码重复等错误显示后端 `message`。
3. 分配权限：`getPermissions()` → 勾选 → `PUT /roles/{id}/permissions` → 刷新列表；403 按 3.4 提示；`permission:list` 缺失导致加载 403 时仅提示不保存。
4. 删除角色：确认 → `DELETE /roles/{id}` → 刷新列表；403 提示、401 跳登录。
5. 搜索/分页：重置页码与 `load()`；请求失败展示错误提示而非空白。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Role {
        +int id
        +string code
        +string name
        +string description
        +datetime created_at
        +datetime updated_at
        +assignPermissions(permissionIds) void
    }
    class Permission {
        +int id
        +string code
        +string name
        +string description
    }
    class User {
        +int id
        +string username
        +bool is_superuser
    }
    class RolePermission {
        +int roleId
        +int permissionId
    }
    class UserRole {
        +int userId
        +int roleId
    }

    Role "*" --> "*" Permission : 拥有 (role_permissions)
    Role "*" --> "*" User : 分配给 (user_roles)
    RolePermission ..> Role : 关联
    RolePermission ..> Permission : 关联
    UserRole ..> Role : 关联
    UserRole ..> User : 关联
```

> 说明：`RolePermission`、`UserRole` 为关联表概念对象，对应物理表 `role_permissions`、`user_roles`；`Role.permissions` 以 `lazy="selectin"` 加载。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    ROLES {
        bigint id PK "主键，自增"
        varchar(100) code UK "角色编码，唯一"
        varchar(100) name "角色名称"
        varchar(200) description "角色描述，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    PERMISSIONS {
        bigint id PK "主键，自增"
        varchar(100) code UK "权限编码，唯一"
        varchar(100) name "权限名称"
        varchar(200) description "权限描述，可空"
        datetime created_at
        datetime updated_at
    }
    ROLE_PERMISSIONS {
        bigint role_id PK,FK "角色ID → roles.id ON DELETE CASCADE"
        bigint permission_id PK,FK "权限ID → permissions.id ON DELETE CASCADE"
    }
    USER_ROLES {
        bigint user_id PK,FK "用户ID → users.id ON DELETE CASCADE"
        bigint role_id PK,FK "角色ID → roles.id ON DELETE CASCADE"
    }

    ROLES ||--o{ ROLE_PERMISSIONS : "拥有权限"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "授予角色"
    ROLES ||--o{ USER_ROLES : "分配给用户"
```

### 4.3 数据字典

**表：`roles`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `code` | VARCHAR(100) | 否 | — | UNIQUE | 角色编码（`admin`、`operator`、自定义），创建后不可修改 |
| `name` | VARCHAR(100) | 否 | — | — | 角色名称 |
| `description` | VARCHAR(200) | 是 | NULL | — | 角色描述 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`role_permissions`（V2 无结构变更）**

| 字段 | 类型 | 空 | 键/约束 | 说明 |
|------|------|----|---------|------|
| `role_id` | BIGINT | 否 | PK, FK → `roles.id` ON DELETE CASCADE | 角色 ID |
| `permission_id` | BIGINT | 否 | PK, FK → `permissions.id` ON DELETE CASCADE | 权限 ID |

**表：`permissions`（角色模块只读）**

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| `id` | BIGINT | PK | 主键 |
| `code` | VARCHAR(100) | UNIQUE | 权限编码，如 `role:list`、`agent:*` |
| `name` | VARCHAR(100) | 非空 | 权限名称 |
| `description` | VARCHAR(200) | 可空 | 描述 |

### 4.4 约束、索引与 V2 变更

- 唯一索引：`roles.code`、`permissions.code`；复合主键：`role_permissions(role_id, permission_id)`、`user_roles(user_id, role_id)`。
- 外键级联：删除角色 → 删除 `role_permissions` 与 `user_roles` 中对应关联；删除权限 → 删除 `role_permissions` 中对应关联。
- 分配权限为覆盖式：`PUT /roles/{id}/permissions` 以 `permission_ids` 集合替换 `role_permissions` 中该角色关联（既有逻辑不改）；空集合表示清空。
- **V2 数据库变更：无 DDL**。仅数据初始化（权限模块 Task 1 负责）：确保 `admin`/`operator` 默认角色存在，并同步默认角色权限集合（`admin` 46 条细粒度、`operator` 32 条业务权限），保留其他自定义角色与其权限。
- 性能：`Role.permissions` 使用 `lazy="selectin"`，列表/详情一次查询自动加载权限集合；V2 不改变加载策略。

---

## 5. 实施计划（任务拆分）

### Task 1: 角色接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/role/api.py`
- Test: `test/test_role_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.ROLE_LIST/CREATE/UPDATE/DELETE/ASSIGN`
- Produces: 7 个角色接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_role_api.py` 编写失败测试：
  - `test_role_list_requires_role_list`：无 token → 401；`operator` 调用 `/roles/search`、`/roles/`、`/roles/{id}` → 403；仅 `role:list` 账号 → 200。
  - `test_role_write_endpoints_forbidden_for_readonly`：仅 `role:list` 用户调用 `POST /roles`、`PUT /roles/{id}`、`DELETE /roles/{id}`、`PUT /roles/{id}/permissions` → 业务码 403 且角色/关联数据未变。
  - `test_admin_role_crud_and_assign_permissions`：`admin` 创建角色 → 分配权限（`permission_ids`）→ 详情含权限 → 更新名称/描述 → 删除成功；响应结构保持 V1（`RoleRead` 嵌套 `permissions`）。
  - `test_role_permission_change_takes_effect_next_request`：为用户分配该角色后修改角色权限，下一次请求权限判定即时变化（AC-10）。
  - `test_assign_permissions_dedup_and_clear`：重复 `permission_ids` 不产生重复关联；空数组清空角色权限。
  运行 `pytest test/test_role_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/role/api.py`：7 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；保持 `GET /roles/` 路径与现有响应模型不变。
- [ ] **Step 3:** 运行 `pytest test/test_role_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 角色管理页按钮权限与 403 处理

**Files:**
- Modify: `app/src/pages/system/Roles.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('role:create' | 'role:update' | 'role:delete' | 'role:assign' | 'role:list')`；`apiSystemService.getPermissions` 错误对象
- Produces: 按钮显隐；列表/弹窗 403 提示；原有功能行为不变

- [ ] **Step 1:** 用 `Permission`/`usePermission` 包装“创建角色”按钮与每行“编辑”“分配权限”“删除”按钮：`role:create`、`role:update`、`role:assign`、`role:delete` 分别控制；无任何行操作权限时隐藏操作列；保留“分配权限仅在真实后端显示”的既有条件。
- [ ] **Step 2:** 增加错误处理：
  - 列表加载失败：`code === 403` 显示“无权限执行该操作”状态块；其他错误显示错误信息。
  - 创建/编辑/删除/分配权限失败：`code === 403` 提示“无权限执行该操作”并保留当前数据；其他错误显示后端 `message`。
  - 分配权限弹窗：`getPermissions()` 返回 403 时显示“无权限执行该操作（缺少权限查看权限）”，不显示“暂无权限数据”，不抛出未处理 Promise 异常。
- [ ] **Step 3:** 手工验证（真实后端）：
  - `admin`：创建/编辑/删除/分配权限全部可用（AC-13 回归）。
  - 仅 `role:list`：可浏览/搜索/分页；无创建/编辑/分配权限/删除按钮；直接调用写接口 403 且数据未变。
  - 仅有 `role:assign` 无 `permission:list` 的自定义账号：分配权限弹窗提示无权限，非空列表。
  - `operator`：“系统管理”分组保留（4 个仅登录扩展子项可见），仅隐藏用户管理/角色管理/权限管理子项；直接访问 `/system/roles` 显示 `/403`。
  - Mock 模式：页面正常打开与操作（AC-23 部分）。
- [ ] **Step 4:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 角色管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/system/roles.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v9_system.html`、`app/src/pages/system/Roles.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.6 规范
- Produces: 角色管理页静态 HTML+CSS+JS 原型（含 4 种权限视角）

- [ ] **Step 1:** 按 3.3 线框制作：标题区、统计卡片、搜索框、角色表格、分页、创建/编辑弹窗、分配权限弹窗（按模块分组权限列表）、删除确认弹窗、空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联角色与权限数据、搜索过滤、分页、弹窗校验、权限复选与回填、视角切换（管理员/运营人员/只读/仅 `role:assign` 展示权限加载 403）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.4 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 角色模块验收与回归

**Files:**
- Test: 运行 `test/test_role_api.py`、`test/test_rbac_route_coverage.py`、`test/test_init_data.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物、权限模块 Task 1（默认角色权限）
- Produces: AC-04、AC-05、AC-06、AC-10、AC-12（角色部分）、AC-13（角色部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `role:list`、仅 `role:assign`（无 `permission:list`）账号分别验证 2.2 节接口清单与 3.5 节按钮矩阵。
- [ ] **Step 2:** 验证角色权限变更即时生效（AC-10）；删除角色后关联 `user_roles`/`role_permissions` 级联删除；`admin`/`operator` 默认角色权限集合符合 46/32 条。
- [ ] **Step 3:** 前端手工验证菜单/路由/按钮/弹窗 403 提示与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用角色受保护接口 | `GET /api/v1/roles/`、`POST /api/v1/roles` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用角色接口 | 全部放行，角色 CRUD/分配权限正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权角色接口 | 仅 `role:list` 可浏览；仅 `role:assign` 可分配权限 | Task 1/4 |
| AC-06 | 普通用户调用未授权接口 | `operator` 调用 `POST /api/v1/roles` → 业务码 403 且数据未修改 | Task 1/4 |
| AC-10 | 角色权限变更即时生效 | 修改角色权限后该角色用户下一次请求按新权限判定 | Task 1/4 |
| AC-12 | 初始化后的角色权限 | `admin` 角色 46 条；`operator` 角色 32 条业务权限且不含系统管理权限 | Task 4（初始化由权限模块） |
| AC-13 | `admin` 原有角色接口回归 | 请求参数、成功响应结构与 V1 一致（含 `GET /roles/` 路径） | Task 1/4 |
| AC-17 | 运营人员登录 | 系统管理分组保留（4 个仅登录扩展子项可见），仅隐藏角色管理子项；直接访问 `/system/roles` 显示 `/403` | Task 2/4（框架由前端权限控制模块提供） |

补充验收：
- 仅 `role:list` 用户可浏览列表；无创建/编辑/分配权限/删除按钮。
- 分配权限弹窗在缺少 `permission:list` 时提示无权限，不显示空列表。
- 角色管理页 403 提示“无权限执行该操作”且保留登录态；401 跳登录。
- `GET /api/v1/roles/` 末尾斜杠路径保持兼容。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| ROLE-R-01 | 分配权限弹窗依赖 `permission:list`，仅有 `role:assign` 的角色无法完成分配 | 跨模块权限依赖 | 前端提示无权限；文档/原型标注需同时授予 `permission:list`；后端不自动放行（PRD 6.2） |
| ROLE-R-02 | 现有删除角色无“内置角色保护”，可删除 `admin`/`operator` 默认角色 | 可能误删导致默认角色权限配置丢失、用户失去权限 | V2 不修改业务逻辑；页面删除确认增加影响说明；建议后续版本增加内置角色保护（非 V2 范围，登记评审） |
| ROLE-R-03 | 旧库 `operator` 角色权限集合与 V2 目标不一致 | 初始化需同步修正 | 由权限模块 `init_data.py` 按目标集合同步；保留自定义角色权限不动 |
| ROLE-R-04 | `GET /roles/` 末尾斜杠与前端调用路径耦合 | 改路径会破坏兼容 | 保持现有路径与调用不变（PRD R-06）；路由顺序避免 `/search` 被捕获 |
| ROLE-R-05 | 当前页面错误仅 `console.error`，无用户提示 | 403/401 无反馈 | Task 2 增加错误提示；依赖 `ApiError.code` 契约 |
| ROLE-R-06 | `RoleRead.permissions` 嵌套返回完整权限对象，角色列表响应较大 | 列表页响应体积 | 保持 V1 结构不变；列表分页 PAGE_SIZE=5；后续如需瘦身另提需求 |
| ROLE-R-07 | 空 `permission_ids` 会清空角色权限 | 操作不可逆 | 弹窗保存为覆盖式；页面可提示“将覆盖该角色现有权限配置”；验收覆盖 |
| ROLE-R-08 | 用户被移除角色后前端菜单需刷新/重新登录才更新 | 体验时差 | 后端即时生效（AC-10）；前端按 PRD R-07 下次加载 `/auth/me` 更新 |
