# 工作台模块（含个人资料、个人设置）— 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 工作台模块的权限边界确认与页面设计：`/`（工作台）、`/profile`（个人资料）、`/settings`（个人设置）均为“仅登录即可访问”，不绑定权限码、不新增后端接口与数据表；接入 V2 路由守卫、菜单（工作台始终显示）与认证上下文中的当前用户信息；产出工作台与个人中心静态原型。

**Architecture:** 纯前端模块，继续使用 `app/src/pages/Dashboard.tsx`、`Profile.tsx`、`Settings.tsx` 与既有 `dashboardService`（Mock/本地数据）；V2 仅接入 `AuthGuard`（仅登录）、`useAuth`（个人资料展示当前用户信息）与统一布局/加载态；不新增后端模块、不新增业务表、不修改 V1 业务逻辑。

**Tech Stack:** React 19、TypeScript 5.9（`strict`）、Vite 7、React Router v7、Shadcn UI、Tailwind CSS v4、Lucide React；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 3.3、7.4、7.5、7.6、10.2 章；总体约定见 `docs/design/plans/总体架构-plan.md`；前端权限框架见 `docs/design/plans/前端权限控制模块-plan.md`；前端模块基线 `app/docs/01-工作台.md`、`app/docs/账户功能说明.md`、`app/docs/布局设计说明.md`。

---

## Global Constraints

- **权限边界**：按 PRD 3.3 与 7.4，`/`、`/profile`、`/settings` 仅需登录（`AuthGuard` 不传 `requiredPermission`），不绑定任何权限码；无后端模块，后端无对应接口。
- **菜单**：按 PRD 7.5，“工作台”菜单仅登录即可见（已登录用户始终显示）；`/profile`、`/settings` 通过用户区下拉菜单进入。
- **不新增后端与表结构**：不新增 API、不新增数据库表、无需 Alembic 迁移；工作台统计、排行榜、告警、资源用量继续使用前端 Mock/本地数据展示（PRD 非目标明确“为仅有前端 Mock 的模块新增后端实现”不在 V2 范围）。
- **认证上下文联动**：个人资料页/侧边栏用户区可显示 `useAuth().user` 的 `username`/`email`（来自 `/auth/me`），不再依赖硬编码“管理员 / admin@example.com”作为真实身份；个人资料/账户设置页面的编辑保存仍为前端本地交互（不新增后端接口）。
- **错误与登录态**：未登录访问 → 跳转 `/login` 并登录后回跳；`/auth/me` 401 → 清登录态跳 `/login`（由前端权限控制模块统一处理）；页面内静态保存操作为本地提示（沿用现有 `alert`/提示，不改变业务语义）。
- **按钮权限**：PRD 7.6 未对本模块列出权限码控制点；页面内“编辑资料 / 保存 / 修改密码 / 偏好设置保存”等操作均为登录后可用（`undefined` 权限），不新增前端权限判断；不展示任何管理类写操作入口。
- **设计规范**：沿用总体架构 3.2 设计变量，页面布局与 V1 保持一致；仅 PC（最小推荐 1280×720）。
- **Mock 模式**：Mock 超管身份正常访问各页面（AC-23）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **仅登录边界**：`operator`、仅 `agent:list` 等任意已登录用户访问 `/`、`/profile`、`/settings` 均可正常渲染，不被 `/403` 拦截；未登录访问被 `AuthGuard` 重定向 `/login` 且登录后回跳（AC-14）。
2. **工作台菜单可见性**：已登录用户侧边栏始终显示“工作台”，即使没有任何业务权限；`/` 作为“返回首页”的目标页可访问。
3. **用户信息真实性**：个人资料/侧边栏展示来自 `useAuth().user` 的用户名/邮箱；不因 `/auth/me` 尚未加载完成而显示错误占位或报错。
4. **不新增后端依赖**：页面加载不得依赖后端新接口；真实后端模式下 `dashboardService` 等 Mock 数据仍可正常展示，不因 API 模式切换出现 404/401；若现有服务在非 Mock 模式下调用不存在的接口，应保持 V1 行为并记录风险。
5. **无权限码误加**：不得给工作台/个人资料/个人设置页面或菜单误加 `agent:list`、`user:list` 等权限码；PRD 7.6 按钮矩阵不包含本模块。
6. **原型完整性**：原型覆盖工作台、个人资料、个人设置三页及加载/空/错误状态；只读视角与其他模块原型风格一致（本模块所有操作登录后均可用）。
7. **静态交互与数据**：个人资料保存、修改密码校验（至少 8 位、两次一致）、偏好设置保存等保持 V1 前端校验与提示，不引入真实网络请求。
8. **Mock 模式**：`VITE_USE_MOCK=true` 下工作台/个人资料/个人设置正常打开（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 页面 | 路由 | 权限 | 核心内容 |
|------|------|------|---------|
| 工作台 | `/` | 仅登录 | 今日调用量/Token 消耗/费用估算/活跃 Agent 统计卡片、趋势图、Agent 排行榜、最近告警、资源用量 |
| 个人资料 | `/profile` | 仅登录 | 头像、基本信息（用户名/邮箱/部门/职位/简介等）、账户统计、最近活动；编辑资料（本地保存） |
| 个人设置 | `/settings` | 仅登录 | 修改密码、安全设置（2FA/会话超时等本地开关）、通知设置、偏好设置（语言/主题/时区）；保存/重置 |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 三条路由的“仅登录”权限边界接入与验证 | 工作台统计/趋势/排行/告警/资源用量的后端接口实现 |
| 工作台菜单对已登录用户始终可见（菜单过滤逻辑由前端权限控制模块实现） | 个人资料/账户设置的真实后端持久化、密码修改接口、2FA/SSO |
| 个人资料/侧边栏读取认证上下文中的当前用户信息 | 新增权限码、新增按钮权限控制点 |
| 工作台/个人资料/个人设置静态原型与验收 | 数据统计模块页面（见数据统计模块计划书） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `app/src/App.tsx` | `/`、`/profile`、`/settings` 路由位于 `DashboardLayout` 下，由 `AuthGuard` 包裹（当前仅检查 token） |
| `app/src/pages/Dashboard.tsx` | 标题“工作台”；4 张统计卡片（今日调用量/Token消耗/费用估算/活跃Agent）；Agent 排行榜；最近告警；资源用量；调用 `dashboardService`（Mock 数据） |
| `app/src/pages/Profile.tsx` | 个人资料卡片（头像上传本地预览、编辑资料/保存/取消）、基本信息表单、账户统计、最近活动；数据为组件内硬编码“管理员 / admin@example.com”等 |
| `app/src/pages/Settings.tsx` | 账户设置：修改密码（当前/新/确认）、安全设置、通知设置、偏好设置、保存/重置；本地状态与模拟保存 |
| `app/src/layouts/DashboardLayout.tsx` | 一级菜单含“工作台”固定显示；用户区硬编码；退出登录跳 `/login` |
| `app/docs/01-工作台.md` | 工作台页面布局、数据卡片、趋势图、排行榜、告警、资源用量设计（V1 基线） |
| `app/src/services/dashboard.ts`、`mock/dashboard.ts` | 工作台数据服务（Mock 实现） |

---

## 2. 架构设计

### 2.1 前端组件与数据流

```
App.tsx
  └─ AuthProvider（全局认证上下文）
       └─ AuthGuard（仅登录：/、/profile、/settings）
            └─ DashboardLayout（侧边栏菜单：工作台仅登录始终显示；用户区读取 useAuth）
                 ├─ Dashboard（/）── dashboardService ── Mock/本地数据（TrendData/AgentRanking/Alert/ResourceUsage）
                 ├─ Profile（/profile）── useAuth().user（用户名/邮箱）＋ 本地资料状态
                 └─ Settings（/settings）── 本地设置状态与前端校验
```

| 文件/位置 | 职责 | V2 变更 |
|-----------|------|---------|
| `app/src/App.tsx` | `/`、`/profile`、`/settings` 路由声明 | 由前端权限控制模块统一包裹 `AuthGuard`（不传 `requiredPermission`，仅登录） |
| `app/src/layouts/DashboardLayout.tsx` | 侧边栏“工作台”菜单（仅登录始终显示）；用户区 | 由前端权限控制模块实现菜单过滤与用户区真实信息 |
| `app/src/pages/Dashboard.tsx` | 工作台数据展示 | 无业务变更；加载/错误状态沿用/优化（仅展示） |
| `app/src/pages/Profile.tsx` | 个人资料展示/编辑 | 用户名/邮箱优先读取 `useAuth().user`；其余本地字段保持 |
| `app/src/pages/Settings.tsx` | 个人设置 | 无变更（本地交互） |
| `app/src/services/dashboard.ts`、`mock/dashboard.ts` | 工作台数据服务 | 无变更 |
| `docs/design/prototypes/dashboard/dashboard.html` | 静态原型 | 新建（实施阶段） |

### 2.2 权限边界与接口契约

- **无后端接口**：本模块不新增任何 `/api/v1/**` 路由；不修改 `src/modules/`。
- **依赖的既有接口**：`GET /api/v1/auth/me`（仅登录）由 `AuthContext` 在进入应用时调用，用于用户信息展示。
- **页面访问规则**：

| 路由 | `AuthGuard` 配置 | 未登录 | 已登录无任何业务权限 |
|------|------------------|--------|---------------------|
| `/` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染工作台 |
| `/profile` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染个人资料 |
| `/settings` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染账户设置 |

- **数据来源说明**：统计卡片/趋势/排行/告警/资源用量为前端展示数据（Mock/本地），不构成权限控制的依据；个人资料页展示的 `username`/`email` 以 `useAuth().user` 为准（若为空则显示占位，不报错）。

### 2.3 UI 交互与状态约定

- 加载态：`AuthGuard` 校验 `/auth/me` 期间整页加载态，不渲染工作台内容（由前端权限控制模块实现）。
- 页面内加载态：工作台 `dashboardService` 加载中显示骨架/加载指示；失败显示错误提示（不空白）。
- 个人资料：进入编辑态后保存/取消；保存为本地模拟，成功提示“保存成功”（沿用现有实现）；头像上传使用 `FileReader` 本地预览。
- 个人设置：修改密码校验（当前密码必填、新密码至少 8 位、两次一致），成功提示；通知/安全/偏好开关保存为本地模拟（沿用现有实现）。
- 所有按钮均为登录后可用，不新增 `Permission` 包裹；与权限控制无关。

---

## 3. UI 设计（页面设计）

### 3.1 页面清单与原型

| 页面 | 路由 | 原型文件 | 说明 |
|------|------|---------|------|
| 工作台 | `/` | `docs/design/prototypes/dashboard/dashboard.html` | 统计卡片 + 趋势图 + 排行榜 + 告警 + 资源用量 |
| 个人资料 | `/profile` | 同上（原型内 Tab/区块切换） | 资料展示与编辑态 |
| 个人设置 | `/settings` | 同上（原型内 Tab/区块切换） | 修改密码/安全/通知/偏好 |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v1_dashboard.html` 视觉基线。
- **原型内容**：
  - 工作台：顶部时间范围切换（今日/7天，占位）、4 张统计卡片、调用量趋势图与 Token 消耗趋势图（可用 CSS/SVG 静态图示）、Agent 排行榜、最近告警列表、资源用量进度条；加载态与空/错误状态。
  - 个人资料：头像 + 基本信息卡片、编辑/保存/取消按钮、账户统计、最近活动。
  - 个人设置：修改密码表单、安全设置开关、通知设置开关、偏好设置（语言/主题/时区）、保存/重置按钮。
  - 权限说明条（原型演示）：工作台/个人资料/个人设置仅登录可见；任意已登录角色（如仅 `agent:list`）均可访问。
- **交互**：时间范围切换（静态示例数据切换）、资料编辑态切换与模拟保存提示、密码校验提示、设置开关切换与模拟保存提示、Tab 切换；不发起网络请求。

### 3.3 工作台布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 工作台                                       今日 | 7天       │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 今日调用量     │ Token消耗     │ 费用估算      │ 活跃Agent       │
│ 12,847       │ 2.3M         │ ¥1,234       │ 8/12            │
│ ↑12.5%       │ ↑8.3%        │ ↑5.2%        │ ↓1              │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ 调用量趋势图 (7天)          │ │ Token消耗趋势图            │ │
│ │ [折线图]                    │ │ [折线图]                   │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ Agent排行榜                 │ │ 最近告警                   │ │
│ │ 1. 智能客服 12,847次        │ │ ⚠ 邮件Agent错误率高        │ │
│ │ 2. 代码审查 8,234次         │ │ ⚠ Token配额即将用完        │ │
│ │ 3. 数据分析 5,632次         │ │ ✅ RAG索引完成             │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 资源用量                                                   │ │
│ │ Token配额 ████████░░ 78% (780K / 1M)                      │ │
│ │ 存储空间  ██████░░░░ 62% (6.2GB / 10GB)                   │ │
│ │ 并发数    ████░░░░░░ 40% (40 / 100)                       │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 个人资料页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 个人资料                                                       │
│ 管理您的个人信息和偏好设置                                      │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ [头像] 用户名（来自 /auth/me）                             │ │
│ │        邮箱（来自 /auth/me）                               │ │
│ │        [更换头像] 或 [编辑资料] / [保存] [取消]            │ │
│ └──────────────────────────────────────────────────────────┘ │
│ ┌────────────────────────────┐ ┌────────────────────────────┐ │
│ │ 基本信息                    │ │ 账户统计                    │ │
│ │ 姓名/邮箱/电话/部门/职位/位置│ │ 创建天数/登录次数/收藏数…    │ │
│ │ 个人简介                    │ │ 最近活动                   │ │
│ └────────────────────────────┘ └────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.5 个人设置页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 账户设置                                                       │
│ 管理您的账户安全、通知和偏好设置                                 │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 修改密码：当前密码 / 新密码（至少8位） / 确认新密码  [修改密码]│ │
│ ├──────────────────────────────────────────────────────────┤ │
│ │ 安全设置：两步验证 [开关]  会话超时 [30 分钟]               │ │
│ ├──────────────────────────────────────────────────────────┤ │
│ │ 通知设置：邮件通知/推送/Agent告警/系统更新/周报 [开关]       │ │
│ ├──────────────────────────────────────────────────────────┤ │
│ │ 偏好设置：语言 [中文▼] 主题 [浅色▼] 时区 [Asia/Shanghai▼]   │ │
│ │                                    [重置为默认] [保存设置] │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与数据项说明

| 区域 | 数据/字段 | 说明（来源/交互） |
|------|----------|------------------|
| 工作台统计卡片 | 今日调用量、Token 消耗、费用估算、活跃 Agent | Mock/展示数据（`dashboardService`）；趋势箭头按涨跌显示 |
| 工作台图表 | 调用量趋势、Token 消耗趋势 | 静态/模拟 7 天数据（原型可用 SVG 折线示意） |
| Agent 排行榜 | 排名、Agent 名称、调用量、成功率、平均延迟 | Mock 数据 Top 5 |
| 最近告警 | 时间、级别（info/warning/error/critical）、内容、状态 | Mock 数据；颜色按级别 |
| 资源用量 | Token 配额、存储空间、并发数等 | 进度条百分比与已用/总量 |
| 个人资料头部 | 头像、用户名、邮箱 | 用户名/邮箱来自 `useAuth().user`（否则沿用占位） |
| 个人资料表单 | 姓名、邮箱、电话、部门、职位、位置、简介 | 本地状态；编辑/保存/取消 |
| 账户统计/最近活动 | 创建天数、登录次数、活动列表 | 本地展示数据 |
| 修改密码 | 当前密码、新密码、确认新密码 | 前端校验：必填、新密码 ≥8 位、两次一致；本地模拟提示 |
| 安全设置 | 两步验证开关、会话超时选择 | 本地开关/选择（展示） |
| 通知设置 | 邮件通知、推送、Agent 告警、系统更新、周报 | 本地开关 |
| 偏好设置 | 语言、主题、时区；重置为默认、保存设置 | 本地状态与模拟保存提示 |

### 3.7 页面状态

| 状态 | 表现 |
|------|------|
| 认证加载中 | 整页加载态（由 `AuthGuard` 控制，不渲染工作台内容） |
| 工作台数据加载中 | 卡片/图表骨架或加载指示 |
| 工作台数据为空/失败 | 卡片显示占位 0/—；错误提示（不空白） |
| 个人资料编辑态 | 输入框可编辑，显示保存/取消；保存成功提示/失败提示 |
| 设置保存 | 按钮“保存中...”禁用；成功提示“设置已保存” |
| 未登录 | 跳转 `/login`，登录后回跳当前页面 |

---

## 4. 数据库设计

### 4.1 概念模型（类图）

> 本模块**无独立数据库表**；以下为前端展示领域模型（Mock/视图对象），用于明确数据结构与展示关系。

```mermaid
classDiagram
    class DashboardStats {
        +int todayCalls
        +int tokenUsage
        +float cost
        +int activeAgents
        +int totalAgents
        +float todayCallsTrend
        +float tokenUsageTrend
        +float costTrend
    }
    class TrendData {
        +string date
        +int calls
        +int inputTokens
        +int outputTokens
        +float cost
    }
    class AgentRanking {
        +string agentId
        +string agentName
        +int calls
        +float successRate
        +float avgLatency
    }
    class AlertItem {
        +string id
        +string level
        +string message
        +datetime time
        +string status
    }
    class ResourceUsage {
        +string name
        +number used
        +number total
        +float percentage
    }
    class User {
        +int id
        +string username
        +string email
    }
    class UserProfileView {
        +string username
        +string email
        +string phone
        +string department
        +string position
        +string location
        +string bio
        +string avatar
    }
    class UserSettingsView {
        +bool emailNotifications
        +bool pushNotifications
        +bool agentAlerts
        +bool systemUpdates
        +bool weeklyReport
        +bool twoFactorAuth
        +string sessionTimeout
        +string language
        +string theme
        +string timezone
    }

    DashboardStats "1" --> "*" TrendData : 趋势
    DashboardStats "1" --> "*" AgentRanking : 排行
    DashboardStats "1" --> "*" AlertItem : 最近告警
    DashboardStats "1" --> "*" ResourceUsage : 资源用量
    UserProfileView ..> User : 用户名/邮箱来自 /auth/me
```

### 4.2 物理模型（ER 模型）

> 本模块**无物理表、无 DDL 变更、无 Alembic 迁移**。逻辑上仅只读依赖既有 `users` 表的用户名/邮箱（通过 `/auth/me` 获取，不直接访问数据库）；工作台数据为前端 Mock/视图数据。

```mermaid
erDiagram
    USERS {
        bigint id PK "用户ID（既有表，只读）"
        varchar(50) username "用户名"
        varchar(100) email "邮箱"
        boolean is_active "是否启用"
    }
    DASHBOARD_VIEW {
        string today_calls "今日调用量（视图字段，非数据库表）"
        string token_usage "Token 消耗（视图字段）"
        string cost "费用估算（视图字段）"
        string active_agents "活跃 Agent（视图字段）"
        string trends "趋势数据（视图字段）"
        string alerts "最近告警（视图字段）"
        string resources "资源用量（视图字段）"
    }
    USER_PROFILE_VIEW {
        string username "用户名（来自 /auth/me）"
        string email "邮箱（来自 /auth/me）"
        string phone "电话（本地字段）"
        string department "部门（本地字段）"
        string position "职位（本地字段）"
    }

    USERS ||--|| USER_PROFILE_VIEW : "只读展示映射"
    USERS ||--o{ DASHBOARD_VIEW : "登录上下文（逻辑关联）"
```

### 4.3 数据字典（展示字段，非持久化）

| 视图对象 | 字段 | 类型 | 数据来源 |
|---------|------|------|---------|
| `DashboardStats` | `todayCalls`、`tokenUsage`、`cost`、`activeAgents`、`totalAgents`、涨跌趋势 | number | `dashboardService`（Mock/本地） |
| `TrendData` | `date`、`calls`、`inputTokens`、`outputTokens`、`cost` | string/number | Mock 数据 |
| `AgentRanking` | `agentId`、`agentName`、`calls`、`successRate`、`avgLatency` | string/number | Mock 数据 |
| `AlertItem` | `id`、`level`、`message`、`time`、`status` | string/datetime | Mock 数据 |
| `ResourceUsage` | `name`、`used`、`total`、`percentage` | string/number | Mock 数据 |
| `UserProfileView` | `username`、`email` | string | `GET /auth/me`（经 `AuthContext`） |
| `UserProfileView` | `phone`、`department`、`position`、`location`、`bio`、`avatar` | string | 前端本地状态（V1 既有） |
| `UserSettingsView` | 通知/安全/偏好字段 | bool/string | 前端本地状态（V1 既有） |

### 4.4 V2 数据库变更说明

- **无数据库变更**：不新增表、不修改现有表、不需要迁移脚本。
- 本模块仅消费认证上下文中的 `users` 只读信息（用户名/邮箱）；其余展示数据为前端 Mock/本地状态。

---

## 5. 实施计划（任务拆分）

### Task 1: 路由权限边界接入与用户信息联动

**Files:**
- Read/Verify: `app/src/App.tsx`、`app/src/components/AuthGuard.tsx`、`app/src/layouts/DashboardLayout.tsx`、`app/src/contexts/AuthContext.tsx`（由前端权限控制模块提供）
- Modify: `app/src/pages/Profile.tsx`（可选接入 `useAuth().user` 显示用户名/邮箱）

**Interfaces:**
- Consumes: `AuthGuard`（不传 `requiredPermission`）、`useAuth()`、`hasPermission`（菜单过滤）
- Produces: 工作台/个人资料/个人设置仅登录可访问；工作台菜单始终可见；个人资料展示当前用户信息

- [ ] **Step 1:** 确认 `App.tsx` 中 `/`、`/profile`、`/settings` 三条路由由 `AuthGuard` 包裹且**未传** `requiredPermission`（仅登录）；确认 `/403` 的“返回首页”指向 `/`。
- [ ] **Step 2:** 确认 `DashboardLayout.tsx` 中“工作台”菜单项无权限码限制（仅登录），在任意已登录视角下均显示；`/profile`、`/settings` 仍通过用户区下拉进入。
- [ ] **Step 3:** 在 `Profile.tsx` 中优先使用 `useAuth().user` 的 `username`/`email` 展示当前用户（为空时显示占位，不报错）；其余本地字段与编辑逻辑保持不变；不新增后端请求。
- [ ] **Step 4:** 手工验证（真实后端 + Mock）：
  - 未登录访问 `/`、`/profile`、`/settings` → 跳 `/login`，登录后回跳；
  - `admin`、`operator`、仅 `agent:list`、无任何业务权限的已登录用户均可访问三页；
  - 侧边栏始终显示“工作台”；个人资料显示当前登录用户名/邮箱；
  - 页面无 403 提示、无新增后端请求失败。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 工作台/个人资料/个人设置静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/dashboard/dashboard.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v1_dashboard.html`、`app/docs/01-工作台.md`、`app/src/pages/Dashboard.tsx`、`Profile.tsx`、`Settings.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: 工作台 + 个人资料 + 个人设置静态 HTML+CSS+JS 原型

- [ ] **Step 1:** 按 3.3 线框制作工作台：统计卡片、趋势图（SVG/CSS 静态示意）、Agent 排行榜、最近告警、资源用量；覆盖加载/空/错误状态。
- [ ] **Step 2:** 按 3.4/3.5 线框制作个人资料与个人设置区块（可通过 Tab 或页面锚点切换），包含编辑态、保存提示、密码校验提示、设置开关/下拉与模拟保存。
- [ ] **Step 3:** 原生 JavaScript 实现时间范围切换（示例数据）、资料编辑态切换、表单校验提示、设置保存提示；不发起网络请求。
- [ ] **Step 4:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 数据项表逐项核对。
- [ ] **Step 5:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 工作台模块验收与回归

**Files:**
- Test: 运行 `cd app && npm run lint`、`cd app && npm run build`；手工验收

**Interfaces:**
- Consumes: Task 1～2 产物、前端权限控制模块 Task 4/5
- Produces: AC-14、AC-15、AC-23（工作台部分）验收记录

- [ ] **Step 1:** 逐项验证 AC-14（未登录跳转/回跳）、AC-15（侧边栏显示当前用户）、AC-23（Mock 模式正常打开）。
- [ ] **Step 2:** 使用 `operator`/仅 `agent:list`/无业务权限账号验证工作台/个人资料/个人设置均可访问，不被路由守卫误拦。
- [ ] **Step 3:** 记录验收结果与遗留问题；按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-14 | 未登录访问 `/`、`/profile`、`/settings` | 跳转 `/login`；登录后回跳原页面 | Task 1 |
| AC-15 | 登录成功 | 工作台可进入；侧边栏显示当前用户信息；个人资料显示当前用户 | Task 1 |
| AC-16 | 刷新页面 | 认证校验期间显示加载态，不闪现受保护内容 | Task 1（依赖前端权限控制模块） |
| AC-23 | Mock 模式 | 以 Mock 超管正常进入工作台/个人资料/个人设置 | Task 1/3 |
| PRD 3.3 | 权限边界 | `/`、`/profile`、`/settings` 仅登录可访问，不绑定权限码；任意已登录角色可访问 | Task 1 |

补充验收：
- 侧边栏“工作台”在任意已登录视角下显示。
- 不新增后端接口与数据表；无数据库迁移。
- 原型覆盖三页及加载/空/错误状态，可离线打开且无控制台错误。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| DASH-R-01 | 工作台/个人资料/个人设置数据均为前端 Mock/本地状态，无后端持久化 | 刷新后编辑内容丢失；统计为演示数据 | 按 PRD 非目标执行，V2 不新增后端；在原型/验收说明中注明为演示数据 |
| DASH-R-02 | **已确认基线事实**：`app/.env.local` 当前 `VITE_USE_MOCK=false`；`dashboardService` 在该模式下切到 `api/*`，会调用后端不存在的 `/dashboard/*` 接口 | 真实后端模式下工作台数据加载失败 | Task 1 处理：工作台固定使用 Mock 服务（或对缺失接口展示明确错误/占位而非空白），不新增后端接口；验收覆盖真实后端模式（`VITE_USE_MOCK=false`）下工作台可展示演示数据或清晰错误提示 |
| DASH-R-03 | 个人资料页原硬编码“管理员/admin@example.com” | 与其他账号显示不一致 | Task 1 接入 `useAuth().user` 展示真实用户名/邮箱；其余本地字段保持 V1 |
| DASH-R-04 | “账户设置”修改密码为本地模拟，不调用真实改密接口 | 用户可能误以为密码已改 | 保持 V1 提示；V2 不新增后端；文档中说明为演示功能 |
| DASH-R-05 | 若评审将“系统管理”扩展页也纳入菜单隐藏（与 PRD 7.5 差异） | 工作台仍不受影响 | 本模块仅依赖“工作台”菜单仅登录显示；不受影响 |
| DASH-R-06 | 工作台统计卡片/图表在原型中使用静态示意 | 与真实组件（后续可能引入 Recharts）存在视觉差异 | 原型仅表达布局与信息层级；实现以现有 React 页面为准 |
