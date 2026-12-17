# 模型模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 模型模块（CHG-02 接口授权、CHG-06 按钮权限）：为模型管理接口绑定 `model:list/create/update/delete` 权限码；在 `/models`、`/models/create`、`/models/:id/edit`、`/models/:id/test` 页面落地路由与按钮级权限控制；处理创建/编辑模型时加载供应商列表（跨模块依赖 `provider:list`）的 403 提示。

**Architecture:** 后端沿用 `LLMModel` ORM（`provider` 关系 `lazy="selectin"`）+ `ModelRepository` + `ModelService` + `model/api.py`，只在 API 层追加 `require_permission` 依赖，不修改模型 CRUD 业务逻辑与表结构。前端继续使用 `app/src/pages/model/List.tsx`、`Create.tsx`、`Test.tsx` 与既有服务层，按权限隐藏写操作入口；创建/编辑页加载供应商下拉依赖 `provider:list`，加载失败（403）时提示无权限而不是显示空下拉。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.2、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`；供应商依赖见 `docs/design/plans/模型供应商模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.2）**：
  - `GET /api/v1/models` → `model:list`
  - `GET /api/v1/models/{model_id}` → `model:list`
  - `POST /api/v1/models` → `model:create`
  - `PUT /api/v1/models/{model_id}` → `model:update`
  - `DELETE /api/v1/models/{model_id}` → `model:delete`
- **请求/响应结构保持 V1 不变**：`ModelCreate{name, model_id, provider_id, capabilities?, context_length?, input_price?, output_price?, currency?, is_default?, description?}`、`ModelUpdate{全可选}`、`ModelRead{id, name, model_id, provider_id, provider_name, capabilities[], context_length, status, input_price, output_price, currency, is_default, description}`；分页 `PageResult<ModelRead>`（列表接口支持 Query `provider_id` 过滤）。
- **不修改业务逻辑**：`ModelService`/`ModelRepository` 既有 CRUD、`capabilities` 字符串与数组互转、`provider_name` 组装、默认模型等逻辑保持不变；不修改表结构。
- **枚举取值**：`capabilities` 为逗号分隔字符串（常见值 `function_call`、`vision`、`long_context`、`embedding`、`streaming`）；`status`：`available`、`unavailable`、`rate_limited`；`currency` 默认 `USD`。
- **前端路由权限（PRD 7.4）**：`/models`、`/models/:id/test` → `model:list`；`/models/create` → `model:create`；`/models/:id/edit` → `model:update`；`/models/providers` → `provider:list`（见供应商模块计划书）。
- **前端按钮权限（PRD 7.6）**：添加模型 → `model:create`；编辑 → `model:update`；删除 → `model:delete`；“测试”走页面跳转 `/models/:id/test`，其入口与页面归属 `model:list`（PRD 未定义 `model:test` 权限码，不新增）。
- **页面与菜单权限（PRD 7.5）**：“模型管理”一级菜单需要 `model:list`；供应商页不单独设菜单项。
- **跨模块依赖（PRD 6.2 说明）**：创建/编辑模型页面需要加载供应商列表（`GET /api/v1/providers`），依赖 `provider:list`；若用户仅有 `model:create`/`model:update` 而无 `provider:list`，后端返回 403，前端应提示无权限而不是显示空下拉；后端不做跨权限自动放行。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **写接口 403 且不改数据**：仅 `model:list` 的受限角色调用 `POST /models`、`PUT /models/{id}`、`DELETE /models/{id}` → HTTP 200 + 业务码 403，模型数据未被修改。
2. **跨模块供应商加载 403**：仅有 `model:create`/`model:update` 而无 `provider:list` 的用户进入创建/编辑页时，`GET /providers` 返回 403；页面必须提示无权限（如“无权限执行该操作（缺少供应商查看权限）”），不显示空下拉列表、不静默失败，不允许在无供应商数据的情况下提交错误请求。
3. **路由权限精确匹配**：`/models`、`/models/:id/test` 需 `model:list`；`/models/create` 需 `model:create`；`/models/:id/edit` 需 `model:update`；仅有 `model:list` 的用户不应看到“添加模型/编辑/删除”入口，直接访问 `/models/create` 或 `/models/:id/edit` 被路由守卫带入 `/403`；`/models/providers` 走 `provider:list` 校验不归本模块。
4. **删除模型对 Agent 的影响**：`agents.model_id` 外键为 `ON DELETE SET NULL`，删除模型后引用它的 Agent 的 `model_id` 置空；页面删除确认沿用现有文案“确定要删除这个模型吗？此操作无法撤销。”。
5. **响应字段兼容**：`ModelRead` 的 `capabilities` 仍为数组、`provider_name` 仍由后端计算返回、`input_price`/`output_price`/`currency` 字段结构与 V1 一致；`model_id` 唯一（重复创建/更新报错沿用现有行为）。
6. **测试页权限**：`/models/:id/test` 仅要求 `model:list`；可查看模型信息的受限用户可进入测试页；页面内交互行为保持不变。
7. **创建/编辑页提交校验**：未选择供应商（`provider_id` 为空/0）时阻止提交并提示“请选择供应商”（沿用现有校验）；供应商加载 403 时不得把它误判为“没有供应商”而引导去创建供应商。
8. **按钮隐藏与只读体验**：仅有 `model:list` 时列表可正常浏览/搜索/分页，不显示“添加模型 / 编辑 / 删除”入口且布局无异常；按钮隐藏不替代后端校验。
9. **403 与 401 区分**：操作 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，模型列表/创建/编辑/测试页面既有功能可用（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 模型 CRUD 接口保护 | 列表/详情/创建/更新/删除接口绑定权限码 |
| 模型管理页面 | `/models` 列表、`/models/create` 添加、`/models/:id/edit` 编辑、`/models/:id/test` 测试 |
| 按钮级权限 | 添加模型（`model:create`）、编辑（`model:update`）、删除（`model:delete`）；查看/测试（`model:list`） |
| 跨模块配合 | 创建/编辑页加载供应商列表依赖 `provider:list`；失败提示无权限 |
| 静态原型 | `docs/design/prototypes/model/models.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 5 个模型接口的 `require_permission` 绑定与后端测试 | 供应商 CRUD 与供应商页（模型供应商模块计划书） |
| 模型列表/创建/编辑/测试页面的路由权限与按钮权限接入 | 真实模型推理/对话后端实现（测试页为前端模拟对话，V2 不新增后端） |
| 创建/编辑页供应商加载 403 提示 | 模型负载均衡、调用统计、费用计算新逻辑 |
| 模型管理页静态原型与视角切换 | `models` 表结构变更、`model:test` 新权限码 |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/model/model.py` | `LLMModel(id, name, model_id unique, provider_id FK CASCADE, capabilities varchar(500) 逗号分隔, context_length default 4096, status default "available", input_price/output_price Numeric(10,6), currency default "USD", is_default default false, description)`；`provider` 关系 `lazy="selectin"` |
| `src/modules/model/api.py` | 5 个路由：POST `""`、GET `""`（支持 `provider_id` 过滤与分页）、GET `/{model_id}`、PUT `/{model_id}`、DELETE `/{model_id}`；均无鉴权依赖 |
| `src/modules/model/schema.py` | `ModelCreate`、`ModelUpdate`、`ModelRead`（含 `provider_name`、`capabilities[]`） |
| `src/modules/model/service.py` | 模型 CRUD、能力标签与字符串转换、供应商名称填充等既有逻辑 |
| `app/src/pages/model/List.tsx` | 模型表格（名称+默认 Badge、Model ID、供应商、能力 Badge、上下文长度、价格、状态、操作：测试/编辑/删除）、搜索、统计卡片、顶部“供应商管理”与“添加模型”按钮；无权限控制 |
| `app/src/pages/model/Create.tsx` | 创建/编辑复用；加载供应商下拉（`getProviders`）；表单分区：基本信息（供应商、显示名称、Model ID、描述、默认模型开关）、能力标签、参数配置（上下文长度）、定价信息（计价单位、输入/输出价格）；无权限控制 |
| `app/src/pages/model/Test.tsx` | 与模型对话的模拟测试页面（前端模拟响应）；显示模型名称、供应商等信息 |
| `app/src/App.tsx` | 4 条模型路由均由 `AuthGuard` 包裹（当前仅校验 token） |

---

## 2. 架构设计

### 2.1 后端架构

```
model/api.py（API 层）
  ├─ POST   /models                  Depends(require_permission(model:create))
  ├─ GET    /models                  Depends(require_permission(model:list))
  ├─ GET    /models/{model_id}       Depends(require_permission(model:list))
  ├─ PUT    /models/{model_id}       Depends(require_permission(model:update))
  └─ DELETE /models/{model_id}       Depends(require_permission(model:delete))
        │
        ▼
ModelService（既有逻辑不变：create_model / list_models / get_model / update_model / delete_model）
        │
        ▼
ModelRepository（BaseRepository）
        │
        ▼
LLMModel ORM（models + provider selectin）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/model/api.py` | 5 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/model/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/model/List.tsx` | 按钮接入 `Permission`/`usePermission`；403 处理；“供应商管理”入口按 `provider:list` 显隐（与供应商模块计划书协同） | Task 2 |
| `app/src/pages/model/Create.tsx` | 供应商加载 403 提示；提交失败 403/其他错误提示；保存/取消按钮行为保持不变（路由权限由 `AuthGuard` 控制） | Task 2 |
| `app/src/pages/model/Test.tsx` | 403/加载错误提示（路由权限 `model:list` 由 `AuthGuard` 控制）；既有交互不变 | Task 2 |
| `app/src/services/api/model.ts`、`mock/model.ts` | 既有模型方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/model/models.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/models` | `model:list` | Query：`page`、`page_size`、`keyword`（既有搜索字段）、`provider_id`（可选，按供应商筛选） | `PageResult<ModelRead>` | 模型分页列表 |
| `GET /api/v1/models/{model_id}` | `model:list` | 路径参数 | `ModelRead` | 详情 |
| `POST /api/v1/models` | `model:create` | `ModelCreate`：`name`、`model_id`、`provider_id` 必填；`capabilities[]`、`context_length`、`input_price`、`output_price`、`currency`、`is_default`、`description` 可选 | `ModelRead` | 创建；`model_id` 唯一；默认 `status="available"` |
| `PUT /api/v1/models/{model_id}` | `model:update` | `ModelUpdate` 全字段可选（不含 `model_id`/`provider_id`，沿用 V1 Schema） | `ModelRead` | 更新名称/能力/上下文/状态/价格/币种/默认/描述 |
| `DELETE /api/v1/models/{model_id}` | `model:delete` | 路径参数 | `ResponseSchema(message="删除成功")` | 删除模型；引用它的 Agent `model_id` 置空 |

`ModelRead` 字段：`id`、`name`、`model_id`、`provider_id`、`provider_name`、`capabilities`（string[]）、`context_length`、`status`、`input_price`、`output_price`、`currency`、`is_default`、`description`。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/model/List.tsx` | 模型列表页 | “添加模型”按钮用 `Permission code="model:create"`；行操作“编辑” `model:update`、“删除” `model:delete`；“测试”跳转入口保留（`model:list` 已由路由守卫保证）；“供应商管理”按钮 `provider:list`；403 提示 |
| `app/src/pages/model/Create.tsx` | 添加/编辑模型页 | 加载供应商列表失败（403）提示无权限，不显示空下拉/不引导去创建供应商；提交失败区分 403 与其他错误；不改变表单字段与交互 |
| `app/src/pages/model/Test.tsx` | 模型测试页 | 加载模型详情失败（403/错误）显示提示；保持模拟对话交互 |
| `app/src/services/api/model.ts` | `getModels`、`getModel`、`createModel`、`updateModel`、`deleteModel`、`getProviders`（或复用供应商服务）等既有方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/mock/model.ts` | Mock 实现 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- 列表页“添加模型”按钮仅 `model:create` 时渲染；每行“编辑”仅 `model:update`；“删除”仅 `model:delete`；“测试”入口按 `model:list` 显示（路由守卫已校验）；无行操作权限时按表格布局隐藏对应按钮。
- 创建/编辑页：进入页面即加载供应商列表；若 `getProviders` 返回 403，在供应商选择区域显示“无权限执行该操作（缺少供应商查看权限）”提示，禁用保存按钮并给出说明，不显示“暂无供应商，去添加”引导（避免误导）。
- 提交/更新/删除失败：`403` → 提示“无权限执行该操作”，不清 token；`401` → 由 `apiClient` 统一处理；其他错误显示后端 `message`。

### 2.4 数据流与跨模块依赖

```
模型列表页 ──GET /models───────────> model:list
模型创建页 ──GET /providers────────> provider:list（跨模块，403 时提示无权限）
          ──POST /models──────────> model:create
模型编辑页 ──GET /providers────────> provider:list
          ──GET /models/{id}─────> model:list（页面路由已要求 model:update，但获取详情接口需要 model:list —— 见风险 MODEL-R-04）
          ──PUT /models/{id}─────> model:update
模型测试页 ──GET /models/{id}──────> model:list（路由权限 model:list）
模型删除   ──DELETE /models/{id}───> model:delete
```

> 跨模块依赖说明：编辑模型页本身路由要求 `model:update`，但回填表单需要调用 `GET /models/{id}`（`model:list`）与 `GET /providers`（`provider:list`）。若某角色只有 `model:update` 而无 `model:list`/`provider:list`，页面加载时对应请求会返回 403；前端需提示无权限，建议在角色配置时同时授予查看权限（PRD 6.2 跨模块依赖说明）。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/models` | 模型列表 | `model:list` | 模型管理：`model:list` | `docs/design/prototypes/model/models.html` |
| `/models/create` | 添加模型 | `model:create` | —（列表页按钮进入） | 同上（原型内切换创建表单） |
| `/models/:id/edit` | 编辑模型 | `model:update` | —（列表页操作进入） | 同上 |
| `/models/:id/test` | 模型测试 | `model:list` | —（列表页操作进入） | 同上（测试对话区） |
| `/models/providers` | 供应商管理 | `provider:list` | 不单独设菜单项 | 见供应商模块计划书 |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v3_models.html` 视觉基线。
- **原型内容**：模型列表（标题、统计卡片、搜索、表格、分页）、“添加/编辑模型”表单弹窗或页面区、模型测试对话区、删除确认弹窗、空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `model:list`）/ 仅 `model:create`（供应商加载 403）”。
- **交互**：内联模型与供应商数据；搜索过滤、分页、能力标签多选、表单校验（供应商必选、名称/Model ID 必填）、删除二次确认、视角切换隐藏无权限按钮、展示供应商 403 提示。

### 3.3 模型列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 模型管理                       [ 供应商管理 ]  [ + 添加模型 ]  │
│ 管理大语言模型与能力配置                                        │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐                       │
│ │ 总模型数  │ │ 可用模型  │ │ 供应商数  │                       │
│ │ 10       │ │ 10       │ │ 5        │                       │
│ └──────────┘ └──────────┘ └──────────┘                       │
│                                                              │
│ [ 🔍 搜索模型名称...                                   ]      │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称               Model ID      供应商   能力       上下文 │ │
│ │ GPT-4o [默认]      gpt-4o        OpenAI   FC,Vision  128K  │ │
│ │ GPT-4o Mini        gpt-4o-mini   OpenAI   FC         128K  │ │
│ │ Claude 3.5 Sonnet  claude-3-5... Anthropic FC        200K  │ │
│ │ ...                                                      │ │
│ │                  价格         状态   操作                  │ │
│ │                  $5/$15      可用   测试 编辑 删除         │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共10条                              < 1 >       │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 添加/编辑模型页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  添加模型（或 编辑模型）              [取消] [保存]     │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────────────────────────┐ ┌────────────────────────┐  │
│ │ 基本信息                      │ │ 能力标签                │  │
│ │ 供应商 *     [选择供应商 ▼]   │ │ [function_call] [vision]│  │
│ │ 显示名称 *   [如：GPT-4o]     │ │ [streaming] [long_context]│ │
│ │ Model ID *   [如：gpt-4o]     │ │ [embedding]             │  │
│ │ 描述         [模型简介]       │ ├────────────────────────┤  │
│ │ [ ] 设为默认模型              │ │ 参数配置                │  │
│ │                              │ │ 上下文长度: [4096]      │  │
│ │                              │ ├────────────────────────┤  │
│ │                              │ │ 定价信息                │  │
│ │                              │ │ 计价单位: [USD ▼]       │  │
│ │                              │ │ 输入价格: [0.0000]      │  │
│ │                              │ │ 输出价格: [0.0000]      │  │
│ └──────────────────────────────┘ └────────────────────────┘  │
│ 供应商加载 403 时：供应商选择区显示 ⚠ 无权限执行该操作（缺少供应商查看权限）│
└──────────────────────────────────────────────────────────────┘
```

### 3.5 模型测试页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  模型测试 - GPT-4o                                     │
├──────────────────────────────────────────────────────────────┤
│ 供应商: OpenAI   Model ID: gpt-4o   能力: function_call, vision│
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 与模型对话                                                │ │
│ │  [模型] 你好，我可以帮你什么？                              │ │
│ │  [用户] 介绍一下辰光 Agent 平台                             │ │
│ │  [模型] 辰光 Agent 平台是……                                │ │
│ │                                                          │ │
│ │ [ 输入您的问题...                              ] [发送]     │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与字段说明（模型列表）

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “模型管理”；副标题“管理大语言模型与能力配置” |
| 顶部按钮 | “供应商管理”（跳转 `/models/providers`，仅 `provider:list` 时渲染）；“添加模型”（跳转 `/models/create`，仅 `model:create` 时渲染） |
| 统计卡片 | 总模型数（`total`）、可用模型（当前列表 `status=available` 计数）、供应商数（当前列表去重 `provider_id` 计数；沿用现有前端统计口径） |
| 搜索框 | 占位“搜索模型名称...”；输入过滤（沿用现有实现） |
| 表格列 | `名称`（含“默认”Badge）、`Model ID`、`供应商`（`provider_name`）、`能力`（Badge 列表）、`上下文长度`（千分位）、`价格`（输入/输出与币种）、`状态`（Badge：可用/不可用/限流中）、`操作` |
| 操作列 | 测试（跳转 `/models/:id/test`，`model:list` 范围）、编辑（跳转 `/models/:id/edit`，仅 `model:update`）、删除（确认弹窗，仅 `model:delete`）；无行操作权限时隐藏操作列/对应按钮并保持布局 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个模型吗？此操作无法撤销。”；按钮“取消/删除（红色）” |
| 空状态/加载态 | “暂无模型数据”/加载中；请求失败显示错误提示（403 → “无权限执行该操作”） |

**添加/编辑模型表单字段（沿用现有实现，不新增/不改字段）：**

| 字段 | 类型 | 必填 | 校验/说明 |
|------|------|------|----------|
| 供应商 `provider_id` | 下拉选择 | 是 | 加载 `GET /providers`；未选择提示“请选择供应商”；403 显示无权限提示 |
| 显示名称 `name` | 文本 | 是 | 占位“如：GPT-4o” |
| Model ID `model_id` | 文本 | 是 | 占位“如：gpt-4o”；唯一；编辑模式下沿用现有行为（V2 不强制禁用；字段持久化差异见 MODEL-R-03） |
| 描述 `description` | 文本 | 否 | 占位“模型简介” |
| 设为默认模型 `is_default` | 开关 | 否 | 默认关闭 |
| 能力标签 `capabilities` | 多选按钮 | 否 | 可选值：`function_call`、`vision`、`long_context`、`embedding`、`streaming` 等 |
| 上下文长度 `context_length` | 数字 | 否 | 默认 4096；占位“4096” |
| 计价单位 `currency` | 下拉 | 否 | 默认 `USD` |
| 输入价格 `input_price` | 数字 | 否 | 默认 0；占位“0.0000” |
| 输出价格 `output_price` | 数字 | 否 | 默认 0；占位“0.0000” |

### 3.7 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看模型列表/详情/测试页 | `model:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 添加模型 | `model:create` | 隐藏“添加模型”按钮；直接访问 `/models/create` → `/403`；直接调 `POST /api/v1/models` 返回 403 |
| 编辑模型 | `model:update` | 隐藏编辑入口；直接访问 `/models/:id/edit` → `/403`；直接调 `PUT /api/v1/models/{id}` 返回 403 |
| 删除模型 | `model:delete` | 隐藏删除入口；直接调 `DELETE /api/v1/models/{id}` 返回 403 |
| 供应商管理入口 | `provider:list` | 隐藏跳转按钮；直接访问 `/models/providers` → `/403`（供应商模块路由守卫） |
| 创建/编辑页加载供应商 | `provider:list`（跨模块） | 403 提示无权限，禁用提交，不显示空下拉引导 |

### 3.8 页面交互流程

1. 进入 `/models` → `AuthGuard` 校验登录 + `model:list` → 请求 `GET /models` → 展示列表/统计/分页。
2. 点击“添加模型” → `AuthGuard` 校验 `model:create` → 进入 `/models/create` → 加载供应商下拉（`provider:list`）→ 填写 → `POST /models` → 成功返回 `/models`。
3. 点击“编辑” → `AuthGuard` 校验 `model:update` → 进入 `/models/:id/edit` → 加载模型详情（`model:list`）与供应商（`provider:list`）→ 保存 `PUT /models/{id}` → 返回列表。
4. 点击“测试” → `AuthGuard` 校验 `model:list` → 进入 `/models/:id/test` → 加载模型详情 → 模拟对话。
5. 点击“删除” → 确认 → `DELETE /models/{id}` → 刷新列表；403 提示、401 跳登录。
6. 页面内供应商加载 403 时显示无权限提示，不展示空下拉/不引导创建供应商。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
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
        +datetime created_at
        +datetime updated_at
        +capabilityList() list~string~
        +providerName() string
    }
    class ModelProvider {
        +int id
        +string name
        +string type
        +string status
        +string endpoint
    }
    class Agent {
        +int id
        +string name
        +int model_id
    }

    ModelProvider "1" --> "*" LLMModel : 提供 (provider_id, CASCADE)
    LLMModel "0..1" --> "*" Agent : 被引用 (model_id, SET NULL)
```

> 说明：`ModelProvider` 见供应商模块计划书；`Agent` 见 Agent 模块计划书；`capabilities` 在库中为逗号分隔字符串，对外 Schema 转为数组。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    MODELS {
        bigint id PK "主键，自增"
        varchar(100) name "模型显示名称"
        varchar(100) model_id UK "模型标识符，唯一（如 gpt-4o）"
        bigint provider_id FK "所属供应商 → model_providers.id ON DELETE CASCADE"
        varchar(500) capabilities "能力标签，逗号分隔，可空"
        integer context_length "上下文窗口大小，默认 4096"
        varchar(50) status "available/unavailable/rate_limited，默认 available"
        decimal input_price "输入价格（每 1K tokens），默认 0"
        decimal output_price "输出价格（每 1K tokens），默认 0"
        varchar(10) currency "货币单位，默认 USD"
        boolean is_default "是否默认模型，默认 false"
        text description "模型描述，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    MODEL_PROVIDERS {
        bigint id PK "主键，自增"
        varchar(100) name "供应商名称"
        varchar(50) type "供应商类型"
        varchar(50) status "连接状态"
        varchar(500) endpoint "API 端点"
    }
    AGENTS {
        bigint id PK "主键，自增"
        varchar(200) name "Agent 名称"
        bigint model_id FK "关联模型，可空 → models.id ON DELETE SET NULL"
    }

    MODEL_PROVIDERS ||--o{ MODELS : "提供"
    MODELS |o--o{ AGENTS : "被引用"
```

### 4.3 数据字典

**表：`models`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(100) | 否 | — | — | 模型显示名称 |
| `model_id` | VARCHAR(100) | 否 | — | UNIQUE | 模型标识符（如 `gpt-4o`），唯一 |
| `provider_id` | BIGINT | 否 | — | FK → `model_providers.id` ON DELETE CASCADE | 所属供应商 |
| `capabilities` | VARCHAR(500) | 是 | NULL | — | 能力标签，逗号分隔：`function_call,vision,streaming,long_context,embedding` |
| `context_length` | INTEGER | 否 | 4096 | — | 上下文窗口大小 |
| `status` | VARCHAR(50) | 否 | `available` | — | 状态：`available`/`unavailable`/`rate_limited` |
| `input_price` | DECIMAL(10,6) | 否 | 0 | — | 输入价格（每 1K tokens） |
| `output_price` | DECIMAL(10,6) | 否 | 0 | — | 输出价格（每 1K tokens） |
| `currency` | VARCHAR(10) | 否 | `USD` | — | 货币单位 |
| `is_default` | BOOLEAN | 否 | FALSE | — | 是否默认模型（新建 Agent 时默认选择，沿用既有逻辑） |
| `description` | TEXT | 是 | NULL | — | 模型描述 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 唯一约束：`models.model_id`；外键：`models.provider_id` → `model_providers.id` `ON DELETE CASCADE`；`agents.model_id` → `models.id` `ON DELETE SET NULL`（跨模块）。
- 既有索引：`model_id` 唯一约束自带索引；无新增索引需求。
- **V2 数据库变更：无**（无 DDL）；模型/供应商演示数据由 `init_data.py` 既有 `seed_providers_and_models` 保持。
- 读取路径：`GET /models` 由 `PageParams` 分页 + `provider` selectin 加载；`ModelRead.provider_name` 由 Service 组装；权限依赖不新增 SQL。

---

## 5. 实施计划（任务拆分）

### Task 1: 模型接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/model/api.py`
- Test: `test/test_model_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.MODEL_LIST/CREATE/UPDATE/DELETE`
- Produces: 5 个模型接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_model_api.py` 编写失败测试：
  - `test_model_list_requires_model_list`：无 token → 401；受限用户无 `model:list` → 403；仅 `model:list` → 200 且 `ModelRead` 字段完整（`capabilities` 为数组、`provider_name` 存在）。
  - `test_model_write_forbidden_for_readonly`：仅 `model:list` 调用 `POST/PUT/DELETE /models` → 业务码 403 且模型数据未变。
  - `test_admin_model_crud`：`admin` 创建（含能力标签/价格/默认）→ 列表/详情 → 更新 → 删除成功；响应结构与 V1 一致。
  - `test_model_list_provider_filter`：`provider_id` 过滤、分页参数保持不变。
  运行 `pytest test/test_model_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/model/api.py`：5 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；不改路径、查询参数与响应模型。
- [ ] **Step 3:** 运行 `pytest test/test_model_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 模型页面按钮权限与跨模块 403 处理

**Files:**
- Modify: `app/src/pages/model/List.tsx`、`app/src/pages/model/Create.tsx`、`app/src/pages/model/Test.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('model:list' | 'model:create' | 'model:update' | 'model:delete' | 'provider:list')`；`getProviders`/`getModel` 错误对象
- Produces: 模型页面按钮显隐；供应商加载 403 提示；403/错误提示

- [ ] **Step 1:** 在 `List.tsx` 用 `Permission`/`usePermission` 包装“添加模型”（`model:create`）、每行“编辑”（`model:update`）、“删除”（`model:delete`）；“测试”入口与“供应商管理”入口分别按 `model:list` / `provider:list` 条件渲染；无行操作权限时隐藏对应操作；保持搜索/统计/分页行为。
- [ ] **Step 2:** 在 `Create.tsx` 处理供应商加载失败：`getProviders` 返回 403 时在供应商选择区显示“无权限执行该操作（缺少供应商查看权限）”，禁用保存按钮，不显示“暂无供应商，去添加供应商”的引导；403 与其他错误分别提示；编辑模式下 `getModel` 返回 403 时显示无权限提示。
- [ ] **Step 3:** 在 `Test.tsx` 处理模型详情加载失败（403/错误）提示；列表页/测试页/创建页的列表加载 403 显示无权限状态块而不是空白页。
- [ ] **Step 4:** 手工验证（真实后端）：
  - `admin`：列表/添加/编辑/测试/删除全部可用（AC-13 回归）。
  - 仅 `model:list`：可浏览/搜索/进入测试页；无“添加模型/编辑/删除”；直接访问 `/models/create`、`/models/:id/edit` 显示 `/403`。
  - `operator`：拥有 `model` 与 `provider` 模块全部细粒度权限，全部可用。
  - 仅有 `model:create` 无 `provider:list` 的自定义账号：创建页提示无权限，不显示空供应商下拉。
  - Mock 模式：模型页面既有功能可用（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 模型管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/model/models.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v3_models.html`、`app/src/pages/model/List.tsx`、`Create.tsx`、`Test.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: 模型管理页静态 HTML+CSS+JS 原型（列表 + 添加/编辑表单 + 测试对话区 + 视角切换）

- [ ] **Step 1:** 按 3.3～3.5 线框制作列表、添加/编辑表单、模型测试对话区与删除确认弹窗；覆盖空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联模型/供应商数据、搜索过滤、分页、能力标签多选、表单校验（供应商必选）、模拟提交与测试对话、视角切换（管理员/只读/仅 `model:create` 展示供应商 403）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 字段表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 模型模块验收与回归

**Files:**
- Test: 运行 `test/test_model_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-07（未授权 `model:*` 返回 403）、AC-13（模型部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `model:list`、仅 `model:create`（无 `provider:list`）账号验证 2.2 节接口清单、3.7 节按钮矩阵与供应商 403 提示。
- [ ] **Step 2:** 验证删除模型后引用它的 Agent `model_id` 置空（测试库）；`model_id` 重复创建返回既有错误；`capabilities` 数组/字符串转换正常。
- [ ] **Step 3:** 前端手工验证路由权限（`/models`、`/models/:id/test`、`/models/create`、`/models/:id/edit`）、按钮显隐、403 提示与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用模型受保护接口 | `GET /api/v1/models` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用模型接口 | 全部放行，CRUD 正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权模型接口 | 仅 `model:list` 可列表/详情；`operator` 拥有 `model` 模块全部细粒度权限正常调用 | Task 1/4 |
| AC-06 | 普通用户调用未授权模型接口 | 仅 `model:list` 调用 `POST /api/v1/models` → 业务码 403 且数据未修改 | Task 1/4 |
| AC-07 | 通配权限边界 | 仅 `agent:*` 的角色调用 `GET /api/v1/models` → 403；拥有 `model:*` 可调用全部模型接口 | Task 1/4 |
| AC-13 | `admin` 原有模型接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问模型管理（拥有 `model` 模块全部细粒度权限）与供应商页（拥有 `provider` 模块全部细粒度权限） | Task 2/4 |

补充验收：
- 仅 `model:list` 用户可浏览模型列表与测试页；无添加/编辑/删除入口；直接访问 `/models/create`、`/models/:id/edit` 显示 `/403`。
- 创建/编辑页缺少 `provider:list` 时提示无权限，不显示空供应商下拉，不误引导创建供应商。
- 模型页面 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| MODEL-R-01 | 创建/编辑模型页面依赖 `provider:list` 加载供应商列表 | 仅有 `model:create`/`model:update` 的用户无法完成操作 | 前端 403 明确提示；角色配置需同时授予 `provider:list`（PRD 6.2 跨模块依赖）；后端不自动放行 |
| MODEL-R-02 | 删除模型时 `agents.model_id` 置空（ON DELETE SET NULL） | 引用该模型的 Agent 失去默认模型 | 沿用 V1 行为与删除确认；在 Agent 模块验收中覆盖 |
| MODEL-R-03 | `ModelUpdate` 不含 `model_id`/`provider_id`，而现有编辑页会把这两个字段随更新请求一起提交；Pydantic v2 默认忽略未声明字段，修改不会持久化且不会报错（静默丢弃） | 用户修改供应商/Model ID 后看似保存成功但实际未生效 | **待评审确认**：V2 默认仅登记基线与风险，不在权限改造任务中修改字段可编辑性（保持 PRD “仅追加鉴权依赖”原则）；若评审确认需要修正，再作为独立前端行为修正（编辑态将两字段置为只读/禁用并提示），不改变后端契约 |
| MODEL-R-04 | 编辑页路由要求 `model:update`，但回填详情调用 `GET /models/{id}`（需 `model:list`），供应商调用需 `provider:list` | 仅有 `model:update` 的用户进入编辑页会 403 | 前端提示无权限；角色配置建议同时授予 `model:list`/`provider:list`；必要时在文档说明跨模块依赖 |
| MODEL-R-05 | 列表页“测试”页面无独立 `model:test` 权限码（PRD 6.3 无此项） | 测试页沿用 `model:list` | 按 PRD 路由表 `/models/:id/test` → `model:list` 执行，不新增权限码 |
| MODEL-R-06 | 统计卡片“可用模型/供应商数”基于当前页数据 | 数字仅反映当前页 | 保持 V1 行为不扩范围；原型按全量示例展示 |
| MODEL-R-07 | 现有页面错误处理不完整（部分 `alert`/`console.error`） | 403/失败反馈弱 | Task 2 统一增加 403/错误提示；不改变成功路径行为 |
| MODEL-R-08 | `model_id` 在编辑时如前端允许修改可能触发唯一冲突（实际因 `ModelUpdate` 不含该字段而被静默忽略） | 与 MODEL-R-03 相同：修改不生效但不报错 | 保持 V1 Schema（不更新 `model_id`）；前端编辑态只读处理与 MODEL-R-03 一并作为待评审确认项，V2 默认仅登记风险、不强制实施 |
