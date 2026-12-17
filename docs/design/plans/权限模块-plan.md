# 权限模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 权限模块（CHG-03）：补全 46 条细粒度权限码清单与默认角色权限（`admin` 全量、`operator` 仅业务模块 32 条），在权限管理页与后端接口上落地 `permission:*` 权限码校验，并改造 `init_data.py` 实现幂等、兼容既有 V1 数据库的初始化。

**Architecture:** 后端沿用 `Permission` ORM + `PermissionRepository` + `PermissionService` + `permission/api.py` 既有五件套，只在 API 层追加 `require_permission` 依赖；权限 CRUD 业务逻辑与表结构不变。初始数据由根目录 `init_data.py` 负责：按 `code` upsert 权限记录、按 `code` upsert 默认角色、按目标集合同步 `admin`/`operator` 角色的 `role_permissions`、确保 `admin` 用户关联 `admin` 角色、可选创建 `operator` 演示账号；其他自定义角色与业务数据保持不动。前端 `/system/permissions` 页面接入 `permission:create/update/delete` 按钮级权限控制，保持既有列表/搜索/分页/弹窗交互。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4.2、4.3、6.1～6.4、7.4～7.6、8、10、11、12 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`。

---

## Global Constraints

- **权限记录与表结构不变**：沿用 `permissions(id, code, name, description, created_at, updated_at)`、`roles`、`role_permissions`；V2 不新增表、不修改列结构、无需 Alembic 迁移。
- **权限码规范**：`<模块>:<操作>`，全小写、冒号分隔；模块取值 `user`、`role`、`permission`、`provider`、`model`、`prompt`、`knowledge`、`tool`、`agent`；新库初始化**只创建细粒度权限码**（PRD 6.3 共 46 条），**不主动创建** `模块:*` 通配权限记录；既有数据库已存在的通配记录保留有效，判定按精确 + `<模块>:*` 匹配。
- **新建权限记录不会自动保护任何接口**：接口所需权限码必须由代码在路由上显式声明并绑定（授权模块与各模块计划书）；权限管理页只维护权限数据，不改变路由保护行为。
- **权限 CRUD 接口绑定（PRD 6.2.1）**：`GET /api/v1/permissions/search`、`GET /api/v1/permissions/`、`GET /api/v1/permissions/{permission_id}` → `permission:list`；`POST /api/v1/permissions` → `permission:create`；`PUT /api/v1/permissions/{permission_id}` → `permission:update`；`DELETE /api/v1/permissions/{permission_id}` → `permission:delete`。
- **权限更新约束**：`code` 创建后不可修改（现有 `PermissionUpdate` 仅含 `name`、`description`）；`code` 唯一；创建时建议校验格式 `模块:操作`（前端提示 + 后端由既有业务/数据库唯一约束保证）。
- **默认角色权限（PRD 6.4）**：`admin` 角色拥有 6.3 全部 46 条细粒度权限；`operator` 角色拥有 `provider`、`model`、`prompt`、`knowledge`、`tool`、`agent` 六个模块全部细粒度权限（5+4+5+7+6+5 = 32 条），**不含** `user:*`、`role:*`、`permission:*`。
- **初始化幂等要求（PRD 6.4、AC-11、AC-12）**：重复执行不产生重复权限/关联；不覆盖用户自定义角色/权限、不删除已有数据；已存在权限按 `code` 补齐/更新名称与描述；兼容已执行 V1 初始化的数据库（补齐缺失权限码并修正 `admin`/`operator` 默认角色权限集合）；保留其他自定义角色及其权限。
- **演示账号**：保持 `admin` / `123456`（`is_superuser = true`，关联 `admin` 角色）；建议补充 `operator` / `123456`（非超管、关联 `operator` 角色），若账号已存在则跳过创建（不修改既有账号）。
- **公共/仅登录边界不变**：白名单 `GET /health`、`GET/POST /api/v1/captcha`、`POST /api/v1/auth/login`；仅登录 `GET /api/v1/users/me`、`GET /api/v1/auth/me`（不属本模块）。
- **前端按钮权限（PRD 7.6）**：权限管理页“创建权限 / 编辑 / 删除”分别对应 `permission:create` / `permission:update` / `permission:delete`；无权限隐藏（不渲染），有权限保持 V1 行为；仅查看权限用户可浏览列表/详情。
- **页面权限**：`/system/permissions` 路由需要 `permission:list`；侧边栏“系统管理 → 权限管理”菜单需要 `permission:list`（菜单过滤由前端权限控制模块统一实现）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **`init_data.py` 对旧库的幂等性**：当前 `seed_auth` 在 `users` 表非空时整体 `return`，导致旧库永远不会补齐权限与修正默认角色权限；V2 必须改为逐实体 upsert（权限按 `code`、角色按 `code`、默认角色权限按目标集合同步），重复执行两次结果稳定。
2. **`operator` 默认权限集合准确性**：当前 V1 初始化给 `operator` 的是 `user:list`/`role:list`/`permission:list`（错误方向）；V2 必须修正为 6 个业务模块的 32 条细粒度权限，且不包含任何 `user:*`/`role:*`/`permission:*`；`admin` 角色为全部 46 条。
3. **不破坏既有数据**：同步默认角色权限时只处理 `admin`/`operator` 两个默认角色；不得删除或覆盖自定义角色及其 `role_permissions`；不得删除既有权限记录（含旧库中的 `agent:*` 等通配记录，保留其数据并使判定继续有效）。
4. **新库不创建通配权限**：全新数据库执行 `init_data.py` 后，`permissions` 表不含 `模块:*` 记录，只有 46 条细粒度权限。
5. **权限删除的级联影响**：删除权限记录时 `role_permissions` 中关联行随外键 `ON DELETE CASCADE` 删除；删除页面需二次确认并提示影响；不得误删管理员仍在使用的关键权限（现有业务逻辑保持不变，仅提示）。
6. **权限页按钮权限与接口校验一致**：`permission:list` 用户可查看列表；无 `permission:create/update/delete` 时对应入口隐藏；直接调用 `POST/PUT/DELETE /api/v1/permissions*` 必须被后端 403 拒绝且数据未修改。
7. **权限变更即时生效**：新增/修改/删除权限后，相关用户的下一次请求按新权限集合判定（无服务端缓存）；删除权限后原持有该权限的用户立即失去对应接口访问能力。
8. **预留 `user:update`**：PRD 6.3 要求保留该权限项，`admin` 角色应包含它；`operator` 不含任何 `user:*`（包括 `user:update`）。
9. **演示账号冲突**：若旧库已存在用户名 `operator`，`init_data.py` 必须跳过创建且不修改其密码/角色/启用状态。
10. **页面/原型无权限状态**：原型需展示管理员（全部按钮）与只读（无写按钮）两种视角，隐藏按钮后页面布局不异常、无 JS 错误。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 权限清单管理 | 维护 9 个模块 46 条细粒度权限码（名称、描述、模块归属） |
| 权限 CRUD | 权限分页搜索、全量列表、详情、创建、更新（名称/描述）、删除 |
| 接口权限保护 | 6 个权限接口绑定 `permission:list/create/update/delete` |
| 默认角色权限初始化 | `admin` 全量 46 条；`operator` 业务 32 条；兼容旧库修正 |
| 演示账号初始化 | `admin/123456`（超管 + `admin` 角色）；可选 `operator/123456`（`operator` 角色，冲突跳过） |
| 权限管理页面 | `/system/permissions` 列表、搜索、分页、创建/编辑/删除弹窗、模块标签与统计卡片 |
| 静态原型 | `docs/design/prototypes/system/permissions.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| `permissions` 表数据补齐与初始化幂等改造（`init_data.py`） | 权限表结构变更、新增权限组表、权限继承模型 |
| 权限 CRUD 接口追加 `permission:*` 权限依赖 | 角色 CRUD 与角色分配权限交互（角色模块计划书） |
| 权限管理页按钮级权限接入与 403 提示 | 用户管理/角色管理页面（用户/角色模块计划书） |
| 权限管理页静态原型与无权限视角 | 动态路由后端下发、权限申请审批流、数据权限 |
| 权限码清单与默认角色映射验收（AC-11、AC-12） | 通配权限 `模块:*` 的自动创建（新库不创建） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/permission/model.py` | `Permission(id, code unique, name, description, created_at, updated_at)` |
| `src/modules/permission/api.py` | 6 个接口（search、`/`、`/{id}`、POST、PUT、DELETE），均无鉴权依赖 |
| `src/modules/permission/schema.py` | `PermissionCreate{code,name,description}`、`PermissionUpdate{name,description}`、`PermissionRead{id,code,name,description}` |
| `src/modules/role/model.py` | `role_permissions(role_id, permission_id)` 复合主键，级联删除 |
| `init_data.py` | `PERM_DEFS` 仅 12 条（含 `agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*` 通配）；`ROLE_DEFS` 含 `admin`/`operator`；`seed_auth` 在 `users` 非空时整体跳过；`operator` 初始被授予 `user:list`/`role:list`/`permission:list`；仅创建 `admin` 用户 |
| `app/src/pages/system/Permissions.tsx` | 完整 CRUD + 分页（PAGE_SIZE=5）+ 搜索 + 模块标签/统计卡片 + 弹窗；按钮未做权限控制；错误仅 `console.error` |
| `app/src/App.tsx` | `/system/permissions` 路由由 `AuthGuard` 包裹（当前仅校验 token） |
| `app/src/layouts/DashboardLayout.tsx` | “系统管理 → 权限管理”菜单固定显示 |

---

## 2. 架构设计

### 2.1 后端架构

```
permission/api.py（API 层）
  ├─ GET  /permissions/search        Depends(require_permission(permission:list))
  ├─ GET  /permissions/              Depends(require_permission(permission:list))
  ├─ GET  /permissions/{permission_id} Depends(require_permission(permission:list))
  ├─ POST /permissions               Depends(require_permission(permission:create))
  ├─ PUT  /permissions/{permission_id} Depends(require_permission(permission:update))
  └─ DELETE /permissions/{permission_id} Depends(require_permission(permission:delete))
        │
        ▼
PermissionService（既有业务逻辑不变）
        │
        ▼
PermissionRepository（BaseRepository：get_page / get_all / CRUD）
        │
        ▼
Permission ORM（permissions 表）

init_data.py（数据初始化，独立于 API）
  PERM_DEFS（46 条权限定义）
  ROLE_DEFS（admin / operator 角色定义）
  seed_auth()：按 code upsert 权限 → upsert 默认角色 → 同步默认角色权限集合
               → 确保 admin 用户及 admin 角色关联 → 可选创建 operator 演示账号
```

文件与职责：

| 文件 | 变更内容 | 归属任务 |
|------|---------|---------|
| `src/modules/permission/api.py` | 6 个路由追加 `require_permission` 依赖 | Task 2 |
| `src/modules/permission/service.py` / `repository.py` / `model.py` | 不改业务逻辑、不改模型 | — |
| `src/modules/permission/schema.py` | 保持 `PermissionCreate/Update/Read` 不变 | — |
| `init_data.py` | 补全 `PERM_DEFS`（46 条）、默认角色权限映射、`seed_auth` 幂等改造、可选 `operator` 演示账号；保持其他业务演示数据播种逻辑不变（仍按表非空跳过） | Task 1 |
| `src/core/permissions.py` | `PermissionCode` 常量（由授权模块 Task 1 新建；本模块不重复定义） | 依赖 |
| `app/src/pages/system/Permissions.tsx` | 按钮接入 `Permission`/`usePermission`；403 错误提示；保持列表/搜索/分页/弹窗行为 | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/permissions/search` | `permission:list` | Query：`page`（默认 1）、`page_size`（默认 10，1～100）、`keyword`（可选，按 code/name/description 模糊搜索，沿用现有 `SEARCH_FIELDS`） | `PageResult<PermissionRead>`：`items[]`、`total`、`page`、`page_size` | 分页搜索 |
| `GET /api/v1/permissions/` | `permission:list` | 无 | `PermissionRead[]` | 全量列表（角色分配权限弹窗使用，需 `permission:list`） |
| `GET /api/v1/permissions/{permission_id}` | `permission:list` | 路径参数 `permission_id` | `PermissionRead` | 详情 |
| `POST /api/v1/permissions` | `permission:create` | `{code, name, description?}` | `PermissionRead` | 创建；`code` 唯一，格式建议 `模块:操作` |
| `PUT /api/v1/permissions/{permission_id}` | `permission:update` | `{name?, description?}` | `PermissionRead` | 更新；`code` 不可修改 |
| `DELETE /api/v1/permissions/{permission_id}` | `permission:delete` | 路径参数 | `null`（`ResponseSchema`） | 删除；关联 `role_permissions` 级联删除 |

`PermissionRead` 字段：`id`（int）、`code`（string）、`name`（string）、`description`（string | null）。

### 2.3 权限清单（PRD 6.3，46 条细粒度权限）

| 模块 | 权限码 | 名称 | 默认归属 `admin` | 默认归属 `operator` |
|------|--------|------|:---:|:---:|
| 用户 | `user:list` | 查看用户 | ✅ | ❌ |
| 用户 | `user:create` | 创建用户 | ✅ | ❌ |
| 用户 | `user:update` | 修改用户（预留，当前无对应接口） | ✅ | ❌ |
| 用户 | `user:delete` | 删除用户 | ✅ | ❌ |
| 用户 | `user:assign` | 分配用户角色 | ✅ | ❌ |
| 角色 | `role:list` | 查看角色 | ✅ | ❌ |
| 角色 | `role:create` | 创建角色 | ✅ | ❌ |
| 角色 | `role:update` | 修改角色 | ✅ | ❌ |
| 角色 | `role:delete` | 删除角色 | ✅ | ❌ |
| 角色 | `role:assign` | 分配角色权限 | ✅ | ❌ |
| 权限 | `permission:list` | 查看权限 | ✅ | ❌ |
| 权限 | `permission:create` | 创建权限 | ✅ | ❌ |
| 权限 | `permission:update` | 修改权限 | ✅ | ❌ |
| 权限 | `permission:delete` | 删除权限 | ✅ | ❌ |
| 供应商 | `provider:list` | 查看模型供应商 | ✅ | ✅ |
| 供应商 | `provider:create` | 创建模型供应商 | ✅ | ✅ |
| 供应商 | `provider:update` | 修改模型供应商 | ✅ | ✅ |
| 供应商 | `provider:delete` | 删除模型供应商 | ✅ | ✅ |
| 供应商 | `provider:test` | 测试供应商连接 | ✅ | ✅ |
| 模型 | `model:list` | 查看模型 | ✅ | ✅ |
| 模型 | `model:create` | 添加模型 | ✅ | ✅ |
| 模型 | `model:update` | 修改模型 | ✅ | ✅ |
| 模型 | `model:delete` | 删除模型 | ✅ | ✅ |
| Prompt | `prompt:list` | 查看 Prompt | ✅ | ✅ |
| Prompt | `prompt:create` | 创建 Prompt | ✅ | ✅ |
| Prompt | `prompt:update` | 修改 Prompt | ✅ | ✅ |
| Prompt | `prompt:delete` | 删除 Prompt | ✅ | ✅ |
| Prompt | `prompt:publish` | 发布/回滚 Prompt | ✅ | ✅ |
| 知识库 | `knowledge:list` | 查看知识库/文档/分段 | ✅ | ✅ |
| 知识库 | `knowledge:create` | 创建知识库 | ✅ | ✅ |
| 知识库 | `knowledge:update` | 修改知识库及配置 | ✅ | ✅ |
| 知识库 | `knowledge:delete` | 删除知识库 | ✅ | ✅ |
| 知识库 | `knowledge:document` | 管理知识库文档（上传/删除/重试） | ✅ | ✅ |
| 知识库 | `knowledge:segment` | 管理知识库分段（编辑/删除） | ✅ | ✅ |
| 知识库 | `knowledge:test` | 知识库检索测试 | ✅ | ✅ |
| 工具 | `tool:list` | 查看工具 | ✅ | ✅ |
| 工具 | `tool:create` | 注册工具 | ✅ | ✅ |
| 工具 | `tool:update` | 修改工具 | ✅ | ✅ |
| 工具 | `tool:delete` | 删除工具 | ✅ | ✅ |
| 工具 | `tool:operate` | 启用/禁用工具 | ✅ | ✅ |
| 工具 | `tool:test` | 测试工具 | ✅ | ✅ |
| Agent | `agent:list` | 查看 Agent | ✅ | ✅ |
| Agent | `agent:create` | 创建 Agent | ✅ | ✅ |
| Agent | `agent:update` | 修改 Agent | ✅ | ✅ |
| Agent | `agent:delete` | 删除 Agent | ✅ | ✅ |
| Agent | `agent:operate` | 启动/停止/发布/回滚 Agent | ✅ | ✅ |

- 计数：`user` 5 + `role` 5 + `permission` 4 + `provider` 5 + `model` 4 + `prompt` 5 + `knowledge` 7 + `tool` 6 + `agent` 5 = **46 条**；`operator` 为后 6 个业务模块 = 5+4+5+7+6+5 = **32 条**。
- 通配兼容：新库初始化不创建 `模块:*`；既有库已存在的 `agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*` 等权限记录保留有效，`has_permission` 按通配规则匹配（授权模块 Task 1）。

### 2.4 `init_data.py` 初始化设计（幂等与兼容旧库）

**当前行为与问题**：`seed_auth` 在 `users` 表有任意记录时直接 `return`，旧库无法补齐权限；`PERM_DEFS` 只有 12 条；`operator` 初始权限为查看类权限，与 V2 相反；`operator` 演示账号不存在。

**V2 目标流程**（`seed_auth` 改造，其他 `seed_*` 保持不变）：

1. **权限 upsert**：遍历 46 条 `PERM_DEFS`（`code`、`name`、`description`），查已有 `permissions` 记录：
   - 不存在 → 插入新权限记录；
   - 已存在 → 按 `code` 更新 `name` 与 `description`（不改 `id`、不删除其他记录、不动既有通配记录）。
2. **默认角色 upsert**：按 `ROLE_DEFS` 的 `admin`（管理员）、`operator`（运营人员）查 `roles`：
   - 不存在 → 创建；
   - 已存在 → 保留既有记录（可更新名称/描述或保持原值，但不得改变角色的用户关联）；不删除任何其他角色。
3. **默认角色权限同步**：
   - 计算 `admin` 目标权限集合 = 46 条细粒度权限对应的 `permission.id`；计算 `operator` 目标集合 = 32 条业务权限对应 `id`；
   - 读取 `role_permissions` 中默认角色现有权限集合，仅对 `admin`、`operator` 两个角色做集合修正：补齐缺失关联、移除目标集合之外的关联（包括旧库中分配给默认角色的通配权限关联，但**不删除 `permissions` 表中的通配记录本身**）；
   - 其他自定义角色的 `role_permissions` 不做任何增删。
4. **管理员账号与角色关联**：
   - `admin` 用户不存在 → 创建（`username=admin`、`email=admin@example.com`、密码 `123456` bcrypt 哈希、`is_superuser=true`、`is_active=true`）；
   - 已存在 → 不修改密码/邮箱/超管标志（保留用户自定义修改），仅确保 `user_roles` 中存在 `(admin.id, admin_role.id)` 关联（幂等插入）。
5. **可选运营演示账号**：
   - 查 `users.username = 'operator'`：不存在 → 创建（密码 `123456` bcrypt 哈希、`is_superuser=false`、`is_active=true`），并插入 `(operator_user.id, operator_role.id)` 关联；
   - 已存在 → 跳过创建，不修改其任何字段或角色关联（PRD 6.4“若与既有账号冲突则跳过创建”）。
6. **业务演示数据**：`seed_providers_and_models`、`seed_prompts`、`seed_knowledge`、`seed_tools`、`seed_agents` 保持现有“表非空则跳过”的幂等逻辑，不修改其数据内容与表结构。
7. **事务与输出**：所有变更在同一事务提交；输出创建/更新统计（权限新增数/更新数、角色权限关联变化数、账号创建结果），便于验收。

**幂等验证矩阵**：

| 场景 | 执行次数 | 预期 |
|------|---------|------|
| 全新空库 | 1 次 | `permissions` 恰有 46 条细粒度权限（无通配）；`roles` 含 `admin`/`operator`；`role_permissions` 中 `admin` 46 条、`operator` 32 条；`users` 含 `admin`（超管）、`operator`（非超管）；`admin` 关联 `admin` 角色，`operator` 关联 `operator` 角色；业务演示数据正常创建 |
| 全新空库 | 连续 2 次 | 权限/角色/关联/账号数量与第 1 次完全一致，无重复记录、无唯一键错误 |
| 已有 V1 数据的库 | 连续 2 次 | V1 旧库原有 12 条权限 = 7 条细粒度（`user:list/create/update/delete`、`role:list/assign`、`permission:list`）+ 5 条通配（`agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*`，保留）；补齐缺失的 **39 条**细粒度权限（46 − 7），升级后 `permissions` 共 **51 条**（46 条细粒度 + 5 条保留通配），无重复；`admin` 角色仅关联 46 条细粒度；`operator` 角色仅关联 32 条业务权限（不含通配关联）；若已有 `operator` 账号则跳过；自定义角色及其权限、`admin` 用户密码等既有数据保持不变 |
| 已有自定义角色的库 | 连续 2 次 | 自定义角色、其 `role_permissions`、自定义权限记录均不被删除或修改 |

### 2.5 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/system/Permissions.tsx` | 权限管理页 | 按钮统一用 `Permission` 组件或 `usePermission` 包裹；删除/创建/更新失败时读取 `ApiError.code === 403` 显示“无权限执行该操作”；保持搜索、分页（PAGE_SIZE=5）、模块标签、统计卡片、弹窗行为不变 |
| `app/src/services/api/system.ts`、`mock/system.ts` | 权限 CRUD 服务（既有） | 不新增接口；保持分页/全量/CRUD 方法；错误对象保留 `code`（来自 `apiClient` 改造） |
| `app/src/services/system.ts` | Mock/API 切换导出（既有） | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | **由前端权限控制模块计划书实现**，本模块只消费 |
| `app/src/contexts/AuthContext.tsx` 的 `hasPermission` 规则 | 超管/`*`/精确/模块通配 | 与后端一致 |

- **加载权限**：页面进入时由 `AuthGuard` 取 `permission:list` 校验，通过后渲染页面；页面数据请求 `GET /permissions/search` 同样受后端 `permission:list` 校验。
- **错误处理**：列表加载 403 → 页面提示无权限（不视为空列表）；操作 403 → 提示“无权限执行该操作”，保留当前数据；401 → 由 `apiClient` 统一清理登录态跳 `/login`。
- **Mock 模式**：Mock 用户为超管，权限页所有按钮可见，既有 Mock 行为保持不变。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/system/permissions` | 权限管理 | `permission:list` | 系统管理 → 权限管理：`permission:list` | `docs/design/prototypes/system/permissions.html` |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件原型，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v9_system.html` 视觉基线。
- **原型内容**：顶部标题与说明、“创建权限”按钮；统计卡片；搜索框；权限表格（模块标签、编码、名称、描述、操作）；分页；创建/编辑弹窗；删除确认弹窗；错误/空/加载态；顶部“视角切换：管理员 / 只读（仅 `permission:list`）”用于演示按钮显隐。
- **交互实现**：搜索过滤（前端内存过滤）、分页切换、创建/编辑弹窗打开与校验（编码格式提示 `模块:操作`、编辑时编码禁用）、删除二次确认、模拟 403 提示、视角切换隐藏无权限按钮；数据内联 JS 数组（含全部 9 个模块示例）。

### 3.3 权限管理页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 权限管理                                      [ + 创建权限 ]   │
│ 管理系统权限项，分配给角色使用                                  │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ │
│ │ 总权限数  │ │ 用户模块  │ │ 角色模块  │ │ 权限模块  │ │ 业务模块  │ │
│ │ 46       │ │ 5        │ │ 5        │ │ 4        │ │ 32       │ │
│ └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘ │
│                                                              │
│ [ 🔍 搜索权限编码/名称...                         ]           │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ ID  模块    权限编码            名称          描述   操作  │ │
│ │ 1  [用户]  user:list         查看用户        ...   ✏ 🗑  │ │
│ │ 2  [用户]  user:create       创建用户        ...   ✏ 🗑  │ │
│ │ 3  [角色]  role:list         查看角色        ...   ✏ 🗑  │ │
│ │ 4  [Agent] agent:list        查看 Agent      ...   ✏ 🗑  │ │
│ │ ...                                                     │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-5 / 共46条                            < 1 2 ... 10 >  │
└──────────────────────────────────────────────────────────────┘

创建/编辑权限弹窗：
┌──────────────────────────────────────────────┐
│ 🛡 创建权限（或 编辑权限）                     │
│ 权限编码: [如 agent:read（模块:操作）]  （编辑时禁用）│
│           格式建议：模块:操作，如 agent:read   │
│ 权限名称: [如 Agent查看]                       │
│ 描述:     [可选，说明该权限的用途]             │
│                     [取消]  [保存]             │
└──────────────────────────────────────────────┘

删除确认弹窗：
┌──────────────────────────────────────────────┐
│ 确认删除权限                                   │
│ 确定要删除权限「user:list」吗？                │
│ 删除后关联角色的该权限将同步移除，且不可恢复。   │
│                     [取消]  [确认删除]         │
└──────────────────────────────────────────────┘
```

### 3.4 页面元素与字段说明

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “权限管理”；副标题“管理系统权限项，分配给角色使用” |
| 创建按钮 | “创建权限”；仅 `hasPermission('permission:create')` 时渲染 |
| 统计卡片 | 总权限数 + 当前页模块统计（说明：现有实现基于当前页数据统计，V2 不改变统计逻辑；原型按 46 条展示 9 个模块分组统计） |
| 搜索框 | 关键词按 `code`/`name`/`description` 过滤；搜索时重置页码为 1（现有行为） |
| 表格列 | `ID`、模块标签（按 `code` 冒号前模块着色，覆盖 `user`/`role`/`permission`/`provider`/`model`/`prompt`/`knowledge`/`tool`/`agent`）、权限编码（等宽字体）、名称、描述、操作 |
| 操作列 | 编辑（铅笔图标，仅 `permission:update`）、删除（垃圾桶图标，仅 `permission:delete`）；无权限时整列隐藏或单元格为空（推荐整列在无任何操作权限时隐藏） |
| 分页 | 显示 `1-5 / 共 N 条` 与页码；沿用 `Pagination` 组件与 `PAGE_SIZE=5`（现有实现；原型可按 10 条展示） |
| 创建/编辑弹窗 | 字段：权限编码（创建必填、编辑禁用；提示格式 `模块:操作`）、权限名称（必填）、描述（可选）；错误行内红色提示；按钮“取消/保存（保存中...）” |
| 删除确认弹窗 | 标题“确认删除权限”；说明权限名与“关联角色的该权限将同步移除，且不可恢复”；按钮“取消/确认删除” |
| 空状态 | 无数据时显示“暂无权限数据”；搜索无结果显示“未找到匹配的权限” |
| 加载态 | 表格区域骨架/加载指示；按钮禁用 |
| 无权限态 | 若页面数据 403：显示“无权限执行该操作”提示块；若操作 403：保留列表并显示 Toast/提示条 |
| 权限视角 | 管理员：所有按钮可见；只读（仅 `permission:list`）：看不到“创建权限/编辑/删除”，仍可搜索与浏览列表 |

### 3.5 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看权限列表/搜索/分页 | `permission:list` | 路由守卫跳 `/403`；菜单项隐藏 |
| 创建权限 | `permission:create` | 隐藏“创建权限”按钮；直接调 `POST /api/v1/permissions` 返回 403 |
| 编辑权限 | `permission:update` | 隐藏编辑入口；直接调 `PUT /api/v1/permissions/{id}` 返回 403 |
| 删除权限 | `permission:delete` | 隐藏删除入口；直接调 `DELETE /api/v1/permissions/{id}` 返回 403 |

### 3.6 页面状态与交互流程

1. 进入 `/system/permissions` → `AuthGuard` 校验登录与 `permission:list` → 通过后请求 `GET /permissions/search?page=1&page_size=5&keyword=` → 展示表格与分页。
2. 点击“创建权限” → 弹窗 → 校验编码和名称 → `POST /permissions` → 成功后刷新列表；失败显示后端 `message`（如编码重复）。
3. 点击“编辑” → 弹窗回填 `code`（禁用）、`name`、`description` → `PUT /permissions/{id}` → 刷新列表。
4. 点击“删除” → 二次确认 → `DELETE /permissions/{id}` → 刷新列表；403 提示无权限且不删除。
5. 任何请求返回 401 → 由 `apiClient` 清理登录态跳 `/login`；返回 403 → 显示“无权限执行该操作”，不清除 token。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Permission {
        +int id
        +string code
        +string name
        +string description
        +datetime created_at
        +datetime updated_at
        +validateCodeFormat() bool
    }
    class Role {
        +int id
        +string code
        +string name
        +string description
    }
    class PermissionCatalog {
        +string module
        +string code
        +string name
        +string description
    }
    class DefaultRoleGrant {
        +string roleCode
        +list~string~ permissionCodes
        +isDefaultRole() bool
    }

    Role "*" --> "*" Permission : 拥有 (role_permissions)
    PermissionCatalog ..> Permission : 初始化写入 (按 code upsert)
    DefaultRoleGrant ..> Role : 默认角色 admin/operator
    DefaultRoleGrant ..> PermissionCatalog : 目标权限集合
```

> 说明：`PermissionCatalog`、`DefaultRoleGrant` 为初始化数据概念对象，不落库；`Permission` 与 `Role` 为物理实体。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    PERMISSIONS {
        bigint id PK "主键，自增"
        varchar(100) code UK "权限编码，唯一（如 user:list、agent:*）"
        varchar(100) name "权限名称"
        varchar(200) description "权限描述，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    ROLES {
        bigint id PK "主键，自增"
        varchar(100) code UK "角色编码（admin/operator/自定义）"
        varchar(100) name "角色名称"
        varchar(200) description "角色描述，可空"
        datetime created_at
        datetime updated_at
    }
    ROLE_PERMISSIONS {
        bigint role_id PK,FK "角色ID → roles.id ON DELETE CASCADE"
        bigint permission_id PK,FK "权限ID → permissions.id ON DELETE CASCADE"
    }

    ROLES ||--o{ ROLE_PERMISSIONS : "拥有权限"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "被授予"
```

### 4.3 数据字典

**表：`permissions`（V2 无结构变更，仅补齐数据）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `code` | VARCHAR(100) | 否 | — | UNIQUE | 权限编码，格式 `模块:操作` 或 `模块:*`；创建后不可修改 |
| `name` | VARCHAR(100) | 否 | — | — | 权限名称（中文） |
| `description` | VARCHAR(200) | 是 | NULL | — | 权限描述 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`role_permissions`（V2 无结构变更，修正默认角色关联数据）**

| 字段 | 类型 | 空 | 键/约束 | 说明 |
|------|------|----|---------|------|
| `role_id` | BIGINT | 否 | PK, FK → `roles.id` ON DELETE CASCADE | 角色 ID |
| `permission_id` | BIGINT | 否 | PK, FK → `permissions.id` ON DELETE CASCADE | 权限 ID |

**表：`roles`（本模块只读角色编码，不修改结构）**

| 字段 | 类型 | 约束 | 说明 |
|------|------|------|------|
| `id` | BIGINT | PK | 主键 |
| `code` | VARCHAR(100) | UNIQUE | `admin` / `operator` / 自定义 |
| `name` | VARCHAR(100) | 非空 | 角色名称 |
| `description` | VARCHAR(200) | 可空 | 角色描述 |

### 4.4 约束、索引与数据变更

- 唯一约束：`permissions.code`、`roles.code`；复合主键：`role_permissions(role_id, permission_id)`。
- 级联：删除权限/角色时关联 `role_permissions` 自动删除。
- **V2 数据变更（仅数据，无 DDL）**：
  - `permissions`：全新库新增 46 条细粒度权限；旧库补齐缺失项（保留既有通配记录）。
  - `role_permissions`：`admin` 角色同步为 46 条细粒度权限；`operator` 角色同步为 32 条业务权限；其他角色不动。
  - `roles`：确保 `admin`、`operator` 存在。
  - `users` / `user_roles`：确保 `admin` 存在并关联 `admin` 角色；可选新增 `operator` 账号并关联 `operator` 角色。
- **无 DDL 变更**：无需 Alembic 迁移；`Base.metadata.create_all` 逻辑不变。

---

## 5. 实施计划（任务拆分）

### Task 1: `init_data.py` 权限与默认角色幂等初始化

**Files:**
- Modify: `init_data.py`
- Test: `test/test_init_data.py`（新建）

**Interfaces:**
- Consumes: `ROLE_DEFS`、`PERM_DEFS`（扩展为 46 条）、`Role`、`Permission`、`role_permissions`、`User`、`user_roles`、`hash_password`
- Produces: 幂等 `seed_auth(db)`；`PERM_DEFS` 46 条；默认角色权限映射（admin 46 / operator 32）；可选 `operator` 演示账号创建

- [ ] **Step 1:** 在 `test/test_init_data.py` 编写测试（使用临时 SQLite 库，隔离生产 `chenguang.db`）：
  - `test_fresh_db_permissions_catalog`：全新库执行一次后 `permissions` 恰有 46 条、无 `模块:*` 记录，code 集合与 PRD 6.3 一致。
  - `test_fresh_db_default_role_grants`：`admin` 角色关联 46 条；`operator` 角色关联 32 条且不含 `user:*`/`role:*`/`permission:*`；`admin` 用户 `is_superuser=true` 且关联 `admin` 角色；`operator` 用户存在、非超管且关联 `operator` 角色。
  - `test_init_data_idempotent`：连续执行两次，各表数量与关联集合完全一致，无重复记录。
  - `test_legacy_db_upgrade`：预置 V1 数据（12 条旧权限含 `agent:*` 等 5 条通配、`operator` 角色仅有 `user:list`/`role:list`/`permission:list`、一个自定义角色与自定义用户数据）→ 执行两次 → 细粒度权限补齐 39 条后恰为 PRD 6.3 的 46 条且无重复，5 条既有通配记录仍在（`permissions` 总数 51 = 46 细粒度 + 5 通配）；`admin` 角色仅关联 46 条细粒度、`operator` 角色仅关联 32 条业务权限；自定义角色/权限/用户数据保持不变。
  - `test_operator_account_conflict_skipped`：预置用户名 `operator` 的用户（自定义密码/非运营角色）→ 执行后该用户字段与角色未被修改。
  运行 `pytest test/test_init_data.py -v` 确认失败。
- [ ] **Step 2:** 扩展 `PERM_DEFS` 为 2.3 节 46 条（含名称、描述），更新 `ROLE_DEFS` 注释与默认权限映射说明；定义默认角色目标权限集合（`admin` 全量、`operator` 六业务模块）。
- [ ] **Step 3:** 重构 `seed_auth`：删除“`User` 表非空直接 return”；实现权限按 code upsert、默认角色按 code upsert、`role_permissions` 按目标集合差量修正（仅默认角色）、`admin` 账号存在性检查与 `user_roles` 幂等插入、可选 `operator` 账号冲突跳过；保持其他 `seed_*` 函数不变。
- [ ] **Step 4:** 运行 `pytest test/test_init_data.py -v` 至全部通过；旧库场景验证必须在隔离副本上进行：将 `chenguang.db` 复制到临时工作目录（保持相对路径 `./chenguang.db`），在该临时目录下以项目解释器执行 `python <项目路径>/init_data.py` 两次并核对日志与统计，或仅通过 `test/test_init_data.py` 的临时 SQLite 引擎验证；不得直接对本地开发库 `chenguang.db` 做旧库升级试验（若需刷新本地库按项目流程另行执行）。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 权限接口绑定 `permission:*` 权限码与后端测试

**Files:**
- Modify: `src/modules/permission/api.py`
- Test: `test/test_permission_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.PERMISSION_LIST/CREATE/UPDATE/DELETE`
- Produces: 6 个权限接口的权限码绑定；创建/更新/删除的 403 校验；分页/全量/详情响应结构保持不变

- [ ] **Step 1:** 在 `test/test_permission_api.py` 编写失败测试（使用 `admin`、`operator`、仅含 `permission:list` 的用户）：
  - `test_list_requires_permission_list`：无 token → 401；`operator`（无 `permission:list`）→ 403；仅 `permission:list` → 200。
  - `test_create_update_delete_forbidden_for_readonly`：仅 `permission:list` 用户调用 `POST/PUT/DELETE /api/v1/permissions` → 403 且权限数据未变化。
  - `test_admin_crud_roundtrip`：`admin` 创建 → 搜索/列表/详情可见 → 更新名称/描述（`code` 不变）→ 删除成功；响应字段与 V1 `PermissionRead` 一致。
  - `test_permission_change_takes_effect_next_request`：为测试用户角色追加/移除某权限后，下一次调用对应接口结果即时变化。
  运行 `pytest test/test_permission_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/permission/api.py`：6 个路由分别追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 2.2 节）；不修改 Service/Repository/既有成功响应结构。
- [ ] **Step 3:** 运行 `pytest test/test_permission_api.py -v` 至全部通过；运行 `pytest -v` 确认既有测试无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 权限管理页按钮级权限接入

**Files:**
- Modify: `app/src/pages/system/Permissions.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）、`apiSystemService`/`mockSystemService`
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('permission:create' | 'permission:update' | 'permission:delete' | 'permission:list')`
- Produces: 按钮显隐；403 提示；列表/搜索/分页/弹窗既有行为不变

- [ ] **Step 1:** 在 `Permissions.tsx` 用 `Permission` 组件或 `usePermission()` 包裹“创建权限”按钮、每行“编辑”和“删除”操作：无 `permission:create/update/delete` 时不渲染；无任何行操作权限时隐藏操作列并保持表格布局正常。
- [ ] **Step 2:** 为列表加载失败与操作失败增加错误处理：`error.code === 403` 显示“无权限执行该操作”（列表区提示或 Toast），不清空现有数据、不跳转登录；其他错误显示后端 `message`。
- [ ] **Step 3:** 手工验证：
  - `admin`：创建/编辑/删除全部可用（AC-13 回归）。
  - 仅 `permission:list` 用户：可浏览/搜索/分页；无创建/编辑/删除按钮；直接调用接口 403 且数据未变。
  - `operator`：直接访问 `/system/permissions` 被路由守卫带到 `/403`，侧边栏不显示权限管理（依赖前端权限控制模块）。
- [ ] **Step 4:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 权限管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/system/permissions.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v9_system.html`、`app/src/pages/system/Permissions.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.6 规范
- Produces: 权限管理页 HTML+CSS+JS 静态原型（含管理员/只读视角切换）

- [ ] **Step 1:** 按 3.3 线框制作原型：标题区、统计卡片、搜索框、权限表格（含 9 个模块示例数据）、分页、创建/编辑弹窗、删除确认弹窗、空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现搜索过滤、分页、弹窗校验、权限视角切换（管理员显示全部操作；只读隐藏创建/编辑/删除并隐藏操作列）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证：PC 1280×720 及以上布局正常、无控制台错误、视角切换后布局不跳动；对照 3.4 元素表逐项核对。
- [ ] **Step 4:** 记录原型评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 5: 权限模块验收与回归

**Files:**
- Test: 运行 `test/test_init_data.py`、`test/test_permission_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～4 产物
- Produces: AC-06、AC-10、AC-11、AC-12、AC-13（权限部分）验收记录

- [ ] **Step 1:** 全新临时库与 V1 旧库副本分别执行 `python init_data.py` 两次：全新库核对细粒度权限 46 条（无通配）、默认角色权限（admin 46 / operator 32）；旧库副本核对细粒度权限 46 条 + 5 条保留通配共 51 条、默认角色权限（admin 46 / operator 32）、无重复、保留自定义数据与通配记录。
- [ ] **Step 2:** API 验收：未登录 401；`operator` 调权限接口 403；`admin` CRUD 正常；权限变更下一次请求生效；创建权限不自动保护任何接口（验证新建 `foo:bar` 后未绑定接口行为不变）。
- [ ] **Step 3:** 前端手工验收：`/system/permissions` 在 `admin`、仅 `permission:list` 用户、`operator` 三种账号下的菜单/路由/按钮表现；403 提示不退出登录；401 跳转登录。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build`，通过后记录验收结果并登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-06 | 普通用户调用未授权接口 | `operator` 调用 `POST /api/v1/users` 与任意 `permission:*` 接口 → 业务码 403，数据未修改 | Task 2/5 |
| AC-10 | 角色权限/用户角色变更 | 修改角色权限或用户角色后下一次请求即按新权限判定 | Task 2/5 |
| AC-11 | `init_data.py` 执行两次 | 无重复权限记录；默认角色权限集合正确；不删除已有自定义角色/数据 | Task 1/5 |
| AC-12 | 初始化后的角色权限 | `admin` 角色含全部 46 条细粒度权限；`operator` 角色含 32 条业务模块权限、不含 `user:*`/`role:*`/`permission:*` | Task 1/5 |
| AC-13 | `admin` 调用原有权限接口 | 请求参数、成功响应结构与 V1 完全一致 | Task 2/5 |

补充验收：
- 新库无 `模块:*` 权限记录；旧库通配记录保留且判定有效（配合授权模块）。
- 仅 `permission:list` 用户可浏览权限列表；创建/编辑/删除按钮隐藏；直接调用接口返回 403。
- 权限管理页 403 提示“无权限执行该操作”且保留登录态。
- `/system/permissions` 页面权限为 `permission:list`；无权限用户直接访问显示 `/403`。
- 权限更新时 `code` 不可修改；删除权限时关联 `role_permissions` 级联删除。

---

## 7. 风险与待确认项

| 编号 | 事项 | 现状/影响 | 处理建议 |
|------|------|----------|---------|
| PERM-R-01 | `init_data.py` 当前对 `users` 非空整体跳过，旧库无法补齐权限 | AC-11/AC-12 在旧库上失败 | Task 1 改为逐实体幂等 upsert，并在旧库副本上验证 |
| PERM-R-02 | 旧库 `operator` 角色可能已被人工调整或含通配权限 | 同步目标集合会移除默认角色上非目标的权限关联（包括通配关联，但保留 `permissions` 记录本身） | 按 PRD 6.4 第 3 条“修正 admin/operator 默认角色的权限集合”执行；其他自定义角色不动；风险向评审确认 |
| PERM-R-03 | 旧库 `permissions` 中存在 `agent:*` 等通配记录 | 新库不创建通配；旧库保留有效 | 不清除旧通配记录；`has_permission` 支持通配匹配 |
| PERM-R-04 | `operator` 演示账号与既有用户名冲突 | 影响演示账号可用性 | 按 PRD 6.4 跳过创建，不修改既有账号；验收时可手工处理 |
| PERM-R-05 | 权限管理页当前错误只 `console.error`，无用户提示 | 403 无反馈 | Task 3 增加 403/错误提示；与前端权限控制模块 `ApiError` 契约对齐 |
| PERM-R-06 | 统计卡片基于当前页数据（PAGE_SIZE=5）而非全量 | 统计数字仅反映当前页 | 保持 V1 行为不扩范围；原型按全量展示，若需真实全量统计需另提需求（非 V2 范围） |
| PERM-R-07 | `code` 格式仅前端提示，后端未做格式强校验 | 可能创建不规范权限码（如 `foo`） | 遵循“不改业务逻辑”原则，后端保持唯一约束；如需强校验在评审后追加 Pydantic 校验器 |
| PERM-R-08 | 权限删除后持有该权限的用户立即失去接口访问 | 可能影响线上角色 | 页面二次确认说明影响；后端即时生效属预期行为（AC-10） |
| PERM-R-09 | 权限清单中 `user:update` 为预留项 | 角色分配时可勾选但无接口生效 | 按 PRD R-03 保留并纳入 `admin`；验收说明中注明 |
