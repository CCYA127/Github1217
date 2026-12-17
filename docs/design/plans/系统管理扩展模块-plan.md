# 系统管理扩展模块（API 密钥 / 审计日志 / 告警规则 / 系统配置）— 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 系统管理扩展模块的权限边界确认与页面设计：`/system/api-keys`（API 密钥）、`/system/audit`（审计日志）、`/system/alerts`（告警规则）、`/system/settings`（系统配置）为“仅登录即可访问”，不绑定权限码、不新增后端接口与数据表；接入 V2 路由守卫与菜单（已登录可见）；产出四页静态原型。

**Architecture:** 纯前端模块，继续使用 `app/src/pages/system/ApiKeys.tsx`、`Audit.tsx`、`Alerts.tsx`、`Settings.tsx` 与既有 `systemService` Mock 实现；V2 仅接入 `AuthGuard`（仅登录）与菜单过滤（四个子项权限为仅登录）；不新增后端模块、不新增业务表、不修改 V1 业务逻辑。注意：用户管理/角色管理/权限管理属于 RBAC 模块，各自有独立计划书并受权限码保护，不在本计划书范围内。

**Tech Stack:** React 19、TypeScript 5.9（`strict`）、Vite 7、React Router v7、Shadcn UI、Tailwind CSS v4、Lucide React；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 3.2、3.3、7.4、7.5、7.6、10.2 章（R-05：仅前端 Mock 模块本期不做权限码）；总体约定见 `docs/design/plans/总体架构-plan.md`；前端权限框架见 `docs/design/plans/前端权限控制模块-plan.md`；模块基线 `app/docs/09-系统管理.md`。

---

## Global Constraints

- **权限边界**：按 PRD 3.3 与 7.4，`/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` 仅需登录（`AuthGuard` 不传 `requiredPermission`），不绑定任何权限码；无后端模块，后端无对应接口。
- **菜单**：按 PRD 7.5，系统管理下的 API 密钥 / 审计日志 / 告警规则 / 系统配置为“仅登录”可见；系统管理分组的显隐遵循“至少一个子项对当前用户可见才显示”规则（由前端权限控制模块实现）；用户管理/角色管理/权限管理三个子项仍按 `user:list`/`role:list`/`permission:list` 过滤。
- **不新增后端与表结构**：不新增 API、不新增数据库表、无需 Alembic 迁移；四页数据继续使用前端 Mock/本地状态（PRD 非目标明确不在 V2 为这些模块新增后端）。
- **按钮权限**：PRD 7.6 未对本模块列出权限码控制点；页面内“创建 API Key / 禁用 / 删除 / 导出 / 创建告警规则 / 保存配置”等操作均为登录后可用（`undefined` 权限），不新增前端权限判断。
- **认证上下文**：未登录访问 → `/login` 并记录来源；`/auth/me` 401 → 清登录态跳 `/login`（由前端权限控制模块处理）。
- **错误与提示**：导出/保存/创建等为本地模拟操作，保持 V1 提示语义；不新增后端请求。
- **设计规范**：沿用总体架构 3.2 设计变量，布局与 V1 保持一致；仅 PC（最小推荐 1280×720）。
- **Mock 模式**：Mock 超管身份正常访问四页（AC-23）。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **仅登录边界**：任意已登录用户（包括 `operator`、仅 `agent:list`、无业务权限用户）可访问四条扩展路由，不被 `/403` 拦截；未登录访问被 `AuthGuard` 重定向 `/login` 且登录后回跳（AC-14）。
2. **与 RBAC 系统管理子项区分**：同一“系统管理”分组下，`/system/users`（`user:list`）、`/system/roles`（`role:list`）、`/system/permissions`（`permission:list`）仍受权限保护；扩展四页仅登录可见。`operator` 登录时“系统管理”分组仍显示（因为四个扩展子项可见），但用户/角色/权限子项隐藏；直接访问 `/system/users` 进入 `/403`（AC-17 结合解读）。
3. **菜单可见性**：已登录用户侧边栏系统管理子菜单显示 API 密钥/审计日志/告警规则/系统配置；不误加 `user:list` 等权限码。
4. **不新增后端依赖**：真实后端模式下四页仍使用 Mock/本地数据正常展示，不因 API 模式切换出现 404/401；不新增 `/api/v1/system/*` 路由。
5. **页面数据完整性**：API 密钥（统计卡片、列表、状态筛选、创建/禁用/删除/查看操作）、审计日志（统计卡片、搜索/操作类型/模块筛选、表格、导出、操作统计）、告警规则（活跃告警/告警规则/历史记录 Tab、统计卡片、确认/解决/静默操作）、系统配置（基本设置/模型配置/邮件配置 Tab、保存）与 `app/docs/09-系统管理.md` 一致。
6. **操作无权限码**：四页所有操作按钮受登录态保护但不新增 `Permission` 控制；不隐藏登录后应可见的操作。
7. **原型完整性**：原型覆盖四页及加载/空/错误状态；与其它模块原型共享设计变量，可离线打开。
8. **Mock 模式**：`VITE_USE_MOCK=true` 下四页正常打开（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 页面 | 路由 | 权限 | 核心内容 |
|------|------|------|---------|
| API 密钥 | `/system/api-keys` | 仅登录 | 统计卡片（Key 总数/活跃 Key/总调用量/即将过期）、状态筛选、API Key 列表、创建/禁用/删除/查看操作、使用说明 |
| 审计日志 | `/system/audit` | 仅登录 | 统计卡片（今日操作/总记录数/活跃用户/删除操作）、搜索（用户或操作详情）/操作类型/模块筛选、日志表格、导出、操作统计 |
| 告警规则 | `/system/alerts` | 仅登录 | 统计卡片（活跃告警/已确认/已解决/告警总数）、Tab（活跃告警/告警规则/历史记录）、确认/解决/静默操作、规则列表 |
| 系统配置 | `/system/settings` | 仅登录 | Tab（基本设置/模型配置/邮件配置）、系统名称/描述/默认语言、默认模型/Temperature/Max Tokens、SMTP 配置、保存 |

> 注：用户管理、角色管理、权限管理属于 RBAC 管理模块，分别见 `用户模块-plan.md`、`角色模块-plan.md`、`权限模块-plan.md`，不在本计划书范围。

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 四条路由的“仅登录”权限边界接入与验证 | 上述页面后端 API、数据库表、真实数据存储 |
| 四个子菜单仅登录可见（菜单过滤由前端权限控制模块实现） | API Key 真实鉴权/限流、审计日志真实采集、告警规则真实检测、系统配置真实生效 |
| 四页静态原型与验收 | 用户/角色/权限管理页面（见对应模块计划书） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `app/src/App.tsx` | `/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` 位于 `DashboardLayout` 下，由 `AuthGuard` 包裹（当前仅检查 token） |
| `app/src/pages/system/ApiKeys.tsx` | 标题“API Key管理”；统计卡片（Key总数/活跃Key/总调用量/即将过期）；状态筛选；列表操作按钮；使用说明卡片；Mock/本地数据 |
| `app/src/pages/system/Audit.tsx` | 标题“审计日志”；统计卡片（今日操作/总记录数/活跃用户/删除操作）；搜索框（用户或操作详情）、操作类型/模块筛选；日志表格；导出按钮；操作统计卡片 |
| `app/src/pages/system/Alerts.tsx` | 标题“告警管理”；统计卡片（活跃告警/已确认/已解决/告警总数）；Tab（活跃告警/告警规则/历史记录）；活跃告警确认/解决/静默按钮；告警规则列表；历史告警 |
| `app/src/pages/system/Settings.tsx` | 标题“系统配置”；Tab（基本设置/模型配置/邮件配置）；系统名称/描述/默认语言、默认模型/Temperature/Max Tokens、SMTP 服务器/端口/发件人邮箱；保存按钮 |
| `app/src/services/mock/system.ts`、`services/types/system.ts` | Mock 数据与类型（ApiKey/AuditLog/AlertRule/ActiveAlert/SystemSettings） |
| `app/docs/09-系统管理.md` | 系统管理各页面布局与数据结构 V1 基线 |

---

## 2. 架构设计

### 2.1 前端组件与数据流

```
App.tsx
  └─ AuthProvider
       └─ AuthGuard（仅登录：/system/api-keys、/system/audit、/system/alerts、/system/settings）
            └─ DashboardLayout（系统管理子菜单按权限过滤：扩展四页仅登录可见）
                 ├─ SystemApiKeys（/system/api-keys）── Mock/本地数据
                 ├─ SystemAudit（/system/audit）── Mock/本地数据
                 ├─ SystemAlerts（/system/alerts）── Mock/本地数据
                 └─ SystemSettings（/system/settings）── 本地状态
```

| 文件/位置 | 变更 | 说明 |
|-----------|------|------|
| `app/src/App.tsx` | 由前端权限控制模块统一包裹 `AuthGuard`（不传 `requiredPermission`，仅登录） | 不改路径 |
| `app/src/layouts/DashboardLayout.tsx` | 系统管理子菜单：用户/角色/权限按 `user:list`/`role:list`/`permission:list` 过滤；API 密钥/审计日志/告警规则/系统配置仅登录可见 | 由前端权限控制模块实现 |
| `app/src/pages/system/ApiKeys.tsx`、`Audit.tsx`、`Alerts.tsx`、`Settings.tsx` | 无业务结构变更；保持 Mock/本地数据与 V1 交互；错误/空状态友好提示 | 不新增权限码 |
| `app/src/services/mock/system.ts`、`services/types/system.ts` | 无变更 | Mock 数据与类型 |
| `docs/design/prototypes/system/extension.html` | 新建（实施阶段） | 静态原型 |

### 2.2 权限边界与接口契约

- **无新增后端接口**：不新增 `/api/v1/system/**` 路由；不修改后端模块。
- **依赖的既有接口**：`GET /api/v1/auth/me`（仅登录）由 `AuthContext` 在进入应用时调用。
- **页面访问规则**：

| 路由 | `AuthGuard` 配置 | 未登录 | 已登录任意角色 |
|------|------------------|--------|----------------|
| `/system/api-keys` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染 API Key 管理 |
| `/system/audit` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染审计日志 |
| `/system/alerts` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染告警管理 |
| `/system/settings` | 仅登录（无 `requiredPermission`） | 跳 `/login` 并记录来源 | 正常渲染系统配置 |

- **菜单可见性**：系统管理分组下 4 个扩展子项对所有已登录用户可见；`operator` 等无系统管理权限的角色仅能看到这 4 个扩展子项，看不到用户/角色/权限管理。
- **数据来源说明**：四页数据为前端 Mock/本地状态（V1 既有），不依赖后端权限数据；不参与 RBAC 权限码校验。

---

## 3. UI 设计（页面设计）

### 3.1 页面清单与原型

| 页面 | 路由 | 原型文件 |
|------|------|---------|
| API 密钥 | `/system/api-keys` | `docs/design/prototypes/system/extension.html` |
| 审计日志 | `/system/audit` | 同上（原型内 Tab/导航切换） |
| 告警规则 | `/system/alerts` | 同上（原型内 Tab/导航切换） |
| 系统配置 | `/system/settings` | 同上（原型内 Tab/导航切换） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v9_system.html` 视觉基线。
- **原型内容**：四页各自的标题、统计卡片、筛选/搜索、表格/卡片、Tab、弹窗、导出/保存按钮、加载/空/错误状态；顶部视角说明条（本模块四页仅登录可见；用户/角色/权限管理仍受权限码保护）。
- **交互**：内联 Mock 数据；搜索/筛选（前端过滤）、Tab 切换、创建 API Key/告警规则弹窗（表单校验 + 模拟提交）、状态切换、导出模拟提示、配置保存模拟提示；不发起网络请求。

### 3.3 API 密钥页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ API Key管理                                   [ + 创建API Key ] │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ Key总数       │ 活跃Key       │ 总调用量      │ 即将过期         │
│ 12           │ 9            │ 45,678       │ 2               │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ [状态筛选 ▼]                                                   │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称       Key            权限    状态   调用量  过期时间 操作  │ │
│ │ 生产环境    sk-xxx...xxx  全部    [活跃] 45,678 永不过期 查看 禁用 删除│ │
│ │ 测试环境    sk-yyy...yyy  只读    [活跃] 1,234  2026-12-31 …│ │
│ │ 旧Key      sk-aaa...aaa  全部    [已禁用] 0     -        …│ │
│ └──────────────────────────────────────────────────────────┘ │
│ 使用说明卡片                                                    │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 审计日志页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 审计日志                                         [ 导出 ]     │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 今日操作      │ 总记录数      │ 活跃用户      │ 删除操作         │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ [🔍 搜索用户或操作详情...] [操作类型 ▼] [模块 ▼]                │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 时间       用户    操作   模块     详情                     │ │
│ │ 14:32:15  admin  创建   Agent   创建智能客服               │ │
│ │ 14:30:22  张三   编辑   Prompt  修改客服模板               │ │
│ │ 14:15:00  张三   上传   知识库  上传3个文档                │ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 分页                                                          │
│ 操作统计卡片                                                   │
└──────────────────────────────────────────────────────────────┘
```

### 3.5 告警规则页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 告警管理                                    [ + 创建告警规则 ] │
├──────────────┬──────────────┬──────────────┬─────────────────┤
│ 活跃告警      │ 已确认        │ 已解决        │ 告警总数         │
├──────────────┴──────────────┴──────────────┴─────────────────┤
│ [活跃告警] [告警规则] [历史记录]                                │
│ 活跃告警 Tab：                                                 │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ ⚠ 邮件处理Agent错误率超过10%  触发:14:32 持续:2h [处理][静默]│ │
│ │ ⚠ Token月度配额已使用78%      触发:12:00 持续:5h [处理][静默]│ │
│ └──────────────────────────────────────────────────────────┘ │
│ 告警规则 Tab：规则名称/条件/通知方式/状态/操作                    │
│ 历史记录 Tab：历史告警列表                                       │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 系统配置页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 系统配置                                       [ 保存配置 ]    │
│ [基本设置] [模型配置] [邮件配置]                                │
│ 基本设置 Tab：                                                 │
│  系统名称: [辰光Agent平台]  系统描述: [________________]       │
│  默认语言: [中文 ▼]                                            │
│ 模型配置 Tab：                                                 │
│  默认模型: [GPT-4 ▼]  默认Temperature: [0.7]  Max Tokens: [4096]│
│ 邮件配置 Tab：                                                 │
│  SMTP服务器: [smtp.example.com]  SMTP端口: [587]               │
│  发件人邮箱: [noreply@example.com]                             │
└──────────────────────────────────────────────────────────────┘
```

### 3.7 页面元素与数据项说明

**API 密钥页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/按钮 | “API Key管理”；“创建API Key”按钮（弹窗：名称、权限范围、限制 Agent、速率限制、过期时间；本地模拟创建） |
| 统计卡片 | Key 总数、活跃 Key、总调用量、即将过期 |
| 筛选 | 状态下拉（全部/活跃/已禁用/已过期） |
| 表格列 | 名称、Key（脱敏显示 `sk-xxx...xxx`）、权限、状态、调用量、过期时间、操作（查看/禁用/删除） |
| 使用说明 | 说明卡片（保留 V1 内容） |
| 状态 | 加载/空/错误提示；创建/禁用/删除为本地模拟 |

**审计日志页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/导出 | “审计日志”；“导出”按钮（本地模拟提示） |
| 统计卡片 | 今日操作、总记录数、活跃用户、删除操作 |
| 筛选 | 搜索框（用户或操作详情）、操作类型下拉（create/update/delete/publish/login/logout/config/upload 等）、模块下拉（agent/model/prompt/knowledge/tool/system/user 等） |
| 表格列 | 时间、用户、操作、模块、详情（可含目标对象/名称、IP 等扩展列，沿用现有页面） |
| 分页 | 既有分页 |
| 操作统计 | 操作统计卡片/图表（保留 V1 内容） |
| 状态 | 加载/空/错误提示 |

**告警规则页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/按钮 | “告警管理”；“创建告警规则”按钮（规则名称、条件、阈值、持续时间、通知方式；本地模拟） |
| 统计卡片 | 活跃告警、已确认、已解决、告警总数 |
| Tab | 活跃告警 / 告警规则 / 历史记录 |
| 活跃告警 | 告警标题、级别、触发时间、持续时间、状态；操作“处理/确认”“静默/解决”（本地状态更新） |
| 告警规则 | 规则名称、条件、通知方式、状态、操作（编辑/启停，沿用现有页面） |
| 历史记录 | 历史告警列表 |
| 状态 | 加载/空/错误提示 |

**系统配置页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/保存 | “系统配置”；“保存配置”按钮（保存中禁用；本地模拟成功提示） |
| Tab | 基本设置 / 模型配置 / 邮件配置 |
| 基本设置 | 系统名称、系统描述、默认语言 |
| 模型配置 | 默认模型、默认 Temperature、默认 Max Tokens |
| 邮件配置 | SMTP 服务器、SMTP 端口、发件人邮箱 |
| 状态 | 加载/错误提示；表单校验（沿用现有） |

### 3.8 页面状态

| 状态 | 表现 |
|------|------|
| 认证加载中 | 整页加载态（由 `AuthGuard` 控制） |
| 数据加载中 | 卡片/表格骨架或加载指示 |
| 空数据 | 表格“暂无数据”/卡片 0 |
| 加载失败 | 错误提示（不空白） |
| 创建/保存/导出 | 本地模拟成功提示；不发起网络请求 |
| 未登录 | 跳转 `/login`，登录后回跳当前页面 |

---

## 4. 数据库设计

### 4.1 概念模型（类图）

> 本模块**无独立数据库表**；以下为前端展示领域模型（Mock/本地状态），对应 `app/docs/09-系统管理.md` 的数据结构。

```mermaid
classDiagram
    class ApiKey {
        +string id
        +string name
        +string key
        +string permissions
        +list~string~ allowedAgentIds
        +string status
        +int rateLimit
        +string expiresAt
        +int callCount
        +string lastUsedAt
        +string createdBy
    }
    class AuditLog {
        +string id
        +string userId
        +string username
        +string action
        +string module
        +string targetId
        +string targetName
        +string detail
        +string ipAddress
        +string userAgent
        +datetime createdAt
    }
    class AlertRule {
        +string id
        +string name
        +string description
        +AlertCondition condition
        +AlertNotification notification
        +string status
        +string createdBy
    }
    class AlertCondition {
        +string metric
        +string operator
        +number threshold
        +int duration
    }
    class AlertNotification {
        +list~string~ channels
        +list~string~ recipients
    }
    class ActiveAlert {
        +string id
        +string ruleId
        +string ruleName
        +string level
        +string message
        +datetime triggeredAt
        +string duration
        +string status
    }
    class SystemSettings {
        +string systemName
        +string systemDescription
        +string defaultLanguage
        +string defaultModel
        +number defaultTemperature
        +int defaultMaxTokens
        +string smtpServer
        +int smtpPort
        +string smtpFrom
    }

    AlertRule "1" o-- "1" AlertCondition : 条件
    AlertRule "1" o-- "1" AlertNotification : 通知
    AlertRule "1" --> "*" ActiveAlert : 触发
```

### 4.2 物理模型（ER 模型）

> 本模块**无物理表、无 DDL 变更、无 Alembic 迁移**；数据仅存在前端内存/Mock 数据中，不落库。下图仅表达逻辑展示对象与既有用户/审计主体的只读关联。

```mermaid
erDiagram
    API_KEY_VIEW {
        string id "Key ID（视图字段，非数据库表）"
        string name "名称"
        string key "脱敏 Key"
        string permissions "权限范围"
        string status "active/disabled/expired"
        int rate_limit "次/分钟"
        int call_count "调用量"
        string expires_at "过期时间"
    }
    AUDIT_LOG_VIEW {
        string id "日志ID（视图字段）"
        string user_id "用户标识（逻辑引用 users.id）"
        string username "用户名"
        string action "操作类型"
        string module "模块"
        string detail "详情"
        string ip_address "IP"
        datetime created_at "时间"
    }
    ALERT_RULE_VIEW {
        string id "规则ID（视图字段）"
        string name "规则名称"
        string condition "条件"
        string notification "通知方式"
        string status "enabled/disabled"
    }
    ACTIVE_ALERT_VIEW {
        string id "告警ID（视图字段）"
        string rule_id "规则ID"
        string level "级别"
        string message "消息"
        string status "active/acknowledged/resolved"
        datetime triggered_at "触发时间"
    }
    SYSTEM_SETTINGS_VIEW {
        string system_name "系统名称（本地字段）"
        string default_model "默认模型（逻辑引用 models.model_id）"
        number default_temperature "默认 Temperature"
        int default_max_tokens "默认 Max Tokens"
        string smtp_server "SMTP 服务器"
        int smtp_port "SMTP 端口"
        string smtp_from "发件邮箱"
    }
    USERS {
        bigint id PK "既有表，只读逻辑引用"
        varchar(50) username "用户名"
    }

    USERS ||--o{ AUDIT_LOG_VIEW : "逻辑关联 user_id"
    ALERT_RULE_VIEW ||--o{ ACTIVE_ALERT_VIEW : "触发"
```

### 4.3 数据字典（展示字段，非持久化）

| 视图对象 | 字段 | 类型 | 说明 |
|---------|------|------|------|
| `ApiKey` | `id`、`name`、`key`（脱敏）、`permissions`（all/readonly/agent_only）、`allowedAgentIds`、`status`（active/disabled/expired）、`rateLimit`、`expiresAt`、`callCount`、`lastUsedAt`、`createdBy` | string/number/datetime | API Key 管理展示与本地操作 |
| `AuditLog` | `id`、`userId`、`username`、`action`（create/update/delete/publish/login/logout/config/upload）、`module`（agent/model/prompt/knowledge/tool/system/user）、`targetId`、`targetName`、`detail`、`ipAddress`、`userAgent`、`createdAt` | string/datetime | 审计日志列表 |
| `AlertRule` | `id`、`name`、`description`、`condition{metric,operator,threshold,duration}`、`notification{channels,recipients}`、`status`（enabled/disabled）、`createdBy` | string/object | 告警规则 |
| `ActiveAlert` | `id`、`ruleId`、`ruleName`、`level`（info/warning/error/critical）、`message`、`triggeredAt`、`duration`、`status`（active/acknowledged/resolved） | string/datetime | 活跃告警/历史告警 |
| `SystemSettings` | `systemName`、`systemDescription`、`defaultLanguage`、`defaultModel`、`defaultTemperature`、`defaultMaxTokens`、`smtpServer`、`smtpPort`、`smtpFrom` | string/number | 系统配置（本地状态） |

### 4.4 V2 数据库变更说明

- **无数据库变更**：不新增表、不修改表结构、无迁移脚本。
- 扩展四页数据不落库；创建/保存/导出为前端本地模拟。

---

## 5. 实施计划（任务拆分）

### Task 1: 权限边界与菜单可见性确认

**Files:**
- Read/Verify: `app/src/App.tsx`、`app/src/components/AuthGuard.tsx`、`app/src/layouts/DashboardLayout.tsx`、`app/src/pages/system/ApiKeys.tsx`、`Audit.tsx`、`Alerts.tsx`、`Settings.tsx`
- Modify（如需要）：四页空/错误状态提示

**Interfaces:**
- Consumes: `AuthGuard`（不传 `requiredPermission`）、`usePermission`/`useAuth`（菜单过滤）
- Produces: 四页仅登录可访问；系统管理扩展四子项仅登录可见；用户/角色/权限子项受权限码保护

- [ ] **Step 1:** 确认 `App.tsx` 中四条扩展路由的 `AuthGuard` 未传 `requiredPermission`；确认用户/角色/权限路由仍分别声明 `user:list`/`role:list`/`permission:list`（由对应模块计划书/前端权限控制模块实现）。
- [ ] **Step 2:** 确认 `DashboardLayout` 系统管理子菜单配置：API 密钥/审计日志/告警规则/系统配置为仅登录可见；用户管理/角色管理/权限管理按权限码过滤；分组在至少一个子项可见时显示。
- [ ] **Step 3:** 检查四页加载/空/错误态：空数据显示“暂无数据”；页面在 `VITE_USE_MOCK=false` 模式下仍使用 Mock/本地数据且不发起不存在的后端请求（如有 API 调用失败路径，显示错误提示并记录风险）。
- [ ] **Step 4:** 手工验证：
  - 未登录访问四条路由 → `/login`，登录后回跳；
  - `admin`、`operator`、仅 `agent:list`、无业务权限的已登录用户均可访问四页；
  - `operator` 登录时“系统管理”分组可见（扩展子项可见），但用户/角色/权限管理隐藏；直接访问 `/system/users` 显示 `/403`；
  - Mock 模式正常打开（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 系统管理扩展静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/system/extension.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v9_system.html`、`app/docs/09-系统管理.md`、`app/src/pages/system/ApiKeys.tsx`、`Audit.tsx`、`Alerts.tsx`、`Settings.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.8 规范
- Produces: 四页静态 HTML+CSS+JS 原型（可通过顶部 Tab/导航切换）

- [ ] **Step 1:** 按 3.3～3.6 线框制作 API 密钥、审计日志、告警规则、系统配置四页；包含统计卡片、筛选/搜索、表格/卡片、Tab、弹窗、导出/保存按钮；覆盖加载/空/错误状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联 Mock 数据、Tab/页面切换、搜索/筛选过滤、创建 API Key/告警规则弹窗校验与模拟提交、告警状态操作、导出/保存模拟提示；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.7 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 系统管理扩展模块验收与回归

**Files:**
- Test: 运行 `cd app && npm run lint`、`cd app && npm run build`；手工验收

**Interfaces:**
- Consumes: Task 1～2 产物、前端权限控制模块 Task 4/5、用户/角色/权限模块计划书
- Produces: AC-14、AC-17（系统管理扩展子项可见/隐藏边界）、AC-23（扩展页部分）验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`、仅 `agent:list` 账号验证四条扩展路由可正常访问且不被 `/403` 拦截；系统管理子菜单显隐符合 2.2 节说明。
- [ ] **Step 2:** 验证未登录跳转/回跳（AC-14）与 Mock 模式（AC-23 部分）；验证用户/角色/权限子项仍按各自权限码显示/隐藏及路由守卫拦截。
- [ ] **Step 3:** 记录验收结果与遗留问题；按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-14 | 未登录访问四条扩展路由 | 跳转 `/login`；登录后回跳原页面 | Task 1/3 |
| AC-17 | 运营人员登录后的系统管理菜单/路由 | 扩展四子项可见可访问；用户/角色/权限管理子项隐藏；直接访问 `/system/users` 等显示 `/403` | Task 1/3 |
| AC-23 | Mock 模式 | 四条路由正常打开，既有功能可用 | Task 1/3 |
| PRD 3.3/7.4 | 权限边界 | 扩展四页仅登录可访问，不绑定权限码；任意已登录角色可访问 | Task 1/3 |
| PRD 7.5 | 菜单 | 已登录用户系统管理分组下显示扩展四子项；分组按可见子项规则显示 | Task 1 |

补充验收：
- 不新增后端接口与数据表；真实后端模式不因缺少后端模块报错。
- 四页数据展示与 `app/docs/09-系统管理.md` 一致；创建/保存/导出为本地模拟。
- 用户/角色/权限页面不受本模块影响，仍按各自权限码保护。
- 原型覆盖四页及加载/空/错误状态，可离线打开且无控制台错误。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| EXT-R-01 | 四页为纯前端 Mock/本地状态，刷新后创建/修改不持久化 | 数据不落库 | 按 PRD R-05 执行；验收说明中注明为演示数据 |
| EXT-R-02 | **已确认基线事实**：`app/.env.local` 当前 `VITE_USE_MOCK=false`；`services/system.ts` 会切换到 `apiSystemService`，但后者未实现 `getApiKeys`/`getAuditLogs`/`getSystemAlerts`/`getSettings` 等扩展页方法，真实后端模式下扩展页会停留在“加载中...”或无法加载数据 | 扩展四页在真实后端模式不可用 | Task 1 处理：扩展四页（API 密钥/审计日志/告警规则/系统配置）固定使用 Mock 服务（或对缺失方法提供明确错误/空状态提示），不新增后端接口；验收覆盖真实后端模式（`VITE_USE_MOCK=false`）下四页可展示演示数据或清晰错误提示 |
| EXT-R-03 | “系统管理”分组含 4 个仅登录子项，运营人员仍可看到系统管理分组 | 与实际“系统管理仅管理员可见”的直觉不同 | 严格按 PRD 7.5 执行（仅登录子项可见）；评审如要求隐藏扩展页需同步调整菜单表与用例（影响本计划 2.2 与前端权限控制模块 2.5） |
| EXT-R-04 | 扩展页后续实现后端时需补充权限码（如 `api_key:*`、`audit:list`、`alert:*`、`setting:update`） | 后续需扩展 | 按 PRD R-05，待后端实现时统一规划权限码并接入授权体系；V2 不预留占位 |
| EXT-R-05 | 告警/系统配置表单校验与提示沿用 V1 本地逻辑 | 非真实保存 | 原型与页面均按 Mock 设计；不新增后端调用 |
| EXT-R-06 | 与用户/角色/权限模块同处“系统管理”分组，菜单过滤实现需区分权限配置 | 误过滤可能导致扩展页不可见或 RBAC 页错误可见 | 前端权限控制模块 2.5 菜单表明确区分；Task 1 验证三种账号视角 |
