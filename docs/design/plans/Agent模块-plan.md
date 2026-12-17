# Agent 模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 Agent 模块（CHG-02 接口授权、CHG-06 按钮权限）：为 Agent 管理接口绑定 `agent:list/create/update/delete/operate` 权限码；在 `/agents`、`/agents/create`、`/agents/:id`、`/agents/:id/edit`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` 页面落地路由与按钮级权限控制（新建/编辑/删除/启动停止/发布回滚）与 403 提示；处理创建/编辑页加载关联数据（模型/知识库/Prompt/工具）的跨模块 `list` 权限依赖。

**Architecture:** 后端沿用 `Agent` + `AgentVersion`（`versions` 关系级联删除、按 id 倒序）+ `AgentRepository` + `AgentService` + `agent/api.py`，只在 API 层追加 `require_permission` 依赖，不修改 Agent CRUD、启停、发布/回滚、版本管理等既有业务逻辑与表结构。前端继续使用 `app/src/pages/agent/` 下页面与既有服务层，按权限隐藏写操作入口；关联数据加载失败（403）时提示无权限而不是视为空列表。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.5、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`；关联模块计划书见模型、Prompt、知识库、工具模块计划书。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.5）**：
  - `GET /api/v1/agents` → `agent:list`
  - `GET /api/v1/agents/{agent_id}` → `agent:list`
  - `GET /api/v1/agents/{agent_id}/versions` → `agent:list`
  - `POST /api/v1/agents` → `agent:create`
  - `PUT /api/v1/agents/{agent_id}` → `agent:update`
  - `DELETE /api/v1/agents/{agent_id}` → `agent:delete`
  - `POST /api/v1/agents/{agent_id}/start` → `agent:operate`
  - `POST /api/v1/agents/{agent_id}/stop` → `agent:operate`
  - `POST /api/v1/agents/{agent_id}/publish` → `agent:operate`
  - `POST /api/v1/agents/{agent_id}/rollback` → `agent:operate`
- **请求/响应结构保持 V1 不变**：`AgentCreate{name, description?, type, model_id?, config?}`、`AgentUpdate{name?, description?, type?, model_id?, config?}`、`AgentConfigSchema{model?, prompt?, rag?, tools?, advanced?}`、`AgentRead{id, name, description, type, status, model_id, config, success_rate, call_count_7d, version, created_by, created_at, updated_at}`、`AgentVersionRead{id, agent_id, version, config, changelog, is_current, published_by, published_at}`、`PublishRequest{changelog}`、`RollbackRequest{version_id}`；分页 `PageResult<AgentRead>`。
- **不修改业务逻辑**：`AgentService`/`AgentRepository` 既有 CRUD、状态切换（启动/停止）、发布（生成 `AgentVersion` 快照）、回滚、版本列表逻辑保持不变；不修改表结构。
- **枚举取值**：`type`：`conversation`/`tool`/`analysis`/`creative`/`workflow`（模型注释口径；现有前端使用 `conversational`/`tool`/`analytical`/`creative`/`workflow`，存在基线差异，见风险 AGENT-R-03，V2 不改枚举定义）；`status`：`active`/`inactive`/`error`/`draft`（默认 `draft`）。
- **前端路由权限（PRD 7.4）**：`/agents`、`/agents/:id`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` → `agent:list`；`/agents/create` → `agent:create`；`/agents/:id/edit` → `agent:update`。
- **前端按钮权限（PRD 7.6）**：新建 Agent → `agent:create`；编辑 → `agent:update`；删除 → `agent:delete`；启动/停止/发布/回滚 → `agent:operate`；查看列表/详情/版本/测试/监控 → `agent:list`；无权限时隐藏（不渲染），有权限保持 V1 行为。
- **页面与菜单权限（PRD 7.5）**：“Agent 管理”菜单需要 `agent:list`。
- **跨模块依赖（PRD 6.2 说明）**：Agent 创建/编辑页加载模型、知识库、Prompt、工具列表分别依赖 `model:list`、`knowledge:list`、`prompt:list`、`tool:list`（加载供应商下拉时还需 `provider:list`）；后端不做跨权限自动放行，前端在关联数据加载失败（403）时提示无权限而不是视为空列表。现有基线页面尚未完整加载上述关联列表（见 1.3 基线），实施时按本计划补齐加载与 403 处理。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表/详情/版本/测试/监控加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **写接口 403 且不改数据**：仅 `agent:list` 的受限角色调用 `POST /agents`、`PUT /agents/{id}`、`DELETE /agents/{id}`、`POST /agents/{id}/start`、`/stop`、`/publish`、`/rollback` → HTTP 200 + 业务码 403，Agent/版本数据未变。
2. **操作权限统一 `agent:operate`**：启动、停止、发布、回滚四个动作均要求 `agent:operate`；仅 `agent:update` 的用户不能启停/发布/回滚（页面隐藏入口，直接调用 403）。
3. **跨模块关联数据 403**：仅有 `agent:create`/`agent:update` 但缺少 `model:list`/`knowledge:list`/`prompt:list`/`tool:list` 的用户进入创建/编辑页时，对应关联列表加载返回 403；页面必须显示无权限提示（如“无权限执行该操作（缺少模型查看权限）”），不得静默显示空列表或将其当作“暂无数据”。
4. **版本与发布/回滚完整性**：发布生成新 `AgentVersion` 快照并更新 `Agent.version`；回滚将 Agent 配置切回指定 `version_id` 对应版本；权限校验不改变既有版本数据结构（`is_current`、`published_by`、`published_at`、`changelog` 与 V1 一致）。
5. **删除 Agent 级联**：删除 Agent 时 `agent_versions` 随 `cascade="all, delete-orphan"`/外键级联删除；页面删除确认沿用既有文案“确定要删除这个Agent吗？此操作无法撤销。”。
6. **列表/详情/版本只读**：`GET /agents`、`GET /agents/{id}`、`GET /agents/{id}/versions` 仅需 `agent:list`；仅有 `agent:list` 的用户可查看列表、详情、版本、测试页与监控页，但不能执行任何写操作（AC-18）。
7. **页面按钮覆盖与基线缺口**：PRD 7.6 要求列表/详情提供新建、编辑、删除，详情/版本/监控提供启动/停止/发布/回滚；现有基线中列表有启停/编辑/删除、详情有编辑/启停、版本页有回滚，但详情页缺少删除/发布入口、发布 API 未被页面调用（见 AGENT-R-04）——实施时按权限接入现有入口，并补齐缺失入口（复用既有 API）或由评审确认沿用。
8. **按钮隐藏与只读体验**：仅有 `agent:list` 时列表/详情/版本/测试/监控可正常浏览，不显示“新建/编辑/删除/启停/发布/回滚”等操作按钮且布局无异常；按钮隐藏不替代后端校验（AC-18）。
9. **403 与 401 区分**：操作 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，Agent 各页面既有功能可用（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| Agent CRUD 接口保护 | 列表/详情/版本列表/创建/更新/删除接口绑定权限码 |
| Agent 操作接口保护 | 启动/停止/发布/回滚统一绑定 `agent:operate` |
| Agent 页面 | 列表/创建/编辑/详情/测试/版本/监控 7 个路由 |
| 按钮级权限 | 新建（`agent:create`）、编辑（`agent:update`）、删除（`agent:delete`）、启动/停止/发布/回滚（`agent:operate`）；查看（`agent:list`） |
| 跨模块配合 | 创建/编辑页加载模型/知识库/Prompt/工具列表；403 提示无权限 |
| 静态原型 | `docs/design/prototypes/agent/agents.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 10 个 Agent 接口的 `require_permission` 绑定与后端测试 | Agent 实际推理/对话后端实现（测试页为前端模拟，V2 不新增） |
| 7 个页面的路由权限与按钮权限接入、403 提示 | 监控数据后端/统计接口（监控页为既有前端展示，V2 不新增） |
| 创建/编辑页关联数据加载及 403 提示 | Agent 配置字段/版本号规则变更、枚举值统一（保留 V1，风险登记） |
| Agent 管理页静态原型与视角切换 | 智能助手模块（V3 规划占位，V2 不做） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/agent/model.py` | `Agent(id, name, description, type, status default "draft", model_id FK models.id SET NULL, config JSON, success_rate Numeric(5,2) default 0, call_count_7d default 0, version default "v0.1", created_by)`；`AgentVersion(id, agent_id FK agents.id CASCADE, version, config JSON, changelog, is_current, published_by, published_at)`；`Agent.versions` 关系 `cascade="all, delete-orphan"`、按 id 倒序 |
| `src/modules/agent/api.py` | 10 个路由：POST `""`、GET `""`、GET `/{agent_id}`、PUT `/{agent_id}`、DELETE `/{agent_id}`、POST `/{agent_id}/start`、POST `/{agent_id}/stop`、POST `/{agent_id}/publish`、GET `/{agent_id}/versions`、POST `/{agent_id}/rollback`；均无鉴权依赖 |
| `src/modules/agent/schema.py` | `AgentConfigSchema`、`AgentCreate`、`AgentUpdate`、`AgentRead`、`AgentVersionRead`、`PublishRequest{changelog}`、`RollbackRequest{version_id}` |
| `src/modules/agent/service.py` | Agent CRUD、启停、发布（版本快照）、版本列表、回滚既有逻辑 |
| `app/src/pages/agent/List.tsx` | 列表（搜索、统计卡片、表格：名称/类型/状态/成功率/调用量/版本/操作）、顶部新建 Agent 按钮；行操作：启停切换、编辑（跳转 `/agents/:id/edit`）、删除（确认弹窗）；行点击进入详情；无权限控制 |
| `app/src/pages/agent/Create.tsx` | 创建/编辑复用；当前表单：基本信息（名称/描述/类型）、高级配置、模型配置（系统提示词/温度/Max Tokens/Top P）、知识库配置（RAG 开关与策略）、工具配置（开关）；**当前未加载模型/知识库/Prompt/工具列表**（`model_id` 仅作为状态字段）；**当前表单使用扁平配置键（`config.system_prompt`、`config.temperature`、`config.rag_enabled`、`config.tools_enabled` 等），而后端 `AgentConfigSchema` 为嵌套结构（`model`/`prompt`/`rag`/`tools`/`advanced`），Pydantic 默认忽略未声明字段**；无权限控制 |
| `app/src/pages/agent/Detail.tsx` | 详情：状态 Badge、编辑、启动/停止按钮；统计卡片；Tab（配置/版本历史）；版本历史 Tab 有“查看全部版本”入口；无删除/发布按钮；无权限控制 |
| `app/src/pages/agent/Test.tsx` | 测试/调试页：对话窗口（既有模拟响应）、调试面板（推理链路/知识检索/工具调用/原始响应）、参数覆盖；静态展示“智能客服Agent”示例；无权限控制 |
| `app/src/pages/agent/Versions.tsx` | 版本列表（版本/发布时间/发布人/变更说明/状态/操作：回滚），回滚使用 `confirm()` 确认；无权限控制 |
| `app/src/pages/agent/Monitor.tsx` | 监控页：统计卡片与趋势/分布图（既有静态/模拟数据展示）；无权限控制 |
| `app/src/App.tsx` | 7 条 Agent 路由均由 `AuthGuard` 包裹（当前仅校验 token）；另有 `/agents/:id/edit` 复用 `AgentCreate` |

---

## 2. 架构设计

### 2.1 后端架构

```
agent/api.py（API 层）
  ├─ POST   /agents                    Depends(require_permission(agent:create))
  ├─ GET    /agents                    Depends(require_permission(agent:list))
  ├─ GET    /agents/{agent_id}         Depends(require_permission(agent:list))
  ├─ PUT    /agents/{agent_id}         Depends(require_permission(agent:update))
  ├─ DELETE /agents/{agent_id}         Depends(require_permission(agent:delete))
  ├─ POST   /agents/{agent_id}/start   Depends(require_permission(agent:operate))
  ├─ POST   /agents/{agent_id}/stop    Depends(require_permission(agent:operate))
  ├─ POST   /agents/{agent_id}/publish Depends(require_permission(agent:operate))
  ├─ GET    /agents/{agent_id}/versions Depends(require_permission(agent:list))
  └─ POST   /agents/{agent_id}/rollback Depends(require_permission(agent:operate))
        │
        ▼
AgentService（既有逻辑不变：create/list/get/update/delete/start/stop/publish/get_versions/rollback）
        │
        ▼
AgentRepository（BaseRepository）
        │
        ▼
Agent / AgentVersion ORM（agents + agent_versions）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/agent/api.py` | 10 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/agent/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/agent/List.tsx` | “新建 Agent”`agent:create`；行操作启停 `agent:operate`、编辑 `agent:update`、删除 `agent:delete`；403 提示 | Task 2 |
| `app/src/pages/agent/Create.tsx` | 加载模型/知识库/Prompt/工具关联列表（`model:list`/`knowledge:list`/`prompt:list`/`tool:list`，如加载供应商还需 `provider:list`）；403 提示；保存失败区分 403 与错误；路由权限 `agent:create`/`agent:update` 由 `AuthGuard` 控制 | Task 2 |
| `app/src/pages/agent/Detail.tsx` | 编辑 `agent:update`；启动/停止 `agent:operate`；按 PRD 7.6 补齐删除 `agent:delete`、发布 `agent:operate` 入口；403 提示 | Task 2 |
| `app/src/pages/agent/Test.tsx`、`Monitor.tsx` | 加载失败/403 提示；保持只读展示与既有交互 | Task 2 |
| `app/src/pages/agent/Versions.tsx` | 回滚 `agent:operate`；版本列表加载失败/403 提示 | Task 2 |
| `app/src/services/api/agent.ts`、`mock/agent.ts` | 既有 `getAgents`、`getAgent`、`createAgent`、`updateAgent`、`deleteAgent`、`startAgent`、`stopAgent`、`publishAgent`、`getAgentVersions`、`rollbackAgent` 等方法 | 无新增；依赖 `ApiError.code` |
| `docs/design/prototypes/agent/agents.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/agents` | `agent:list` | Query：`page`、`page_size`、`keyword` | `PageResult<AgentRead>` | Agent 分页列表 |
| `GET /api/v1/agents/{agent_id}` | `agent:list` | 路径参数 | `AgentRead` | 详情 |
| `GET /api/v1/agents/{agent_id}/versions` | `agent:list` | 路径参数 | `AgentVersionRead[]` | 版本列表（按 id 倒序） |
| `POST /api/v1/agents` | `agent:create` | `AgentCreate`：`name`、`type` 必填；`description`、`model_id`、`config` 可选 | `AgentRead` | 创建（默认 `status="draft"`、`version="v0.1"`） |
| `PUT /api/v1/agents/{agent_id}` | `agent:update` | `AgentUpdate` 全字段可选 | `AgentRead` | 更新 |
| `DELETE /api/v1/agents/{agent_id}` | `agent:delete` | 路径参数 | `null`/`ResponseSchema` | 删除 Agent 及版本 |
| `POST /api/v1/agents/{agent_id}/start` | `agent:operate` | 路径参数 | `AgentRead` | 启动 |
| `POST /api/v1/agents/{agent_id}/stop` | `agent:operate` | 路径参数 | `AgentRead` | 停止 |
| `POST /api/v1/agents/{agent_id}/publish` | `agent:operate` | `PublishRequest{changelog}`（默认空串） | `AgentRead` | 发布版本（创建版本快照） |
| `POST /api/v1/agents/{agent_id}/rollback` | `agent:operate` | `RollbackRequest{version_id}` | `AgentRead` | 回滚到指定版本 |

`AgentRead` 字段：`id`、`name`、`description`、`type`、`status`、`model_id`、`config`（`model`/`prompt`/`rag`/`tools`/`advanced` 子对象，JSON）、`success_rate`、`call_count_7d`、`version`、`created_by`、`created_at`、`updated_at`。
`AgentVersionRead` 字段：`id`、`agent_id`、`version`、`config`、`changelog`、`is_current`、`published_by`、`published_at`。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/agent/List.tsx` | Agent 列表页 | 按钮权限包装、403 提示、列表加载失败处理 |
| `app/src/pages/agent/Create.tsx` | 创建/编辑 Agent 页 | 关联数据加载（模型/知识库/Prompt/工具）与 403 提示；保存失败 403/其他错误提示；保持既有表单字段与交互 |
| `app/src/pages/agent/Detail.tsx` | Agent 详情页 | 编辑/删除/启停/发布按钮权限；403 提示 |
| `app/src/pages/agent/Test.tsx` | Agent 测试页 | 加载失败/403 提示；既有模拟对话交互保持 |
| `app/src/pages/agent/Versions.tsx` | 版本管理页 | 回滚按钮 `agent:operate`；加载失败 403 提示 |
| `app/src/pages/agent/Monitor.tsx` | 监控页 | 加载失败/403 提示；既有展示保持 |
| `app/src/services/api/agent.ts` | `getAgents`、`getAgent`、`createAgent`、`updateAgent`、`deleteAgent`、`startAgent`、`stopAgent`、`publishAgent`、`getAgentVersions`、`rollbackAgent` 既有方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/model.ts`（含供应商方法，经 `api/model.ts`/`mock/model.ts` 实现）、`knowledge.ts`、`prompt.ts`、`tool.ts` | 在创建/编辑页加载关联列表 | 不新增后端接口；按 `model:list`/`knowledge:list`/`prompt:list`/`tool:list`（及 `provider:list`）校验 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- 列表页：“新建 Agent”仅 `agent:create`；每行启停按钮仅 `agent:operate`；编辑仅 `agent:update`；删除仅 `agent:delete`；行点击进入详情保留（`agent:list`）。
- 详情页：“编辑”仅 `agent:update`；“启动/停止”仅 `agent:operate`；“删除”仅 `agent:delete`（确认弹窗）；“发布”仅 `agent:operate`（发布确认/变更说明，调用 `POST /agents/{id}/publish`）；无权限按钮不渲染。
- 版本页：“回滚”仅 `agent:operate`；无权限时仍可查看版本列表与内容。
- 创建/编辑页：进入页面时按需加载关联列表（模型、知识库、Prompt、工具；如需选择供应商再加载供应商）；每个关联列表请求若返回 403，在对应配置区显示“无权限执行该操作（缺少 XX 查看权限）”提示，不显示空下拉/不将其当作无可选项；保存按钮在关联数据 403 时仍可提示并避免误导。保存失败 403 显示“无权限执行该操作”。
- 测试/监控页：只读展示；加载失败显示错误提示（403 → 无权限）。
- 错误处理：401 由 `apiClient` 统一跳登录；403 提示并保留登录态。

### 2.4 数据流与跨模块依赖

```
Agent 列表页 ──GET /agents───────────────> agent:list
Agent 创建页 ──GET /models───────────────> model:list（跨模块）
           ──GET /knowledge-bases───────> knowledge:list（跨模块）
           ──GET /prompts───────────────> prompt:list（跨模块）
           ──GET /tools─────────────────> tool:list（跨模块）
           ──GET /providers（如需）─────> provider:list（跨模块）
           ──POST /agents───────────────> agent:create
Agent 编辑页 ──GET /agents/{id}──────────> agent:list（页面路由要求 agent:update）
           ──PUT /agents/{id}───────────> agent:update
Agent 详情页 ──GET /agents/{id}──────────> agent:list
           ──POST /agents/{id}/start/stop/publish> agent:operate
           ──DELETE /agents/{id}────────> agent:delete
Agent 版本页 ──GET /agents/{id}/versions─> agent:list
           ──POST /agents/{id}/rollback─> agent:operate
```

> 跨模块依赖说明：若角色需要执行 Agent 创建/编辑，应同时授予 `model:list`、`knowledge:list`、`prompt:list`、`tool:list`（以及需要选择供应商时的 `provider:list`）；后端不做跨权限自动放行，前端在 403 时提示无权限而不是视为空列表（PRD 6.2）。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/agents` | Agent 列表 | `agent:list` | Agent 管理：`agent:list` | `docs/design/prototypes/agent/agents.html` |
| `/agents/create` | 创建 Agent | `agent:create` | —（列表页按钮进入） | 同上（原型内切换创建/编辑表单） |
| `/agents/:id` | Agent 详情 | `agent:list` | — | 同上（详情页） |
| `/agents/:id/edit` | 编辑 Agent | `agent:update` | — | 同上 |
| `/agents/:id/test` | Agent 测试 | `agent:list` | — | 同上（测试对话区） |
| `/agents/:id/versions` | 版本管理 | `agent:list` | — | 同上（版本列表） |
| `/agents/:id/monitor` | Agent 监控 | `agent:list` | — | 同上（监控图表区） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v2_agents.html` 视觉基线。
- **原型内容**：Agent 列表（标题、统计卡片、搜索、表格、分页、新建/启停/编辑/删除）、创建/编辑表单（基本信息/模型配置/RAG/工具/高级配置 + 关联数据 403 提示）、详情页（状态、编辑/启停/删除/发布、配置/版本 Tab）、测试/调试页（对话窗口 + 调试面板）、版本列表与回滚、监控图表区、删除/发布确认弹窗、空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `agent:list`）/ 仅 `agent:create`（关联列表 403 提示）”。
- **交互**：内联 Agent 与版本数据；搜索过滤、分页、启停切换、模拟测试对话、版本切换、删除/发布/回滚确认、视角切换隐藏无权限按钮。

### 3.3 Agent 列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ Agent管理                                      [ + 创建 Agent ]│
│ 创建和管理智能 Agent                                           │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐                       │
│ │ 总Agent数 │ │ 运行中    │ │ 总执行次数│                       │
│ │ 12       │ │ 8        │ │ (7天)    │                       │
│ └──────────┘ └──────────┘ └──────────┘                       │
│                                                              │
│ [ 🔍 搜索Agent...                                      ]      │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称             类型    状态    成功率  调用量  版本  操作  │ │
│ │ 智能客服Agent     对话型  [运行中] 98.5%  12,847 v1.2 ⏸ ⚙ 🗑│ │
│ │ 代码审查Agent     工具型  [运行中] 97.1%  8,234  v1.0 ⏸ ⚙ 🗑│ │
│ │ 数据分析Agent     分析型  [已停止] 95.2%  5,632  v0.9 ▶ ⚙ 🗑│ │
│ │ 内容生成Agent     创作型  [草稿]   0.0%   0      v0.1 ▶ ⚙ 🗑│ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共12条                              < 1 2 >      │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 创建/编辑 Agent 页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  创建 Agent（或 编辑 Agent）         [取消] [保存]       │
├──────────────────────────────┬───────────────────────────────┤
│ 基本信息                      │ 模型配置                       │
│ Agent 名称 *: [智能客服助手]   │ 模型: [GPT-4o ▼]（需 model:list）│
│ 描述: [描述 Agent 功能…]       │ 系统提示词: [定义角色、任务…]   │
│ Agent 类型 *: [对话型 ▼]       │ Temperature: [0.7]            │
│                              │ Max Tokens: [4096]            │
│ 高级配置                      │ Top P: [1.0]                  │
│ 开场白: [Agent 的第一句话]     │                               │
│ 对话轮数限制: [20]             │ 知识库配置 (RAG)               │
│ 超时时间(秒): [30]             │ [ 启用知识库检索 ]              │
│                              │ 关联知识库: [产品知识库 ☑]      │
│                              │ （需 knowledge:list）           │
│                              │ 检索策略: [混合检索 ▼] Top K [5]│
│                              │                               │
│                              │ 工具配置                       │
│                              │ [ 启用工具调用 ]                │
│                              │ 可用工具: [网页搜索 ☑]          │
│                              │ （需 tool:list）                │
│                              │ Prompt 模板: [选择模板 ▼]       │
│                              │ （需 prompt:list）              │
└──────────────────────────────┴───────────────────────────────┘
关联数据加载 403 时，对应区域显示：⚠ 无权限执行该操作（缺少 XX 查看权限）
```

### 3.5 Agent 详情/测试/版本/监控布局线框

```
详情页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  智能客服Agent   [运行中]    [编辑] [停止] [发布] [删除] │
│ 处理客户咨询和问题解答                                         │
├──────────────────────────────────────────────────────────────┤
│ [7日调用量 12,847] [成功率 98.5%] [当前版本 v1.2]              │
│ [配置] [版本历史]                                              │
└──────────────────────────────────────────────────────────────┘

测试页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  测试: 智能客服Agent                                    │
├──────────────────────────────┬───────────────────────────────┤
│ 对话窗口                      │ 调试面板                       │
│ [Agent] 你好！有什么可以帮你？  │ [推理链路] [知识检索] [工具调用] │
│ [用户] 产品价格？              │ 1. 收到用户消息                │
│ [Agent] 我们的产品有…          │ 2. 检索知识库(3条)             │
│ [输入消息...]          [发送]  │ 3. 拼接 Prompt                │
│                              │ 4. 调用 GPT-4                 │
│ 参数覆盖: Temperature/TopK/Model│ 5. 返回结果                   │
└──────────────────────────────┴───────────────────────────────┘

版本管理页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  版本管理                                               │
│ 版本  发布时间  发布人  变更说明   状态     操作                 │
│ v1.2  02-07    admin   优化提示词  当前版本   [回滚]            │
│ v1.1  02-05    admin   添加RAG     历史版本   [回滚]            │
└──────────────────────────────────────────────────────────────┘

监控页：
┌──────────────────────────────────────────────────────────────┐
│ Agent监控                                                     │
│ [调用量] [成功率] [平均延迟] [Token消耗]                       │
│ [调用量趋势] [成功率趋势] [延迟分布] [错误分布]                  │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与字段说明

**Agent 列表页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “Agent管理”；副标题“创建和管理智能 Agent” |
| 创建 Agent 按钮 | 跳转 `/agents/create`；仅 `agent:create` 时渲染 |
| 统计卡片 | 总 Agent 数（`total`）、运行中（当前页 `status=active` 计数）、总执行次数 7 天（当前页 `call_count_7d` 求和；沿用现有前端口径） |
| 搜索框 | 占位“搜索Agent...”；输入过滤（沿用现有实现） |
| 表格列 | `名称`（含描述）、`类型`（对话型/工具型/分析型/创作型/工作流）、`状态`（Badge：运行中/已停止/异常/草稿）、`成功率`、`调用量`、`版本`、`操作` |
| 行点击 | 点击整行进入 `/agents/:id`（既有行为；操作列停止冒泡） |
| 操作列 | 启停切换（`agent:operate`，图标按状态为暂停/播放）、编辑（`agent:update`，齿轮图标，跳转 `/agents/:id/edit`）、删除（`agent:delete`，确认弹窗）；无权限按钮不渲染 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个Agent吗？此操作无法撤销。”；按钮“取消/删除（红色）” |
| 空/加载/无权限 | “暂无数据”/加载中/403 显示“无权限执行该操作” |

**创建/编辑 Agent 页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部按钮 | 返回、取消（返回 `/agents`）、保存（加载中禁用；目标路由权限 `agent:create` 或 `agent:update` 由 `AuthGuard` 控制） |
| 基本信息 | Agent 名称（必填，占位“例如：智能客服助手”）、描述（可选）、Agent 类型（必填：对话型/工具型/分析型/创作型/工作流） |
| 高级配置 | 开场白、对话轮数限制（默认 20）、超时时间（秒，默认 30） |
| 模型配置 | 模型选择（加载模型列表，需 `model:list`）、系统提示词、Temperature（0–2，默认 0.7）、Max Tokens（默认 4096）、Top P（0–1，默认 1.0）；Prompt 模板选择（加载 Prompt 列表，需 `prompt:list`） |
| 知识库配置 | 启用知识库检索开关；关联知识库多选（加载知识库列表，需 `knowledge:list`）；检索策略（vector/fulltext/hybrid）、Top K（默认 5）、相似度阈值（默认 0.7） |
| 工具配置 | 启用工具调用开关；可用工具多选（加载工具列表，需 `tool:list`） |
| 关联数据 403 | 对应配置区显示“无权限执行该操作（缺少 XX 查看权限）”；不显示空下拉/空选项，不将其当作“暂无数据”；不拦截页面其余只读内容 |
| 保存错误 | 403 → “无权限执行该操作”；其他错误显示后端 `message`；必填校验沿用现有规则 |

**Agent 详情页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部 | 返回、名称、描述、状态 Badge；`编辑`（`agent:update`）、`启动/停止`（`agent:operate`，按当前状态切换文案与图标）、`发布`（`agent:operate`，发布确认/变更说明后调用 `POST /publish`）、`删除`（`agent:delete`，确认弹窗） |
| 统计卡片 | 7 日调用量、成功率、当前版本（沿用现有） |
| Tab | 配置（只读展示当前 Agent 配置）、版本历史（列表 + “查看全部版本”入口跳转 `/agents/:id/versions`，需 `agent:list`） |
| 错误提示 | 加载失败 403 显示无权限提示；操作 403 提示且不改数据 |

**测试页**：对话窗口、调试面板（推理链路/知识检索/工具调用/原始响应）、参数覆盖区；保持既有模拟交互；加载失败/403 提示；可只读展示，无写操作按钮权限点（路由 `agent:list`）。

**版本管理页**：版本表格（版本/发布时间/发布人/变更说明/状态/操作）；“回滚”按钮（`agent:operate`，回滚中显示“回滚中...”，确认后调用 `POST /rollback`）；无权限时隐藏回滚且可查看版本内容；加载失败 403 提示。

**监控页**：统计卡片与图表（既有展示）；加载失败/403 提示；无写操作按钮。

### 3.7 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看 Agent 列表/详情/测试/版本/监控 | `agent:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 新建 Agent（列表页入口/创建页保存） | `agent:create` | 隐藏按钮；直接访问 `/agents/create` → `/403`；`POST /api/v1/agents` 返回 403 |
| 编辑 Agent（列表/详情入口/编辑页保存） | `agent:update` | 隐藏入口；直接访问 `/agents/:id/edit` → `/403`；`PUT /api/v1/agents/{id}` 返回 403 |
| 删除 Agent | `agent:delete` | 隐藏删除入口；`DELETE /api/v1/agents/{id}` 返回 403 |
| 启动 / 停止 / 发布 / 回滚 | `agent:operate` | 隐藏对应按钮；`POST /start|stop|publish|rollback` 返回 403 |
| 创建/编辑页加载模型/知识库/Prompt/工具列表 | `model:list`/`knowledge:list`/`prompt:list`/`tool:list`（跨模块） | 对应区域 403 无权限提示，不显示空列表 |
| 查看版本列表 | `agent:list` | 路由守卫跳 `/403` |

### 3.8 页面交互流程

1. 进入 `/agents` → `AuthGuard` 校验登录 + `agent:list` → 请求 `GET /agents` → 列表/统计/分页。
2. 创建 Agent：`/agents/create`（`agent:create`）→ 加载关联列表（model/knowledge/prompt/tool）→ 填写 → `POST /agents` → 成功返回列表；关联列表 403 时对应区域提示。
3. 编辑 Agent：`/agents/:id/edit`（`agent:update`）→ 加载 `GET /agents/{id}` 与关联列表 → 保存 `PUT /agents/{id}` → 返回列表/详情。
4. 详情：`/agents/:id`（`agent:list`）→ 加载详情与版本历史；启停/发布/删除按权限显示并调用对应接口。
5. 版本管理：`/agents/:id/versions`（`agent:list`）→ 加载版本列表 → 回滚（`agent:operate`）→ 刷新。
6. 测试/监控：`/agents/:id/test`、`/agents/:id/monitor`（`agent:list`）→ 展示既有内容。
7. 所有操作 403 提示“无权限执行该操作”并保留当前状态；401 由 `apiClient` 统一跳登录。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Agent {
        +int id
        +string name
        +string description
        +string type
        +string status
        +int modelId
        +AgentConfig config
        +decimal successRate
        +int callCount7d
        +string version
        +string createdBy
        +datetime created_at
        +datetime updated_at
        +start() void
        +stop() void
        +publish(changelog) AgentVersion
        +rollback(versionId) void
    }
    class AgentConfig {
        +ModelConfig model
        +PromptConfig prompt
        +RagConfig rag
        +ToolsConfig tools
        +AdvancedConfig advanced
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
    class LLMModel {
        +int id
        +string name
        +string model_id
    }
    class Prompt {
        +int id
        +string name
        +string version
    }
    class KnowledgeBase {
        +int id
        +string name
    }
    class Tool {
        +int id
        +string name
    }

    LLMModel "0..1" --> "*" Agent : model_id (SET NULL)
    Agent "1" *-- "*" AgentVersion : 版本快照
    Agent ..> Prompt : config.prompt 逻辑引用
    Agent ..> KnowledgeBase : config.rag 逻辑引用
    Agent ..> Tool : config.tools 逻辑引用
    Agent ..> AgentConfig : config JSON 结构
```

> 说明：`AgentConfig` 为 `agents.config` JSON 的逻辑结构（`model`/`prompt`/`rag`/`tools`/`advanced`）；Prompt/KnowledgeBase/Tool 的引用为 JSON 逻辑引用，无数据库外键；`LLMModel` 通过 `model_id` 外键引用（`ON DELETE SET NULL`）。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    AGENTS {
        bigint id PK "主键，自增"
        varchar(200) name "Agent 名称"
        text description "描述，可空"
        varchar(50) type "conversation/tool/analysis/creative/workflow"
        varchar(50) status "active/inactive/error/draft，默认 draft"
        bigint model_id FK "关联模型 → models.id ON DELETE SET NULL，可空"
        json config "Agent 完整配置（model/prompt/rag/tools/advanced），可空"
        decimal success_rate "成功率 %，默认 0"
        integer call_count_7d "近7天调用次数，默认 0"
        varchar(50) version "当前版本号，默认 v0.1"
        varchar(100) created_by "创建者，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    AGENT_VERSIONS {
        bigint id PK "主键，自增"
        bigint agent_id FK "所属 Agent → agents.id ON DELETE CASCADE"
        varchar(50) version "版本号"
        json config "该版本的配置快照，可空"
        varchar(500) changelog "变更说明，可空"
        boolean is_current "是否当前版本，默认 false"
        varchar(100) published_by "发布者，可空"
        datetime published_at "发布时间，可空"
        datetime created_at
        datetime updated_at
    }
    MODELS {
        bigint id PK "主键，自增"
        varchar(100) name "模型显示名称"
        varchar(100) model_id UK "模型标识符"
    }

    MODELS |o--o{ AGENTS : "被引用 (model_id)"
    AGENTS ||--o{ AGENT_VERSIONS : "版本"
```

### 4.3 数据字典

**表：`agents`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(200) | 否 | — | — | Agent 名称 |
| `description` | TEXT | 是 | NULL | — | 描述 |
| `type` | VARCHAR(50) | 否 | — | — | 类型：`conversation`/`tool`/`analysis`/`creative`/`workflow` |
| `status` | VARCHAR(50) | 否 | `draft` | — | 状态：`active`/`inactive`/`error`/`draft` |
| `model_id` | BIGINT | 是 | NULL | FK → `models.id` ON DELETE SET NULL | 关联模型 |
| `config` | JSON | 是 | NULL | — | 完整配置：`model`/`prompt`/`rag`/`tools`/`advanced` |
| `success_rate` | DECIMAL(5,2) | 否 | 0 | — | 成功率（%） |
| `call_count_7d` | INTEGER | 否 | 0 | — | 近 7 天调用次数 |
| `version` | VARCHAR(50) | 否 | `v0.1` | — | 当前版本号 |
| `created_by` | VARCHAR(100) | 是 | NULL | — | 创建者 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`agent_versions`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `agent_id` | BIGINT | 否 | — | FK → `agents.id` ON DELETE CASCADE | 所属 Agent |
| `version` | VARCHAR(50) | 否 | — | — | 版本号 |
| `config` | JSON | 是 | NULL | — | 该版本配置快照 |
| `changelog` | VARCHAR(500) | 是 | NULL | — | 变更说明 |
| `is_current` | BOOLEAN | 否 | FALSE | — | 是否当前版本 |
| `published_by` | VARCHAR(100) | 是 | NULL | — | 发布者 |
| `published_at` | DATETIME | 是 | NULL | — | 发布时间 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 外键与级联：`agents.model_id` → `models.id` ON DELETE SET NULL；`agent_versions.agent_id` → `agents.id` ON DELETE CASCADE；ORM 关系 `Agent.versions` 配置 `cascade="all, delete-orphan"`、按 id 倒序。
- 逻辑引用：`config.prompt`、`config.rag.knowledgeBaseIds`、`config.tools.toolIds` 均为 JSON 引用，无数据库外键；删除被引用对象不自动清理 Agent 配置（沿用 V1）。
- 无新增索引/约束需求；无 DDL 变更。
- **V2 数据库变更：无**（无表结构变更、无数据初始化变更；演示 Agent/版本由 `init_data.py` 既有 `seed_agents` 保持）。
- 性能：列表分页由既有 `PageParams` + Repository 完成；详情 `db.get`；版本列表按既有查询；权限依赖不新增 SQL。

---

## 5. 实施计划（任务拆分）

### Task 1: Agent 接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/agent/api.py`
- Test: `test/test_agent_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.AGENT_LIST/CREATE/UPDATE/DELETE/OPERATE`
- Produces: 10 个 Agent 接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_agent_api.py` 编写失败测试：
  - `test_agent_read_requires_agent_list`：无 token → 401；无 `agent:list` 的受限用户 → 403；仅 `agent:list` → `/agents`、`/agents/{id}`、`/agents/{id}/versions` 返回 200。
  - `test_agent_write_forbidden_for_readonly`：仅 `agent:list` 调用 `POST/PUT/DELETE /agents`、`/start`、`/stop`、`/publish`、`/rollback` → 业务码 403 且 Agent/版本数据未变。
  - `test_operate_actions_require_agent_operate`：仅 `agent:update` 用户调用 start/stop/publish/rollback → 403；拥有 `agent:operate` 用户四个操作均成功。
  - `test_admin_agent_crud_versions_publish_rollback`：`admin` 创建 → 详情 → 更新 → 启动 → 停止 → 发布（生成版本快照、`AgentRead.version` 更新）→ 版本列表 → 回滚 → 删除；响应结构与 V1 一致。
  - `test_delete_agent_cascades_versions`：删除 Agent 后其版本不可查询。
  运行 `pytest test/test_agent_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/agent/api.py`：10 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；不修改 Service/Repository/Schema。
- [ ] **Step 3:** 运行 `pytest test/test_agent_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: Agent 页面按钮权限、关联数据 403 与缺失入口补齐

**Files:**
- Modify: `app/src/pages/agent/List.tsx`、`Create.tsx`、`Detail.tsx`、`Test.tsx`、`Versions.tsx`、`Monitor.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）、模型/知识库/Prompt/工具/供应商服务
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('agent:list' | 'agent:create' | 'agent:update' | 'agent:delete' | 'agent:operate')`；关联列表服务错误对象
- Produces: 7 个页面按钮显隐；关联数据 403 提示；详情页删除/发布入口按 PRD 补齐；403/加载失败提示

- [ ] **Step 1:** `List.tsx`：用 `Permission`/`usePermission` 包装“创建 Agent”（`agent:create`）、行“启停”（`agent:operate`）、行“编辑”（`agent:update`）、行“删除”（`agent:delete`）；行点击进入详情保留；列表加载 403 显示“无权限执行该操作”状态块；删除/启停失败提示。
- [ ] **Step 2:** `Detail.tsx`：编辑按钮 `agent:update`；启动/停止按钮 `agent:operate`；按 PRD 7.6 补齐删除按钮（`agent:delete`，复用 `deleteAgent` + 确认弹窗）与发布按钮（`agent:operate`，发布确认后可填 `changelog`，复用 `publishAgent`）；加载/操作失败区分 403 与其他错误。
- [ ] **Step 3:** `Create.tsx`：加载模型、知识库、Prompt、工具关联列表（按需加载供应商）；各关联请求返回 403 时在对应配置区显示无权限提示（不显示空下拉、不引导“暂无数据”）；保存失败 403 提示“无权限执行该操作”、其他错误显示 `message`；保持现有表单字段与默认值。
- [ ] **Step 4:** `Versions.tsx`：“回滚”按钮按 `agent:operate` 控制（无权限隐藏，仍可查看版本）；加载/回滚失败 403 提示。`Test.tsx`/`Monitor.tsx`：加载失败/403 提示，保持只读展示与既有交互。
- [ ] **Step 5:** 手工验证（真实后端）：
  - `admin` / `operator`：全部功能可用（AC-13 回归）；版本回滚验收先按后端 `{version_id}` 契约验证（前端既有 `{version}` 请求体差异见 AGENT-R-10，若页面回滚失败按该风险项登记而非权限问题）。
  - 仅 `agent:list`：可查看列表/详情/测试/版本/监控；不显示新建/编辑/删除/启停/发布/回滚按钮（AC-18）；直接访问 `/agents/create`、`/agents/:id/edit` 显示 `/403`；直接调用写接口 403。
  - 仅 `agent:list` + `agent:operate`：可启停/发布/回滚，无编辑/删除/新建入口。
  - 仅有 `agent:create` 无 `model:list` 等的自定义账号：创建页关联区域显示无权限提示。
  - Mock 模式：Agent 各页面既有功能可用（AC-23 部分）。
- [ ] **Step 6:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: Agent 管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/agent/agents.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v2_agents.html`、`app/src/pages/agent/*.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: Agent 管理静态 HTML+CSS+JS 原型（列表 + 创建/编辑 + 详情 + 测试 + 版本 + 监控 + 视角切换）

- [ ] **Step 1:** 按 3.3～3.5 线框制作列表、创建/编辑表单（含关联数据 403 提示）、详情、测试/调试、版本管理、监控区域与删除/发布确认弹窗；覆盖空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联 Agent 与版本数据、搜索过滤、分页、启停切换、模拟测试对话、版本切换与回滚确认、删除/发布确认、视角切换（管理员/只读/仅 `agent:create` 关联 403）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: Agent 模块验收与回归

**Files:**
- Test: 运行 `test/test_agent_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-07、AC-10、AC-13（Agent 部分）、AC-17、AC-18 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`（拥有 `agent` 模块全部细粒度权限）、仅 `agent:list`、仅 `agent:list`+`agent:operate`、仅 `agent:create`（无关联 list 权限）账号验证 2.2 节接口清单与 3.7 节按钮矩阵。
- [ ] **Step 2:** 验证发布生成版本快照、回滚（使用后端 `{version_id}` 契约）切换配置、删除 Agent 级联删除版本；`AgentRead`/`AgentVersionRead` 字段与 V1 一致；登记前端既有 `{version}` 请求体差异（AGENT-R-10）。
- [ ] **Step 3:** 前端手工验证 7 条路由权限、按钮显隐（尤其 AC-18：仅 `agent:list` 无操作按钮）、关联数据 403 提示、与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用 Agent 受保护接口 | `GET /api/v1/agents` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用 Agent 接口 | 全部放行，CRUD/启停/发布/回滚/版本正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权 Agent 接口 | 按 `agent:*` 权限放行并返回正常数据 | Task 1/4 |
| AC-06 | 普通用户调用未授权接口 | 仅 `agent:list` 调用写接口/操作接口 → 业务码 403 且数据未修改 | Task 1/4 |
| AC-07 | 通配权限边界 | 角色拥有 `agent:*` → 全部 Agent 接口放行；未被授予 `model:*` 时调用模型接口 403 | Task 1/4 |
| AC-10 | 角色权限/用户角色变更 | 下一次请求按新权限判定（如追加 `agent:operate` 后可启停，移除后下一次请求 403） | Task 1/4 |
| AC-13 | `admin` 原有 Agent 接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问 Agent 管理菜单与页面（拥有 `agent` 模块全部细粒度权限） | Task 2/4 |
| AC-18 | 仅拥有 `agent:list` 的用户进入 Agent 列表 | 可查看列表；不显示“新建/编辑/删除/启停/发布/回滚”等操作按钮 | Task 2/4 |

补充验收：
- 仅 `agent:list` 用户可浏览列表/详情/版本/测试/监控；直接访问 `/agents/create`、`/agents/:id/edit` 显示 `/403`。
- 启动/停止/发布/回滚均需要 `agent:operate`；编辑需要 `agent:update`；删除需要 `agent:delete`。
- 创建/编辑页关联数据加载 403 时显示无权限提示，不显示空列表。
- 发布生成版本快照；回滚切换当前配置；删除 Agent 级联删除版本。
- Agent 页面 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| AGENT-R-01 | 创建/编辑页加载模型/知识库/Prompt/工具列表依赖对应 `list` 权限 | 仅有 `agent:create`/`agent:update` 的用户无法完成配置 | 前端按区域提示无权限；角色配置需同时授予 `model:list`/`knowledge:list`/`prompt:list`/`tool:list`（及 `provider:list`）；后端不自动放行（PRD 6.2） |
| AGENT-R-02 | 现有 `Create.tsx` 未加载模型/知识库/Prompt/工具列表（仅保留 `model_id` 状态与开关） | 与 PRD 6.2 跨模块说明及 `app/docs/02-Agent管理.md` 预期不一致 | Task 2 补齐关联数据加载与 403 提示；如评审决定沿用简化版本，至少保证已存在的列表请求 403 提示，并登记偏差 |
| AGENT-R-03 | Agent 类型枚举基线不一致：后端注释 `conversation`/`analysis`，前端表单使用 `conversational`/`analytical` | 创建时可能存入前端值，筛选/展示口径不一 | V2 不修改枚举与业务逻辑；在风险登记，建议评审确认统一取值（可由后续版本处理）；测试使用与实际前后端一致的值并验证创建/详情往返 |
| AGENT-R-04 | PRD 7.6 要求详情/版本/监控提供启动、停止、发布、回滚，详情提供编辑/删除；现有基线的详情页缺少删除与发布入口，发布 API 无页面调用 | 按钮权限无法覆盖不存在的入口 | Task 2 按 PRD 补齐删除（`agent:delete`）与发布（`agent:operate`）入口并复用既有 API；如评审只做权限接入不做功能补齐，需明确记录偏差 |
| AGENT-R-05 | 测试页/监控页为静态/模拟内容，无后端接口 | 无法验证真实测试/监控权限行为 | 仅做页面访问权限 `agent:list` 与错误提示；不新增后端接口（PRD 非目标） |
| AGENT-R-06 | 编辑页路由要求 `agent:update`，但加载详情 `GET /agents/{id}` 需要 `agent:list` | 仅有 `agent:update` 的用户进入编辑页会 403 | 前端提示无权限；角色配置建议同时授予 `agent:list`；后端不自动放行 |
| AGENT-R-07 | 删除/回滚/发布等操作不可逆或影响运行中 Agent | 误操作风险 | 保留/增加二次确认（删除确认、发布/回滚说明）；验收覆盖 |
| AGENT-R-08 | `model_id` 为可空外键，`config` 逻辑引用其他模块 | 删除模型/知识库/工具后引用可能失效 | 沿用 V1 行为（模型删除 SET NULL；逻辑引用不清理）；在 Agent 详情/编辑中展示失效引用属后续优化 |
| AGENT-R-09 | Agent 配置字段形态基线差异：前端表单使用扁平键（`config.system_prompt`/`config.temperature`/`config.rag_enabled`/`config.tools_enabled` 等），后端 `AgentConfigSchema` 为嵌套子对象（`model`/`prompt`/`rag`/`tools`/`advanced`）；Pydantic v2 默认忽略未知字段，扁平键提交后可能不持久化 | 创建/编辑后部分配置不生效或回读为空 | V2 不修改后端 Schema 与业务逻辑；Task 2 实施时由评审确认采用“保持现状并登记”或“前端表单字段对齐后端嵌套结构（仅前端字段映射，不改后端契约）”；无论哪种选择均需在验收记录中注明，并补充创建→详情往返测试 |
| AGENT-R-10 | 既有前后端回滚请求体不一致：后端 `RollbackRequest` 为 `{version_id: int}`（`src/modules/agent/schema.py`），而前端 `app/src/services/api/agent.ts` 的 `rollbackAgent` 发送 `{version: string}` | 版本页点击回滚可能因请求体字段不匹配而失败；权限测试直接构造 `{version_id}` 可通过 | V2 仅追加鉴权依赖、不改后端契约；权限测试使用合法 `{version_id}` 请求验证 200/403；前端请求体差异作为待评审确认的既有基线问题登记（如需修正，前端需先按版本号查找版本 id 再发送 `version_id`，不修改后端） |
