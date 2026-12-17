# Prompt 模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 Prompt 模块（CHG-02 接口授权、CHG-06 按钮权限）：为 Prompt 管理接口绑定 `prompt:list/create/update/delete/publish` 权限码；在 `/prompts`、`/prompts/create`、`/prompts/:id/edit`、`/prompts/:id/versions` 页面落地路由与按钮级权限控制（新建/编辑/删除/发布/回滚）与 403 提示。

**Architecture:** 后端沿用 `Prompt` + `PromptVersion`（`prompts.versions` 以 `lazy="selectin"` 加载）+ `PromptRepository` + `PromptService` + `prompt/api.py`，只在 API 层追加 `require_permission` 依赖，不修改 Prompt CRUD、版本发布/回滚业务逻辑与表结构。前端继续使用 `app/src/pages/prompt/List.tsx`、`Create.tsx`、`Versions.tsx` 与既有服务层，按权限隐藏写操作入口。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.3、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.3）**：
  - `GET /api/v1/prompts` → `prompt:list`
  - `GET /api/v1/prompts/{prompt_id}` → `prompt:list`
  - `GET /api/v1/prompts/{prompt_id}/versions` → `prompt:list`
  - `POST /api/v1/prompts` → `prompt:create`
  - `PUT /api/v1/prompts/{prompt_id}` → `prompt:update`
  - `DELETE /api/v1/prompts/{prompt_id}` → `prompt:delete`
  - `POST /api/v1/prompts/{prompt_id}/publish` → `prompt:publish`
  - `POST /api/v1/prompts/{prompt_id}/rollback` → `prompt:publish`
- **请求/响应结构保持 V1 不变**：`PromptCreate{name, description?, category?, tags[], content, variables[]}`、`PromptUpdate{全可选}`、`PromptRead{id, name, description, category, tags[], content, variables[], version, status, created_by}`、`PromptVersionRead{id, prompt_id, version, content, changelog, is_current, published_by, published_at}`、`PublishRequest{changelog}`、`RollbackRequest{version_id}`。
- **不修改业务逻辑**：`PromptService`/`PromptRepository` 既有 CRUD、版本号递增、发布快照、回滚逻辑保持不变；不修改表结构。
- **枚举取值**：`category` 默认 `general`（常见：客服/开发/营销/分析/工具/通用等前端标签）；`status`：`draft`/`published`；变量 `type`：`string`/`number`/`boolean`/`text`；`tags` 与 `variables` 以 JSON 存储。
- **前端路由权限（PRD 7.4）**：`/prompts`、`/prompts/:id/versions` → `prompt:list`；`/prompts/create` → `prompt:create`；`/prompts/:id/edit` → `prompt:update`。
- **前端按钮权限（PRD 7.6）**：新建/创建 Prompt → `prompt:create`；编辑/保存修改 → `prompt:update`；删除 → `prompt:delete`；发布（列表/编辑页）→ `prompt:publish`；回滚（版本页）→ `prompt:publish`；查看列表/详情/版本 → `prompt:list`；无权限时隐藏（不渲染），有权限保持 V1 行为。
- **页面与菜单权限（PRD 7.5）**：“Prompt 管理”菜单需要 `prompt:list`。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **写接口 403 且不改数据**：仅 `prompt:list` 的受限角色调用 `POST /prompts`、`PUT /prompts/{id}`、`DELETE /prompts/{id}`、`POST /prompts/{id}/publish`、`POST /prompts/{id}/rollback` → HTTP 200 + 业务码 403，Prompt/版本数据未被修改。
2. **发布与回滚权限一致**：`POST /prompts/{id}/publish` 与 `POST /prompts/{id}/rollback` 都要求 `prompt:publish`；仅有 `prompt:update` 的用户不能发布/回滚（页面隐藏对应按钮，直接调用返回 403）。
3. **创建/编辑页按钮权限区分模式**：创建页“保存/创建”需 `prompt:create`；编辑页“保存”需 `prompt:update`；“发布”按钮需 `prompt:publish`；无相应权限时隐藏按钮且页面布局不异常；`/prompts/create` 与 `/prompts/:id/edit` 路由权限分别由 `AuthGuard` 校验。
4. **查看权限范围**：`GET /prompts`、`GET /prompts/{id}`、`GET /prompts/{id}/versions` 仅需 `prompt:list`；仅有 `prompt:list` 的用户可查看列表、详情与版本历史，并可查看版本内容，但不可发布/回滚。
5. **版本数据完整性**：发布生成新 `PromptVersion` 并更新 `Prompt.version`/`status`；回滚将当前版本切换为指定 `version_id` 对应快照；权限校验不得改变既有版本记录结构（`is_current`、`published_by`、`published_at`、`changelog` 保持 V1 行为）。
6. **删除 Prompt 级联**：删除 Prompt 时 `prompt_versions` 随外键 `ON DELETE CASCADE` 删除；页面删除确认沿用现有文案“确定要删除这个Prompt吗？此操作无法撤销。”。
7. **响应结构兼容**：`PromptRead` 的 `tags`/`variables` 仍为数组、`version`/`status` 字段一致；`PromptVersionRead` 字段与 V1 一致。
8. **按钮隐藏与只读体验**：仅有 `prompt:list` 时列表正常浏览/搜索/分页，不显示“创建 Prompt / 发布 / 编辑 / 删除”入口（列表页“版本”入口保留），版本页不显示“回滚”按钮且布局正常；按钮隐藏不替代后端校验。
9. **403 与 401 区分**：操作 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，Prompt 列表/创建/编辑/版本页面既有功能可用（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| Prompt CRUD 与版本接口保护 | 列表/详情/版本列表/创建/更新/删除/发布/回滚接口绑定权限码 |
| Prompt 管理页面 | `/prompts` 列表、`/prompts/create` 创建、`/prompts/:id/edit` 编辑、`/prompts/:id/versions` 版本管理 |
| 按钮级权限 | 新建（`prompt:create`）、编辑（`prompt:update`）、删除（`prompt:delete`）、发布/回滚（`prompt:publish`）；查看（`prompt:list`） |
| 静态原型 | `docs/design/prototypes/prompt/prompts.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 8 个 Prompt 接口的 `require_permission` 绑定与后端测试 | Prompt 模板变量渲染引擎/模型调用测试后端（V2 无此接口） |
| Prompt 列表/创建/编辑/版本页面路由与按钮权限接入 | 版本 diff 后端或前端新功能（保持 V1 行为） |
| 403 提示与列表加载失败处理 | Prompt 分类/标签管理独立模块 |
| Prompt 管理页静态原型与视角切换 | `prompts`/`prompt_versions` 表结构变更、A/B 测试（V1 未实现且不在 V2 范围） |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/prompt/model.py` | `Prompt(id, name, description, category default "general", tags JSON, content Text, variables JSON, version default "v0.1", status default "draft", created_by)`；`versions` 关系 `lazy="selectin"`、按 id 倒序、无级联删除注解（删除 Prompt 时需依赖 Service 既有行为/外键级联——见风险 PROMPT-R-03）；`PromptVersion(id, prompt_id FK CASCADE, version, content, changelog, is_current, published_by, published_at)` |
| `src/modules/prompt/api.py` | 8 个路由：POST `""`、GET `""`、GET `/{prompt_id}`、PUT `/{prompt_id}`、DELETE `/{prompt_id}`、POST `/{prompt_id}/publish`、GET `/{prompt_id}/versions`、POST `/{prompt_id}/rollback`；均无鉴权依赖 |
| `src/modules/prompt/schema.py` | `PromptVariableSchema`、`PromptCreate`、`PromptUpdate`、`PromptRead`、`PromptVersionRead`、`PublishRequest{changelog}`、`RollbackRequest{version_id}` |
| `src/modules/prompt/service.py` | Prompt CRUD、发布（生成版本快照）、版本列表、回滚等既有业务逻辑 |
| `app/src/pages/prompt/List.tsx` | 列表（名称/分类/标签/版本/状态/更新时间/操作）、搜索、统计卡片（Prompt 总数/已发布/草稿）、顶部“创建 Prompt”按钮、操作：发布/编辑/版本/删除；无权限控制 |
| `app/src/pages/prompt/Create.tsx` | 创建/编辑复用；左侧编辑区（名称、描述、分类、标签、内容、变量定义）+ 右侧预览/测试区；顶部：返回、版本历史、保存草稿/保存、发布；发布确认弹窗（变更说明、确认发布）；无权限控制 |
| `app/src/pages/prompt/Versions.tsx` | 版本列表（版本/发布时间/发布人/变更说明/状态/操作：回滚）、左侧版本内容查看；回滚使用 `confirm()` 确认；无权限控制 |
| `app/src/App.tsx` | `/prompts`、`/prompts/create`、`/prompts/:id/edit`、`/prompts/:id/versions` 路由均由 `AuthGuard` 包裹（当前仅校验 token）；注：PRD 7.4 还列出 `/prompts/:id/versions`，当前路由与页面命名一致 |

---

## 2. 架构设计

### 2.1 后端架构

```
prompt/api.py（API 层）
  ├─ POST   /prompts                       Depends(require_permission(prompt:create))
  ├─ GET    /prompts                       Depends(require_permission(prompt:list))
  ├─ GET    /prompts/{prompt_id}           Depends(require_permission(prompt:list))
  ├─ PUT    /prompts/{prompt_id}           Depends(require_permission(prompt:update))
  ├─ DELETE /prompts/{prompt_id}           Depends(require_permission(prompt:delete))
  ├─ POST   /prompts/{prompt_id}/publish   Depends(require_permission(prompt:publish))
  ├─ GET    /prompts/{prompt_id}/versions  Depends(require_permission(prompt:list))
  └─ POST   /prompts/{prompt_id}/rollback  Depends(require_permission(prompt:publish))
        │
        ▼
PromptService（既有逻辑不变：create/list/get/update/delete/publish/get_versions/rollback）
        │
        ▼
PromptRepository（BaseRepository）
        │
        ▼
Prompt / PromptVersion ORM（prompts + prompt_versions）
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/prompt/api.py` | 8 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；不改路径与响应模型 | Task 1 |
| `src/modules/prompt/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/prompt/List.tsx` | “创建 Prompt”按钮 `prompt:create`；行操作“发布” `prompt:publish`、“编辑” `prompt:update`、“版本”保留（`prompt:list`）、“删除” `prompt:delete`；403 提示 | Task 2 |
| `app/src/pages/prompt/Create.tsx` | 创建/编辑页按钮按模式与权限显隐（保存 `prompt:create`/`prompt:update`、发布 `prompt:publish`）；403/加载错误提示 | Task 2 |
| `app/src/pages/prompt/Versions.tsx` | “回滚”按钮 `prompt:publish`；403 提示 | Task 2 |
| `app/src/services/api/prompt.ts`、`mock/prompt.ts` | 既有方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/prompt/prompts.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/prompts` | `prompt:list` | Query：`page`、`page_size`、`keyword`（按 `name`/`description` 等既有搜索字段） | `PageResult<PromptRead>` | Prompt 分页列表 |
| `GET /api/v1/prompts/{prompt_id}` | `prompt:list` | 路径参数 | `PromptRead` | 详情（含内容、变量、版本、状态） |
| `GET /api/v1/prompts/{prompt_id}/versions` | `prompt:list` | 路径参数 | `PromptVersionRead[]` | 版本列表（按 id 倒序） |
| `POST /api/v1/prompts` | `prompt:create` | `PromptCreate`：`name`、`content` 必填；`description`、`category`、`tags[]`、`variables[]` 可选 | `PromptRead` | 创建（初始 `version="v0.1"`、`status="draft"`） |
| `PUT /api/v1/prompts/{prompt_id}` | `prompt:update` | `PromptUpdate` 全字段可选 | `PromptRead` | 更新内容/元信息 |
| `DELETE /api/v1/prompts/{prompt_id}` | `prompt:delete` | 路径参数 | `null`（`ResponseSchema`） | 删除 Prompt |
| `POST /api/v1/prompts/{prompt_id}/publish` | `prompt:publish` | `PublishRequest{changelog}`（默认空串） | `PromptRead` | 发布生成新版本快照 |
| `POST /api/v1/prompts/{prompt_id}/rollback` | `prompt:publish` | `RollbackRequest{version_id}` | `PromptRead` | 回滚到指定版本 |

`PromptRead` 字段：`id`、`name`、`description`、`category`、`tags`（string[]）、`content`、`variables`（`PromptVariableSchema[]`：`name/type/description/default_value/required`）、`version`、`status`、`created_by`。
`PromptVersionRead` 字段：`id`、`prompt_id`、`version`、`content`、`changelog`、`is_current`、`published_by`、`published_at`。

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/prompt/List.tsx` | Prompt 列表页 | 按钮权限包装、403 提示、列表加载失败提示 |
| `app/src/pages/prompt/Create.tsx` | 创建/编辑 Prompt 页 | 按钮按模式与权限显隐；保存/发布失败区分 403 与其他错误；既有表单与预览交互不变 |
| `app/src/pages/prompt/Versions.tsx` | Prompt 版本页 | 回滚按钮 `prompt:publish`；加载失败/403 提示 |
| `app/src/services/api/prompt.ts` | `getPrompts`、`getPrompt`、`createPrompt`、`updatePrompt`、`deletePrompt`、`publishPrompt`、`getPromptVersions`、`rollbackPrompt` 等既有方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/mock/prompt.ts`、`services/prompt.ts` | Mock 实现与切换 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- 列表页：“创建 Prompt”仅 `prompt:create`；行操作“发布”仅 `prompt:publish`、“编辑”仅 `prompt:update`、“删除”仅 `prompt:delete`；“版本”入口保留（页面权限 `prompt:list`）。
- 创建/编辑页：
  - 创建模式：保存按钮需 `prompt:create`；发布按钮需 `prompt:publish`（无 `prompt:publish` 时隐藏发布按钮，仍可保存草稿）。
  - 编辑模式：保存按钮需 `prompt:update`；发布按钮需 `prompt:publish`。
  - 版本历史按钮保留（目标页 `/prompts/:id/versions` 需要 `prompt:list`，由路由守卫校验）。
- 版本页：“回滚”按钮仅 `prompt:publish`；无权限时仍可查看版本列表与内容。
- 错误处理：列表/详情/版本加载失败显示错误提示（403 → “无权限执行该操作”）；操作返回 403 提示无权限并保留当前数据；401 由 `apiClient` 处理。

### 2.4 数据流

```
Prompt 列表页 ──GET /prompts────────────> prompt:list
Prompt 创建页 ──POST /prompts───────────> prompt:create
Prompt 编辑页 ──GET /prompts/{id}───────> prompt:list（页面路由要求 prompt:update）
             ──PUT /prompts/{id}────────> prompt:update
             ──POST /prompts/{id}/publish> prompt:publish
Prompt 版本页 ──GET /prompts/{id}/versions> prompt:list
             ──POST /prompts/{id}/rollback> prompt:publish
Prompt 删除   ──DELETE /prompts/{id}────> prompt:delete
```

> 跨模块依赖：Agent 的 `config.prompt` 通过逻辑引用 Prompt（JSON 字段，非数据库外键），删除/回滚 Prompt 不会修改 Agent 配置；Agent 创建页加载 Prompt 列表依赖 `prompt:list`（见 Agent 模块计划书）。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/prompts` | Prompt 列表 | `prompt:list` | Prompt 管理：`prompt:list` | `docs/design/prototypes/prompt/prompts.html` |
| `/prompts/create` | 创建 Prompt | `prompt:create` | —（列表页按钮进入） | 同上（原型内切换创建/编辑表单） |
| `/prompts/:id/edit` | 编辑 Prompt | `prompt:update` | —（列表页操作进入） | 同上 |
| `/prompts/:id/versions` | 版本管理 | `prompt:list` | —（列表/编辑页入口进入） | 同上（版本列表与内容查看区） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v4_prompts.html` 视觉基线。
- **原型内容**：Prompt 列表（标题、统计卡片、搜索、表格、分页）、“创建/编辑 Prompt”双栏表单（左侧编辑区 + 右侧预览/测试区）、发布确认弹窗、版本管理列表与内容查看、删除确认弹窗、空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `prompt:list`）/ 仅 `prompt:update`（无发布权限）”。
- **交互**：内联 Prompt 与版本数据；搜索过滤、分页、标签添加、变量定义增删、发布确认弹窗、版本切换查看、模拟回滚确认、视角切换隐藏无权限按钮。

### 3.3 Prompt 列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ Prompt管理                                    [ + 创建 Prompt ]│
│ 管理 Prompt 模板与版本                                          │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐                       │
│ │ Prompt总数│ │ 已发布    │ │ 草稿      │                       │
│ │ 15       │ │ 12       │ │ 3        │                       │
│ └──────────┘ └──────────┘ └──────────┘                       │
│                                                              │
│ [ 🔍 搜索Prompt名称...                                  ]     │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称            分类  标签       版本   状态    更新时间   操作      │ │
│ │ 智能客服助手     客服  [客服][通用] v1.2 [已发布] 2小时前  发布 编辑 版本 删除│ │
│ │ 代码审查提示词   开发  [代码][审查] v2.0 [已发布] 1天前    发布 编辑 版本 删除│ │
│ │ 营销文案生成     营销  [营销]      v0.1 [草稿]   3天前    发布 编辑 版本 删除│ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共15条                              < 1 2 >      │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 创建/编辑 Prompt 页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  创建 Prompt（或 编辑 Prompt）     [版本历史] [保存] [发布]│
├──────────────────────────────┬───────────────────────────────┤
│ 编辑区                        │ 预览 / 测试区                  │
│ 名称 *:    [客服对话模板]      │ [预览] [测试]                  │
│ 描述:      [简要描述...]       │                               │
│ 分类:      [客服 ▼]            │ 渲染后的 Prompt 内容           │
│ 标签:      [客服] [通用] [+]   │ （变量替换为示例值）            │
│                               │                               │
│ Prompt 内容 *:                 │ 测试Tab:                       │
│ ┌───────────────────────────┐ │ 变量填写: company [辰光科技]    │
│ │ # 角色设定                 │ │          product [Agent平台]   │
│ │ 你是{{company}}的客服...   │ │ [发送测试]                     │
│ │                           │ │ 模型响应: ...                  │
│ └───────────────────────────┘ │                               │
│ 变量定义:                      │                               │
│  name     type    描述         │                               │
│  company  string  公司名称     │                               │
│  [+ 添加变量]                  │                               │
│ 变更说明: [________________]   │                               │
└──────────────────────────────┴───────────────────────────────┘

发布确认弹窗：
┌──────────────────────────────────────────────┐
│ 发布 Prompt                                   │
│ 发布后将生成新版本，已关联此 Prompt 的 Agent     │
│ 将使用新版本内容。                             │
│ 变更说明（可选）: [描述本次修改内容...]          │
│                        [取消] [确认发布]       │
└──────────────────────────────────────────────┘
```

### 3.5 版本管理页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  Prompt版本管理                                         │
│ 查看和回滚 Prompt 版本                                         │
├──────────────────────────────────┬───────────────────────────┤
│ 版本列表                         │ 版本 v2.0 内容             │
│ 版本   发布时间   发布人  变更说明 状态   操作 │ ┌─────────────────────────┐ │
│ v2.0  02-07     admin   重构…   当前   [回滚] │ │ # 角色设定               │ │
│ v1.5  02-03     admin   添加…   历史   [回滚] │ │ 你是{{company}}…         │ │
│ v1.4  01-28     admin   优化…   历史   [回滚] │ │ # 任务要求               │ │
│ ...                                          │ │ ...                     │ │
│                                              │ └─────────────────────────┘ │
└──────────────────────────────────┴───────────────────────────┘
```

### 3.6 页面元素与字段说明

**Prompt 列表页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “Prompt管理”；副标题“管理 Prompt 模板与版本” |
| 创建 Prompt 按钮 | 跳转 `/prompts/create`；仅 `prompt:create` 时渲染 |
| 统计卡片 | Prompt 总数（`total`）、已发布（当前列表 `status=published` 计数）、草稿（当前列表 `status=draft` 计数；沿用现有前端口径） |
| 搜索框 | 占位“搜索Prompt名称...”；输入过滤并重置页码（沿用现有实现） |
| 表格列 | `名称`、`分类`、`标签`（Badge）、`版本`、`状态`（Badge：已发布/草稿）、`更新时间`、`操作` |
| 操作列 | 发布（仅非已发布或按现有显示逻辑 + 权限 `prompt:publish`）、编辑（`prompt:update`）、版本（跳转 `/prompts/:id/versions`，`prompt:list`）、删除（`prompt:delete`，确认弹窗）；无权限按钮不渲染 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个Prompt吗？此操作无法撤销。”；按钮“取消/删除（红色）” |
| 空/加载/无权限 | “暂无 Prompt 数据”/加载中/403 显示“无权限执行该操作” |

**创建/编辑 Prompt 页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部按钮 | 返回、版本历史（编辑模式显示，跳转版本页）、保存草稿/保存（创建模式 `prompt:create`、编辑模式 `prompt:update`）、发布（`prompt:publish`） |
| 基本信息 | 名称（必填）、描述、分类（下拉：客服/开发/营销/分析/工具/通用）、标签（输入回车添加，可删除） |
| Prompt 内容 | 多行文本域；支持 `{{variable}}` 变量占位；必填 |
| 变量定义 | 变量名、类型（string/number/boolean/text）、描述（必填）、默认值、是否必填；支持添加/删除变量 |
| 预览/测试区 | Tab：预览（变量替换为示例值渲染内容）、测试（填写变量值 → 发送测试 → 模拟模型响应，保持现有前端模拟） |
| 变更说明 | 保存/发布时的变更说明（可选） |
| 发布确认弹窗 | 标题“发布 Prompt”；说明“发布后将生成新版本，已关联此 Prompt 的 Agent 将使用新版本内容。”；变更说明输入；“取消/确认发布” |
| 错误提示 | 保存/发布失败显示错误（403 → “无权限执行该操作”）；必填校验行内提示 |

**版本管理页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题 | “Prompt版本管理”；副标题“查看和回滚Prompt版本” |
| 版本表格 | `版本`、`发布时间`、`发布人`、`变更说明`、`状态`（当前版本/历史版本）、`操作` |
| 操作 | 回滚（仅历史版本或非当前版本 + `prompt:publish`；当前版本可沿用现有显示逻辑）；点击后确认（沿用现有 `confirm()` 或统一二次确认弹窗）；回滚中显示“回滚中...” |
| 版本内容区 | 点击版本行显示该版本内容（只读）；无选中时提示“从左侧选择一个版本查看内容” |
| 无权限/错误 | 加载版本失败显示错误提示；回滚 403 提示“无权限执行该操作” |

### 3.7 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看 Prompt 列表/详情/版本 | `prompt:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 创建 Prompt（列表页入口/创建页保存） | `prompt:create` | 隐藏按钮；直接访问 `/prompts/create` → `/403`；`POST /api/v1/prompts` 返回 403 |
| 编辑 Prompt（列表页编辑/编辑页保存） | `prompt:update` | 隐藏入口；直接访问 `/prompts/:id/edit` → `/403`；`PUT /api/v1/prompts/{id}` 返回 403 |
| 删除 Prompt | `prompt:delete` | 隐藏删除入口；`DELETE /api/v1/prompts/{id}` 返回 403 |
| 发布（列表页/编辑页/发布确认） | `prompt:publish` | 隐藏发布按钮；`POST /api/v1/prompts/{id}/publish` 返回 403 |
| 回滚（版本页） | `prompt:publish` | 隐藏回滚按钮；`POST /api/v1/prompts/{id}/rollback` 返回 403 |

### 3.8 页面交互流程

1. 进入 `/prompts` → `AuthGuard` 校验登录 + `prompt:list` → 请求 `GET /prompts` → 列表/统计/分页。
2. 创建 Prompt：`/prompts/create`（`prompt:create`）→ 填写 → 保存（`POST /prompts`）或发布（保存后 `POST /prompts/{id}/publish`，需 `prompt:publish`）→ 返回列表。
3. 编辑 Prompt：`/prompts/:id/edit`（`prompt:update`）→ 加载详情（`prompt:list`）→ 保存（`PUT`）/发布（`POST /publish`）→ 返回列表。
4. 版本管理：点击“版本”进入 `/prompts/:id/versions`（`prompt:list`）→ 查看版本内容 → 回滚（`prompt:publish`）→ 刷新版本列表与详情。
5. 删除：确认 → `DELETE /prompts/{id}` → 刷新列表；403 提示、401 跳登录。
6. 所有操作 403 显示提示且保留当前状态；列表/详情请求 403 显示无权限状态。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Prompt {
        +int id
        +string name
        +string description
        +string category
        +list~string~ tags
        +string content
        +list~PromptVariable~ variables
        +string version
        +string status
        +string created_by
        +datetime created_at
        +datetime updated_at
        +publish(changelog) PromptVersion
        +rollback(versionId) void
        +render(vars) string
    }
    class PromptVariable {
        +string name
        +string type
        +string description
        +string defaultValue
        +bool required
    }
    class PromptVersion {
        +int id
        +int prompt_id
        +string version
        +string content
        +string changelog
        +bool is_current
        +string published_by
        +datetime published_at
        +datetime created_at
        +datetime updated_at
    }

    Prompt "1" *-- "*" PromptVersion : 版本快照 (CASCADE)
    Prompt "1" o-- "*" PromptVariable : 内嵌 JSON
```

> 说明：`PromptVariable` 以 JSON 数组存储在 `prompts.variables` 中，不对应独立表；`tags` 同样为 JSON 数组。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    PROMPTS {
        bigint id PK "主键，自增"
        varchar(200) name "Prompt 名称"
        varchar(500) description "描述，可空"
        varchar(50) category "分类，默认 general"
        json tags "标签数组，可空"
        text content "Prompt 正文内容"
        json variables "变量定义数组，可空"
        varchar(50) version "当前版本号，默认 v0.1"
        varchar(50) status "draft/published，默认 draft"
        varchar(100) created_by "创建者，可空"
        datetime created_at "创建时间"
        datetime updated_at "更新时间"
    }
    PROMPT_VERSIONS {
        bigint id PK "主键，自增"
        bigint prompt_id FK "所属 Prompt → prompts.id ON DELETE CASCADE"
        varchar(50) version "版本号"
        text content "该版本的内容快照"
        varchar(500) changelog "变更说明，可空"
        boolean is_current "是否当前版本，默认 false"
        varchar(100) published_by "发布者，可空"
        datetime published_at "发布时间，可空"
        datetime created_at
        datetime updated_at
    }

    PROMPTS ||--o{ PROMPT_VERSIONS : "版本"
```

### 4.3 数据字典

**表：`prompts`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(200) | 否 | — | — | Prompt 名称 |
| `description` | VARCHAR(500) | 是 | NULL | — | 描述 |
| `category` | VARCHAR(50) | 否 | `general` | — | 分类 |
| `tags` | JSON | 是 | NULL | — | 标签数组（如 `["客服","通用"]`） |
| `content` | TEXT | 否 | — | — | Prompt 正文，支持 `{{variable}}` 变量 |
| `variables` | JSON | 是 | NULL | — | 变量定义数组（`name`/`type`/`description`/`default_value`/`required`） |
| `version` | VARCHAR(50) | 否 | `v0.1` | — | 当前版本号 |
| `status` | VARCHAR(50) | 否 | `draft` | — | 状态：`draft`/`published` |
| `created_by` | VARCHAR(100) | 是 | NULL | — | 创建者（用户名） |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`prompt_versions`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `prompt_id` | BIGINT | 否 | — | FK → `prompts.id` ON DELETE CASCADE | 所属 Prompt |
| `version` | VARCHAR(50) | 否 | — | — | 版本号（如 `v1.0`） |
| `content` | TEXT | 否 | — | — | 该版本内容快照 |
| `changelog` | VARCHAR(500) | 是 | NULL | — | 变更说明 |
| `is_current` | BOOLEAN | 否 | FALSE | — | 是否当前版本 |
| `published_by` | VARCHAR(100) | 是 | NULL | — | 发布者 |
| `published_at` | DATETIME | 是 | NULL | — | 发布时间 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 主键/外键：`prompt_versions.prompt_id` → `prompts.id` ON DELETE CASCADE；无其他外键。
- 逻辑引用：Agent 的 `config.prompt`（JSON）引用 Prompt ID/模板，无数据库外键；删除 Prompt 不自动清理 Agent 配置（沿用 V1）。
- 既有关系加载：`Prompt.versions` 为 `lazy="selectin"`、按 `id` 倒序；V2 不改变加载策略。
- **V2 数据库变更：无**（无 DDL、无数据初始化变更；演示 Prompt/版本由 `init_data.py` 既有 `seed_prompts` 保持）。
- 性能：`GET /prompts/{id}/versions` 直接查询版本表；权限依赖不新增 SQL。

---

## 5. 实施计划（任务拆分）

### Task 1: Prompt 接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/prompt/api.py`
- Test: `test/test_prompt_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.PROMPT_LIST/CREATE/UPDATE/DELETE/PUBLISH`
- Produces: 8 个 Prompt 接口的权限绑定；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_prompt_api.py` 编写失败测试：
  - `test_prompt_read_requires_prompt_list`：无 token → 401；无 `prompt:list` 的受限用户 → 403；仅 `prompt:list` → `GET /prompts`、`GET /prompts/{id}`、`GET /prompts/{id}/versions` 返回 200。
  - `test_prompt_write_forbidden_for_readonly`：仅 `prompt:list` 调用 `POST /prompts`、`PUT /prompts/{id}`、`DELETE /prompts/{id}`、`POST /prompts/{id}/publish`、`POST /prompts/{id}/rollback` → 业务码 403 且数据未变。
  - `test_publish_and_rollback_require_prompt_publish`：仅有 `prompt:update` 的用户调用 publish/rollback → 403；`admin`/`operator`（拥有 `prompt:publish`）可发布与回滚。
  - `test_admin_prompt_crud_and_versions`：`admin` 创建 → 更新 → 发布（生成新版本、`status=published`）→ 版本列表 → 回滚到历史版本 → 删除；响应结构保持 V1（`PromptRead`/`PromptVersionRead`）。
  运行 `pytest test/test_prompt_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/prompt/api.py`：8 个路由追加 `Depends(require_permission(PermissionCode.XXX))`（映射见 Global Constraints）；不修改 Service/Repository/Schema。
- [ ] **Step 3:** 运行 `pytest test/test_prompt_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: Prompt 页面按钮权限与 403 处理

**Files:**
- Modify: `app/src/pages/prompt/List.tsx`、`app/src/pages/prompt/Create.tsx`、`app/src/pages/prompt/Versions.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('prompt:list' | 'prompt:create' | 'prompt:update' | 'prompt:delete' | 'prompt:publish')`
- Produces: 三个页面按钮显隐；403/加载失败提示；原有功能行为不变

- [ ] **Step 1:** 在 `List.tsx` 用 `Permission`/`usePermission` 包装“创建 Prompt”（`prompt:create`）、行操作“发布”（`prompt:publish`）、“编辑”（`prompt:update`）、“版本”（保留，`prompt:list` 范围）、“删除”（`prompt:delete`）；无行操作权限时按表格布局隐藏对应按钮。
- [ ] **Step 2:** 在 `Create.tsx` 按模式与权限控制顶部按钮：创建模式“保存草稿/保存”需 `prompt:create`、编辑模式“保存”需 `prompt:update`；“发布”需 `prompt:publish`（无权限隐藏，隐藏后仍可保存草稿/保存）；发布确认弹窗中的“确认发布”仅在有 `prompt:publish` 时可达；保存/发布失败区分 403（提示“无权限执行该操作”）与其他错误。
- [ ] **Step 3:** 在 `Versions.tsx` 用权限控制“回滚”按钮（`prompt:publish`），无权限时隐藏且仍可查看版本内容；版本列表/详情加载失败显示错误提示（403 → 无权限提示）。
- [ ] **Step 4:** 手工验证（真实后端）：
  - `admin`：列表/创建/编辑/发布/回滚/删除/版本全部可用（AC-13 回归）；版本回滚验收先按后端 `{version_id}` 契约验证（前端既有 `{version}` 请求体差异见 PROMPT-R-09，若页面回滚失败按该风险项登记而非权限问题）。
  - 仅 `prompt:list`：可查看列表/详情/版本内容；无创建/发布/编辑/回滚/删除入口；直接访问 `/prompts/create`、`/prompts/:id/edit` 显示 `/403`；直接调用写接口 403。
  - 仅 `prompt:update`（无 `prompt:publish`）：编辑页可保存但无发布按钮；直接调 publish 403。
  - `operator`：拥有 `prompt` 模块全部细粒度权限，全部可用。
  - Mock 模式：页面既有功能可用（AC-23 部分）。
- [ ] **Step 5:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: Prompt 管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/prompt/prompts.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v4_prompts.html`、`app/src/pages/prompt/List.tsx`、`Create.tsx`、`Versions.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.7 规范
- Produces: Prompt 管理页静态 HTML+CSS+JS 原型（列表 + 创建/编辑 + 发布确认 + 版本管理 + 视角切换）

- [ ] **Step 1:** 按 3.3～3.5 线框制作列表、创建/编辑双栏表单（编辑区 + 预览/测试区）、发布确认弹窗、版本管理列表与内容查看、删除确认弹窗；覆盖空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联 Prompt 与版本数据、搜索过滤、分页、标签添加、变量定义增删、发布确认与模拟版本号递增、版本切换查看、回滚确认、视角切换（管理员/只读/仅 `prompt:update` 无发布权限）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: Prompt 模块验收与回归

**Files:**
- Test: 运行 `test/test_prompt_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-13（Prompt 部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`（拥有 `prompt` 模块全部细粒度权限）、仅 `prompt:list`、仅 `prompt:update` 账号验证 2.2 节接口清单、3.7 节按钮矩阵与发布/回滚权限。
- [ ] **Step 2:** 验证发布生成版本快照、回滚（使用后端 `{version_id}` 契约）切换当前版本、删除 Prompt 级联删除版本；`PromptRead`/`PromptVersionRead` 字段与 V1 一致；登记前端既有 `{version}` 请求体差异（PROMPT-R-09）。
- [ ] **Step 3:** 前端手工验证路由权限（`/prompts`、`/prompts/create`、`/prompts/:id/edit`、`/prompts/:id/versions`）、按钮显隐、发布/回滚 403 提示与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用 Prompt 受保护接口 | `GET /api/v1/prompts` 等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用 Prompt 接口 | 全部放行，CRUD/发布/回滚正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权 Prompt 接口 | 仅 `prompt:list` 可查看列表/详情/版本；`operator` 拥有 `prompt` 模块全部细粒度权限 | Task 1/4 |
| AC-06 | 普通用户调用未授权接口 | 仅 `prompt:list` 调用 `POST/PUT/DELETE/publish/rollback` → 业务码 403 且数据未修改 | Task 1/4 |
| AC-13 | `admin` 原有 Prompt 接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问 Prompt 管理菜单与页面（拥有 `prompt` 模块全部细粒度权限） | Task 2/4 |

补充验收：
- 仅 `prompt:list` 用户可浏览列表/详情/版本内容；无新建/编辑/删除/发布/回滚按钮；直接访问创建/编辑路由显示 `/403`。
- 仅有 `prompt:update` 无 `prompt:publish` 的用户：编辑页可保存，无发布按钮，直接调用 publish/rollback 返回 403。
- 发布/回滚生成或切换版本数据正确；删除 Prompt 级联删除其版本。
- Prompt 页面 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| PROMPT-R-01 | 创建/编辑页“保存”与“发布”拆分为两个权限（`prompt:create`/`prompt:update` 与 `prompt:publish`） | 仅有创建/编辑权限的用户可保存草稿但不能发布 | 按 PRD 6.2/7.6 执行：发布/回滚需 `prompt:publish`；页面隐藏发布按钮并保留保存 |
| PROMPT-R-02 | 编辑页路由要求 `prompt:update`，但加载详情调用 `GET /prompts/{id}` 需要 `prompt:list` | 仅有 `prompt:update` 的用户进入编辑页会 403 | 前端提示无权限；角色配置建议同时授予 `prompt:list`；后端不自动放行 |
| PROMPT-R-03 | `Prompt.versions` 关系未显式声明 `cascade="all, delete-orphan"`，删除 Prompt 时版本记录的清除依赖数据库外键 `ON DELETE CASCADE`（SQLite 需启用外键约束）或 Service 既有逻辑 | 若 SQLite 未启用外键约束可能残留版本数据 | 验证现有删除行为与数据库外键设置；不修改业务逻辑；测试断言删除后版本记录不可查询 |
| PROMPT-R-04 | Agent 通过 `config.prompt` 逻辑引用 Prompt，删除 Prompt 不清理 Agent 配置 | 可能出现 Agent 引用不存在的 Prompt | 沿用 V1；Agent 编辑时提示失效引用属后续优化，不在 V2 范围 |
| PROMPT-R-05 | 版本页回滚使用浏览器 `confirm()`，与统一二次确认弹窗风格不一致 | 交互一致性 | 保持 V1 行为不扩范围；原型展示统一确认弹窗，后续可替换 |
| PROMPT-R-06 | 版本页/列表页部分错误仅 `console.error` | 403/失败反馈弱 | Task 2 增加错误提示；依赖 `ApiError.code` 契约 |
| PROMPT-R-07 | 发布/回滚的版本号规则与 `is_current` 维护由既有 Service 决定 | 权限改造不应改变该行为 | 测试断言发布/回滚后 `Prompt.version`、`status`、`PromptVersion.is_current` 与 V1 行为一致 |
| PROMPT-R-08 | 原型中“测试”为前端模拟响应，无后端 `/test` 接口 | 与真实功能差异 | 原型保持与现有前端一致的模拟交互；不新增后端接口 |
| PROMPT-R-09 | 既有前后端回滚请求体不一致：后端 `RollbackRequest` 为 `{version_id: int}`（`src/modules/prompt/schema.py`），而前端 `app/src/services/api/prompt.ts` 的 `rollbackPrompt` 发送 `{version: string}` | 版本页点击回滚可能因请求体字段不匹配而失败；权限测试直接构造 `{version_id}` 可通过 | V2 仅追加鉴权依赖、不改后端契约；权限测试使用合法 `{version_id}` 请求验证 200/403；前端请求体差异作为待评审确认的既有基线问题登记（如需修正，前端需先按版本号查找版本 id 再发送 `version_id`，不修改后端） |
