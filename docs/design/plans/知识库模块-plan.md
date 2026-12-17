# 知识库模块 — 计划书

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 完成辰光 Agent 平台 V2 知识库（RAG）模块（CHG-02 接口授权、CHG-06 按钮权限）：为知识库、文档、分段、检索测试接口绑定 `knowledge:list/create/update/delete/document/segment/test` 权限码（上传文档在保留登录校验基础上补充 `knowledge:document`）；在 `/knowledge` 及其子页面落地路由与按钮级权限控制（新建/编辑配置/删除/上传文档/删除文档/重试/编辑分段/删除分段/执行检索测试）与 403 提示。

**Architecture:** 后端沿用 `KnowledgeBase`/`Document`/`Segment` ORM + `KnowledgeRepository` + `KnowledgeService` + `knowledge/api.py`，只在 API 层追加 `require_permission` 依赖，不修改知识库 CRUD、MinIO 文件上传、文档异步处理、分段管理、检索测试等既有业务逻辑与表结构。前端继续使用 `app/src/pages/knowledge/` 下的 `List/Create/Detail/Documents/Segments/Test` 页面与既有服务层，按权限隐藏写操作入口，并处理 403 提示。

**Tech Stack:** Python 3.13、FastAPI、SQLAlchemy 2.0 async、Pydantic v2、MinIO、pytest + pytest-asyncio；React 19、TypeScript 5.9、Vite 7、Shadcn UI、Tailwind CSS v4；静态原型原生 HTML + CSS + JavaScript。

**Spec:** `docs/prd/PROJECT_SPEC_V2.md` 第 4、6.1、6.2.4、6.3、7.4～7.6、8、10 章；总体约定见 `docs/design/plans/总体架构-plan.md`；判定机制见 `docs/design/plans/授权模块-plan.md`。

---

## Global Constraints

- **接口与权限码绑定（PRD 6.2.4）**：

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/knowledge-bases` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/documents` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | `knowledge:list` |
| `GET /api/v1/knowledge-bases/{kb_id}/segments` | `knowledge:list` |
| `POST /api/v1/knowledge-bases` | `knowledge:create` |
| `PUT /api/v1/knowledge-bases/{kb_id}` | `knowledge:update` |
| `PUT /api/v1/knowledge-bases/{kb_id}/config` | `knowledge:update` |
| `DELETE /api/v1/knowledge-bases/{kb_id}` | `knowledge:delete` |
| `POST /api/v1/knowledge-bases/{kb_id}/documents`（上传） | `knowledge:document` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | `knowledge:document` |
| `POST /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | `knowledge:document` |
| `PUT /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `DELETE /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` |
| `POST /api/v1/knowledge-bases/{kb_id}/retrieval-test` | `knowledge:test` |

- **上传文档特别说明**：`POST /api/v1/knowledge-bases/{kb_id}/documents` 现有代码已引用 `get_current_user`；V2 须保留登录校验并补充 `knowledge:document` 权限校验。
- **请求/响应结构保持 V1 不变**：
  - `KnowledgeBaseCreate{name, description?, embedding_model?, chunk_method?, chunk_size?, chunk_overlap?, retrieval_strategy?, top_k?, similarity_threshold?}`、`KnowledgeBaseUpdate{name?, description?, embedding_model?}`、`KnowledgeBaseConfigUpdate{embedding_model?, chunk_method?, chunk_size?, chunk_overlap?, retrieval_strategy?, top_k?, similarity_threshold?}`、`KnowledgeBaseRead{id, name, description, status, document_count, segment_count, embedding_model, chunk_method, chunk_size, chunk_overlap, retrieval_strategy, top_k, similarity_threshold, created_by, created_at, updated_at}`。
  - `DocumentRead{id, knowledge_base_id, file_name, file_type, file_size, minio_path, status, segment_count, word_count, error_message, uploaded_by, uploaded_at, processed_at}`（`uploaded_at` 来自 `created_at`）。
  - `SegmentRead{id, knowledge_base_id, document_id, position, content, word_count, token_count, hit_count, created_at, updated_at}`、`SegmentUpdate{content?}`。
  - `RetrievalTestRequest{query, strategy?, top_k?, similarity_threshold?}`、`RetrievalTestResult{segment_id, document_id, document_name, content, score, position}`（返回数组）。
- **不修改业务逻辑**：`KnowledgeService`/`KnowledgeRepository` 既有分页、上传、MinIO 路径、文档状态流转、检索测试逻辑保持不变；不修改表结构。
- **枚举取值**：知识库 `status`：`ready`/`indexing`/`error`/`empty`；`chunk_method`：`fixed`/`sentence`/`paragraph`；`retrieval_strategy`：`vector`/`fulltext`/`hybrid`；文档 `status`：`pending`/`processing`/`completed`/`failed`；文件类型：`pdf`/`docx`/`md`/`txt`/`html`/`csv`。
- **前端路由权限（PRD 7.4）**：`/knowledge`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test` → `knowledge:list`；`/knowledge/create` → `knowledge:create`。
- **前端按钮权限（PRD 7.6）**：新建知识库 → `knowledge:create`；编辑配置 → `knowledge:update`；删除 → `knowledge:delete`；上传文档/删除文档/重试 → `knowledge:document`；编辑分段/删除分段 → `knowledge:segment`；执行检索测试 → `knowledge:test`；查看列表/详情/文档/分段/检索页 → `knowledge:list`；无权限时隐藏（不渲染），有权限保持 V1 行为。
- **页面与菜单权限（PRD 7.5）**：“知识库”菜单需要 `knowledge:list`。
- **错误处理**：401 清登录态跳 `/login`；403 提示“无权限执行该操作”，不清 token、不退出登录；列表/详情/文档/分段加载 403 显示无权限状态。
- **Mock 模式**：Mock 用户为超管，页面既有行为不受影响。
- **本批次只交付计划文档**：不编写任何源码、HTML/CSS/JS 原型或 SQL。
- **提交规范**：实施阶段每个任务完成后经项目 `rongchuang-review-commit-push` 流程提交。

## Review Focus

1. **上传文档权限升级**：`POST /knowledge-bases/{kb_id}/documents` 现有实现已依赖 `get_current_user`；V2 必须同时要求 `knowledge:document`，仅有 `knowledge:list` 或 `knowledge:create` 的用户上传必须返回 403 且不写入 MinIO/数据库。
2. **文档三操作权限一致**：上传、删除文档、重试失败文档都应要求 `knowledge:document`；`knowledge:delete`（删除知识库）不能替代 `knowledge:document`。
3. **分段两操作权限一致**：编辑分段、删除分段均要求 `knowledge:segment`；`PUT /knowledge-bases/{kb_id}/segments/{seg_id}` 仅更新内容（不改位置/统计字段），权限校验不改变响应结构。
4. **检索测试权限**：`POST /knowledge-bases/{kb_id}/retrieval-test` 需 `knowledge:test`；仅有 `knowledge:list` 的用户可打开检索测试页面（路由 `knowledge:list`）但点击“开始检索”应 403（页面需按 `knowledge:test` 控制按钮显隐与提示）。
5. **写接口 403 且不改数据**：仅 `knowledge:list` 的受限角色调用 `POST/PUT/DELETE /knowledge-bases`、`PUT /config`、文档/分段写接口、检索测试 → HTTP 200 + 业务码 403，知识库/文档/分段数据未变，未触发 MinIO 写入。
6. **读取接口权限范围**：知识库列表/详情/文档列表/文档分段列表/分段列表均仅需 `knowledge:list`；跨模块 Agent 创建页加载知识库列表依赖 `knowledge:list`（见 Agent 模块计划书）。
7. **级联删除与数据一致性**：删除知识库级联删除 `documents` 与 `segments`；删除文档级联删除 `segments`；删除分段仅删除该分段；删除确认文案沿用 V1（文档：“确定要删除这个文档吗？此操作不可恢复，文档的所有分段和向量数据都将被删除。”；知识库：“确定要删除这个知识库吗？所有相关文档和向量数据都将被删除。”）。
8. **路由与按钮权限精确**：`/knowledge/create` 需 `knowledge:create`；仅有 `knowledge:list` 的用户访问 `/knowledge/create` 显示 `/403`；列表页不显示“创建知识库”，详情页不显示“上传文档/保存配置”等无权限入口且布局正常；按钮隐藏不替代后端校验。
9. **403 与 401 区分**：操作 403 提示“无权限执行该操作”并保留登录态；401 清除登录态跳 `/login`。
10. **Mock 模式**：Mock 用户为超管，知识库各页面既有功能可用（AC-23 部分）。

---

## 1. 模块概述与范围

### 1.1 模块职责

| 职责 | 说明 |
|------|------|
| 知识库 CRUD 接口保护 | 列表/详情/创建/更新/更新配置/删除接口绑定 `knowledge:list/create/update/delete` |
| 文档接口保护 | 文档列表（`list`）/上传、删除、重试（`document`）接口绑定 |
| 分段接口保护 | 文档分段列表、分段列表（`list`）/编辑、删除分段（`segment`）接口绑定 |
| 检索测试接口保护 | `POST .../retrieval-test` 绑定 `knowledge:test` |
| 页面与按钮权限 | 6 个页面（列表/创建/详情/文档/分段/检索测试）路由权限，以及上传/删除/重试/编辑/删除/检索按钮显隐 |
| 静态原型 | `docs/design/prototypes/knowledge/knowledge.html` |

### 1.2 范围

| 范围内（In Scope） | 范围外（Out of Scope） |
|--------------------|------------------------|
| 15 个知识库接口的 `require_permission` 绑定与后端测试 | 向量库新增/改造、Embedding/检索算法实现变更（沿用 V1） |
| 6 个页面的路由权限与按钮权限接入、403 提示 | 网页抓取/API 同步数据源（V1 未实现，不在 V2 范围） |
| 上传接口在现有登录依赖上追加 `knowledge:document` | 知识库配置新增字段（rerank 等，不在 V2 范围） |
| 知识库模块静态原型与视角切换 | `knowledge_bases`/`documents`/`segments` 表结构变更、`knowledge:reindex` 新权限码 |

### 1.3 现有基线

| 位置 | 现状 |
|------|------|
| `src/modules/knowledge/model.py` | `KnowledgeBase(id, name, description, status default "empty", document_count, segment_count, embedding_model default "text-embedding-ada-002", chunk_method default "fixed", chunk_size default 500, chunk_overlap default 50, retrieval_strategy default "hybrid", top_k default 5, similarity_threshold default 0.7, created_by)`；`Document(id, knowledge_base_id FK CASCADE, file_name, file_type, file_size, minio_path, status default "pending", segment_count, word_count, error_message, uploaded_by, processed_at)`；`Segment(id, knowledge_base_id FK CASCADE, document_id FK CASCADE, position, content, word_count, token_count, hit_count)` |
| `src/modules/knowledge/api.py` | 15 个路由（见 Global Constraints 表）；均无 `require_permission` 依赖；上传文档 `POST /{kb_id}/documents` 使用 `get_current_user` 获取当前用户用于 `uploaded_by` |
| `src/modules/knowledge/schema.py` | `KnowledgeBaseCreate/Update/ConfigUpdate/Read`、`DocumentRead`、`SegmentRead/Update`、`RetrievalTestRequest/Result` |
| `src/modules/knowledge/service.py` | 知识库 CRUD、MinIO 上传、文档处理、分段管理、检索测试既有逻辑 |
| `app/src/pages/knowledge/List.tsx` | 知识库列表（搜索、统计卡片、表格/卡片、操作：详情/管理/删除）、顶部“创建知识库”；无权限控制 |
| `app/src/pages/knowledge/Create.tsx` | 创建知识库双栏表单（基本信息 + Embedding 模型；分段策略 + 检索策略）；“取消/创建”；无权限控制 |
| `app/src/pages/knowledge/Detail.tsx` | 详情页（概览/文档管理/配置 Tab；文档表格；上传文档；查看分段；重试；删除；配置保存；检索测试入口）；无权限控制 |
| `app/src/pages/knowledge/Documents.tsx` | 文档列表页（搜索、上传文档、查看分段、重试、删除）；无权限控制 |
| `app/src/pages/knowledge/Segments.tsx` | 分段列表页（按文档过滤、搜索、编辑/保存/取消、删除）；无权限控制 |
| `app/src/pages/knowledge/Test.tsx` | 检索测试页（查询输入、策略/Top K/阈值、开始检索、结果列表）；无权限控制 |
| `app/src/App.tsx` | 6 条知识库路由均由 `AuthGuard` 包裹（当前仅校验 token） |

---

## 2. 架构设计

### 2.1 后端架构

```
knowledge/api.py（API 层）
  ├─ POST   /knowledge-bases                                   Depends(require_permission(knowledge:create))
  ├─ GET    /knowledge-bases                                   Depends(require_permission(knowledge:list))
  ├─ GET    /knowledge-bases/{kb_id}                           Depends(require_permission(knowledge:list))
  ├─ PUT    /knowledge-bases/{kb_id}                           Depends(require_permission(knowledge:update))
  ├─ PUT    /knowledge-bases/{kb_id}/config                    Depends(require_permission(knowledge:update))
  ├─ DELETE /knowledge-bases/{kb_id}                           Depends(require_permission(knowledge:delete))
  ├─ POST   /knowledge-bases/{kb_id}/documents                 Depends(get_current_user) + Depends(require_permission(knowledge:document))
  ├─ GET    /knowledge-bases/{kb_id}/documents                 Depends(require_permission(knowledge:list))
  ├─ DELETE /knowledge-bases/{kb_id}/documents/{doc_id}        Depends(require_permission(knowledge:document))
  ├─ POST   /knowledge-bases/{kb_id}/documents/{doc_id}/retry  Depends(require_permission(knowledge:document))
  ├─ GET    /knowledge-bases/{kb_id}/documents/{doc_id}/segments Depends(require_permission(knowledge:list))
  ├─ GET    /knowledge-bases/{kb_id}/segments                  Depends(require_permission(knowledge:list))
  ├─ PUT    /knowledge-bases/{kb_id}/segments/{seg_id}         Depends(require_permission(knowledge:segment))
  ├─ DELETE /knowledge-bases/{kb_id}/segments/{seg_id}         Depends(require_permission(knowledge:segment))
  └─ POST   /knowledge-bases/{kb_id}/retrieval-test            Depends(require_permission(knowledge:test))
        │
        ▼
KnowledgeService（既有逻辑不变：知识库 CRUD/配置、MinIO 上传、文档处理、分段、检索测试）
        │
        ▼
KnowledgeRepository（BaseRepository）
        │
        ▼
KnowledgeBase / Document / Segment ORM
```

文件与职责：

| 文件 | 变更内容 | 任务 |
|------|---------|------|
| `src/modules/knowledge/api.py` | 15 个路由追加 `require_permission` 依赖（映射见 Global Constraints）；上传文档保留 `get_current_user` 并联结 `knowledge:document`；不改路径/请求参数/响应模型 | Task 1 |
| `src/modules/knowledge/service.py`、`repository.py`、`model.py`、`schema.py` | 不修改业务逻辑、模型与响应结构 | — |
| `app/src/pages/knowledge/List.tsx` | “创建知识库”按钮 `knowledge:create`；“管理”保留（`knowledge:list`）；“删除” `knowledge:delete`；403 提示 | Task 2 |
| `app/src/pages/knowledge/Create.tsx` | 提交失败 403/其他错误提示；按钮行为保持（路由权限 `knowledge:create` 由 `AuthGuard` 控制） | Task 2 |
| `app/src/pages/knowledge/Detail.tsx` | 上传文档/删除文档/重试 `knowledge:document`；保存配置 `knowledge:update`；删除知识库 `knowledge:delete`（如页面提供）；检索测试入口按 `knowledge:list`（页面权限）；403 提示 | Task 2 |
| `app/src/pages/knowledge/Documents.tsx` | 上传文档/查看分段（`knowledge:list`）/重试/删除 `knowledge:document`；403 提示 | Task 2 |
| `app/src/pages/knowledge/Segments.tsx` | 编辑分段/删除分段 `knowledge:segment`；403 提示 | Task 2 |
| `app/src/pages/knowledge/Test.tsx` | “开始检索”按钮 `knowledge:test`（无权限隐藏并显示无权限提示；路由仍按 `knowledge:list`）；403 提示 | Task 2 |
| `app/src/services/api/knowledge.ts`、`mock/knowledge.ts` | 既有方法保持；错误对象由 `apiClient` 改造保留 `code` | 依赖前端权限控制模块 |
| `docs/design/prototypes/knowledge/knowledge.html` | 静态原型（管理员/只读视角） | Task 3 |

### 2.2 接口契约

| 接口 | 权限码 | 请求 | 响应 `data` | 说明 |
|------|--------|------|-------------|------|
| `GET /api/v1/knowledge-bases` | `knowledge:list` | Query：`page`、`page_size`、`keyword` | `PageResult<KnowledgeBaseRead>` | 知识库分页列表 |
| `GET /api/v1/knowledge-bases/{kb_id}` | `knowledge:list` | 路径参数 | `KnowledgeBaseRead` | 详情 |
| `POST /api/v1/knowledge-bases` | `knowledge:create` | `KnowledgeBaseCreate`（`name` 必填；分段/检索参数带默认值与范围校验：`chunk_size` 100–2000、`chunk_overlap` 0–500、`top_k` 1–20、`similarity_threshold` 0–1） | `KnowledgeBaseRead` | 创建 |
| `PUT /api/v1/knowledge-bases/{kb_id}` | `knowledge:update` | `KnowledgeBaseUpdate{name?, description?, embedding_model?}` | `KnowledgeBaseRead` | 更新基本信息 |
| `PUT /api/v1/knowledge-bases/{kb_id}/config` | `knowledge:update` | `KnowledgeBaseConfigUpdate`（分段/检索/embedding 配置，各字段可选） | `KnowledgeBaseRead` | 更新配置 |
| `DELETE /api/v1/knowledge-bases/{kb_id}` | `knowledge:delete` | 路径参数 | `null`（`ResponseSchema`） | 删除知识库及关联文档/分段 |
| `POST /api/v1/knowledge-bases/{kb_id}/documents` | `knowledge:document` | multipart 文件上传（`UploadFile`） | `DocumentRead` | 上传文档（同时需要登录以记录 `uploaded_by`） |
| `GET /api/v1/knowledge-bases/{kb_id}/documents` | `knowledge:list` | Query：`page`、`page_size`、`keyword` | `PageResult<DocumentRead>` | 文档分页列表 |
| `DELETE /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | `knowledge:document` | 路径参数 | `null`（`ResponseSchema`） | 删除文档及分段 |
| `POST /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | `knowledge:document` | 路径参数 | `DocumentRead` | 重试失败文档 |
| `GET /api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | `knowledge:list` | Query：`page`、`page_size` | `PageResult<SegmentRead>` | 按文档查询分段 |
| `GET /api/v1/knowledge-bases/{kb_id}/segments` | `knowledge:list` | Query：`page`、`page_size`、`document_id?`、`keyword?` | `PageResult<SegmentRead>` | 分段分页列表（可按文档过滤） |
| `PUT /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` | `SegmentUpdate{content?}` | `SegmentRead` | 编辑分段内容 |
| `DELETE /api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | `knowledge:segment` | 路径参数 | `null`（`ResponseSchema`） | 删除分段 |
| `POST /api/v1/knowledge-bases/{kb_id}/retrieval-test` | `knowledge:test` | `RetrievalTestRequest{query, strategy, top_k, similarity_threshold}` | `RetrievalTestResult[]` | 检索测试 |

### 2.3 前端架构

| 文件/位置 | 职责 | 变更 |
|-----------|------|------|
| `app/src/pages/knowledge/List.tsx` | 知识库列表页 | 按钮权限包装、403 提示 |
| `app/src/pages/knowledge/Create.tsx` | 创建知识库页 | 提交失败错误提示；路由权限由 `AuthGuard` 控制 |
| `app/src/pages/knowledge/Detail.tsx` | 知识库详情页 | 上传/重试/删除文档（`knowledge:document`）、保存配置（`knowledge:update`）、检索测试入口、403 提示 |
| `app/src/pages/knowledge/Documents.tsx` | 文档管理页 | 上传/重试/删除文档（`knowledge:document`）、403 提示 |
| `app/src/pages/knowledge/Segments.tsx` | 分段管理页 | 编辑/删除分段（`knowledge:segment`）、403 提示 |
| `app/src/pages/knowledge/Test.tsx` | 检索测试页 | 开始检索按钮（`knowledge:test`）、403 提示 |
| `app/src/services/api/knowledge.ts` | 既有 `getKnowledgeBases`/`getKnowledgeBase`/`createKnowledgeBase`/`updateKnowledgeBase`/`updateKnowledgeBaseConfig`/`deleteKnowledgeBase`/`getDocuments`/`uploadDocument`/`deleteDocument`/`retryDocument`/`getDocumentSegments`/`getSegments`/`updateSegment`/`deleteSegment`/`testRetrieval` 等方法 | 无新增；依赖 `ApiError.code` |
| `app/src/services/mock/knowledge.ts`、`services/knowledge.ts` | Mock 实现与切换 | 无变更 |
| `app/src/components/Permission.tsx`、`hooks/usePermission.ts`、`contexts/AuthContext.tsx` | 权限判断与上下文 | 由前端权限控制模块计划书实现，本模块消费 |

**交互边界**：
- 列表页：“创建知识库”仅 `knowledge:create`；“删除”仅 `knowledge:delete`；“管理/详情”入口保留（`knowledge:list`）。
- 详情页/文档页：“上传文档”“删除文档”“重试”仅 `knowledge:document`；“查看分段”保留（`knowledge:list`）；配置 Tab“保存配置”仅 `knowledge:update`；文档表格中无权限的行操作不渲染。
- 分段页：“编辑”“删除”仅 `knowledge:segment`；“保存/取消”仅编辑态出现（进入编辑态入口已受 `knowledge:segment` 控制）。
- 检索测试页：“开始检索”仅 `knowledge:test`；无权限时隐藏按钮并提示无权限（页面仍可访问，因为路由权限为 `knowledge:list`）。
- 错误处理：列表/详情/文档/分段加载失败显示错误提示（403 → “无权限执行该操作”）；操作返回 403 提示无权限并保留当前数据；401 由 `apiClient` 处理。

### 2.4 数据流

```
知识库列表页 ──GET /knowledge-bases────────────> knowledge:list
知识库创建页 ──POST /knowledge-bases───────────> knowledge:create
知识库详情页 ──GET /knowledge-bases/{id}───────> knowledge:list
             ──PUT /knowledge-bases/{id}───────> knowledge:update
             ──PUT /knowledge-bases/{id}/config> knowledge:update
             ──DELETE /knowledge-bases/{id}────> knowledge:delete
文档页/详情  ──GET .../documents──────────────> knowledge:list
             ──POST .../documents（上传）───────> knowledge:document（+登录）
             ──DELETE .../documents/{doc_id}───> knowledge:document
             ──POST .../documents/{doc_id}/retry> knowledge:document
分段页/详情  ──GET .../segments（或按文档）────> knowledge:list
             ──PUT/DELETE .../segments/{seg_id}> knowledge:segment
检索测试页   ──POST .../retrieval-test────────> knowledge:test
```

> 跨模块依赖：Agent 创建页加载知识库列表依赖 `knowledge:list`（见 Agent 模块计划书）；后端不做跨权限自动放行。

---

## 3. UI 设计（页面设计）

### 3.1 页面与路由清单

| 路由 | 页面 | 页面权限 | 菜单权限 | 原型文件 |
|------|------|---------|---------|---------|
| `/knowledge` | 知识库列表 | `knowledge:list` | 知识库：`knowledge:list` | `docs/design/prototypes/knowledge/knowledge.html` |
| `/knowledge/create` | 创建知识库 | `knowledge:create` | —（列表页按钮进入） | 同上（原型内切换创建页） |
| `/knowledge/:id` | 知识库详情 | `knowledge:list` | — | 同上（详情 Tab） |
| `/knowledge/:id/documents` | 文档管理 | `knowledge:list` | — | 同上（文档 Tab） |
| `/knowledge/:id/segments` | 分段管理 | `knowledge:list` | — | 同上（分段 Tab） |
| `/knowledge/:id/test` | 检索测试 | `knowledge:list` | — | 同上（检索测试 Tab） |

### 3.2 静态原型设计规范

- **工具链**：原生 HTML + CSS + JavaScript 单文件，可离线打开、无构建依赖、无后端请求；复用总体架构 3.2 设计变量与 `docs/ui/v5_kb.html` 视觉基线。
- **原型内容**：知识库列表（标题、统计卡片、搜索、知识库卡片/表格、分页、创建/删除）、“创建知识库”双栏表单、详情页 Tab（概览/文档管理/配置）、文档表格与上传/重试/删除、分段列表与编辑/删除、检索测试（查询输入 + 结果列表）、删除确认弹窗、空/加载/403 状态；顶部视角切换“管理员 / 只读（仅 `knowledge:list`）/ 仅 `knowledge:create` / 仅 `knowledge:list` 且无 `knowledge:test`（检索测试按钮隐藏）”。
- **交互**：内联知识库/文档/分段数据；搜索过滤、分页、Tab 切换、模拟上传进度/状态、模拟重试与删除确认、分段编辑保存、模拟检索结果、视角切换隐藏无权限按钮。

### 3.3 知识库列表页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 知识库管理                                    [ + 创建知识库 ] │
│ 管理 RAG 知识库、文档与检索配置                                 │
├──────────────────────────────────────────────────────────────┤
│ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐         │
│ │ 知识库数量│ │ 就绪      │ │ 文档总数  │ │ 分段总数  │         │
│ │ 8        │ │ 6        │ │ 3,456    │ │ 156K     │         │
│ └──────────┘ └──────────┘ └──────────┘ └──────────┘         │
│                                                              │
│ [ 🔍 搜索知识库名称...                                  ]     │
│                                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ 名称          描述             状态    文档数  分段数  操作  │ │
│ │ 产品知识库     产品手册、FAQ     [就绪]  1247   8934  管理 删除│ │
│ │ 客服FAQ        常见问题汇总      [就绪]  856    1234  管理 删除│ │
│ │ 技术文档       开发文档          [索引中] 634   2890  管理 删除│ │
│ │ ...                                                      │ │
│ └──────────────────────────────────────────────────────────┘ │
│ 显示 1-10 / 共8条                               < 1 >       │
└──────────────────────────────────────────────────────────────┘
```

### 3.4 创建知识库页布局线框

```
┌──────────────────────────────────────────────────────────────┐
│ 创建知识库                               [取消]  [创建]        │
├──────────────────────────────┬───────────────────────────────┤
│ 基本信息                      │ 分段策略                       │
│ 名称 *     [产品知识库]        │ 分段方式: [固定分段 ▼]          │
│ 描述       [包含产品手册、FAQ…] │ 分段大小: [500] tokens         │
│                              │ 重叠大小: [50] tokens          │
│ Embedding 模型                ├───────────────────────────────┤
│ 模型       [text-embedding-3 ▼]│ 检索策略                       │
│                              │ 检索方式: [混合检索 ▼]          │
│                              │ Top K:    [5]                 │
│                              │ 相似度阈值: [0.7]              │
└──────────────────────────────┴───────────────────────────────┘
```

### 3.5 知识库详情页 / 文档 / 分段 / 检索测试布局线框

```
详情页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  产品知识库     [检索测试] [上传文档]                   │
│ [概览] [文档管理] [配置]                                       │
├──────────────────────────────────────────────────────────────┤
│ 概览Tab：文档数/分段数/Embedding 模型/状态  详细信息             │
│ 文档Tab：文档表格（文件名/类型/大小/分段数/状态/上传时间/操作）    │
│          操作：查看分段 / 重试 / 删除；右上角上传文档             │
│ 配置Tab：Embedding 模型 / 分段策略 / 检索策略 + [保存配置]       │
└──────────────────────────────────────────────────────────────┘

分段管理页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  分段管理 - 产品知识库                                  │
│ [🔍 搜索分段内容...]  [按文档过滤 ▼]                            │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ #1 来源: 产品手册v3.pdf  字数: 487  命中: 234次  [编辑][删除]│ │
│ │ ┌──────────────────────────────────────────────────────┐ │ │
│ │ │ 辰光Agent平台是一款企业级AI Agent管理系统……            │ │ │
│ │ └──────────────────────────────────────────────────────┘ │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘

检索测试页：
┌──────────────────────────────────────────────────────────────┐
│ ← 返回  检索测试 - 产品知识库                                  │
│ 查询输入: [辰光Agent平台支持哪些模型？]                         │
│ 策略: [混合检索 ▼]  Top K: [5]  阈值: [0.7]   [开始检索]        │
│ 检索结果（5条）：                                              │
│ ┌──────────────────────────────────────────────────────────┐ │
│ │ #1 相似度: 0.95 来源: 产品手册v3.pdf                       │ │
│ │ 辰光Agent平台支持多种大语言模型……                          │ │
│ └──────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

### 3.6 页面元素与字段说明

**知识库列表页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 页面标题 | “知识库管理”；副标题“管理 RAG 知识库、文档与检索配置” |
| 创建知识库按钮 | 跳转 `/knowledge/create`；仅 `knowledge:create` 时渲染 |
| 统计卡片 | 知识库数量（`total`）、就绪（当前页 `status=ready` 计数）、文档总数（当前页求和）、分段总数（当前页求和；沿用现有前端口径） |
| 搜索框 | 占位“搜索知识库名称...”；输入过滤（沿用现有实现） |
| 表格列 | `名称`、`描述`、`状态`（Badge：就绪/索引中/错误/空）、`文档数`、`分段数`、`操作` |
| 操作列 | 管理/详情（保留，`knowledge:list`）、删除（`knowledge:delete`，确认弹窗）；无删除权限时隐藏删除 |
| 删除确认弹窗 | 标题“确认删除”；说明“确定要删除这个知识库吗？所有相关文档和向量数据都将被删除。”；按钮“取消/删除（红色）” |
| 空/加载/无权限 | “暂无知识库”/加载中/403 显示“无权限执行该操作” |

**创建知识库页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部按钮 | 取消（返回列表）、创建（`knowledge:create`；创建中禁用显示“创建中...”） |
| 基本信息 | 名称（必填，占位“产品知识库”）、描述（可选，多行） |
| Embedding 模型 | 模型选择（默认 `text-embedding-ada-002`） |
| 分段策略 | 分段方式（fixed/sentence/paragraph）、分段大小（100–2000 tokens，默认 500）、重叠大小（0–500，默认 50） |
| 检索策略 | 检索方式（vector/fulltext/hybrid，默认 hybrid）、Top K（1–20，默认 5）、相似度阈值（0–1，默认 0.7） |
| 错误提示 | 创建失败显示错误（403 → “无权限执行该操作”）；必填校验 |

**知识库详情页（含文档/配置 Tab）**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 顶部 | 知识库名称、状态；“检索测试”按钮（跳转 `/knowledge/:id/test`，页面权限 `knowledge:list`）；“上传文档”按钮（`knowledge:document`；`uploading` 时显示“上传中...”） |
| 概览 Tab | 文档数/分段数/Embedding 模型/状态卡片；详细信息（分段/检索策略、创建人、创建时间） |
| 文档管理 Tab | 文档表格（文件名/类型/大小/状态/分段数/上传时间/操作）；操作：查看分段（`knowledge:list`，仅 `completed` 可点）、重试（`knowledge:document`，失败文档）、删除（`knowledge:document`，确认弹窗）；空状态“暂无文档，点击右上角上传” |
| 配置 Tab | Embedding 模型、分段策略、检索策略表单；保存配置按钮（`knowledge:update`，保存中禁用） |
| 删除确认 | 文档删除确认文案“确定要删除这个文档吗？此操作不可恢复，文档的所有分段和向量数据都将被删除。” |

**文档管理页（`Documents.tsx`）**：与详情页文档 Tab 一致（搜索文档名称、分页、上传文档、查看分段、重试、删除）；操作按钮权限同上。

**分段管理页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 标题/搜索 | “分段管理”；搜索分段内容；按文档过滤下拉 |
| 分段卡片 | 序号、来源文档、字数、命中次数、内容；操作“编辑”（`knowledge:segment`） |
| 编辑态 | 内容文本域；“保存”（`knowledge:segment`）、“取消” |
| 删除 | 确认后 `DELETE .../segments/{seg_id}`（`knowledge:segment`） |
| 分页 | 既有分页；加载失败/403 提示 |

**检索测试页**

| 区域/元素 | 内容/规则 |
|----------|----------|
| 查询输入 | “查询内容”文本域（占位“输入查询内容...”），必填 |
| 参数 | 检索策略（vector/fulltext/hybrid）、Top K、相似度阈值 |
| 开始检索按钮 | 文案“开始检索/检索中...”；仅 `knowledge:test` 时渲染；无权限时不渲染并显示“无权限执行该操作”提示 |
| 结果区 | 未检索时提示“输入查询内容后点击检索”；有结果时显示条数与每条：序号、相似度、来源文档、内容 |

### 3.7 按钮/操作权限控制（PRD 7.6）

| 操作 | 所需权限 | 无权限行为 |
|------|---------|-----------|
| 查看知识库/详情/文档/分段/检索页 | `knowledge:list` | 路由守卫跳 `/403`；菜单隐藏 |
| 创建知识库（列表页入口/创建页提交） | `knowledge:create` | 隐藏按钮；直接访问 `/knowledge/create` → `/403`；`POST /api/v1/knowledge-bases` 返回 403 |
| 编辑知识库/保存配置 | `knowledge:update` | 隐藏保存配置按钮；`PUT /knowledge-bases/{id}`、`PUT .../config` 返回 403 |
| 删除知识库 | `knowledge:delete` | 隐藏删除入口；`DELETE /knowledge-bases/{id}` 返回 403 |
| 上传文档 / 删除文档 / 重试 | `knowledge:document` | 隐藏对应按钮；后端返回 403 且不写入文件/数据 |
| 编辑分段 / 删除分段 | `knowledge:segment` | 隐藏对应按钮；后端返回 403 |
| 执行检索测试 | `knowledge:test` | 隐藏“开始检索”按钮并提示；后端返回 403 |

### 3.8 页面交互流程

1. 进入 `/knowledge` → `AuthGuard` 校验登录 + `knowledge:list` → 请求 `GET /knowledge-bases` → 展示列表/统计/分页。
2. 创建知识库：`/knowledge/create`（`knowledge:create`）→ 填写基本信息/分段/检索配置 → `POST /knowledge-bases` → 成功后跳转详情或列表（沿用现有跳转）。
3. 详情页：加载 `GET /knowledge-bases/{id}` 与文档列表；上传/重试/删除按 `knowledge:document`；保存配置按 `knowledge:update`；tab 切换加载对应数据。
4. 文档页：加载文档列表（`knowledge:list`）→ 上传/重试/删除（`knowledge:document`）；查看分段跳转/打开抽屉（`knowledge:list`）。
5. 分段页：加载分段列表（`knowledge:list`）→ 编辑保存/删除（`knowledge:segment`）。
6. 检索测试：页面加载（`knowledge:list`）→ 点击开始检索（`knowledge:test`）→ 展示结果；403 提示且保留输入与当前结果。
7. 删除知识库/文档：二次确认 → 删除 → 刷新；403 提示、401 跳登录。

---

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class KnowledgeBase {
        +int id
        +string name
        +string description
        +string status
        +int document_count
        +int segment_count
        +string embedding_model
        +string chunk_method
        +int chunk_size
        +int chunk_overlap
        +string retrieval_strategy
        +int top_k
        +float similarity_threshold
        +string created_by
        +datetime created_at
        +datetime updated_at
        +addDocument(file) Document
        +updateConfig(config) void
        +retrievalTest(query, params) list~RetrievalResult~
    }
    class Document {
        +int id
        +int knowledge_base_id
        +string file_name
        +string file_type
        +string file_size
        +string minio_path
        +string status
        +int segment_count
        +int word_count
        +string error_message
        +string uploaded_by
        +datetime processed_at
        +process() void
        +retry() void
    }
    class Segment {
        +int id
        +int knowledge_base_id
        +int document_id
        +int position
        +string content
        +int word_count
        +int token_count
        +int hit_count
        +updateContent(content) void
    }
    class RetrievalResult {
        +int segmentId
        +int documentId
        +string documentName
        +string content
        +float score
        +int position
    }

    KnowledgeBase "1" *-- "*" Document : 包含 (CASCADE)
    Document "1" *-- "*" Segment : 切分 (CASCADE)
    KnowledgeBase "1" --> "*" Segment : 冗余归属 (CASCADE)
    KnowledgeBase ..> RetrievalResult : 检索测试生成
```

> 说明：`RetrievalResult` 为检索测试返回的领域对象，不对应数据库表；`Segment.knowledge_base_id` 为冗余外键，便于按知识库查询/级联删除。

### 4.2 物理模型（ER 模型）

```mermaid
erDiagram
    KNOWLEDGE_BASES {
        bigint id PK "主键，自增"
        varchar(200) name "知识库名称"
        varchar(500) description "描述，可空"
        varchar(50) status "ready/indexing/error/empty，默认 empty"
        integer document_count "文档数量，默认 0"
        integer segment_count "分段数量，默认 0"
        varchar(100) embedding_model "向量化模型，默认 text-embedding-ada-002"
        varchar(20) chunk_method "fixed/sentence/paragraph，默认 fixed"
        integer chunk_size "分段大小 tokens，默认 500"
        integer chunk_overlap "重叠大小 tokens，默认 50"
        varchar(20) retrieval_strategy "vector/fulltext/hybrid，默认 hybrid"
        integer top_k "返回结果数，默认 5"
        float similarity_threshold "相似度阈值，默认 0.7"
        varchar(100) created_by "创建者，可空"
        datetime created_at
        datetime updated_at
    }
    DOCUMENTS {
        bigint id PK "主键，自增"
        bigint knowledge_base_id FK "所属知识库 → knowledge_bases.id ON DELETE CASCADE"
        varchar(500) file_name "文件名"
        varchar(50) file_type "pdf/docx/md/txt/html/csv"
        varchar(50) file_size "文件大小（带单位字符串），可空"
        varchar(1000) minio_path "MinIO 存储路径，可空"
        varchar(50) status "pending/processing/completed/failed，默认 pending"
        integer segment_count "分段数量，默认 0"
        integer word_count "字数，默认 0"
        text error_message "错误信息，可空"
        varchar(100) uploaded_by "上传者，可空"
        datetime processed_at "处理完成时间，可空"
        datetime created_at
        datetime updated_at
    }
    SEGMENTS {
        bigint id PK "主键，自增"
        bigint knowledge_base_id FK "所属知识库 → knowledge_bases.id ON DELETE CASCADE"
        bigint document_id FK "所属文档 → documents.id ON DELETE CASCADE"
        integer position "文档内位置序号"
        text content "分段内容"
        integer word_count "字数，默认 0"
        integer token_count "Token 数，默认 0"
        integer hit_count "命中次数，默认 0"
        datetime created_at
        datetime updated_at
    }

    KNOWLEDGE_BASES ||--o{ DOCUMENTS : "包含"
    KNOWLEDGE_BASES ||--o{ SEGMENTS : "归属"
    DOCUMENTS ||--o{ SEGMENTS : "切分"
```

### 4.3 数据字典

**表：`knowledge_bases`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `name` | VARCHAR(200) | 否 | — | — | 知识库名称 |
| `description` | VARCHAR(500) | 是 | NULL | — | 描述 |
| `status` | VARCHAR(50) | 否 | `empty` | — | `ready`/`indexing`/`error`/`empty` |
| `document_count` | INTEGER | 否 | 0 | — | 文档数量（既有逻辑维护） |
| `segment_count` | INTEGER | 否 | 0 | — | 分段数量（既有逻辑维护） |
| `embedding_model` | VARCHAR(100) | 否 | `text-embedding-ada-002` | — | 向量化模型 |
| `chunk_method` | VARCHAR(20) | 否 | `fixed` | — | `fixed`/`sentence`/`paragraph` |
| `chunk_size` | INTEGER | 否 | 500 | — | 分段大小（tokens） |
| `chunk_overlap` | INTEGER | 否 | 50 | — | 重叠大小（tokens） |
| `retrieval_strategy` | VARCHAR(20) | 否 | `hybrid` | — | `vector`/`fulltext`/`hybrid` |
| `top_k` | INTEGER | 否 | 5 | — | 返回结果数 |
| `similarity_threshold` | FLOAT | 否 | 0.7 | — | 相似度阈值 |
| `created_by` | VARCHAR(100) | 是 | NULL | — | 创建者 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`documents`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `knowledge_base_id` | BIGINT | 否 | — | FK → `knowledge_bases.id` ON DELETE CASCADE | 所属知识库 |
| `file_name` | VARCHAR(500) | 否 | — | — | 文件名 |
| `file_type` | VARCHAR(50) | 否 | — | — | 文件类型 |
| `file_size` | VARCHAR(50) | 是 | NULL | — | 文件大小（字符串） |
| `minio_path` | VARCHAR(1000) | 是 | NULL | — | MinIO 存储路径 |
| `status` | VARCHAR(50) | 否 | `pending` | — | `pending`/`processing`/`completed`/`failed` |
| `segment_count` | INTEGER | 否 | 0 | — | 分段数量 |
| `word_count` | INTEGER | 否 | 0 | — | 字数 |
| `error_message` | TEXT | 是 | NULL | — | 失败原因 |
| `uploaded_by` | VARCHAR(100) | 是 | NULL | — | 上传者（来自当前登录用户） |
| `processed_at` | DATETIME | 是 | NULL | — | 处理完成时间 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间（对外别名 `uploaded_at`） |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

**表：`segments`（V2 无结构变更）**

| 字段 | 类型 | 空 | 默认 | 键/索引 | 说明 |
|------|------|----|------|---------|------|
| `id` | BIGINT（SQLite: INTEGER） | 否 | 自增 | PK | 主键 |
| `knowledge_base_id` | BIGINT | 否 | — | FK → `knowledge_bases.id` ON DELETE CASCADE | 所属知识库（冗余归属） |
| `document_id` | BIGINT | 否 | — | FK → `documents.id` ON DELETE CASCADE | 所属文档 |
| `position` | INTEGER | 否 | — | — | 文档内位置序号 |
| `content` | TEXT | 否 | — | — | 分段内容 |
| `word_count` | INTEGER | 否 | 0 | — | 字数 |
| `token_count` | INTEGER | 否 | 0 | — | Token 数 |
| `hit_count` | INTEGER | 否 | 0 | — | 检索命中次数 |
| `created_at` | DATETIME | 否 | 当前时间 | — | 创建时间 |
| `updated_at` | DATETIME | 否 | 当前时间（更新刷新） | — | 更新时间 |

### 4.4 约束、索引与 V2 变更

- 外键与级联：`documents.knowledge_base_id` → `knowledge_bases.id` ON DELETE CASCADE；`segments.knowledge_base_id` → `knowledge_bases.id` ON DELETE CASCADE；`segments.document_id` → `documents.id` ON DELETE CASCADE。
- 逻辑引用：Agent 的 `config.rag.knowledgeBaseIds` 通过 JSON 引用知识库 ID（无数据库外键）；删除知识库不自动清理 Agent 配置（沿用 V1）。
- 无新增索引/约束需求；无 DDL 变更。
- **V2 数据库变更：无**（无表结构变更、无数据初始化变更；演示知识库/文档/分段由 `init_data.py` 既有 `seed_knowledge` 保持）。
- 外部存储：文档原文件存 MinIO（`minio_path` 记录路径）；V2 不改变上传/存储逻辑。
- 性能：列表/文档/分段均走既有分页查询；权限依赖不新增 SQL。

---

## 5. 实施计划（任务拆分）

### Task 1: 知识库接口权限绑定与后端测试

**Files:**
- Modify: `src/modules/knowledge/api.py`
- Test: `test/test_knowledge_api.py`（新建）
- Consumes: `require_permission`、`PermissionCode`（授权模块 Task 1/2）

**Interfaces:**
- Consumes: `PermissionCode.KNOWLEDGE_LIST/CREATE/UPDATE/DELETE/DOCUMENT/SEGMENT/TEST`
- Produces: 15 个知识库接口的权限绑定（上传文档保留 `get_current_user` 并追加 `knowledge:document`）；响应结构保持 V1

- [ ] **Step 1:** 在 `test/test_knowledge_api.py` 编写失败测试：
  - `test_knowledge_read_requires_knowledge_list`：无 token → 401；无 `knowledge:list` 的受限用户 → 403；仅 `knowledge:list` → 知识库列表/详情、文档列表、文档分段列表、分段列表（含 `document_id` 过滤）返回 200。
  - `test_knowledge_write_forbidden_for_readonly`：仅 `knowledge:list` 调用 `POST /knowledge-bases`、`PUT /{kb_id}`、`PUT /{kb_id}/config`、`DELETE /{kb_id}`、`POST /{kb_id}/documents`、`DELETE /{kb_id}/documents/{doc_id}`、`POST .../retry`、`PUT/DELETE .../segments/{seg_id}`、`POST .../retrieval-test` → 业务码 403 且数据未变（上传场景断言未创建文档记录）。
  - `test_upload_document_requires_knowledge_document`：仅 `knowledge:create` 或仅 `knowledge:update` 用户上传文档 → 403；拥有 `knowledge:document` 的用户上传成功且 `uploaded_by` 正确。
  - `test_admin_knowledge_crud_config_document_segment_test`：`admin` 创建知识库 → 查详情 → 更新基本信息/配置 → 上传文档（或使用测试夹具预置文档）→ 重试 → 分段列表 → 编辑分段 → 删除分段 → 检索测试 → 删除文档 → 删除知识库；响应结构与 V1 一致。
  - `test_delete_kb_cascades_documents_and_segments`：删除知识库后关联文档/分段不可查询（级联）。
  运行 `pytest test/test_knowledge_api.py -v` 确认失败。
- [ ] **Step 2:** 修改 `src/modules/knowledge/api.py`：按 Global Constraints 表为 15 个路由追加 `Depends(require_permission(PermissionCode.XXX))`；上传文档路由保留既有 `current_user: User = Depends(get_current_user)` 并追加 `knowledge:document` 权限依赖；保持 `response_model`、路径、Query/UploadFile 参数不变。
- [ ] **Step 3:** 运行 `pytest test/test_knowledge_api.py -v` 至全部通过；运行全量 `pytest -v` 确认无回归。
- [ ] **Step 4:** 按项目流程提交（审查通过后由用户指定提交信息）。

### Task 2: 知识库页面按钮权限与 403 处理

**Files:**
- Modify: `app/src/pages/knowledge/List.tsx`、`Create.tsx`、`Detail.tsx`、`Documents.tsx`、`Segments.tsx`、`Test.tsx`
- Consumes: `usePermission`/`Permission`（前端权限控制模块 Task 2）、`ApiError.code`（前端权限控制模块 Task 1）
- Test: 手工验收（真实后端 + Mock）

**Interfaces:**
- Consumes: `hasPermission('knowledge:list' | 'knowledge:create' | 'knowledge:update' | 'knowledge:delete' | 'knowledge:document' | 'knowledge:segment' | 'knowledge:test')`
- Produces: 6 个页面按钮显隐；403/加载失败提示；原有功能行为不变

- [ ] **Step 1:** `List.tsx`：用 `Permission`/`usePermission` 包装“创建知识库”（`knowledge:create`）与行“删除”（`knowledge:delete`）；“管理/详情”保留（`knowledge:list`）；列表加载 403 显示“无权限执行该操作”状态块；删除/加载失败显示提示。
- [ ] **Step 2:** `Create.tsx`：提交失败区分 403（“无权限执行该操作”）与其他错误；保持既有表单与跳转行为（路由权限由 `AuthGuard` 校验 `knowledge:create`）。
- [ ] **Step 3:** `Detail.tsx` 与 `Documents.tsx`：上传文档、文档删除、重试按钮按 `knowledge:document` 控制；配置 Tab“保存配置”按 `knowledge:update` 控制；“查看分段”保留（`knowledge:list`）；若页面包含知识库删除入口按 `knowledge:delete` 控制；列表/详情/文档加载失败显示错误提示（403 显示无权限）；操作 403 提示且保留当前数据。
- [ ] **Step 4:** `Segments.tsx`：编辑/保存/删除按钮按 `knowledge:segment` 控制；无权限时仍可浏览分段列表/搜索/过滤；加载/操作失败提示。
- [ ] **Step 5:** `Test.tsx`：“开始检索”按钮按 `knowledge:test` 控制（无权限时隐藏并显示“无权限执行该操作”提示，保留表单可编辑但不可提交）；检索失败区分 403 与其他错误。
- [ ] **Step 6:** 手工验证（真实后端）：
  - `admin` / `operator`（拥有 `knowledge` 模块全部细粒度权限）：全部功能可用（AC-13 回归）。
  - 仅 `knowledge:list`：可浏览列表/详情/文档/分段/检索页；无创建/编辑配置/删除/上传/重试/分段编辑/开始检索入口；直接访问 `/knowledge/create` 显示 `/403`；直接调用写接口 403。
  - 有 `knowledge:list` + `knowledge:document` 无 `knowledge:segment`：可上传/删除/重试文档，但无编辑/删除分段入口。
  - Mock 模式：知识库页面既有功能可用（AC-23 部分）。
- [ ] **Step 7:** 运行 `cd app && npm run lint` 与 `cd app && npm run build` 均通过；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 3: 知识库管理页静态原型

**Files:**
- Create（后续实施阶段）: `docs/design/prototypes/knowledge/knowledge.html`
- Read: `docs/design/ui/ChenguangAgentDesign.md`、`docs/ui/v5_kb.html`、`app/src/pages/knowledge/*.tsx`

**Interfaces:**
- Consumes: 总体架构 3.2 设计系统、本计划 3.2～3.8 规范
- Produces: 知识库管理静态 HTML+CSS+JS 原型（列表 + 创建 + 详情 Tab + 文档 + 分段 + 检索测试 + 视角切换）

- [ ] **Step 1:** 按 3.3～3.5 线框制作列表、创建双栏表单、详情 Tab（概览/文档管理/配置）、分段列表、检索测试、删除确认弹窗；覆盖空/加载/403 状态。
- [ ] **Step 2:** 原生 JavaScript 实现：内联知识库/文档/分段数据、搜索过滤、分页、Tab 切换、模拟上传与状态变化、重试、删除确认、分段编辑保存、模拟检索结果、视角切换（管理员/只读/仅 `knowledge:create`/无 `knowledge:test` 隐藏开始检索）；不发起网络请求。
- [ ] **Step 3:** 浏览器直接打开验证 PC 1280×720 及以上布局正常、无控制台错误；对照 3.6 元素表逐项核对。
- [ ] **Step 4:** 记录评审意见并修订；按项目流程提交（审查通过后由用户指定提交信息）。

### Task 4: 知识库模块验收与回归

**Files:**
- Test: 运行 `test/test_knowledge_api.py`、`test/test_rbac_route_coverage.py` 及全量 `pytest -v`；手工验收

**Interfaces:**
- Consumes: Task 1～3 产物
- Produces: AC-01、AC-04、AC-05、AC-06、AC-13（知识库部分）、AC-17 验收记录

- [ ] **Step 1:** 使用 `admin`、`operator`（拥有 `knowledge` 模块全部细粒度权限）、仅 `knowledge:list`、仅 `knowledge:document`、仅 `knowledge:segment`、仅 `knowledge:test` 账号验证 2.2 节接口清单与 3.7 节按钮矩阵。
- [ ] **Step 2:** 验证上传接口同时要求登录与 `knowledge:document`；删除知识库/文档级联行为；`RetrievalTestResult` 字段与 V1 一致；检索测试需要 `knowledge:test`。
- [ ] **Step 3:** 前端手工验证 6 条路由权限、按钮显隐、上传/重试/删除/保存配置/开始检索 403 提示与 Mock 模式；记录结果。
- [ ] **Step 4:** 运行 `cd app && npm run lint`、`cd app && npm run build` 通过；登记遗留风险。
- [ ] **Step 5:** 按项目流程提交（审查通过后由用户指定提交信息）。

---

## 6. 验收标准

| 编号 | 验收项 | 预期结果 | 对应任务 |
|------|--------|---------|---------|
| AC-01 | 未登录调用知识库受保护接口 | `GET /api/v1/knowledge-bases`、上传文档等 → HTTP 200 + 业务码 401 | Task 1 |
| AC-04 | 超级管理员调用知识库接口 | 全部放行，CRUD/文档/分段/检索测试正常 | Task 1/4 |
| AC-05 | 普通用户调用已授权知识库接口 | 按 `knowledge:*` 权限放行并返回正常数据 | Task 1/4 |
| AC-06 | 普通用户调用未授权知识库接口 | 仅 `knowledge:list` 调用 `POST /knowledge-bases`、文档/分段写接口、检索测试 → 业务码 403 且数据未修改 | Task 1/4 |
| AC-13 | `admin` 原有知识库接口回归 | 请求参数、成功响应结构与 V1 一致 | Task 1/4 |
| AC-17 | 运营人员登录 | 可访问知识库菜单与各页面（拥有 `knowledge` 模块全部细粒度权限） | Task 2/4 |

补充验收：
- 上传文档在未登录 → 401；已登录但缺 `knowledge:document` → 403 且不创建文档记录。
- 仅 `knowledge:list` 用户可浏览列表/详情/文档/分段/检索页；无创建/编辑配置/删除/上传/重试/分段写操作/开始检索按钮；直接访问 `/knowledge/create` 显示 `/403`。
- 编辑/删除分段需要 `knowledge:segment`；检索测试需要 `knowledge:test`。
- 删除知识库级联删除文档与分段；删除文档级联删除分段。
- 知识库页面 403 提示“无权限执行该操作”且保留登录态；401 跳登录。

---

## 7. 风险与待确认项

| 编号 | 事项 | 影响 | 处理建议 |
|------|------|------|---------|
| KB-R-01 | 上传文档接口既有 `get_current_user` 依赖，追加 `knowledge:document` 时需保证不破坏 `uploaded_by` 取值 | 上传者记录丢失或重复依赖 | Task 1 保留原 `current_user` 参数并追加权限依赖参数；测试断言 `uploaded_by` 正确 |
| KB-R-02 | 上传/文档处理依赖 MinIO；自动化测试环境 MinIO 可能不可用 | 上传测试不稳定 | 权限测试对上传接口重点校验 401/403（不触发 MinIO）；成功路径可用桩/手工验证；不在测试中强制真实 MinIO |
| KB-R-03 | 检索测试页路由权限为 `knowledge:list`，但执行检索需要 `knowledge:test` | 仅 `knowledge:list` 的用户可进入页面但无法检索 | 页面按 `knowledge:test` 隐藏“开始检索”并显示无权限提示；PRD 7.4 路由表与 7.6 按钮表分别执行，不新增隐藏路由 |
| KB-R-04 | 编辑知识库/配置需要 `knowledge:update`，但详情页加载需要 `knowledge:list` | 仅有 `knowledge:update` 无 `knowledge:list` 的用户无法加载详情 | 前端提示无权限；角色配置建议同时授予 `knowledge:list`；后端不自动放行 |
| KB-R-05 | `DocumentRead.uploaded_at` 由 `created_at` 映射，非数据库列 | 数据字典与实现需明确 | 文档数据字典注明 `created_at` 对外别名 `uploaded_at`；不新增列 |
| KB-R-06 | `segments.knowledge_base_id` 为冗余外键，删除知识库/文档双路径级联 | 需确认两外键均配置 CASCADE | 模型已配置；测试验证删除知识库后文档与分段均不可查询 |
| KB-R-07 | 现有页面部分错误处理不完整（`console.error`/`alert`） | 403/失败反馈弱 | Task 2 统一增加错误提示；不改变成功路径行为 |
| KB-R-08 | 分段页 `Segments.tsx` 目前主要展示编辑入口，删除入口可能依赖其他页面（Detail 抽屉等） | 权限接入需覆盖实际存在的按钮 | 实施前检查 `Detail.tsx` 分段抽屉中的删除按钮，一并接入 `knowledge:segment` |
| KB-R-09 | 知识库统计卡片基于当前页/部分字段计算 | 数字口径 | 保持 V1 行为不扩范围；原型按示例全量展示 |

---

## 8. 与其它模块的接口依赖补充

- **Agent 模块**：创建/编辑 Agent 时加载知识库列表（`GET /api/v1/knowledge-bases`）依赖 `knowledge:list`，加载失败 403 需提示无权限（见 `Agent模块-plan.md`）。
- **权限模块**：`knowledge:*` 共 7 条细粒度权限（list/create/update/delete/document/segment/test），已纳入 `admin` 与 `operator` 默认权限集合（见 `权限模块-plan.md`）。
