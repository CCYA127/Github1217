# 工具模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 工具模块（CHG-02 接口授权、CHG-06 按钮权限）：为工具管理接口绑定 `tool:list/create/update/delete/operate/test` 权限码；在 `/tools`、`/tools/create`、`/tools/:id` 页面落地路由与按钮级权限控制（注册/编辑/删除/启用禁用/测试）与 403 提示。

**Architecture:** 后端沿用 `Tool` ORM + `ToolRepository` + `ToolService` + `tool/api.py`，只在 API 层追加 `require_permission` 依赖，不修改工具 CRUD、启用/禁用、测试等既有业务逻辑与表结构。前端继续使用 `app/src/pages/tool/List.tsx`、`Create.tsx`、`Detail.tsx` 与既有服务层，按权限隐藏写操作入口并处理 403。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.5、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.5）**：
  - `GET /api/v1/tools` → `tool:list`
  - `GET /api/v1/tools/{tool_id}` → `tool:list`
  - `POST /api/v1/tools` → `tool:create`
  - `PUT /api/v1/tools/{tool_id}` → `tool:update`
  - `DELETE /api/v1/tools/{tool_id}` → `tool:delete`
  - `POST /api/v1/tools/{tool_id}/enable` → `tool:operate`
  - `POST /api/v1/tools/{tool_id}/disable` → `tool:operate`
  - `POST /api/v1/tools/{tool_id}/test` → `tool:test`
- **请求/响应结构保持 V1 不变**：`ToolCreate{name, description?, type, config?, function_definition?}`（`function_definition` 为 `{name, description, parameters}`）、`ToolUpdate{name?, description?, config?, function_definition?}`、`ToolRead{id, name, description, type, status, config, function_definition, call_count_7d, success_rate, avg_latency, created_by}`、`ToolTestRequest{input: dict}`、`ToolTestResponse{success, output?, error?, latency_ms}`；分页 `PageResult<ToolRead>`。
- **不修改业务逻辑**：`ToolService`/`ToolRepository` 既有 CRUD、启用/禁用、测试逻辑保持不变；不修改表结构。
- **枚举取值**：`type`：`builtin`/`http_api`/`custom_function`；`status`：`enabled`/`disabled`/`error`（默认 `disabled`）；`function_definition` 为 OpenAI Function Calling 格式 JSON。
- **前端路由权限（PRD 7.4）**：`/tools`、`/tools/:id` → `tool:list`；`/tools/create` → `tool:create`。**注意**：PRD 7.4 未定义 `/tools/:id/edit` 路由，现有代码存在跳转该路径的编辑入口但 `App.tsx` 未注册对应路由（见风险 TOOL-R-02），V2 不新增/不修改路由表，按 PRD 执行。
- **前端按钮权限（PRD 7.6）**：注册工具 → `tool:create`；编辑 → `tool:update`；删除 → `tool:delete`；启用/禁用 → `tool:operate`；测试（执行测试）→ `tool:test`；查看列表/详情 → `tool:list`；无权限时隐藏（不渲染），有权限保持 V1 行为。
- **页面与菜单权限（PRD 7.5）**：“工具管理”菜单需要 `tool:list`。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表/详情加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **写接口 403 且不改数据**：仅 `tool:list` 的受限角色调用 `POST /tools`、`PUT /tools/{id}`、`DELETE /tools/{id}`、`POST /tools/{id}/enable`、`POST /tools/{id}/disable`、`POST /tools/{id}/test` → HTTP 200 + 业务码 403，工具数据未变、未执行工具测试。
2. **启用与禁用共用 `tool:operate`**：`enable`/`disable` 均要求 `tool:operate`；仅 `tool:update` 的用户不能启停工具（页面隐藏启停入口，直接调用返回 403）。
3. **测试权限 `tool:test`**：详情页“执行测试”按钮需 `tool:test`；仅 `tool:list` 用户可查看工具详情但不能测试；直接调用 `/test` 返回 403。
4. **测试输入校验与权限顺序**：`POST /tools/{id}/test` 权限校验先于工具执行逻辑；403 时不得触发任何外部 HTTP 调用/代码执行（工具测试具有潜在副作用）。
5. **列表/详情只读**：`GET /tools`、`GET /tools/{id}` 仅需 `tool:list`；`ToolRead` 字段与 V1 一致（`function_definition`、`config`、统计字段）。
6. **删除工具影响**：删除工具后 Agent `config.tools` 中的逻辑引用（JSON）不自动清理；失败/错误状态工具仍可删除；页面删除确认沿用既有文案“确定要删除这个工具吗？此操作无法撤销。”。
7. **现有路由缺口**：`List.tsx`/`Detail.tsx` 中“编辑”跳转 `/tools/${id}/edit`，但 `App.tsx` 无该路由、PRD 7.4 未列出；V2 仅按 `tool:update` 控制编辑入口显隐，不擅自新增路由；在风险项登记建议评审确认。
8. **按钮隐藏与只读体验**：仅有 `tool:list` 时列表/详情正常浏览，不显示“注册工具/编辑/启停/删除/执行测试”入口且布局无异常；按钮隐藏不替代后端校验。
9. **403 与 401 区分**：操作 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，工具列表/注册/详情/测试页面既有功能可用（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 工具 CRUD 接口保护 | 列表/详情/创建/更新/删除接口绑定 `tool:list/create/update/delete` |
| 工具操作与测试保护 | 启用/禁用（`tool:operate`）、测试（`tool:test`） |
| 工具管理页面 | `/tools` 列表、`/tools/create` 注册、`/tools/:id` 详情/测试 |
| 按钮级权限 | 注册（`tool:create`）、编辑（`tool:update`）、删除（`tool:delete`）、启停（`tool:operate`）、测试（`tool:test`）；查看（`tool:list`） |
| 静态原型 | `docs/design/prototypes/tool/tools.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 8 个工具接口的 `require_permission` 绑定与后端测试 | 工具调用日志后端接口（V1 未实现，V2 不新增） |
| 工具列表/注册/详情页面路由与按钮权限接入 | 工具执行引擎、内置工具实现改造（保持 V1） |
| 403 提示与列表/详情加载失败处理 | 新增 `/tools/:id/edit` 路由（待评审确认，见 TOOL-R-02） |
| 工具管理页静态原型与视角切换 | `tools` 表结构变更、权限配置/频率限制字段后端化 |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/tool/model.py` | `Tool(id, name unique, description nullable, type, status default "disabled", config JSON, function_definition JSON, call_count_7d default 0, success_rate Numeric(5,2) default 0, avg_latency default 0, created_by)` |
| `src/modules/tool/api.py` | 8 个路由：POST `""`、GET `""`、GET `/{tool_id}`、PUT `/{tool_id}`、DELETE `/{tool_id}`、POST `/{tool_id}/enable`、POST `/{tool_id}/disable`、POST `/{tool_id}/test`；均无鉴权依赖 |
| `src/modules/tool/schema.py` | `FunctionDefinitionSchema`、`ToolCreate`、`ToolUpdate`、`ToolRead`、`ToolTestRequest`、`ToolTestResponse` |
| `src/modules/tool/service.py` | 工具 CRUD、启用/禁用、测试执行等既有逻辑 |
| `app/src/pages/tool/List.tsx` | 工具列表（搜索、统计卡片、表格：名称/类型/状态/调用量/成功率/平均延迟/操作）、顶部“注册工具”；操作：启用/停用（`handleToggle`）、编辑（跳转 `/tools/${id}/edit`）、删除（确认弹窗）；无权限控制 |
| `app/src/pages/tool/Create.tsx` | 注册工具表单：基本信息（名称/描述/类型）、按类型展示 HTTP API 配置（方法/URL/超时/请求头/参数）、Function 定义、提交“创建工具”；无权限控制 |
| `app/src/pages/tool/Detail.tsx` | 工具详情：标题、状态 Badge、“编辑”按钮（跳转 `/tools/${id}/edit`）、Tab（详情/测试/调用日志/统计）；测试 Tab：输入参数 JSON、“执行测试”按钮、测试结果展示；无权限控制 |
| `app/src/App.tsx` | `/tools`、`/tools/create`、`/tools/:id` 路由由 `AuthGuard` 包裹（当前仅校验 token）；**无 `/tools/:id/edit` 路由**（现有跳转落到通配“页面开发中...”） |

---

## 2. 架构设计

### 2.1 后端架构

```
tool/api.py（API 层）
  ├─ POST   /tools                Depends(require_permission(tool:create))
  ├─ GET    /tools                Depends(require_permission(tool:list))
  ├─ GET    /tools/{tool_id}      Depends(require_permission(tool:list))
  ├─ PUT    /tools/{tool_id}      Depends(require_permission(tool:update))
  ├─ DELETE /tools/{tool_id}      Depends(require_permission(tool:delete))
  ├─ POST   /tools/{tool_id}/enable   Depends(require_permission(tool:operate))
  ├─ POST   /tools/{tool_id}/disable  Depends(require_permission(tool:operate))
  └─ POST   /tools/{tool_id}/test     Depends(require_permission(tool:test))
        │
        ▼
ToolService（既有逻辑不变：create/list/get/update/delete/enable/disable/test）
        │
        ▼
ToolRepository（BaseRepository）
        │
        ▼
Tool ORM（tools）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/tool/api.py` | 8 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/tool/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/tool/List.tsx` | “注册工具”按钮 `tool:create`；行操作：启用/停用 `tool:operate`、编辑 `tool:update`、删除 `tool:delete`；403 提示 | Task 2 |
| `app/src/pages/tool/Create.tsx` | 提交失败 403/其他错误提示；路由权限由 `AuthGuard` 控制（`tool:create`） | Task 2 |
| `app/src/pages/tool/Detail.tsx` | “编辑”按钮 `tool:update`；测试 Tab“执行测试”按钮 `tool:test`；加载/测试失败 403 提示 | Task 2 |
| `app/src/services/api/tool.ts`、`mock/tool.ts` | 既有方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/tool/tools.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/tools` | `tool:list` | Query：`page`、`page_size`、`keyword` | `PageResult<ToolRead>` | 工具分页列表 |
| `GET /api/v1/tools/{tool_id}` | `tool:list` | 路径参数 | `ToolRead` | 详情 |
| `POST /api/v1/tools` | `tool:create` | `ToolCreate`：`name`、`type` 必填；`description`、`config`、`function_definition` 可选 | `ToolRead` | 注册工具（名称唯一，默认 `status="disabled"`） |
| `PUT /api/v1/tools/{tool_id}` | `tool:update` | `ToolUpdate` 全字段可选 | `ToolRead` | 更新工具 |
| `DELETE /api/v1/tools/{tool_id}` | `tool:delete` | 路径参数 | `null`（`ResponseSchema`） | 删除工具 |
| `POST /api/v1/tools/{tool_id}/enable` | `tool:operate` | 路径参数 | `ToolRead` | 启用工具 |
| `POST /api/v1/tools/{tool_id}/disable` | `tool:operate` | 路径参数 | `ToolRead` | 禁用工具 |
| `POST /api/v1/tools/{tool_id}/test` | `tool:test` | `ToolTestRequest{input: dict}` | `ToolTestResponse{success, output?, error?, latency_ms}` | 测试工具（可能调用外部 API） |

`ToolRead` 字段：`id`、`name`、`description`、`type`、`status`、`config`（dict | null）、`function_definition`（dict | null）、`call_count_7d`、`success_rate`、`avg_latency`、`created_by`。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/tool/List.tsx` | 工具列表页 | 按钮权限包装（注册/启停/编辑/删除）、403 提示、列表加载失败处理 |
| `app/src/pages/tool/Create.tsx` | 注册工具页 | 提交失败错误提示；路由权限由 `AuthGuard` 控制（`tool:create`）；表单保持 |
| `app/src/pages/tool/Detail.tsx` | 工具详情/测试页 | “编辑”按钮 `tool:update`；“执行测试”按钮 `tool:test`；测试/加载失败 403 提示 |
| `app/src/services/api/tool.ts` | `getTools`、`getTool`、`createTool`、`updateTool`、`deleteTool`、`enableTool`、`disableTool`、`testTool` 既有方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/mock/tool.ts`、`services/tool.ts` | Mock 实现与切换 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- 列表页：“注册工具”仅 `tool:create`；每行“启用/停用”仅 `tool:operate`；“编辑”仅 `tool:update`；“删除”仅 `tool:delete`；无行操作权限时隐藏操作列/对应按钮。
- 详情页：“编辑”按钮仅 `tool:update`；测试 Tab“执行测试”按钮仅 `tool:test`（无权限时隐藏并提示，输入区可保留只读展示或禁用）；非测试 Tab 内容只读展示。
- 错误处理：列表/详情加载失败显示提示（403 → “无权限执行该操作”）；启停/删除/测试失败显示错误（403 提示无权限且不修改状态/不执行测试；其他错误显示后端 `message`）；401 由 `apiClient` 统一跳登录。

### 2.4 数据流

```
工具列表页 ──GET /tools──────────────> tool:list
工具注册页 ──POST /tools─────────────> tool:create
工具详情页 ──GET /tools/{id}─────────> tool:list
          ──PUT /tools/{id}─────────> tool:update
          ──POST /tools/{id}/enable > tool:operate
          ──POST /tools/{id}/disable> tool:operate
          ──POST /tools/{id}/test───> tool:test
工具删除   ──DELETE /tools/{id}──────> tool:delete
```

> 跨模块依赖：Agent 创建页加载工具列表（`GET /api/v1/tools`）依赖 `tool:list`（见 Agent 模块计划书）；Agent 的 `config.tools` 通过 JSON 逻辑引用工具（无数据库外键）。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/tools` | 工具列表 | `tool:list` | 工具管理：`tool:list` | `docs/design/prototypes/tool/tools.html` |
| `/tools/create` | 注册工具 | `tool:create` | —（列表页按钮进入） | 同上（原型内切换注册表单） |
| `/tools/:id` | 工具详情/测试 | `tool:list` | —（列表页进入） | 同上（详情/测试 Tab） |
| `/tools/:id/edit` | （PRD 未定义，现有前端跳转目标但未注册路由） | — | — | 不在 V2 原型范围；风险项 TOOL-R-02 |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v6_tools.html` 视觉基线。
- **原型内容**：工具列表（标题、统计卡片、搜索、表格、分页）、“注册工具”表单（基本信息 + 按类型的配置区 + Function 定义）、工具详情/测试 Tab（详情、参数输入 JSON、执行测试、结果展示）、删除确认弹窗、空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `tool:list`）/ 仅 `tool:list` + `tool:test`（无写操作）”。
- **交互**：内联工具数据（覆盖 `builtin`/`http_api`/`custom_function` 与 `enabled`/`disabled`/`error` 状态）、搜索过滤、分页、启停切换、模拟测试输入与结果、删除确认、视角切换隐藏无权限按钮。

### 3.3 工具列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 工具管理                                       [ + 注册工具 ]  │
│ 注册和管理 Agent 可调用的工具                                   │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐         │
│ │ 工具总数  │ │ 已启用    │ │ 总调用量  │ │ 成功率    │         │
│ │ 12       │ │ 9        │ │ 23,456   │ │ 96.8%    │         │
│ └──────────┘ └──────────┘ └──────────┘ └──────────┘         │
│                                                              │
│ [ 🔍 搜索工具名称...                                    ]     │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称          类型        状态    调用量  成功率  操作       │ │
│ │ 网页搜索 [内置] [启用]  8,234  98.2%  ⏻ 编辑 删除           │ │
│ │ 代码执行 [内置] [启用]  5,678  95.1%  ⏻ 编辑 删除           │ │
│ │ 天气查询 [HTTP API] [启用] 3,456 99.5% ⏻ 编辑 删除          │ │
│ │ 图片生成 [HTTP API] [停用] 1,234 91.2% ⏻ 编辑 删除          │ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共12条                              < 1 2 >      │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 注册工具页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  注册工具                              [取消] [创建工具]│
├──────────────────────────────────────────────────────────────┤
│ 基本信息                                                      │
│ 工具名称 *:  [例如：天气查询]                                   │
│ 工具描述 *:  [描述工具的功能和用途]                              │
│ 工具类型 *:  [HTTP API ▼] (builtin/http_api/custom_function)  │
│                                                              │
│ HTTP API 配置（类型为 http_api 时显示）                          │
│ 方法: [GET ▼]  请求 URL *: [https://api.example.com/endpoint]  │
│ 超时(毫秒): [10000]                                            │
│ 请求头: [Header名称] [Header值] [+]                            │
│ 请求参数: [参数名] [类型] [必填] [描述] [+]                      │
│                                                              │
│ Function 定义（供 LLM 调用）                                    │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ { "name": "...", "description": "...", "parameters": ... }│ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.5 工具详情/测试页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  网页搜索  [启用]                        [编辑]         │
│ 搜索互联网获取最新信息                                         │
│ [详情] [测试] [调用日志] [统计]                                 │
├──────────────────────────────────────────────────────────────┤
│ 测试 Tab：                                                    │
│ 输入参数（JSON）:                                             │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ { "query": "辰光Agent平台", "limit": 5 }                   │ │
│ └──────────────────────────────────────────────────────────┘ │
│ [ 执行测试 ]                                                  │
│ 测试结果：                                                     │
│ 状态: ✅ 成功  耗时: 1.2s                                      │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ { "results": [ ... ] }                                    │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与字段说明

**工具列表页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “工具管理”；副标题“注册和管理 Agent 可调用的工具” |
| 注册工具按钮 | 跳转 `/tools/create`；仅 `tool:create` 时渲染 |
| 统计卡片 | 工具总数（`total`）、已启用（当前页 `status=enabled` 计数）、总调用量（当前页 `call_count_7d` 求和）、成功率（当前页平均；沿用现有前端计算口径） |
| 搜索框 | 占位“搜索工具名称...”；输入过滤（沿用现有实现） |
| 表格列 | `名称`、`类型`（Badge：内置工具/HTTP API/自定义函数）、`状态`（Badge：启用/停用/错误）、`调用量`、`成功率`、`平均延迟`、`操作` |
| 操作列 | 启用/停用（切换按钮，`title` 为“停用/启用”，`tool:operate`）、编辑（`tool:update`）、删除（`tool:delete`，确认弹窗）；无行操作权限时隐藏对应按钮/操作列 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个工具吗？此操作无法撤销。”；按钮“取消/删除（红色）” |
| 空/加载/无权限 | “暂无工具”/加载中/403 显示“无权限执行该操作” |

**注册工具页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部按钮 | 返回、取消（返回 `/tools`）、创建工具（`tool:create`；加载中显示“创建中...”并禁用） |
| 基本信息 | 工具名称（必填，占位“例如：天气查询”）、工具描述（必填，多行，占位“描述工具的功能和用途”）、工具类型（必填，`builtin`/`http_api`/`custom_function`） |
| HTTP API 配置 | 仅 `http_api` 显示：方法（GET/POST/PUT/DELETE 等）、请求 URL（必填）、超时（毫秒）、请求头（键值对增删）、请求参数（参数名/类型/必填/描述增删） |
| Function 定义 | OpenAI Function Calling 格式（名称、描述、参数 JSON Schema）；由前端生成或编辑（沿用现有实现） |
| 错误提示 | 提交失败显示错误（403 → “无权限执行该操作”）；必填校验 |

**工具详情/测试页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部 | 返回、工具名称、状态 Badge（启用/停用）、描述；`编辑`按钮（`tool:update`） |
| Tab | 详情、测试、调用日志、统计（沿用现有 Tab 结构；日志/统计为既有展示） |
| 测试 Tab | 输入参数文本域（JSON，占位 `{"param1": "value1"}`）、`执行测试`按钮（`tool:test`，加载中显示“执行中...”并禁用）、测试结果区（状态/耗时/输出 JSON 或错误信息） |
| 错误提示 | 加载详情失败（403 → 无权限提示）；执行测试失败（403 提示无权限且不展示成功结果；其他错误显示错误信息） |
| 无权限 | 无 `tool:test` 时隐藏“执行测试”按钮并显示无权限提示；无 `tool:update` 时隐藏“编辑”按钮 |

### 3.7 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看工具列表/详情 | `tool:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 注册工具 | `tool:create` | 隐藏“注册工具”按钮；直接访问 `/tools/create` → `/403`；`POST /api/v1/tools` 返回 403 |
| 编辑工具 | `tool:update` | 隐藏编辑入口；`PUT /api/v1/tools/{id}` 返回 403 |
| 删除工具 | `tool:delete` | 隐藏删除入口；`DELETE /api/v1/tools/{id}` 返回 403 |
| 启用/禁用工具 | `tool:operate` | 隐藏启停按钮；`POST /tools/{id}/enable|disable` 返回 403 |
| 测试工具 | `tool:test` | 隐藏“执行测试”按钮并提示；`POST /tools/{id}/test` 返回 403 且不执行工具 |

### 3.8 页面交互流程

1. 进入 `/tools` → `AuthGuard` 校验登录 + `tool:list` → 请求 `GET /tools` → 列表/统计/分页。
2. 注册工具：`/tools/create`（`tool:create`）→ 填写表单 → `POST /tools` → 成功返回列表。
3. 工具详情：`/tools/:id`（`tool:list`）→ 加载 `GET /tools/{id}` → 详情/测试/日志/统计 Tab。
4. 启停：点击切换 → `POST /tools/{id}/enable|disable` → 刷新列表/状态；403 提示且状态不变。
5. 删除：确认 → `DELETE /tools/{id}` → 刷新列表；403 提示、401 跳登录。
6. 测试：输入 JSON 参数 → `POST /tools/{id}/test` → 展示结果；403 提示且不执行。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Tool {
        +int id
        +string name
        +string description
        +string type
        +string status
        +json config
        +json functionDefinition
        +int callCount7d
        +decimal successRate
        +int avgLatency
        +string createdBy
        +datetime created_at
        +datetime updated_at
        +enable() void
        +disable() void
        +test(input) ToolTestResult
    }
    class ToolConfig {
        +string method
        +string url
        +int timeout
        +map headers
        +list~ToolParameter~ parameters
    }
    class FunctionDefinition {
        +string name
        +string description
        +json parameters
    }
    class ToolTestResult {
        +bool success
        +json output
        +string error
        +int latencyMs
    }
    class Agent {
        +int id
        +string name
        +json config
    }

    Tool "1" o-- "0..1" ToolConfig : config JSON
    Tool "1" o-- "0..1" FunctionDefinition : function_definition JSON
    Tool ..> ToolTestResult : 测试生成
    Tool "0..1" --> "*" Agent : config.tools 逻辑引用
```

> 说明：`ToolConfig`、`FunctionDefinition` 以 JSON 存储于 `tools.config`/`tools.function_definition`；`ToolTestResult` 为接口响应对象，不落库；`Agent` 通过 `config.tools` JSON 逻辑引用工具（无外键）。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    TOOLS {
        bigint id PK "主键，自增"
        varchar(200) name UK "工具名称，唯一"
        text description "工具描述，可空"
        varchar(50) type "builtin/http_api/custom_function"
        varchar(50) status "enabled/disabled/error，默认 disabled"
        json config "工具配置（因类型而异），可空"
        json function_definition "Function Calling 定义（OpenAI 格式），可空"
        integer call_count_7d "近7天调用次数，默认 0"
        decimal success_rate "成功率 %，默认 0"
        integer avg_latency "平均延迟 ms，默认 0"
        varchar(100) created_by "创建者，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    AGENTS {
        bigint id PK "主键，自增"
        varchar(200) name "Agent 名称"
        json config "Agent 配置（含 tools 引用）"
    }

    TOOLS ||--o{ AGENTS : "逻辑引用 (config.tools)"
```

### 4.3 数据字典

**表：`tools`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(200) | 否 | — | UNIQUE | 工具名称，唯一 |
| `description` | TEXT | 是 | NULL | — | 工具描述 |
| `type` | VARCHAR(50) | 否 | — | — | `builtin`/`http_api`/`custom_function` |
| `status` | VARCHAR(50) | 否 | `disabled` | — | `enabled`/`disabled`/`error` |
| `config` | JSON | 是 | NULL | — | 工具配置：http_api 含 method/url/timeout/headers/parameters 等；因类型而异 |
| `function_definition` | JSON | 是 | NULL | — | OpenAI Function Calling 定义：`{name, description, parameters}` |
| `call_count_7d` | INTEGER | 否 | 0 | — | 近 7 天调用次数 |
| `success_rate` | DECIMAL(5,2) | 否 | 0 | — | 成功率（%） |
| `avg_latency` | INTEGER | 否 | 0 | — | 平均延迟（ms） |
| `created_by` | VARCHAR(100) | 是 | NULL | — | 创建者 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 唯一约束：`tools.name`；无外键约束（Agent 通过 `config.tools` JSON 逻辑引用）。
- **V2 数据库变更：无**（无 DDL、无数据初始化变更；演示工具由 `init_data.py` 既有 `seed_tools` 保持）。
- 性能：列表 `PageParams` 分页查询由既有 Repository 完成；详情 `db.get`；权限依赖不新增 SQL。
- 安全：工具测试可能触发外部请求/自定义逻辑；`POST /tools/{id}/test` 必须在权限校验通过后才能执行，403 时不得触发任何工具执行逻辑。

---

## 5. 实施计划（任务拆分）

### Task 1: 工具接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/tool/api.py`
- Test: `test/test_tool_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.TOOL_LIST/CREATE/UPDATE/DELETE/OPERATE/TEST`
- Produces: 8 个工具接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_tool_api.py` 编写失败测试：
  - `test_tool_read_requires_tool_list`：无 token → 401；无 `tool:list` 的受限用户 → 403；仅 `tool:list` → `/tools`、`/tools/{id}` 返回 200 且字段完整。
  - `test_tool_write_forbidden_for_readonly`：仅 `tool:list` 调用 `POST/PUT/DELETE /tools`、`POST /tools/{id}/enable`、`POST /tools/{id}/disable`、`POST /tools/{id}/test` → 业务码 403 且数据未变、未执行测试。
  - `test_toggle_requires_tool_operate`：仅 `tool:update` 用户调用 enable/disable → 403；拥有 `tool:operate` 用户启用/禁用成功且状态正确。
  - `test_test_requires_tool_test`：仅 `tool:list` 用户调用 `/test` → 403（断言未触发外部调用，可用桩验证）。
  - `test_admin_tool_crud_enable_disable_test`：`admin` 注册 → 列表/详情 → 更新 → 启用 → 禁用 → 测试（可用可控桩）→ 删除；响应结构和 `ToolRead`/`ToolTestResponse` 字段与 V1 一致。
  运行 `pytest test/test_tool_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/tool/api.py`：8 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；不修改 Service/Repository/Schema。
- [ ] **Step 3:** 运行 `pytest test/test_tool_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 工具页面按钮权限与 403 处理

**Files:**
- Modify: `app/src/pages/tool/List.tsx`、`app/src/pages/tool/Create.tsx`、`app/src/pages/tool/Detail.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('tool:list' | 'tool:create' | 'tool:update' | 'tool:delete' | 'tool:operate' | 'tool:test')`
- Produces: 工具页面按钮显隐；403/加载失败提示；原有功能行为不变

- [ ] **Step 1:** `List.tsx`：用 `Permission`/`usePermission` 包装“注册工具”（`tool:create`）、行“启用/停用”（`tool:operate`）、行“编辑”（`tool:update`）、行“删除”（`tool:delete`）；无行操作权限时隐藏操作列/对应按钮；保持搜索/统计/分页行为。
- [ ] **Step 2:** `Create.tsx`：提交失败区分 403（“无权限执行该操作”）与其他错误；保持表单字段与创建成功跳转行为。
- [ ] **Step 3:** `Detail.tsx`：“编辑”按钮按 `tool:update` 控制；测试 Tab“执行测试”按钮按 `tool:test` 控制（无权限时隐藏并显示“无权限执行该操作”提示，不执行测试）；加载详情失败/测试失败区分 403 与其他错误。
- [ ] **Step 4:** 列表/详情加载失败的统一处理：403 显示无权限状态块，其他错误显示错误提示；不出现空白页或未处理异常。
- [ ] **Step 5:** 手工验证（真实后端）：
  - `admin` / `operator`：列表/注册/启停/编辑/删除/测试全部可用（AC-13 回归）。
  - 仅 `tool:list`：可浏览列表与详情；无注册/启停/编辑/删除/执行测试入口；直接访问 `/tools/create` 显示 `/403`；直接调用写接口与测试接口 403。
  - 仅 `tool:list` + `tool:test`：详情页可见“执行测试”但无编辑/启停/删除。
  - Mock 模式：工具页面既有功能可用（AC-23 部分）。
- [ ] **Step 6:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 工具管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/tool/tools.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v6_tools.html`、`app/src/pages/tool/List.tsx`、`Create.tsx`、`Detail.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: 工具管理静态 HTML+CSS+JS 原型（列表 + 注册表单 + 详情/测试 + 视角切换）

- [ ] **Step 1:** 按 3.3～3.5 线框制作列表、注册工具表单（按类型展示配置区）、详情/测试 Tab、删除确认弹窗；覆盖空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联工具数据（覆盖类型/状态）、搜索过滤、分页、启停切换、模拟测试输入 JSON 与测试结果、删除确认、视角切换（管理员/只读/仅查看+测试）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 工具模块验收与回归

**Files:**
- Test: 运行 `test/test_tool_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-13（工具部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`（拥有 `tool` 模块全部细粒度权限）、仅 `tool:list`、仅 `tool:list`+`tool:test`、仅 `tool:update` 账号验证 2.2 节接口清单与 3.7 节按钮矩阵。
- [ ] **Step 2:** 验证启用/禁用需要 `tool:operate`、测试需要 `tool:test`；403 不触发工具执行；`ToolRead`/`ToolTestResponse` 字段与 V1 一致；删除工具不报错。
- [ ] **Step 3:** 前端手工验证路由权限（`/tools`、`/tools/create`、`/tools/:id`）、按钮显隐、403 提示、现有 `/tools/:id/edit` 跳转现状与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用工具受保护接口 | `GET /api/v1/tools` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用工具接口 | 全部放行，CRUD/启停/测试正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权工具接口 | 按 `tool:*` 权限放行并返回正常数据 | Task 1/4 |
| AC-06 | 普通用户调用未授权接口 | 仅 `tool:list` 调用 `POST/PUT/DELETE/enable/disable/test` → 业务码 403 且数据未修改 | Task 1/4 |
| AC-13 | `admin` 原有工具接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问工具管理菜单与页面（拥有 `tool` 模块全部细粒度权限） | Task 2/4 |

补充验收：
- 仅 `tool:list` 用户可浏览列表/详情；无注册/编辑/启停/删除/执行测试入口；直接访问 `/tools/create` 显示 `/403`。
- 启用/禁用需要 `tool:operate`；测试需要 `tool:test`；403 不执行工具测试。
- 工具详情测试结果 `success/output/error/latency_ms` 字段与 V1 一致。
- 工具页面 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| TOOL-R-01 | 工具测试接口可能触发外部 HTTP 调用/自定义逻辑 | 未授权调用有安全/副作用风险 | 权限依赖先于执行逻辑；403 时不得执行；测试用桩验证未触发外部调用 |
| TOOL-R-02 | 现有 `List.tsx`/`Detail.tsx` 中“编辑”跳转 `/tools/${id}/edit`，但 `App.tsx` 无对应路由、PRD 7.4 未列出该路由 | 点击“编辑”会进入通配“页面开发中...”，编辑能力不可用 | V2 不擅自新增路由；按 `tool:update` 控制入口显隐；提交评审确认是否在后续版本补充 `/tools/:id/edit`（复用 Create 页面）或移除入口 |
| TOOL-R-03 | `tool:operate` 同时覆盖启用与禁用 | 权限粒度较粗 | 按 PRD 6.2/6.3 执行，不拆分 |
| TOOL-R-04 | Agent 通过 `config.tools` 逻辑引用工具，删除工具不清理 Agent 配置 | 可能出现失效引用 | 沿用 V1；Agent 编辑校验属后续优化，不在 V2 范围 |
| TOOL-R-05 | 现有页面错误处理不完整（`console.error`/`alert`） | 403/失败反馈弱 | Task 2 统一增加错误提示；依赖 `ApiError.code` 契约 |
| TOOL-R-06 | 列表页统计卡片基于当前页数据 | 数字仅反映当前页 | 保持 V1 行为不扩范围；原型按示例全量展示 |
| TOOL-R-07 | 工具调用日志/统计 Tab 无后端接口（前端展示/Mock） | 仅展示既有内容 | V2 不新增后端接口；不纳入按钮权限控制（只读展示） |
| TOOL-R-08 | 详情页“编辑/执行测试”按钮所在页面路由权限为 `tool:list` | 无 `tool:update` 的用户可进入详情页但无法编辑 | 按 PRD 7.4 路由表执行；按钮按 7.6 控制 |
