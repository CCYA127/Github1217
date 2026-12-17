# 对话日志模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 对话日志模块的权限边界确认与页面设计：`/conversations`（列表）与 `/conversations/:id`（详情/链路追踪）为“仅登录即可访问”，不绑定权限码、不新增后端接口与数据表；接入 V2 路由守卫与菜单（已登录可见）；产出对话日志静态原型。

**Architecture:** 纯前端模块，继续使用 `app/src/pages/conversation/List.tsx`、`Detail.tsx` 与既有 `conversationService`（Mock/本地数据）；V2 仅接入 `AuthGuard`（仅登录）与菜单过滤（“对话日志”仅登录可见）；不新增后端模块、不新增业务表、不修改 V1 业务逻辑。

**Tech Stack:** React 19、TypeScript 5.9（`strict`）、Vite 7、React Router v7、Shadcn UI、Tailwind CSS v4、Lucide React；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 3.2（非目标：不为仅前端 Mock 模块新增后端实现）、3.3、7.4、7.5、7.6、10.2 章；总体约定见 `docs/design/plans/总体架构-plan.md`；前端权限框架见 `docs/design/plans/前端权限控制模块-plan.md`；模块基线 `app/docs/07-对话日志.md`。

---

## Global Constraints

- **权限边界**：按 PRD 3.3 与 7.4，`/conversations`、`/conversations/:id` 仅需登录（`AuthGuard` 不传 `requiredPermission`），不绑定任何权限码；无后端模块，后端无对应接口。
- **菜单**：按 PRD 7.5，“对话日志”菜单仅登录即可见（已登录用户显示）。
- **不新增后端与表结构**：不新增 API、不新增数据库表、无需 Alembic 迁移；对话列表/详情/链路追踪/标注/导出为前端 Mock/本地状态（PRD 非目标明确不在 V2 为对话日志新增后端）。
- **按钮权限**：PRD 7.6 未对对话日志列出权限码控制点；“导出”“标注”“保存标注”等操作均为登录后可用（`undefined` 权限），不新增前端权限判断。
- **认证上下文**：未登录访问 → `/login` 并记录来源；`/auth/me` 401 → 清登录态跳 `/login`（由前端权限控制模块处理）；页面内容只读展示 Mock 数据。
- **错误与提示**：页面内导出/标注为本地模拟操作，保持 V1 提示语义；不新增后端请求。
- **设计规范**：沿用总体架构 3.2 设计变量，布局与 V1 保持一致；仅 PC（最小推荐 1280×720）。
- **Mock 模式**：Mock 超管身份正常访问两页（AC-23）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **仅登录边界**：任意已登录用户（包括 `operator`、仅 `agent:list`、无业务权限用户）可访问 `/conversations` 与 `/conversations/:id`，不被 `/403` 拦截；未登录访问被 `AuthGuard` 重定向 `/login` 且登录后回跳（AC-14）。
2. **菜单可见性**：已登录用户侧边栏显示“对话日志”，不因无业务权限码而隐藏；不误加 `agent:list` 等权限码（PRD 7.5）。
3. **不新增后端依赖**：真实后端模式下页面仍使用 Mock/本地数据正常展示，不因 API 模式切换出现 404/401；不新增 `/api/v1/conversations` 路由。
4. **列表/详情数据完整**：列表字段（对话 ID、Agent、用户、轮次、Token、成本、时长、满意度、状态、开始时间、操作）与详情（对话内容、链路追踪、Token 统计、标注）与 `app/docs/07-对话日志.md` 一致。
5. **详情路由参数**：访问不存在的对话 ID 时显示友好提示/返回列表，不出现空白页或未捕获异常。
6. **操作无权限码**：导出/标注/保存标注按钮受登录态保护但不新增 `Permission` 控制；不隐藏任何登录后应可见的操作。
7. **原型完整性**：原型覆盖列表、详情（对话内容 + 链路追踪）、标注、加载/空/错误状态；与其它模块原型共享设计变量。
8. **Mock 模式**：`VITE_USE_MOCK=true` 下两页正常打开（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 页面 | 路由 | 权限 | 核心内容 |
|------|------|------|---------|
| 对话日志列表 | `/conversations` | 仅登录 | 统计卡片（对话总数/总成本/平均满意度/成功率）、筛选（状态/搜索 Agent 或用户等）、对话表格、分页、导出 |
| 对话详情/链路追踪 | `/conversations/:id` | 仅登录 | 对话头部信息、统计卡片（轮数/Token/费用/耗时）、对话内容、链路追踪（推理链路/知识检索/工具调用/原始响应）、标注 |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 两条路由的“仅登录”权限边界接入与验证 | 对话日志后端 API、数据库表、真实数据采集与落库 |
| 菜单“对话日志”仅登录可见（菜单过滤由前端权限控制模块实现） | 真实对话标注/导出后端实现、对话数据导出文件格式后端生成 |
| 对话日志列表/详情静态原型与验收 | 对话日志与 Agent 测试/推理链路的真实联动 |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `app/src/App.tsx` | `/conversations`、`/conversations/:id` 位于 `DashboardLayout` 下，由 `AuthGuard` 包裹（当前仅检查 token） |
| `app/src/pages/conversation/List.tsx` | 标题“对话日志”；4 张统计卡片；搜索框（Agent/用户名）+ 状态筛选下拉；对话表格（对话ID/Agent/用户/轮次/Token/成本/时长/满意度/状态/开始时间/操作）；分页；使用 `conversationService`（Mock 数据） |
| `app/src/pages/conversation/Detail.tsx` | 返回、标题“对话 #id”、导出按钮；统计卡片（对话轮数/Token 消耗/费用/总耗时）；Tab（对话内容 / 链路追踪）；导出调用 `handleExport` 本地模拟 |
| `app/src/services/conversation.ts`、`mock/conversation.ts`、`api/conversation.ts` | 对话服务（Mock/API 切换；API 实现是否存在见风险 CONV-R-01） |
| `app/docs/07-对话日志.md` | 列表/详情布局、筛选条件、数据结构（Conversation/ConversationTurn/TurnTrace/ConversationAnnotation）V1 基线 |

---

## 2. 架构设计

### 2.1 前端组件与数据流

```
App.tsx
  └─ AuthProvider
       └─ AuthGuard（仅登录：/conversations、/conversations/:id）
            └─ DashboardLayout（菜单：对话日志仅登录可见）
                 ├─ ConversationList（/conversations）── conversationService ── Mock/本地数据
                 └─ ConversationDetail（/conversations/:id）── conversationService ── Mock/本地数据
```

| 文件/位置 | 变更 | 说明 |
|-----------|------|------|
| `app/src/App.tsx` | 由前端权限控制模块统一包裹 `AuthGuard`（不传 `requiredPermission`，仅登录） | 不改路径 |
| `app/src/layouts/DashboardLayout.tsx` | “对话日志”菜单权限为仅登录（`permission` 不设置） | 由前端权限控制模块实现 |
| `app/src/pages/conversation/List.tsx`、`Detail.tsx` | 无业务结构变更；保持 Mock/本地数据与 V1 交互；错误/空状态友好提示 | 仅在需要时补充加载/错误展示；不新增权限码 |
| `app/src/services/conversation.ts`、`mock/conversation.ts` | 无变更 | 数据服务 |
| `docs/design/prototypes/conversation/conversations.html` | 新建（实施阶段） | 静态原型 |

### 2.2 权限边界与接口契约

- **无新增后端接口**：不新增 `/api/v1/conversations` 相关路由；不修改后端模块。
- **依赖的既有接口**：`GET /api/v1/auth/me`（仅登录）由 `AuthContext` 在进入应用时调用。
- **页面访问规则**：

| 路由 | `AuthGuard` 配置 | 未登录 | 已登录任意角色 |
|------|------------------|--------|----------------|
| `/conversations` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染列表 |
| `/conversations/:id` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染详情（或友好错误） |

- **数据来源说明**：对话列表/详情/链路追踪/标注/导出为前端 Mock/本地数据（V1 既有），不依赖后端权限数据；不参与 RBAC 权限码校验。

---

## 3. UI 设计（页面设计）

### 3.1 页面清单与原型

| 页面 | 路由 | 原型文件 |
|------|------|---------|
| 对话日志列表 | `/conversations` | `docs/design/prototypes/conversation/conversations.html` |
| 对话详情/链路追踪 | `/conversations/:id` | 同上（原型内切换详情视图） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v7_conversations.html` 视觉基线。
- **原型内容**：对话列表（标题、统计卡片、搜索/状态筛选、表格、分页、查看详情）、对话详情（头部信息、统计卡片、对话内容与链路追踪双栏、Token 统计、标注区）、加载/空/错误状态；顶部权限说明条（本模块仅登录可见，任意已登录角色可访问）。
- **交互**：内联对话与链路追踪数据；搜索/状态筛选（前端过滤）、分页切换、行点击进入详情视图、Tab 切换（对话内容/链路追踪）、标注评分/标签/备注模拟保存、模拟导出提示；不发起网络请求。

### 3.3 对话日志列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 对话日志                                          [ 导出 ]    │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 对话总数      │ 总成本        │ 平均满意度    │ 成功率           │
│ 1,247        │ ¥1,234       │ 92%          │ 96%             │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ [🔍 搜索Agent或用户名...] [状态筛选 ▼]                          │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 对话ID  Agent    用户   轮次 Token 成本 时长 满意度 状态 开始时间 操作│ │
│ │ #12847 智能客服 user_1 6   2345 ¥0.12 8.5s 👍  完成  14:32 查看│ │
│ │ #12846 代码审查 user_2 3   ...  ...    ...   👍  完成  14:28 查看│ │
│ │ #12845 数据分析 user_3 8   ...  ...    ...   —   进行中 14:15 查看│ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-20 / 共1,247条                          < 1 2 ... 63 > │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 对话详情/链路追踪页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  对话 #12847                              [ 导出 ]     │
│ Agent: 智能客服Agent  用户: user_1  时间: 14:32                │
│ 状态: 完成  轮数: 6  Token: 2,345  耗时: 8.5s                 │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 对话轮数      │ Token消耗     │ 费用          │ 总耗时           │
│ 6            │ 2,345        │ ¥0.12        │ 8.5s            │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ [对话内容] [链路追踪]                                          │
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ 🤖 你好！有什么可以帮你？   │ │ 第1轮 链路                  │ │
│ │ 👤 你们的产品价格是多少？   │ │ 1. 接收用户消息             │ │
│ │ 🤖 我们的产品有以下版本…    │ │ 2. 知识库检索（3条, 0.23s）  │ │
│ │ ...                        │ │ 3. Prompt拼接（输入Token…） │ │
│ │                            │ │ 4. 模型调用（GPT-4, 1.8s）  │ │
│ │                            │ │ 5. 返回响应（总耗时 2.1s）   │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
│ 标注: 质量评分 [⭐⭐⭐⭐⭐] 标签 [准确] [完整] [+] 备注 [____] [保存标注]│
└──────────────────────────────────────────────────────────────┘
```

### 3.5 页面元素与数据项说明

**列表页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “对话日志”；右上角“导出”按钮（本地模拟导出提示） |
| 统计卡片 | 对话总数、总成本、平均满意度、成功率（由 Mock/列表数据统计） |
| 搜索框 | 占位“搜索Agent或用户名...”；前端过滤 |
| 状态筛选 | 下拉：全部/进行中/完成/异常（按 `status` 过滤） |
| 表格列 | `对话ID`、`Agent`、`用户`、`轮次`、`Token`、`成本`、`时长`、`满意度`、`状态`、`开始时间`、`操作`（查看） |
| 行操作 | “查看”跳转 `/conversations/:id`；行点击同样进入详情（可选） |
| 分页 | 既有分页组件（`Pagination`） |
| 空/加载/错误 | “暂无对话数据”/加载中/错误提示（不空白） |

**详情页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部 | 返回（`/conversations`）、标题“对话 #id”、导出按钮；副信息（Agent/用户/时间/状态/轮数/Token/耗时） |
| 统计卡片 | 对话轮数、Token 消耗、费用、总耗时 |
| 对话内容 Tab | 轮次消息列表：角色（用户/助手）、内容、时间戳；按时间顺序展示 |
| 链路追踪 Tab | 按轮次展示步骤：`receive`（接收消息）、`retrieval`（知识库检索：知识库/条数/耗时/命中片段与相似度）、`tool_call`（工具调用输入输出）、`prompt_build`（Prompt 拼接/输入 Token）、`llm_call`（模型/耗时/输出 Token）、`response`（总耗时）；Token 统计与费用 |
| 标注区 | 质量评分（1–5 星）、标签（可添加/移除）、备注；“保存标注”本地模拟保存并提示 |
| 无效 ID | 显示“对话不存在”与“返回列表”按钮 |
| 空/加载/错误 | 对应加载/空/错误提示 |

### 3.6 页面状态

| 状态 | 表现 |
|------|------|
| 认证加载中 | 整页加载态（由 `AuthGuard` 控制） |
| 列表加载/空 | 加载指示/“暂无对话数据” |
| 详情不存在 | 友好提示 + 返回列表 |
| 导出/标注保存 | 本地模拟成功提示；不发起网络请求 |
| 未登录 | 跳转 `/login`，登录后回跳当前页面 |

---

## 4. 数据库设计

### 4.1 概念模型（类图）

> 本模块**无独立数据库表**；以下为前端展示领域模型（Mock/视图对象），对应 `app/docs/07-对话日志.md` 中的数据结构。

```mermaid
classDiagram
    class Conversation {
        +string id
        +string agentId
        +string agentName
        +string userId
        +string status
        +list~ConversationTurn~ turns
        +int totalTokens
        +float totalCost
        +int totalDuration
        +string satisfaction
        +ConversationAnnotation annotation
        +datetime startedAt
        +datetime endedAt
    }
    class ConversationTurn {
        +string id
        +string role
        +string content
        +datetime timestamp
        +TurnTrace trace
    }
    class TurnTrace {
        +list~TraceStep~ steps
        +int inputTokens
        +int outputTokens
        +int totalDuration
        +string model
    }
    class TraceStep {
        +string type
        +string name
        +int duration
        +json detail
    }
    class ConversationAnnotation {
        +int rating
        +list~string~ tags
        +string notes
        +string annotatedBy
        +datetime annotatedAt
    }

    Conversation "1" *-- "*" ConversationTurn : 包含
    ConversationTurn "1" o-- "0..1" TurnTrace : 追踪
    TurnTrace "1" *-- "*" TraceStep : 步骤
    Conversation "1" o-- "0..1" ConversationAnnotation : 标注
```

### 4.2 物理模型（ER 模型）

> 本模块**无物理表、无 DDL 变更、无 Alembic 迁移**；数据仅存在前端内存/Mock 数据中，不落库。下图仅表达逻辑展示对象与既有 Agent/用户标识的只读关联。

```mermaid
erDiagram
    CONVERSATION_VIEW {
        string id "会话ID（视图字段，非数据库表）"
        string agent_id "Agent 标识（逻辑引用 agents.id）"
        string agent_name "Agent 名称（视图字段）"
        string user_id "用户标识（逻辑引用 users.id）"
        string status "active/completed/error"
        int total_tokens "Token 总量（视图字段）"
        float total_cost "费用（视图字段）"
        int total_duration "耗时 ms（视图字段）"
        string satisfaction "positive/negative/null"
        datetime started_at "开始时间（视图字段）"
    }
    AGENTS {
        bigint id PK "既有表，只读逻辑引用"
        varchar(200) name "Agent 名称"
    }
    USERS {
        bigint id PK "既有表，只读逻辑引用"
        varchar(50) username "用户名"
    }

    AGENTS ||--o{ CONVERSATION_VIEW : "逻辑关联 agent_id"
    USERS ||--o{ CONVERSATION_VIEW : "逻辑关联 user_id"
```

### 4.3 数据字典（展示字段，非持久化）

| 视图对象 | 字段 | 类型 | 说明 |
|---------|------|------|------|
| `Conversation` | `id`、`agentId`、`agentName`、`userId`、`status` | string | 会话基本信息；`status`：`active`/`completed`/`error` |
| `Conversation` | `totalTokens`、`totalCost`、`totalDuration` | number | 统计字段（时长 ms） |
| `Conversation` | `satisfaction`、`startedAt`、`endedAt` | string/datetime | 满意度（positive/negative/null）、起止时间 |
| `ConversationTurn` | `id`、`role`（user/assistant）、`content`、`timestamp` | string/datetime | 对话轮次 |
| `TurnTrace` | `steps[]`、`inputTokens`、`outputTokens`、`totalDuration`、`model` | array/number/string | 链路追踪 |
| `TraceStep` | `type`（receive/retrieval/tool_call/prompt_build/llm_call/response）、`name`、`duration`、`detail` | string/number/json | 单步骤 |
| `ConversationAnnotation` | `rating`（1–5）、`tags[]`、`notes`、`annotatedBy`、`annotatedAt` | number/string[]/string/datetime | 标注信息（本地模拟保存） |

### 4.4 V2 数据库变更说明

- **无数据库变更**：不新增表、不修改表结构、无迁移脚本。
- 对话日志数据不落库；标注/导出为前端本地模拟。

---

## 5. 实施计划（任务拆分）

### Task 1: 权限边界与页面稳定性确认

**Files:**
- Read/Verify: `app/src/App.tsx`、`app/src/components/AuthGuard.tsx`、`app/src/layouts/DashboardLayout.tsx`、`app/src/pages/conversation/List.tsx`、`Detail.tsx`
- Modify（如需要）：`app/src/pages/conversation/Detail.tsx`（不存在 ID 时的友好提示）、`List.tsx`（空/错误态提示）

**Interfaces:**
- Consumes: `AuthGuard`（不传 `requiredPermission`）、`useAuth()`（菜单仅登录）
- Produces: 两页仅登录可访问；菜单“对话日志”仅登录可见；无新增后端依赖

- [ ] **Step 1:** 确认 `App.tsx` 中 `/conversations`、`/conversations/:id` 的 `AuthGuard` 未传 `requiredPermission`；确认 `DashboardLayout` 中“对话日志”菜单无权限码限制（仅登录显示）。
- [ ] **Step 2:** 检查 `List.tsx`/`Detail.tsx` 的加载、空、错误态：数据为空显示“暂无对话数据”；无效 `:id` 显示“对话不存在”与返回列表按钮；不出现未捕获异常或空白页。
- [ ] **Step 3:** 确认页面在 `VITE_USE_MOCK=false`（真实后端）模式下仍能展示 Mock/本地数据且不发起不存在的后端请求；如存在 API 调用失败路径，保持 V1 行为并显示错误提示。
- [ ] **Step 4:** 手工验证：
  - 未登录访问 `/conversations` → `/login`，登录后回跳；
  - `admin`、`operator`、仅 `agent:list`、无业务权限的已登录用户均可访问列表/详情；
  - Mock 模式正常打开（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 对话日志静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/conversation/conversations.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v7_conversations.html`、`app/docs/07-对话日志.md`、`app/src/pages/conversation/List.tsx`、`Detail.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.5 规范
- Produces: 对话日志列表 + 详情/链路追踪静态 HTML+CSS+JS 原型

- [ ] **Step 1:** 按 3.3 线框制作列表：统计卡片、搜索/状态筛选、对话表格、分页、导出按钮；覆盖空/加载/错误状态。
- [ ] **Step 2:** 按 3.4 线框制作详情：头部信息、统计卡片、对话内容/链路追踪双栏、Token 统计、标注区；支持从列表行进入详情视图。
- [ ] **Step 3:** 原生 JavaScript 实现：内联对话与链路追踪数据、搜索/状态过滤、分页、Tab 切换、标注模拟保存、导出提示；不发起网络请求。
- [ ] **Step 4:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.5 元素表逐项核对。
- [ ] **Step 5:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 对话日志模块验收与回归

**Files:**
- Test: 运行 `cd app && npm run lint`、`cd app && npm run build`；手工验收

**Interfaces:**
- Consumes: Task 1～2 产物、前端权限控制模块 Task 4/5
- Produces: AC-14、AC-23（对话日志部分）与“仅登录可访问”验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `agent:list` 账号验证两页可正常访问且不被 `/403` 拦截；侧边栏显示“对话日志”。
- [ ] **Step 2:** 验证未登录跳转/回跳（AC-14）与 Mock 模式（AC-23 部分）；无效对话 ID 显示友好提示。
- [ ] **Step 3:** 记录验收结果与遗留问题；按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-14 | 未登录访问 `/conversations`、`/conversations/:id` | 跳转 `/login`；登录后回跳原页面 | Task 1/3 |
| AC-23 | Mock 模式 | 两条路由正常打开，既有功能可用 | Task 1/3 |
| PRD 3.3/7.4 | 权限边界 | 仅登录可访问，不绑定权限码；任意已登录角色可访问 | Task 1/3 |
| PRD 7.5 | 菜单 | 已登录用户显示“对话日志”菜单 | Task 1 |

补充验收：
- 不新增后端接口与数据表；真实后端模式不因缺少后端模块报错。
- 列表字段、详情对话内容与链路追踪、标注区与 `app/docs/07-对话日志.md` 一致。
- 无效对话 ID 显示友好提示并可返回列表。
- 原型覆盖列表/详情及加载/空/错误状态，可离线打开且无控制台错误。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| CONV-R-01 | **已确认基线事实**：`app/.env.local` 当前 `VITE_USE_MOCK=false`；`conversationService` 在该模式下切到 `api/*` 并调用后端不存在的 `/conversations` 接口 | 真实后端模式下对话日志列表/详情数据加载失败 | 按 PRD 非目标不新增后端；Task 1 处理：对话日志两页固定使用 Mock 服务（或展示明确错误/空状态），验收覆盖真实后端模式（`VITE_USE_MOCK=false`）下可展示演示数据或清晰错误提示 |
| CONV-R-02 | 对话日志为纯前端 Mock 数据，刷新后标注/导出不持久化 | 数据不落库 | 按 PRD R-05 执行；验收说明中注明为演示数据 |
| CONV-R-03 | 对话 ID 来自 Mock 数据，深度链接可能无效 | 无效 ID 页面空白 | Task 1 增加“对话不存在 + 返回列表”提示 |
| CONV-R-04 | 对话日志后端实现（未来版本）需要补充权限码与前端控制 | 后续需扩展 | 按 PRD R-05，待后端实现时新增 `conversation:*` 权限码并接入权限体系；V2 不预留占位 |
| CONV-R-05 | 详情页链路追踪/标注为展示与本地交互 | 非真实追踪 | 原型与页面均按 Mock 设计；不新增后端调用 |
| CONV-R-06 | 与“数据统计”模块存在数据口径共享（对话数/成本/满意度） | 两模块 Mock 数据可能不一致 | 均为演示数据；如后续统一 Mock 数据源可复用 `mock/conversation.ts` 与 `mock/analytics.ts`（非 V2 强制） |
