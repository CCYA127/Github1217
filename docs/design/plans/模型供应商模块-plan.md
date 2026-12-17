# 模型供应商模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 模型供应商模块（CHG-02 接口授权、CHG-06 按钮权限）：为供应商管理接口绑定 `provider:list/create/update/delete/test` 权限码；在 `/models/providers` 页面落地“添加供应商 / 编辑 / 删除 / 测试连接”按钮级权限控制与 403 提示；明确 `/models/providers` 路由使用 `provider:list` 而不单独设置菜单项（PRD 7.5）。

**Architecture:** 后端沿用 `ModelProvider` ORM + `ProviderRepository` + `ProviderService` + `provider/api.py`，只在 API 层追加 `require_permission` 依赖，不修改 CRUD、连接测试业务逻辑与表结构。前端 `app/src/pages/model/Providers.tsx` 继续通过现有服务访问数据，使用 `Permission`/`usePermission` 控制写操作入口；模型列表页跳转“供应商管理”的入口按 `provider:list` 控制显隐。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.2、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.2）**：
  - `GET /api/v1/providers` → `provider:list`
  - `GET /api/v1/providers/{provider_id}` → `provider:list`
  - `POST /api/v1/providers` → `provider:create`
  - `PUT /api/v1/providers/{provider_id}` → `provider:update`
  - `DELETE /api/v1/providers/{provider_id}` → `provider:delete`
  - `POST /api/v1/providers/{provider_id}/test` → `provider:test`
- **请求/响应结构保持 V1 不变**：`ProviderCreate{name, type, endpoint, api_key?, description?}`、`ProviderUpdate{全可选}`、`ProviderRead{id, name, type, status, endpoint, description, model_count}`；`api_key` 不在响应中返回；分页 `PageResult<ProviderRead>`。
- **不修改业务逻辑**：`ProviderService`/`ProviderRepository` 既有 CRUD、`model_count` 计算与连接测试逻辑保持不变；不修改表结构。
- **供应商类型枚举**：`openai`、`anthropic`、`aliyun`、`azure`、`local`、`custom`；状态：`connected`、`disconnected`、`error`。
- **前端按钮权限（PRD 7.6）**：新建供应商 → `provider:create`；编辑 → `provider:update`；删除 → `provider:delete`；测试连接 → `provider:test`；查看列表 → `provider:list`；无权限时隐藏（不渲染），有权限保持 V1 行为。
- **页面与菜单权限（PRD 7.4、7.5）**：`/models/providers` 路由需要 `provider:list`；“模型管理”一级菜单需要 `model:list`，供应商页**不单独设置菜单项**；模型列表页中跳转供应商页的入口建议仅在拥有 `provider:list` 时显示（避免无权限跳转），但菜单与路由权限以 `provider:list` 为准。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **路由与菜单权限分离**：`/models/providers` 校验 `provider:list`；“模型管理”菜单校验 `model:list`；无子菜单的供应商页通过模型列表页入口或直接 URL 访问；拥有 `provider:list` 但无 `model:list` 的用户直接访问 `/models/providers` 应可正常使用（路由守卫只校验 `provider:list`，页面自身不依赖模型列表接口）。
2. **写接口 403 且不改数据**：`operator` 之外的受限角色（如仅 `provider:list`）调用 `POST /providers`、`PUT /providers/{id}`、`DELETE /providers/{id}`、`POST /providers/{id}/test` → HTTP 200 + 业务码 403，供应商数据未被修改，未触发真实连接测试。
3. **`api_key` 脱敏**：`ProviderRead` 不包含 `api_key`；列表/详情/创建/更新响应均不得返回 `api_key` 明文；日志不输出 `api_key`。
4. **测试连接权限**：`POST /providers/{id}/test` 需要 `provider:test`；仅 `provider:list` 或仅 `provider:update` 的用户调用应返回 403。
5. **删除供应商的级联影响**：`model_providers` 删除时 `models.provider_id` 外键 `ON DELETE CASCADE`，关联模型一并删除；页面删除确认固定文案“确定要删除这个供应商吗？相关模型也将被删除。”。
6. **`model_count` 计算**：`ProviderRead.model_count` 由 Service 计算（保持既有逻辑）；列表/详情响应字段与 V1 一致；V2 不引入额外依赖 `model:list` 的接口调用。
7. **按钮隐藏与只读体验**：仅有 `provider:list` 时列表正常浏览，不显示“添加供应商 / 测试 / 编辑 / 删除”入口且布局无异常；按钮隐藏不替代后端校验。
8. **403 与 401 区分**：操作接口 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
9. **Mock 模式**：Mock 用户为超管，供应商页面既有功能可用（AC-23 部分）。
10. **原型视角**：原型需展示管理员（全部按钮）与只读（仅查看）两种视角；只读视角下操作列隐藏且表格布局正常。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 供应商 CRUD 接口保护 | 列表/详情/创建/更新/删除/测试连接接口绑定权限码 |
| 供应商管理页面 | `/models/providers` 供应商表格、添加/编辑弹窗、测试连接、删除确认 |
| 按钮级权限 | 添加（`provider:create`）、编辑（`provider:update`）、删除（`provider:delete`）、测试连接（`provider:test`）；查看（`provider:list`） |
| 模型列表入口联动 | 模型列表页“供应商管理”跳转入口按 `provider:list` 显示 |
| 静态原型 | `docs/design/prototypes/provider/providers.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 6 个供应商接口的 `require_permission` 绑定与后端测试 | 模型 CRUD 与模型页面（模型模块计划书） |
| 供应商页面按钮权限、403 提示、路由权限接入 | 多 API Key 负载均衡、代理地址、组织 ID 等 V1 未实现的扩展配置（不在 V2 范围） |
| 供应商页面静态原型与视角切换 | `model_providers` 表结构变更、API Key 加密存储改造（沿用现有字段） |
| 模型列表页供应商入口显隐联动 | 供应商状态自动巡检/后台健康检查（V2 不含） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/provider/model.py` | `ModelProvider(id, name, type, status default "disconnected", endpoint, api_key nullable, description nullable, created_at, updated_at)` |
| `src/modules/provider/api.py` | 6 个路由：POST `""`、GET `""`、GET `/{provider_id}`、PUT `/{provider_id}`、DELETE `/{provider_id}`、POST `/{provider_id}/test`；均无鉴权依赖 |
| `src/modules/provider/schema.py` | `ProviderCreate{name,type,endpoint,api_key?,description?}`、`ProviderUpdate{全可选}`、`ProviderRead{id,name,type,status,endpoint,description,model_count}` |
| `src/modules/provider/service.py` | 供应商 CRUD、`model_count` 计算、连接测试逻辑 |
| `app/src/pages/model/Providers.tsx` | 供应商表格（名称/类型 Badge/端点/模型数/状态 Badge/操作）、添加/编辑弹窗（名称、类型下拉、API 端点、API Key 显示/隐藏、描述）、测试连接按钮（`testingId` 加载态）、删除确认弹窗；无权限控制；错误处理有限 |
| `app/src/pages/model/List.tsx` | 模型列表页顶部“供应商管理”按钮跳转 `/models/providers`；无权限控制 |
| `app/src/App.tsx` | `/models/providers` 路由由 `AuthGuard` 包裹（当前仅校验 token） |
| `app/src/layouts/DashboardLayout.tsx` | “模型管理”一级菜单指向 `/models`；无独立供应商菜单项 |

---

## 2. 架构设计

### 2.1 后端架构

```
provider/api.py（API 层）
  ├─ POST   /providers                   Depends(require_permission(provider:create))
  ├─ GET    /providers                   Depends(require_permission(provider:list))
  ├─ GET    /providers/{provider_id}     Depends(require_permission(provider:list))
  ├─ PUT    /providers/{provider_id}     Depends(require_permission(provider:update))
  ├─ DELETE /providers/{provider_id}     Depends(require_permission(provider:delete))
  └─ POST   /providers/{provider_id}/test Depends(require_permission(provider:test))
        │
        ▼
ProviderService（既有逻辑不变：create/list/get/update/delete/test_connection；model_count 计算）
        │
        ▼
ProviderRepository（BaseRepository）
        │
        ▼
ModelProvider ORM（model_providers）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/provider/api.py` | 6 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/provider/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/model/Providers.tsx` | 按钮接入 `Permission`/`usePermission`；403 提示与错误处理；保持表格/弹窗/测试交互 | Task 2 |
| `app/src/pages/model/List.tsx` | “供应商管理”入口按 `provider:list` 显示（可选增强，不影响路由权限） | Task 2 |
| `app/src/services/api/model.ts`、`mock/model.ts` | 既有供应商方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/provider/providers.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/providers` | `provider:list` | Query：`page`、`page_size`、`keyword`（按 `name` 等既有字段） | `PageResult<ProviderRead>` | 供应商分页列表 |
| `GET /api/v1/providers/{provider_id}` | `provider:list` | 路径参数 | `ProviderRead` | 详情 |
| `POST /api/v1/providers` | `provider:create` | `{name, type, endpoint, api_key?, description?}` | `ProviderRead` | 创建；默认 `status="disconnected"` |
| `PUT /api/v1/providers/{provider_id}` | `provider:update` | 全字段可选 | `ProviderRead` | 更新 |
| `DELETE /api/v1/providers/{provider_id}` | `provider:delete` | 路径参数 | `null` / `ResponseSchema(message="删除成功")` | 删除；关联模型级联删除 |
| `POST /api/v1/providers/{provider_id}/test` | `provider:test` | 路径参数 | `dict`（沿用现有连接测试返回结构） | 测试连接 |

`ProviderRead` 字段：`id`（int）、`name`（string）、`type`（string）、`status`（string）、`endpoint`（string）、`description`（string | null）、`model_count`（int，默认 0，由 Service 计算）；**不含 `api_key`**。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/model/Providers.tsx` | 供应商管理页 | 按钮权限包装、403 错误提示、测试结果反馈；保持表格/弹窗/删除逻辑 |
| `app/src/pages/model/List.tsx` | 模型列表页 | “供应商管理”按钮按 `hasPermission('provider:list')` 显隐（避免无权限用户点击后进入 403 页） |
| `app/src/services/api/model.ts` | `getProviders`、`getProvider`、`createProvider`、`updateProvider`、`deleteProvider`、`testProviderConnection` 等既有方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/mock/model.ts` | Mock 实现 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- “添加供应商”按钮仅 `provider:create` 时渲染；每行“测试连接”仅 `provider:test` 时渲染；“编辑”仅 `provider:update`；“删除”仅 `provider:delete`；无任何行操作权限时隐藏操作列。
- 测试连接：点击后调用 `POST /providers/{id}/test`，按钮进入加载态（`testingId`）；成功/失败显示明确反馈（如 Toast/提示文案）；403 提示“无权限执行该操作”。
- 列表加载 403 显示无权限状态；401 由 `apiClient` 统一跳登录。
- Mock 模式：Mock 用户为超管，既有功能可用。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单 | 原型文件 |
|------|------|---------|------|---------|
| `/models/providers` | 供应商管理 | `provider:list` | 不单独设菜单项（模型管理菜单为 `model:list`） | `docs/design/prototypes/provider/providers.html` |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v3_models.html` 视觉基线。
- **原型内容**：标题区 + “添加供应商”按钮；供应商表格；分页；添加/编辑弹窗；测试连接结果提示；删除确认弹窗；空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `provider:list`）”。
- **交互**：内联供应商数据（覆盖 `openai`/`anthropic`/`aliyun`/`azure`/`local`/`custom` 类型与 `connected`/`disconnected`/`error` 状态）、弹窗字段校验、API Key 显隐切换、测试连接模拟成功/失败、删除二次确认、视角切换隐藏无权限按钮。

### 3.3 供应商管理页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 供应商管理                                    [ + 添加供应商 ] │
│ 管理大模型供应商接入配置                                        │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称        类型        API 端点              模型数 状态   操作       │ │
│ │ OpenAI     [openai]    https://api.openai...  4   [已连接] 测试 编辑 删除│ │
│ │ Anthropic  [anthropic] https://api.anthropic 2   [已连接] 测试 编辑 删除│ │
│ │ 阿里云      [aliyun]   https://dashscope...   2   [已连接] 测试 编辑 删除│ │
│ │ 本地部署    [local]    http://localhost:8000  1   [未连接] 测试 编辑 删除│ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共5条                                 < 1 >     │
└──────────────────────────────────────────────────────────────┘

添加/编辑供应商弹窗：
┌──────────────────────────────────────────────┐
│ 添加供应商（或 编辑供应商）                     │
│ 供应商名称: [如：OpenAI]                        │
│ 类型:       [openai ▼] (openai/anthropic/aliyun/│
│              azure/local/custom)              │
│ API端点:    [https://api.openai.com/v1]        │
│ API Key:    [sk-...            ] [显示/隐藏]   │
│ 描述:       [可选描述]                         │
│                        [取消]  [保存]          │
└──────────────────────────────────────────────┘

删除确认弹窗：
┌──────────────────────────────────────────────┐
│ 确认删除                                       │
│ 确定要删除这个供应商吗？相关模型也将被删除。       │
│                        [取消]  [删除]          │
└──────────────────────────────────────────────┘

测试连接结果提示（Toast/行内）：
┌──────────────────────────────────────────────┐
│ ✅ 连接成功 / ❌ 连接失败：<后端 message>       │
│ （403 时显示：⚠ 无权限执行该操作）               │
└──────────────────────────────────────────────┘
```

### 3.4 页面元素与字段说明

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “供应商管理”；副标题“管理大模型供应商接入配置” |
| 添加供应商按钮 | 仅 `provider:create` 时渲染；点击打开弹窗并重置表单 |
| 表格列 | `名称`、`类型`（Badge outline）、`API 端点`（次要文本）、`模型数`（`model_count`）、`状态`（Badge：已连接/未连接/错误）、`操作` |
| 操作列 | 测试连接（`provider:test`，加载中禁用并显示测试中）、编辑（`provider:update`）、删除（`provider:delete`，红色）；无任何行操作权限时隐藏操作列 |
| 创建/编辑弹窗 | 字段：供应商名称（必填）、类型下拉（6 种）、API 端点（必填）、API Key（密码框 + 显示/隐藏切换，可选）、描述（可选）；按钮“取消/保存” |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个供应商吗？相关模型也将被删除。”；按钮“取消/删除（红色）” |
| 测试连接反馈 | 成功/失败 Toast 或行内提示；403 显示“无权限执行该操作”；请求期间按钮加载态 |
| 空状态 | 无供应商时显示“暂无供应商数据”与引导“点击右上角添加供应商”（仅 `provider:create` 可见） |
| 加载态 | 表格加载指示/骨架；按钮禁用 |
| 无权限态 | 页面数据 403：显示“无权限执行该操作”；操作 403：提示且不退出登录 |
| 视角切换（原型） | 管理员：全部按钮；只读（`provider:list`）：隐藏添加/测试/编辑/删除，保留表格 |

### 3.5 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看供应商列表/详情 | `provider:list` | 路由守卫跳 `/403`；模型列表页入口隐藏 |
| 添加供应商 | `provider:create` | 隐藏“添加供应商”按钮；直接调 `POST /api/v1/providers` 返回 403 |
| 编辑供应商 | `provider:update` | 隐藏编辑入口；直接调 `PUT /api/v1/providers/{id}` 返回 403 |
| 删除供应商 | `provider:delete` | 隐藏删除入口；直接调 `DELETE /api/v1/providers/{id}` 返回 403 |
| 测试连接 | `provider:test` | 隐藏测试入口；直接调 `POST /api/v1/providers/{id}/test` 返回 403 |

### 3.6 页面交互流程

1. 进入 `/models/providers`（可从模型列表页“供应商管理”按钮或直接 URL 进入）→ `AuthGuard` 校验登录 + `provider:list` → 请求 `GET /providers`（分页）→ 展示列表。
2. 添加供应商：填写名称/类型/端点/API Key/描述 → `POST /providers` → 刷新列表；失败显示后端 `message`。
3. 测试连接：点击测试 → `POST /providers/{id}/test` → 按钮加载态 → 成功/失败提示；403 提示无权限。
4. 编辑：回填表单 → `PUT /providers/{id}` → 刷新列表。
5. 删除：确认 → `DELETE /providers/{id}` → 刷新列表；403 提示；401 跳登录。
6. 模型列表页“供应商管理”按钮按 `provider:list` 显隐；无权限用户直接输入 URL 被路由守卫拦截显示 `/403`。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class ModelProvider {
        +int id
        +string name
        +string type
        +string status
        +string endpoint
        +string api_key
        +string description
        +datetime created_at
        +datetime updated_at
        +testConnection() bool
        +modelCount() int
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
    }

    ModelProvider "1" --> "*" LLMModel : 提供 (provider_id, CASCADE)
```

> 说明：`LLMModel` 属于模型模块（见 `模型模块-plan.md`）；本模块关注供应商实体及其与模型的 1:N 关系。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    MODEL_PROVIDERS {
        bigint id PK "主键，自增"
        varchar(100) name "供应商名称"
        varchar(50) type "openai/anthropic/aliyun/azure/local/custom"
        varchar(50) status "connected/disconnected/error，默认 disconnected"
        varchar(500) endpoint "API 端点地址"
        text api_key "API 密钥，可空，不返回前端"
        varchar(500) description "供应商描述，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    MODELS {
        bigint id PK "主键，自增"
        varchar(100) name "模型显示名称"
        varchar(100) model_id UK "模型标识符"
        bigint provider_id FK "所属供应商 → model_providers.id ON DELETE CASCADE"
        varchar(500) capabilities "能力标签，逗号分隔"
        integer context_length "上下文窗口"
        varchar(50) status "available/unavailable/rate_limited"
        decimal input_price "输入价格/1K tokens"
        decimal output_price "输出价格/1K tokens"
        varchar(10) currency "货币单位"
        boolean is_default "是否默认模型"
        text description "模型描述"
        datetime created_at
        datetime updated_at
    }

    MODEL_PROVIDERS ||--o{ MODELS : "提供"
```

### 4.3 数据字典

**表：`model_providers`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(100) | 否 | — | — | 供应商名称 |
| `type` | VARCHAR(50) | 否 | — | — | 供应商类型：`openai`/`anthropic`/`aliyun`/`azure`/`local`/`custom` |
| `status` | VARCHAR(50) | 否 | `disconnected` | — | 连接状态：`connected`/`disconnected`/`error` |
| `endpoint` | VARCHAR(500) | 否 | — | — | API 端点地址 |
| `api_key` | TEXT | 是 | NULL | — | API 密钥（现有模型注释“加密存储”，V2 不改存储逻辑；响应不返回） |
| `description` | VARCHAR(500) | 是 | NULL | — | 供应商描述 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 现有约束：`model_providers.id` 主键；`models.provider_id` 外键 → `model_providers.id` `ON DELETE CASCADE`。
- 无新增索引/约束需求（供应商列表按既有分页/关键词查询逻辑执行）。
- **V2 数据库变更：无**（无 DDL、无数据初始化变更；演示供应商/模型数据由 `init_data.py` 既有 `seed_providers_and_models` 保持）。
- 敏感字段：`api_key` 仅服务端读写，所有接口响应（`ProviderRead`）不包含该字段；日志不打印该字段。

---

## 5. 实施计划（任务拆分）

### Task 1: 供应商接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/provider/api.py`
- Test: `test/test_provider_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.PROVIDER_LIST/CREATE/UPDATE/DELETE/TEST`
- Produces: 6 个供应商接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_provider_api.py` 编写失败测试：
  - `test_provider_list_requires_provider_list`：无 token → 401；无 `provider:list` 的受限用户 → 403；仅 `provider:list` → 200 且响应含 `model_count`、不含 `api_key`。
  - `test_provider_write_forbidden_for_readonly`：仅 `provider:list` 调用 `POST/PUT/DELETE /providers` 与 `POST /providers/{id}/test` → 业务码 403 且数据未变、未触发连接测试。
  - `test_admin_provider_crud_and_test`：`admin` 创建 → 列表/详情可见 → 更新 → 测试连接（`provider:test`）→ 删除成功；响应结构保持 V1。
  - `test_provider_test_requires_provider_test`：仅 `provider:update` 用户调用 `/test` → 403。
  运行 `pytest test/test_provider_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/provider/api.py`：6 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；不修改 Service/Repository/Schema。
- [ ] **Step 3:** 运行 `pytest test/test_provider_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 供应商页面按钮权限与入口联动

**Files:**
- Modify: `app/src/pages/model/Providers.tsx`、`app/src/pages/model/List.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('provider:list' | 'provider:create' | 'provider:update' | 'provider:delete' | 'provider:test')`
- Produces: 供应商页按钮显隐；模型列表页“供应商管理”入口按 `provider:list` 显隐；403 提示

- [ ] **Step 1:** 在 `Providers.tsx` 用 `Permission`/`usePermission` 包装“添加供应商”按钮与每行“测试连接 / 编辑 / 删除”按钮：`provider:create`、`provider:test`、`provider:update`、`provider:delete` 分别控制；无任何行操作权限时隐藏操作列；保持现有测试加载态与弹窗逻辑。
- [ ] **Step 2:** 增加错误处理：列表加载 403 显示“无权限执行该操作”状态块；创建/更新/删除/测试返回 403 提示“无权限执行该操作”并保留当前数据；其他错误显示后端 `message`；测试连接成功/失败给出可见反馈。
- [ ] **Step 3:** 在模型列表页 `List.tsx` 用 `Permission` 包裹“供应商管理”跳转入口（或 `hasPermission('provider:list')` 条件渲染），无权限时隐藏。
- [ ] **Step 4:** 手工验证（真实后端）：
  - `admin`：添加/测试/编辑/删除全部可用；删除供应商时提示关联模型将一并删除（AC-13 回归）。
  - 仅 `provider:list`：可浏览列表；无添加/测试/编辑/删除；模型列表页无“供应商管理”入口；直接访问 `/models/providers` 可正常查看（路由权限 `provider:list`）。
  - `operator`：拥有全部业务权限（含 `provider` 模块全部细粒度权限），可正常使用。
  - 无 `provider:list` 的用户直接访问 `/models/providers` 显示 `/403`。
  - Mock 模式：页面正常打开与操作（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 供应商管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/provider/providers.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v3_models.html`、`app/src/pages/model/Providers.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.6 规范
- Produces: 供应商管理页静态 HTML+CSS+JS 原型（管理员/只读视角）

- [ ] **Step 1:** 按 3.3 线框制作：标题区、添加按钮、供应商表格（覆盖各种类型与状态）、添加/编辑弹窗（API Key 显隐切换）、测试连接反馈、删除确认弹窗、空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联供应商数据、弹窗校验、模拟测试连接成功/失败、删除确认、视角切换隐藏无权限按钮；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.4 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 供应商模块验收与回归

**Files:**
- Test: 运行 `test/test_provider_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-13（供应商部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `provider:list`、仅 `provider:update` 账号验证 2.2 节接口清单与 3.5 节按钮矩阵。
- [ ] **Step 2:** 验证响应不含 `api_key`；测试连接 403 未触发真实调用；删除供应商级联删除关联模型（可在测试库验证）。
- [ ] **Step 3:** 前端手工验证菜单/路由（`/models/providers` 按 `provider:list` 守护）/按钮/测试连接反馈与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用供应商受保护接口 | `GET /api/v1/providers` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用供应商接口 | 全部放行，CRUD 与测试连接正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权供应商接口 | `operator` 或拥有对应权限的角色按权限放行并返回正常数据 | Task 1/4 |
| AC-06 | 普通用户调用未授权供应商接口 | 仅 `provider:list` 调用 `POST /providers` → 业务码 403 且数据未修改 | Task 1/4 |
| AC-13 | `admin` 原有供应商接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问模型管理菜单与供应商页（拥有 `provider` 模块全部细粒度权限）；其他受限角色不可访问无权限页面 | Task 2/4 |

补充验收：
- 仅 `provider:list` 用户可浏览供应商列表；无添加/编辑/删除/测试按钮。
- 测试连接接口需要 `provider:test`；无权限直接调用返回 403。
- 所有响应不含 `api_key` 明文。
- `/models/providers` 路由权限为 `provider:list`，无独立菜单项（PRD 7.5）。
- 供应商页 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| PROV-R-01 | 供应商页无独立菜单项，用户只能从模型列表页入口或 URL 进入 | 仅有 `provider:list` 但无 `model:list` 的用户无法通过菜单发现入口 | 按 PRD 7.5 执行（不单独设菜单项）；模型列表页入口按 `provider:list` 显示；文档/验收说明直接 URL 可访问 `/models/providers` |
| PROV-R-02 | 删除供应商级联删除关联模型（ON DELETE CASCADE） | 操作不可逆，可能影响使用该模型的 Agent（`agents.model_id` 置空） | 沿用 V1 删除确认文案；验收覆盖级联影响；不修改业务逻辑 |
| PROV-R-03 | `api_key` 存储字段为 TEXT，V2 不改造加密逻辑；当前服务/响应不返回该字段 | 历史数据可能明文存储 | V2 不改存储逻辑；确保响应/日志不泄露；后续版本可评估加密存储改造 |
| PROV-R-04 | 当前测试连接实现依赖外部网络/供应商，自动化测试可能不稳定 | 测试失败/超时 | 单测只验证权限与路由行为（403 不触发外部调用）；连接测试功能回归以手工/可控桩为主 |
| PROV-R-05 | 当前页面错误仅 `console.error`，无用户提示 | 403/测试失败无反馈 | Task 2 增加错误提示；依赖 `ApiError.code` 契约 |
| PROV-R-06 | 原型/真实页面缺少供应商创建/更新时间等字段 | 不影响 V1 接口字段 | 保持 V1 表格列不变；原型可展示状态与模型数即可 |
| PROV-R-07 | `ProviderRead.model_count` 由 Service 计算（可能 N+1 查询） | 列表性能 | 保持 V1 实现；V2 不改业务逻辑，如后续需要可在 Service 层优化 |
