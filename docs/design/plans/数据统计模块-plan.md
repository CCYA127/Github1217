# 数据统计模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 数据统计模块的权限边界确认与页面设计：`/analytics`（用量统计）、`/analytics/costs`（费用分析）、`/analytics/evaluation`（效果评估）为“仅登录即可访问”，不绑定权限码、不新增后端接口与数据表；接入 V2 路由守卫与菜单（已登录可见）；产出数据统计静态原型。

**Architecture:** 纯前端模块，继续使用 `app/src/pages/analytics/Usage.tsx`、`Costs.tsx`、`Evaluation.tsx` 与既有 `analyticsService`（Mock/本地数据）；V2 仅接入 `AuthGuard`（仅登录）与菜单过滤（“数据统计”仅登录可见）；不新增后端模块、不新增业务表、不修改 V1 业务逻辑。

**Tech Stack:** React 19、TypeScript 5.9（`strict`）、Vite 7、React Router v7、Shadcn UI、Tailwind CSS v4、Lucide React；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 3.2（非目标：不为仅前端 Mock 模块新增后端实现）、3.3、7.4、7.5、7.6、10.2 章；总体约定见 `docs/design/plans/总体架构-plan.md`；前端权限框架见 `docs/design/plans/前端权限控制模块-plan.md`；模块基线 `app/docs/08-数据统计.md`。

---

## Global Constraints

- **权限边界**：按 PRD 3.3 与 7.4，`/analytics`、`/analytics/costs`、`/analytics/evaluation` 仅需登录（`AuthGuard` 不传 `requiredPermission`），不绑定任何权限码；无后端模块，后端无对应接口。
- **菜单**：按 PRD 7.5，“数据统计”菜单仅登录即可见（已登录用户显示）。
- **不新增后端与表结构**：不新增 API、不新增数据库表、无需 Alembic 迁移；用量统计/费用分析/效果评估数据继续使用前端 Mock/本地数据展示（PRD 非目标明确不在 V2 为数据统计新增后端）。
- **按钮权限**：PRD 7.6 未对数据统计列出权限码控制点；“导出报表”等操作均为登录后可用（`undefined` 权限），不新增前端权限判断。
- **认证上下文**：未登录访问 → `/login` 并记录来源；`/auth/me` 401 → 清登录态跳 `/login`（由前端权限控制模块处理）。
- **错误与提示**：导出为本地模拟操作，保持 V1 提示语义；页面加载失败/空数据显示友好提示。
- **设计规范**：沿用总体架构 3.2 设计变量，布局与 V1 保持一致；仅 PC（最小推荐 1280×720）。
- **Mock 模式**：Mock 超管身份正常访问三页（AC-23）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **仅登录边界**：任意已登录用户（包括 `operator`、仅 `agent:list`、无业务权限用户）可访问三条数据统计路由，不被 `/403` 拦截；未登录访问被 `AuthGuard` 重定向 `/login` 且登录后回跳（AC-14）。
2. **菜单可见性**：已登录用户侧边栏显示“数据统计”，不因无业务权限码而隐藏；不误加 `agent:list` 等权限码（PRD 7.5）。
3. **不新增后端依赖**：真实后端模式下三页仍使用 Mock/本地数据正常展示，不因 API 模式切换出现 404/401；不新增 `/api/v1/analytics` 路由。
4. **三页数据完整性**：用量统计（总调用量/总Token/总费用/平均响应时间 + 按 Agent 统计）、费用分析（本月费用/日均/预计月费/预算剩余 + 费用构成 + 按模型统计 + 导出报表）、效果评估（平均满意度/评价总数/平均评分/需优化 + 评分分布 + Agent 效果排行）与 `app/docs/08-数据统计.md` 一致。
5. **数据一致性**：三页展示的 Mock 数据口径与 `app/src/services/mock/analytics.ts` 一致；不因权限改造改变数据请求/展示逻辑。
6. **操作无权限码**：导出报表等按钮受登录态保护但不新增 `Permission` 控制；不隐藏登录后应可见的操作。
7. **原型完整性**：原型覆盖三页（用量统计/费用分析/效果评估）及加载/空/错误状态；图表用静态 SVG/CSS 示意，与其它模块原型共享设计变量。
8. **Mock 模式**：`VITE_USE_MOCK=true` 下三页正常打开（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 页面 | 路由 | 权限 | 核心内容 |
|------|------|------|---------|
| 用量统计 | `/analytics` | 仅登录 | 统计卡片（总调用量/总 Token 消耗/总费用/平均响应时间）、按 Agent 统计表格 |
| 费用分析 | `/analytics/costs` | 仅登录 | 统计卡片（本月费用/日均费用/预计月费/预算剩余）、费用构成、按模型统计表格、导出报表 |
| 效果评估 | `/analytics/evaluation` | 仅登录 | 统计卡片（平均满意度/评价总数/平均评分/需优化）、评分分布、Agent 效果排行 |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 三条路由的“仅登录”权限边界接入与验证 | 数据统计后端 API、数据库表、真实调用数据采集/聚合 |
| 菜单“数据统计”仅登录可见（菜单过滤由前端权限控制模块实现） | 真实费用报表导出后端实现 |
| 数据统计三页静态原型与验收 | 与对话日志/Agent 执行的真实数据联动、图表库引入（Recharts 为 V1 后续项） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `app/src/App.tsx` | `/analytics`、`/analytics/costs`、`/analytics/evaluation` 位于 `DashboardLayout` 下，由 `AuthGuard` 包裹（当前仅检查 token） |
| `app/src/pages/analytics/Usage.tsx` | 标题“用量统计”；统计卡片（总调用量/总 Token 消耗/总费用/平均响应时间）；按 Agent 统计表格；使用 `analyticsService`（Mock 数据） |
| `app/src/pages/analytics/Costs.tsx` | 标题“费用分析”；统计卡片（本月费用/日均费用/预计月费/预算剩余）；费用构成；按模型统计表格；导出报表按钮（本地模拟） |
| `app/src/pages/analytics/Evaluation.tsx` | 标题“效果评估”；统计卡片（平均满意度/评价总数/平均评分/需优化）；评分分布；Agent 效果排行表格；使用 `analyticsService` |
| `app/src/services/analytics.ts`、`mock/analytics.ts`、`api/analytics.ts` | 数据统计服务（Mock/API 切换；API 实现是否存在见风险 STAT-R-01） |
| `app/docs/08-数据统计.md` | 用量统计/费用分析/效果评估布局、数据结构（AnalyticsOverview/DailyStats/AgentStats/ModelStats/EvaluationOverview/AgentEvaluation/CommonIssue）V1 基线 |

---

## 2. 架构设计

### 2.1 前端组件与数据流

```
App.tsx
  └─ AuthProvider
       └─ AuthGuard（仅登录：/analytics、/analytics/costs、/analytics/evaluation）
            └─ DashboardLayout（菜单：数据统计仅登录可见）
                 ├─ AnalyticsUsage（/analytics）── analyticsService ── Mock/本地数据
                 ├─ AnalyticsCosts（/analytics/costs）── analyticsService ── Mock/本地数据
                 └─ AnalyticsEvaluation（/analytics/evaluation）── analyticsService ── Mock/本地数据
```

| 文件/位置 | 变更 | 说明 |
|-----------|------|------|
| `app/src/App.tsx` | 由前端权限控制模块统一包裹 `AuthGuard`（不传 `requiredPermission`，仅登录） | 不改路径 |
| `app/src/layouts/DashboardLayout.tsx` | “数据统计”菜单权限为仅登录（`permission` 不设置） | 由前端权限控制模块实现 |
| `app/src/pages/analytics/Usage.tsx`、`Costs.tsx`、`Evaluation.tsx` | 无业务结构变更；保持 Mock/本地数据与 V1 交互；错误/空状态友好提示 | 不新增权限码 |
| `app/src/services/analytics.ts`、`mock/analytics.ts` | 无变更 | 数据服务 |
| `docs/design/prototypes/analytics/analytics.html` | 新建（实施阶段） | 静态原型 |

### 2.2 权限边界与接口契约

- **无新增后端接口**：不新增 `/api/v1/analytics` 相关路由；不修改后端模块。
- **依赖的既有接口**：`GET /api/v1/auth/me`（仅登录）由 `AuthContext` 在进入应用时调用。
- **页面访问规则**：

| 路由 | `AuthGuard` 配置 | 未登录 | 已登录任意角色 |
|------|------------------|--------|----------------|
| `/analytics` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染用量统计 |
| `/analytics/costs` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染费用分析 |
| `/analytics/evaluation` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染效果评估 |

- **数据来源说明**：三页数据为前端 Mock/本地数据（V1 既有），不依赖后端权限数据；不参与 RBAC 权限码校验。

---

## 3. UI 设计（页面设计）

### 3.1 页面清单与原型

| 页面 | 路由 | 原型文件 |
|------|------|---------|
| 用量统计 | `/analytics` | `docs/design/prototypes/analytics/analytics.html` |
| 费用分析 | `/analytics/costs` | 同上（原型内 Tab/导航切换） |
| 效果评估 | `/analytics/evaluation` | 同上（原型内 Tab/导航切换） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v8_analytics.html` 视觉基线。
- **原型内容**：三页各自的标题/时间范围选择（今日/7天/30天/自定义，静态占位）、统计卡片、趋势/分布图（SVG/CSS 静态示意）、表格、分页（如适用）、导出报表按钮、空/加载/错误状态；顶部权限说明条（本模块仅登录可见，任意已登录角色可访问）。
- **交互**：内联统计数据；Tab/侧栏切换三页、时间范围切换（静态示例数据）、导出报表模拟提示；不发起网络请求。

### 3.3 用量统计页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 用量统计                           [今天] [7天] [30天] [自定义] │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 总调用量      │ 总 Token 消耗  │ 总费用        │ 平均响应时间     │
│ 156,789      │ 45.6M        │ ¥12,345      │ 2.3s            │
│ ↑12.5%       │ ↑8.3%        │ ↑5.2%        │ ↓0.3s           │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ 调用量趋势                                                     │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ [折线图 - 每日调用量趋势，可按 Agent 分组]                   │ │
│ └──────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ Token 消耗分布 [饼图]        │ │ 调用量按 Agent 分布 [柱状图]  │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
│ 按 Agent 统计                                                  │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ Agent名称     调用量    Token消耗   费用     成功率          │ │
│ │ 智能客服      45,678   12.3M      ¥3,456  98.5%           │ │
│ │ 代码审查      34,567   8.9M       ¥2,345  97.1%           │ │
│ │ 数据分析      23,456   6.7M       ¥1,890  95.2%           │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 费用分析页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 费用分析                        [本月] [上月] [季度] [年度] [导出报表]│
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 本月费用      │ 日均费用      │ 预计月费      │ 预算剩余         │
│ ¥8,234       │ ¥1,176       │ ¥12,345      │ ¥41,766         │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ 费用构成                                                       │
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ 费用按模型分布 [饼图]        │ │ 费用按 Agent 分布 [饼图]     │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
│ 按模型统计                                                     │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 模型名称    费用      占比    调用量    平均单价             │ │
│ │ GPT-4      ¥5,234   63.6%   45,678   ¥0.12               │ │
│ │ GPT-3.5    ¥1,890   23.0%   34,567   ¥0.05               │ │
│ │ Claude     ¥890     10.8%   12,345   ¥0.08               │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 预算管理：月度预算 ¥50,000  已使用 ████░░ 16.5%  告警阈值 80%     │
└──────────────────────────────────────────────────────────────┘
```

### 3.5 效果评估页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 效果评估                                                       │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 平均满意度     │ 评价总数      │ 平均评分      │ 需优化           │
│ 92%          │ 1,234        │ 4.2/5        │ 23              │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ 评分分布（1–5 星）                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ ★★★★★ ████████████████████ 60%                           │ │
│ │ ★★★★  ████████████ 30%                                    │ │
│ └──────────────────────────────────────────────────────────┘ │
│ Agent 效果排行                                                 │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 排名  Agent名称   满意度  平均评分 评价数 需优化 趋势        │ │
│ │ 1   翻译助手    96%    4.8    234   5     ↑               │ │
│ │ 2   智能客服    94%    4.5    567   12    →               │ │
│ │ 3   代码审查    91%    4.2    189   8     ↑               │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与数据项说明

**用量统计页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/时间范围 | “用量统计”；时间范围切换（今天/7天/30天/自定义，静态/占位） |
| 统计卡片 | 总调用量、总 Token 消耗、总费用、平均响应时间（含较上期趋势） |
| 趋势图 | 调用量趋势、Token 消耗分布、调用量按 Agent 分布 |
| 按 Agent 统计表格 | Agent 名称、调用量、Token 消耗、费用、成功率 |
| 状态 | 加载/空/错误提示 |

**费用分析页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/操作 | “费用分析”；时间范围切换（本月/上月/季度/年度）；“导出报表”按钮（本地模拟提示） |
| 统计卡片 | 本月费用、日均费用、预计月费、预算剩余 |
| 费用构成 | 费用按模型分布、费用按 Agent 分布 |
| 按模型统计表格 | 模型名称、费用、占比、调用量、平均单价 |
| 预算管理 | 月度预算、已使用进度条、告警阈值 |
| 状态 | 加载/空/错误提示 |

**效果评估页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题 | “效果评估” |
| 统计卡片 | 平均满意度、评价总数、平均评分、需优化 |
| 评分分布 | 1–5 星占比条形图 |
| Agent 效果排行表格 | 排名、Agent 名称、满意度、平均评分、评价数、需优化、趋势 |
| 状态 | 加载/空/错误提示 |

### 3.7 页面状态

| 状态 | 表现 |
|------|------|
| 认证加载中 | 整页加载态（由 `AuthGuard` 控制） |
| 数据加载中 | 卡片/图表/表格骨架或加载指示 |
| 空数据 | 卡片显示 0/—，表格“暂无数据” |
| 加载失败 | 错误提示（不空白） |
| 导出报表 | 本地模拟成功提示；不发起网络请求 |
| 未登录 | 跳转 `/login`，登录后回跳当前页面 |

---

## 4. 数据库设计

### 4.1 概念模型（类图）

> 本模块**无独立数据库表**；以下为前端展示领域模型（Mock/视图对象），对应 `app/docs/08-数据统计.md` 的数据结构。

```mermaid
classDiagram
    class AnalyticsOverview {
        +int totalCalls
        +int totalTokens
        +float totalCost
        +float avgLatency
        +float callsTrend
        +float tokensTrend
        +float costTrend
        +float latencyTrend
    }
    class DailyStats {
        +string date
        +int calls
        +int inputTokens
        +int outputTokens
        +float cost
        +float avgLatency
        +float successRate
    }
    class AgentStats {
        +string agentId
        +string agentName
        +int calls
        +int tokens
        +float cost
        +float successRate
        +float avgLatency
    }
    class ModelStats {
        +string modelId
        +string modelName
        +int calls
        +int inputTokens
        +int outputTokens
        +float cost
    }
    class CostAnalysis {
        +float monthCost
        +float dailyAvgCost
        +float predictedMonthCost
        +float budgetRemaining
        +float monthlyBudget
    }
    class EvaluationOverview {
        +float avgSatisfaction
        +int evaluationCount
        +float avgRating
        +int needsOptimization
    }
    class AgentEvaluation {
        +string agentId
        +string agentName
        +float satisfaction
        +float avgRating
        +int evaluationCount
        +int needsOptimization
        +string trend
    }

    AnalyticsOverview "1" --> "*" DailyStats : 日统计
    AnalyticsOverview "1" --> "*" AgentStats : 按 Agent
    CostAnalysis "1" --> "*" ModelStats : 按模型费用
    EvaluationOverview "1" --> "*" AgentEvaluation : Agent 效果
```

### 4.2 物理模型（ER 模型）

> 本模块**无物理表、无 DDL 变更、无 Alembic 迁移**；数据仅存在前端内存/Mock 数据中，不落库。下图仅表达逻辑展示对象与既有 Agent/模型标识的只读关联。

```mermaid
erDiagram
    ANALYTICS_VIEW {
        string date "日期（视图字段，非数据库表）"
        int calls "调用量（视图字段）"
        int input_tokens "输入 Token（视图字段）"
        int output_tokens "输出 Token（视图字段）"
        float cost "费用（视图字段）"
        float avg_latency "平均延迟（视图字段）"
        float success_rate "成功率（视图字段）"
    }
    AGENT_STATS_VIEW {
        string agent_id "Agent 标识（逻辑引用 agents.id）"
        string agent_name "Agent 名称（视图字段）"
        int calls "调用量（视图字段）"
        int tokens "Token 消耗（视图字段）"
        float cost "费用（视图字段）"
        float success_rate "成功率（视图字段）"
    }
    MODEL_STATS_VIEW {
        string model_id "模型标识（逻辑引用 models.model_id）"
        string model_name "模型名称（视图字段）"
        int calls "调用量（视图字段）"
        float cost "费用（视图字段）"
    }
    AGENTS {
        bigint id PK "既有表，只读逻辑引用"
        varchar(200) name "Agent 名称"
    }
    MODELS {
        bigint id PK "既有表，只读逻辑引用"
        varchar(100) model_id UK "模型标识符"
        varchar(100) name "模型显示名称"
    }

    AGENTS ||--o{ AGENT_STATS_VIEW : "逻辑关联 agent_id"
    MODELS ||--o{ MODEL_STATS_VIEW : "逻辑关联 model_id"
    ANALYTICS_VIEW ||--o{ AGENT_STATS_VIEW : "口径汇总（逻辑）"
```

### 4.3 数据字典（展示字段，非持久化）

| 视图对象 | 字段 | 类型 | 说明 |
|---------|------|------|------|
| `AnalyticsOverview` | `totalCalls`、`totalTokens`、`totalCost`、`avgLatency`、趋势百分比字段 | number | 用量总览统计卡片 |
| `DailyStats` | `date`、`calls`、`inputTokens`、`outputTokens`、`cost`、`avgLatency`、`successRate` | string/number | 按日统计（趋势图数据） |
| `AgentStats` | `agentId`、`agentName`、`calls`、`tokens`、`cost`、`successRate`、`avgLatency` | string/number | 按 Agent 统计表格 |
| `ModelStats` | `modelId`、`modelName`、`calls`、`inputTokens`、`outputTokens`、`cost` | string/number | 按模型费用统计 |
| `CostAnalysis` | `monthCost`、`dailyAvgCost`、`predictedMonthCost`、`budgetRemaining`、`monthlyBudget`、告警阈值 | number | 费用统计与预算 |
| `EvaluationOverview` | `avgSatisfaction`、`evaluationCount`、`avgRating`、`needsOptimization` | number | 效果评估总览 |
| `AgentEvaluation` | `agentId`、`agentName`、`satisfaction`、`avgRating`、`evaluationCount`、`needsOptimization`、`trend` | string/number | Agent 效果排行 |
| `CommonIssue` | `type`、`count`、`percentage`、`trend` | string/number | 常见问题分析（V1 设计；若页面展示则沿用） |

### 4.4 V2 数据库变更说明

- **无数据库变更**：不新增表、不修改表结构、无迁移脚本。
- 统计数据不落库；导出报表为前端本地模拟。

---

## 5. 实施计划（任务拆分）

### Task 1: 权限边界与页面稳定性确认

**Files:**
- Read/Verify: `app/src/App.tsx`、`app/src/components/AuthGuard.tsx`、`app/src/layouts/DashboardLayout.tsx`、`app/src/pages/analytics/Usage.tsx`、`Costs.tsx`、`Evaluation.tsx`
- Modify（如需要）：三页的加载/空/错误状态提示（不改变数据与布局结构）

**Interfaces:**
- Consumes: `AuthGuard`（不传 `requiredPermission`）、`useAuth()`（菜单仅登录）
- Produces: 三页仅登录可访问；菜单“数据统计”仅登录可见；无新增后端依赖

- [ ] **Step 1:** 确认 `App.tsx` 中 `/analytics`、`/analytics/costs`、`/analytics/evaluation` 的 `AuthGuard` 未传 `requiredPermission`；确认 `DashboardLayout` 中“数据统计”菜单无权限码限制（仅登录显示）。
- [ ] **Step 2:** 检查三页加载/空/错误态：数据为空时显示占位与“暂无数据”；请求失败显示错误提示，不出现空白页或未捕获异常。
- [ ] **Step 3:** 确认页面在 `VITE_USE_MOCK=false`（真实后端）模式下仍能展示 Mock/本地数据且不发起不存在的后端请求；如存在 API 调用失败路径，保持 V1 行为并显示错误提示。
- [ ] **Step 4:** 手工验证：
  - 未登录访问 `/analytics` 等 → `/login`，登录后回跳；
  - `admin`、`operator`、仅 `agent:list`、无业务权限的已登录用户均可访问三页；
  - Mock 模式正常打开（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 数据统计静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/analytics/analytics.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v8_analytics.html`、`app/docs/08-数据统计.md`、`app/src/pages/analytics/*.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: 数据统计三页静态 HTML+CSS+JS 原型

- [ ] **Step 1:** 按 3.3～3.5 线框制作用量统计、费用分析、效果评估三页（可通过顶部 Tab/导航切换），包含统计卡片、图表示意、表格、预算管理、导出按钮；覆盖加载/空/错误状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联统计数据、页面切换、时间范围切换（示例数据）、导出报表模拟提示；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 数据统计模块验收与回归

**Files:**
- Test: 运行 `cd app && npm run lint`、`cd app && npm run build`；手工验收

**Interfaces:**
- Consumes: Task 1～2 产物、前端权限控制模块 Task 4/5
- Produces: AC-14、AC-23（数据统计部分）与“仅登录可访问”验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `agent:list` 账号验证三页可正常访问且不被 `/403` 拦截；侧边栏显示“数据统计”。
- [ ] **Step 2:** 验证未登录跳转/回跳（AC-14）与 Mock 模式（AC-23 部分）。
- [ ] **Step 3:** 记录验收结果与遗留问题；按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-14 | 未登录访问三条数据统计路由 | 跳转 `/login`；登录后回跳原页面 | Task 1/3 |
| AC-23 | Mock 模式 | 三条路由正常打开，既有功能可用 | Task 1/3 |
| PRD 3.3/7.4 | 权限边界 | 仅登录可访问，不绑定权限码；任意已登录角色可访问 | Task 1/3 |
| PRD 7.5 | 菜单 | 已登录用户显示“数据统计”菜单 | Task 1 |

补充验收：
- 不新增后端接口与数据表；真实后端模式不因缺少后端模块报错。
- 三页统计卡片、图表、按 Agent/按模型表格、预算管理、效果排行与 `app/docs/08-数据统计.md` 一致。
- 导出报表为本地模拟且不发起网络请求。
- 原型覆盖三页及加载/空/错误状态，可离线打开且无控制台错误。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| STAT-R-01 | **已确认基线事实**：`app/.env.local` 当前 `VITE_USE_MOCK=false`；`analyticsService` 在该模式下切到 `api/*` 并调用后端不存在的 `/analytics/*` 接口 | 真实后端模式下三页数据加载失败 | 按 PRD 非目标不新增后端；Task 1 处理：数据统计三页固定使用 Mock 服务（或展示明确错误/空状态），验收覆盖真实后端模式（`VITE_USE_MOCK=false`）下可展示演示数据或清晰错误提示 |
| STAT-R-02 | 数据统计为纯前端 Mock 数据，刷新后不持久化 | 数据不落库 | 按 PRD R-05 执行；验收说明中注明为演示数据 |
| STAT-R-03 | 与对话日志/Agent 监控的 Mock 数据口径可能不一致 | 演示数据可能存在差异 | 均为演示数据；如需统一可共享 Mock 数据源（非 V2 强制） |
| STAT-R-04 | 数据统计后端实现（未来版本）需要补充权限码与前端控制 | 后续需扩展 | 按 PRD R-05，待后端实现时新增 `analytics:*` 权限码并接入权限体系；V2 不预留占位 |
| STAT-R-05 | 图表为静态/占位（V1 未集成 Recharts） | 与真实图表库视觉差异 | 原型用 SVG/CSS 静态示意；实现保持 V1 组件；不引入新依赖 |
| STAT-R-06 | 导出报表为本地模拟，不生成真实文件 | 用户可能误以为已导出 | 保持 V1 提示；V2 不新增后端；文档中说明为演示功能 |
| STAT-R-07 | 时间范围切换（今日/7天/30天/自定义）为静态展示 | 不改变数据计算 | 按 V1 页面既有行为；不新增筛选后端接口 |
