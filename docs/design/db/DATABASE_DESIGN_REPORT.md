# 辰光 Agent 平台 — 数据库设计报告

| 项目 | 内容 |
|------|------|
| 文档名称 | 辰光 Agent 平台数据库设计报告 |
| 文档版本 | V1.0（配套 PRD V3.0） |
| 编制日期 | 2026-12-18 |
| 需求基线 | `docs/prd/PROJECT_SPEC_V3.md`（V3.0 全量整合版） |
| 设计依据 | `src/modules/*/model.py`（ORM 现状）、`alembic/versions/*.py`、`init_data.py`、`docs/design/plans/**/*.md`（总体架构与各模块计划书） |
| 目标数据库 | 关系型：MySQL 8.4（生产）/ SQLite（当前开发阶段）；非关系型：Redis |
| 配套产物 | `script.sql`、`init_data.sql`、`er-conceptual.png/.html`、`er-physical.png/.html` |
| 文档状态 | 初稿，待评审 |

---

## 1. 概述

### 1.1 设计目标

1. **与 PRD 和现有 ORM 模型保持一致**：15 张业务表（5 张 RBAC 表 + 10 张业务表）逐列对齐 `src/modules/*/model.py` 与 Alembic 迁移历史，不新增、不删除表，不改表名与核心字段。
2. **生产形态可落地**：生成面向 MySQL 8.4（InnoDB、`utf8mb4`）的建库建表脚本 `script.sql` 与幂等初始化数据脚本 `init_data.sql`。
3. **开发形态免改代码**：当前本地开发继续使用 SQLite（`chenguang.db`），ORM 已通过 `BigInteger().with_variant(Integer, "sqlite")` 兼容自增主键；上线时按报告第 10 章切换至 MySQL。
4. **Redis 键空间显式约定**：明确当前唯一使用的缓存键 `captcha:{uuid}` 及其 TTL、生命周期与淘汰策略；不引入 PRD 非目标内的会话/权限缓存。
5. **设计方案可视化**：提供概念模型与物理模型 ER 图（PNG，高清、居中），并附带可交互查看的 HTML 源文件。

### 1.2 设计范围

| 范围内 | 范围外 |
|--------|--------|
| RBAC 域：`users`、`roles`、`permissions`、`user_roles`、`role_permissions` | 对话日志、数据统计、工作台、API 密钥、审计日志、告警规则、系统配置的持久化（PRD V3 明确当前仅有前端 Mock，不新增后端表） |
| 模型域：`model_providers`、`models` | 组织/部门、数据权限、行级/字段级权限 |
| Prompt 域：`prompts`、`prompt_versions` | 向量数据库（RAG 向量检索在生产环境可替换为 pgvector 等独立组件，本期不落关系库） |
| 知识库域：`knowledge_bases`、`documents`、`segments` | 智能助手相关表（后续版本规划） |
| 工具域：`tools`；Agent 域：`agents`、`agent_versions` | 对象存储 MinIO 中知识库文件本体（仅记录 `documents.minio_path`） |
| Redis 验证码键空间 | refresh token、服务端 token 黑名单、权限缓存、分布式锁（不在本期范围） |

### 1.3 术语

| 术语 | 说明 |
|------|------|
| 逻辑删除 | 本期不使用软删除；所有删除均为物理删除，通过外键 `ON DELETE` 策略维护引用完整性 |
| 版本快照 | `prompt_versions`、`agent_versions` 记录发布时刻的内容/配置副本，通过 `is_current` 标记当前版本 |
| 通配权限 | `模块:*` 形式权限码，由后端授权逻辑按模块通配匹配；新库初始化不创建通配权限记录 |
| 幂等初始化 | 初始化脚本可重复执行，不产生重复数据、不覆盖用户自定义数据 |

---

## 2. 技术选型与部署架构

### 2.1 存储组件与边界

| 组件 | 选型 | 当前开发形态 | 生产形态 | 存储内容 |
|------|------|--------------|----------|----------|
| 关系型数据库 | MySQL 8.4 | SQLite（`sqlite+aiosqlite:///./chenguang.db`） | MySQL 8.4 · InnoDB · `utf8mb4_unicode_ci`（`docker/docker-compose.yaml`） | 全部业务实体、版本快照、RBAC 关系 |
| 缓存 | Redis | `fakeredis`（内存实现，进程退出即失效） | Redis（`requirepass` + AOF `appendonly yes`） | 图片验证码 `captcha:{uuid}` |
| 对象存储 | MinIO | 启动时尝试建桶，不可用不阻断启动 | MinIO | 知识库原始文档；关系库仅保存 `documents.minio_path` |
| 数据库迁移 | Alembic | 复用 `settings.DATABASE_URL` 的异步环境 | 同左 | 管理 `alembic_version` 表（不在 `script.sql` 中创建） |

### 2.2 总体数据架构

```
React 前端 ──HTTP/JSON──> FastAPI 后端
                              │
              ┌───────────────┼────────────────┐
              ▼               ▼                ▼
      MySQL 8.4(生产)     Redis           MinIO
      / SQLite(开发)   captcha:{uuid}   knowledge-docs 桶
              │
              └── 15 张业务表
                  ├── RBAC 域（5）
                  ├── 模型域（2）
                  ├── Prompt 域（2）
                  ├── 知识库域（3）
                  └── 工具 / Agent 域（3）
```

### 2.3 设计原则

1. **主键统一**：所有实体继承 `BaseModel`，主键 `id BIGINT AUTO_INCREMENT`（SQLite 为 `INTEGER PRIMARY KEY`），并自带审计字段 `created_at`、`updated_at`。
2. **命名统一**：表名小写下划线复数；外键列 `<实体>_id`；关联表使用复合主键自然防重。
3. **围绕查询建索引**：除唯一约束外，按列表分页、外键关联、状态筛选、当前版本查询四类路径建立二级索引（见第 6 章）。
4. **数据库约束与业务校验互补**：状态/类型枚举、数值范围、编码格式用 `CHECK` 约束兜底；跨行规则（`is_default` 唯一、`is_current` 唯一、计数一致性）仍由 Service 层事务保证。
5. **版本数据不可变**：`prompt_versions`、`agent_versions` 只插入不更新正文/配置，回滚仅切换 `is_current` 与主表当前值。

---

## 3. 概念模型设计

概念模型以实体—关系视角描述平台核心对象与基数，按领域分为四个分区：RBAC、模型、内容（Prompt + 知识库）、Agent 与工具。

![数据库概念模型 ER 图](er-conceptual.png)

> 图像源文件：[er-conceptual.html](er-conceptual.html)；PNG 分辨率 3520 × 2800（2× 渲染，居中显示）。

### 3.1 实体清单

| 领域 | 实体（表名） | 中文含义 | 关键属性（概念层） |
|------|--------------|----------|--------------------|
| RBAC | `users` | 用户 | 用户名、邮箱、启用状态、是否超级管理员 |
| RBAC | `roles` | 角色 | 角色编码、名称、描述 |
| RBAC | `permissions` | 权限 | 权限编码（`模块:操作`）、名称、描述 |
| RBAC | `user_roles` | 用户—角色 | 用户 ID、角色 ID（复合主键） |
| RBAC | `role_permissions` | 角色—权限 | 角色 ID、权限 ID（复合主键） |
| 模型 | `model_providers` | 模型供应商 | 名称、类型、连接状态、端点、密钥 |
| 模型 | `models` | 大语言模型 | 模型标识、显示名、能力、上下文、价格、默认标记 |
| Prompt | `prompts` | Prompt 模板 | 名称、分类、正文、变量、版本、状态 |
| Prompt | `prompt_versions` | Prompt 版本 | 版本号、内容快照、变更说明、当前标记 |
| 知识库 | `knowledge_bases` | 知识库 | 名称、状态、文档/分段计数、分段与检索配置 |
| 知识库 | `documents` | 文档 | 文件名、类型、存储路径、处理状态、分段数 |
| 知识库 | `segments` | 文档分段 | 位置序号、内容、字数、Token 数、命中次数 |
| 工具 | `tools` | 工具 | 名称、类型、状态、配置、Function Calling 定义 |
| Agent | `agents` | Agent | 名称、类型、状态、绑定模型、配置、版本 |
| Agent | `agent_versions` | Agent 版本 | 版本号、配置快照、变更说明、当前标记 |

### 3.2 关系与基数

| 关系 | 基数 | 外键 / 实现方式 | 删除策略 |
|------|------|------------------|----------|
| `users` — `user_roles` — `roles` | M : N | `user_roles.user_id`、`user_roles.role_id` | CASCADE |
| `roles` — `role_permissions` — `permissions` | M : N | `role_permissions.role_id`、`role_permissions.permission_id` | CASCADE |
| `model_providers` → `models` | 1 : N | `models.provider_id` | CASCADE |
| `models` → `agents` | 0..1 : N | `agents.model_id`（可空） | SET NULL |
| `prompts` → `prompt_versions` | 1 : N | `prompt_versions.prompt_id` | CASCADE |
| `knowledge_bases` → `documents` | 1 : N | `documents.knowledge_base_id` | CASCADE |
| `documents` → `segments` | 1 : N | `segments.document_id` | CASCADE |
| `knowledge_bases` → `segments` | 1 : N（冗余归属） | `segments.knowledge_base_id` | CASCADE |
| `agents` → `agent_versions` | 1 : N | `agent_versions.agent_id` | CASCADE |
| `agents` ⇢ `prompts` / `knowledge_bases` / `tools` | 逻辑引用 | `agents.config` JSON 中的 `prompt` / `rag` / `tools` 键，**无数据库外键** | 由应用层维护 |

> 说明：`tools` 在数据库中为独立实体，不设外键；`agents` 与 Prompt、知识库、工具之间的关联为逻辑引用，删除被引用对象不会自动清理 `agents.config`，属于应用层一致性问题（见第 12 章）。

---

## 4. 逻辑与物理模型设计

### 4.1 物理模型 ER 图

![数据库物理模型 ER 图](er-physical.png)

> 图像源文件：[er-physical.html](er-physical.html)；PNG 分辨率 4480 × 2880（2× 渲染，居中显示）。图中每张表展示主键、外键与核心业务列，溢出列以 `+ N more columns` 标注；完整字段见第 5 章数据字典与 [script.sql](script.sql)。

### 4.2 物理表清单

| 序号 | 表名 | 中文名 | 所属域 | 主要关系 |
|------|------|--------|--------|----------|
| 1 | `users` | 用户表 | RBAC | 1:N `user_roles` |
| 2 | `roles` | 角色表 | RBAC | 1:N `user_roles`、`role_permissions` |
| 3 | `permissions` | 权限表 | RBAC | 1:N `role_permissions` |
| 4 | `user_roles` | 用户—角色关联表 | RBAC | 复合主键（`user_id`, `role_id`） |
| 5 | `role_permissions` | 角色—权限关联表 | RBAC | 复合主键（`role_id`, `permission_id`） |
| 6 | `model_providers` | 模型供应商表 | 模型 | 1:N `models` |
| 7 | `models` | 大语言模型表 | 模型 | N:1 `model_providers`；1:N `agents`（SET NULL） |
| 8 | `prompts` | Prompt 模板表 | Prompt | 1:N `prompt_versions` |
| 9 | `prompt_versions` | Prompt 版本表 | Prompt | N:1 `prompts` |
| 10 | `knowledge_bases` | 知识库表 | 知识库 | 1:N `documents`、`segments` |
| 11 | `documents` | 知识库文档表 | 知识库 | N:1 `knowledge_bases`；1:N `segments` |
| 12 | `segments` | 文档分段表 | 知识库 | N:1 `documents`、`knowledge_bases` |
| 13 | `tools` | 工具表 | 工具 | 独立实体（逻辑被 Agent 引用） |
| 14 | `agents` | Agent 表 | Agent | N:1 `models`（SET NULL）；1:N `agent_versions` |
| 15 | `agent_versions` | Agent 版本表 | Agent | N:1 `agents` |

> 另：`alembic_version` 表由 Alembic 工具自动创建与维护，不属于业务设计范围，因此 `script.sql` 不包含该表。共 15 张业务表（7 张基础/主表 + 4 张子表 + 2 张关联表 + 2 张版本表，按域统计：RBAC 5 + 模型 2 + Prompt 2 + 知识库 3 + 工具/Agent 3）。PRD 第 4.2 节称“5 张 RBAC 表 + 10 张业务表”，其中 10 张业务表在本报告中按域细分为模型 2、Prompt 2、知识库 3、工具 1、Agent 2。

### 4.3 通用字段约定

所有表均包含以下 3 个字段（由 `BaseModel` 统一提供）：

| 字段 | MySQL 类型 | 空 | 默认 | 说明 |
|------|-----------|----|------|------|
| `id` | `BIGINT` | 否 | `AUTO_INCREMENT` | 主键；SQLite 使用 `INTEGER PRIMARY KEY AUTOINCREMENT` 变体 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | 更新时间 |

### 4.4 物理设计关键决策

| 决策点 | 方案 | 理由 |
|--------|------|------|
| 主键类型 | 自增 `BIGINT` | 与 ORM 一致；单机/中小规模足够；避免 UUID 索引碎片 |
| 布尔字段 | MySQL `TINYINT(1)`（ORM `Boolean`） | SQLAlchemy 在 MySQL 下即映射为 TINYINT(1)，0/1 语义清晰 |
| 枚举字段 | `VARCHAR` + `CHECK` 约束 | 保留可扩展性，同时阻止非法值写入；不采用 MySQL `ENUM` 以便迁移 |
| 可变结构 | `JSON`（`tags`、`variables`、`config`、`function_definition`） | 与 ORM `JSON` 类型一致，结构随功能演进不频繁改表 |
| 金额/比率 | `DECIMAL`（价格 `DECIMAL(10,6)`、成功率 `DECIMAL(5,2)`） | 避免浮点累计误差；注意 SQLAlchemy `Numeric` 在 SQLite 中以 NUMERIC 存储 |
| 时间字段 | `DATETIME`（无时区） | 与 ORM `DateTime` 一致；应用层统一写入本地时间/UTC，上线前需明确时区约定（见 12.4） |
| 删除策略 | 物理删除 + 外键 `ON DELETE` | 与 ORM `cascade="all, delete-orphan"`、`ondelete` 声明一致 |
| 表字符集 | `utf8mb4` / `utf8mb4_unicode_ci` | 支持中文、Emoji 与大小写不敏感的唯一约束比较 |
| 外键约束 | InnoDB 外键 + 显式索引 | 保障引用完整性；MySQL 为外键列自动建索引，本设计仍显式命名二级索引便于 SQLite 与运维识别 |

---

## 5. 数据字典

> 约定：`PK` 主键、`FK` 外键、`UQ` 唯一、`NN` 非空。所有表默认包含 `id`、`created_at`、`updated_at`，在下文各表中一并列出。

### 5.1 `users`（用户表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 用户 ID |
| `username` | `VARCHAR(50)` | 否 | — | UQ（`ix_users_username`） | 用户名 |
| `email` | `VARCHAR(100)` | 否 | — | UQ（`ix_users_email`） | 邮箱 |
| `hashed_password` | `VARCHAR(255)` | 否 | — | — | bcrypt 密码哈希，禁止出现在任何响应 |
| `is_active` | `TINYINT(1)` | 否 | `1` | — | 是否启用 |
| `is_superuser` | `TINYINT(1)` | 否 | `0` | — | 是否超级管理员；超管绕过权限码校验 |
| `last_login` | `DATETIME` | 是 | `NULL` | — | 最后登录时间 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.2 `roles`（角色表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 角色 ID |
| `code` | `VARCHAR(100)` | 否 | — | UQ（`uq_roles_code`） | 角色编码，如 `admin`、`operator` |
| `name` | `VARCHAR(100)` | 否 | — | — | 角色名称 |
| `description` | `VARCHAR(200)` | 是 | `NULL` | — | 角色描述 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.3 `permissions`（权限表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 权限 ID |
| `code` | `VARCHAR(100)` | 否 | — | UQ（`uq_permissions_code`）、CHECK 格式 | 权限编码，格式 `模块:操作` 或 `模块:*` |
| `name` | `VARCHAR(100)` | 否 | — | — | 权限名称 |
| `description` | `VARCHAR(200)` | 是 | `NULL` | — | 权限描述 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

> CHECK：`code REGEXP '^[a-z][a-z0-9_]*:(\\*|[a-z][a-z0-9_]*)$'`。

### 5.4 `user_roles`（用户—角色关联表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `user_id` | `BIGINT` | 否 | — | PK, FK → `users.id` CASCADE | 用户 ID |
| `role_id` | `BIGINT` | 否 | — | PK, FK → `roles.id` CASCADE；`idx_user_roles_role_id` | 角色 ID |

### 5.5 `role_permissions`（角色—权限关联表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `role_id` | `BIGINT` | 否 | — | PK, FK → `roles.id` CASCADE | 角色 ID |
| `permission_id` | `BIGINT` | 否 | — | PK, FK → `permissions.id` CASCADE；`idx_role_permissions_permission_id` | 权限 ID |

### 5.6 `model_providers`（模型供应商表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 供应商 ID |
| `name` | `VARCHAR(100)` | 否 | — | `idx_model_providers_name`（业务层唯一校验） | 供应商名称，重复返回 `40001` |
| `type` | `VARCHAR(50)` | 否 | — | CHECK 枚举 | `openai` / `anthropic` / `aliyun` / `azure` / `local` / `custom` |
| `status` | `VARCHAR(50)` | 否 | `'disconnected'` | CHECK 枚举 | `connected` / `disconnected` / `error` |
| `endpoint` | `VARCHAR(500)` | 否 | — | — | API 端点地址 |
| `api_key` | `TEXT` | 是 | `NULL` | — | API 密钥（敏感，响应不返回） |
| `description` | `VARCHAR(500)` | 是 | `NULL` | — | 供应商描述 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.7 `models`（大语言模型表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 模型记录 ID |
| `name` | `VARCHAR(100)` | 否 | — | — | 模型显示名称 |
| `model_id` | `VARCHAR(100)` | 否 | — | UQ（`uq_models_model_id`） | 模型标识，如 `gpt-4o` |
| `provider_id` | `BIGINT` | 否 | — | FK → `model_providers.id` CASCADE；`idx_models_provider_id` | 所属供应商 ID |
| `capabilities` | `VARCHAR(500)` | 是 | `NULL` | — | 能力标签，逗号分隔 |
| `context_length` | `INT` | 否 | `4096` | — | 上下文窗口（tokens） |
| `status` | `VARCHAR(50)` | 否 | `'available'` | — | `available` / `unavailable` / `rate_limited` |
| `input_price` | `DECIMAL(10,6)` | 否 | `0` | CHECK ≥ 0 | 输入价格（每 1K tokens） |
| `output_price` | `DECIMAL(10,6)` | 否 | `0` | CHECK ≥ 0 | 输出价格（每 1K tokens） |
| `currency` | `VARCHAR(10)` | 否 | `'USD'` | — | 货币单位 |
| `is_default` | `TINYINT(1)` | 否 | `0` | `idx_models_is_default` | 是否默认模型（全局唯一由业务层维护） |
| `description` | `TEXT` | 是 | `NULL` | — | 模型描述 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.8 `prompts`（Prompt 模板表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | Prompt ID |
| `name` | `VARCHAR(200)` | 否 | — | — | 名称 |
| `description` | `VARCHAR(500)` | 是 | `NULL` | — | 描述 |
| `category` | `VARCHAR(50)` | 否 | `'general'` | `idx_prompts_category` | 分类 |
| `tags` | `JSON` | 是 | `NULL` | — | 标签数组，如 `["客服","问答"]` |
| `content` | `TEXT` | 否 | — | — | 正文内容 |
| `variables` | `JSON` | 是 | `NULL` | — | 变量定义数组 |
| `version` | `VARCHAR(50)` | 否 | `'v0.1'` | — | 当前版本号 |
| `status` | `VARCHAR(50)` | 否 | `'draft'` | CHECK 枚举；`idx_prompts_status` | `draft` / `published` |
| `created_by` | `VARCHAR(100)` | 是 | `NULL` | — | 创建者 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.9 `prompt_versions`（Prompt 版本表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 版本 ID |
| `prompt_id` | `BIGINT` | 否 | — | FK → `prompts.id` CASCADE | 所属 Prompt |
| `version` | `VARCHAR(50)` | 否 | — | UQ（`prompt_id`, `version`） | 版本号 |
| `content` | `TEXT` | 否 | — | — | 内容快照 |
| `changelog` | `VARCHAR(500)` | 是 | `NULL` | — | 变更说明 |
| `is_current` | `TINYINT(1)` | 否 | `0` | `idx_prompt_versions_current` | 是否当前版本 |
| `published_by` | `VARCHAR(100)` | 是 | `NULL` | — | 发布者 |
| `published_at` | `DATETIME` | 是 | `NULL` | — | 发布时间 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.10 `knowledge_bases`（知识库表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 知识库 ID |
| `name` | `VARCHAR(200)` | 否 | — | — | 知识库名称 |
| `description` | `VARCHAR(500)` | 是 | `NULL` | — | 描述 |
| `status` | `VARCHAR(50)` | 否 | `'empty'` | CHECK 枚举；`idx_knowledge_bases_status` | `ready` / `indexing` / `error` / `empty` |
| `document_count` | `INT` | 否 | `0` | — | 文档数量（冗余计数） |
| `segment_count` | `INT` | 否 | `0` | — | 分段数量（冗余计数） |
| `embedding_model` | `VARCHAR(100)` | 否 | `'text-embedding-ada-002'` | — | 向量化模型 |
| `chunk_method` | `VARCHAR(20)` | 否 | `'fixed'` | CHECK 枚举 | `fixed` / `sentence` / `paragraph` |
| `chunk_size` | `INT` | 否 | `500` | CHECK 100–2000 | 分段大小（tokens） |
| `chunk_overlap` | `INT` | 否 | `50` | CHECK 0–500 | 重叠大小（tokens） |
| `retrieval_strategy` | `VARCHAR(20)` | 否 | `'hybrid'` | CHECK 枚举 | `vector` / `fulltext` / `hybrid` |
| `top_k` | `INT` | 否 | `5` | CHECK 1–20 | 返回结果数 |
| `similarity_threshold` | `FLOAT` | 否 | `0.7` | CHECK 0–1 | 相似度阈值 |
| `created_by` | `VARCHAR(100)` | 是 | `NULL` | — | 创建者 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.11 `documents`（知识库文档表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 文档 ID |
| `knowledge_base_id` | `BIGINT` | 否 | — | FK → `knowledge_bases.id` CASCADE；`idx_documents_knowledge_base_id` | 所属知识库 |
| `file_name` | `VARCHAR(500)` | 否 | — | — | 文件名 |
| `file_type` | `VARCHAR(50)` | 否 | — | — | 文件类型，如 `pdf` / `md` |
| `file_size` | `VARCHAR(50)` | 是 | `NULL` | — | 大小展示字符串，如 `4.2 KB` |
| `minio_path` | `VARCHAR(1000)` | 是 | `NULL` | — | MinIO 对象路径 |
| `status` | `VARCHAR(50)` | 否 | `'pending'` | CHECK 枚举；`idx_documents_status` | `pending` / `processing` / `completed` / `failed` |
| `segment_count` | `INT` | 否 | `0` | — | 分段数量 |
| `word_count` | `INT` | 否 | `0` | — | 字数 |
| `error_message` | `TEXT` | 是 | `NULL` | — | 失败原因 |
| `uploaded_by` | `VARCHAR(100)` | 是 | `NULL` | — | 上传者 |
| `processed_at` | `DATETIME` | 是 | `NULL` | — | 处理完成时间 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间（接口字段 `uploaded_at`） |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.12 `segments`（文档分段表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 分段 ID |
| `knowledge_base_id` | `BIGINT` | 否 | — | FK → `knowledge_bases.id` CASCADE；`idx_segments_knowledge_base_id` | 所属知识库（冗余归属） |
| `document_id` | `BIGINT` | 否 | — | FK → `documents.id` CASCADE | 所属文档 |
| `position` | `INT` | 否 | — | UQ（`document_id`, `position`） | 文档内位置序号（从 1 开始） |
| `content` | `TEXT` | 否 | — | — | 分段内容 |
| `word_count` | `INT` | 否 | `0` | — | 字数 |
| `token_count` | `INT` | 否 | `0` | — | Token 数 |
| `hit_count` | `INT` | 否 | `0` | — | 检索命中次数 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.13 `tools`（工具表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 工具 ID |
| `name` | `VARCHAR(200)` | 否 | — | UQ（`uq_tools_name`） | 工具名称，重复返回 `44001` |
| `description` | `TEXT` | 是 | `NULL` | — | 描述 |
| `type` | `VARCHAR(50)` | 否 | — | CHECK 枚举 | `builtin` / `http_api` / `custom_function` |
| `status` | `VARCHAR(50)` | 否 | `'disabled'` | CHECK 枚举；`idx_tools_status` | `enabled` / `disabled` / `error` |
| `config` | `JSON` | 是 | `NULL` | — | 工具配置（因类型而异） |
| `function_definition` | `JSON` | 是 | `NULL` | — | OpenAI Function Calling 定义 |
| `call_count_7d` | `INT` | 否 | `0` | — | 近 7 天调用次数 |
| `success_rate` | `DECIMAL(5,2)` | 否 | `0` | CHECK 0–100 | 成功率 % |
| `avg_latency` | `INT` | 否 | `0` | — | 平均延迟（ms） |
| `created_by` | `VARCHAR(100)` | 是 | `NULL` | — | 创建者 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.14 `agents`（Agent 表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | Agent ID |
| `name` | `VARCHAR(200)` | 否 | — | — | Agent 名称 |
| `description` | `TEXT` | 是 | `NULL` | — | 描述 |
| `type` | `VARCHAR(50)` | 否 | — | CHECK 枚举；`idx_agents_type` | `conversation` / `tool` / `analysis` / `creative` / `workflow` |
| `status` | `VARCHAR(50)` | 否 | `'draft'` | CHECK 枚举；`idx_agents_status` | `active` / `inactive` / `error` / `draft` |
| `model_id` | `BIGINT` | 是 | `NULL` | FK → `models.id` SET NULL；`idx_agents_model_id` | 关联模型 ID；模型删除后置空 |
| `config` | `JSON` | 是 | `NULL` | — | Agent 完整配置（嵌套结构见 5.16） |
| `success_rate` | `DECIMAL(5,2)` | 否 | `0` | CHECK 0–100 | 成功率 % |
| `call_count_7d` | `INT` | 否 | `0` | — | 近 7 天调用次数 |
| `version` | `VARCHAR(50)` | 否 | `'v0.1'` | — | 当前版本号 |
| `created_by` | `VARCHAR(100)` | 是 | `NULL` | — | 创建者 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.15 `agent_versions`（Agent 版本表）

| 字段 | 类型 | 空 | 默认 | 键/约束 | 说明 |
|------|------|----|------|---------|------|
| `id` | `BIGINT` | 否 | 自增 | PK | 版本 ID |
| `agent_id` | `BIGINT` | 否 | — | FK → `agents.id` CASCADE | 所属 Agent |
| `version` | `VARCHAR(50)` | 否 | — | UQ（`agent_id`, `version`） | 版本号 |
| `config` | `JSON` | 是 | `NULL` | — | 该版本配置快照 |
| `changelog` | `VARCHAR(500)` | 是 | `NULL` | — | 变更说明 |
| `is_current` | `TINYINT(1)` | 否 | `0` | `idx_agent_versions_current` | 是否当前版本 |
| `published_by` | `VARCHAR(100)` | 是 | `NULL` | — | 发布者 |
| `published_at` | `DATETIME` | 是 | `NULL` | — | 发布时间 |
| `created_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP` | — | 创建时间 |
| `updated_at` | `DATETIME` | 否 | `CURRENT_TIMESTAMP ON UPDATE` | — | 更新时间 |

### 5.16 JSON 字段结构约定

| 表.字段 | 结构 | 说明 |
|---------|------|------|
| `prompts.tags` | `string[]` | 标签数组 |
| `prompts.variables` | `{name, type, description?, default_value?, required?}[]` | `type` ∈ `string` / `number` / `boolean` / `text` |
| `tools.config` | 依 `type` 而异的对象 | 如 HTTP 工具 `{method, url, headers?}`；内置工具 `{precision}` / `{timeout, memory_limit}` |
| `tools.function_definition` | `{name, description, parameters}` | OpenAI Function Calling 格式 |
| `agents.config` / `agent_versions.config` | `{model?, prompt?, rag?, tools?, advanced?}`（PRD V3 目标结构） | 现状前端与种子数据使用扁平 snake_case 键（`system_prompt`、`temperature`、`max_tokens`、`rag_enabled`、`knowledge_base` 等），且后端 `AgentConfigSchema` 尚未兼容，详见 12.2 风险 R-02 |

---

## 6. 索引与约束设计

### 6.1 主键与唯一约束

| 表 | 索引/约束名 | 列 | 类型 | 设计目的 |
|----|-------------|----|------|----------|
| `users` | `PRIMARY` | `id` | PK | 主键 |
| `users` | `ix_users_username` | `username` | UNIQUE | 用户名唯一、登录查询 |
| `users` | `ix_users_email` | `email` | UNIQUE | 邮箱唯一 |
| `roles` | `uq_roles_code` | `code` | UNIQUE | 角色编码唯一 |
| `permissions` | `uq_permissions_code` | `code` | UNIQUE | 权限编码唯一（授权判定按 code） |
| `user_roles` | `PRIMARY` | (`user_id`, `role_id`) | 复合 PK | 防重复关联；按用户加载角色 |
| `role_permissions` | `PRIMARY` | (`role_id`, `permission_id`) | 复合 PK | 防重复关联；按角色加载权限 |
| `models` | `uq_models_model_id` | `model_id` | UNIQUE | 模型标识唯一 |
| `prompt_versions` | `uq_prompt_versions_prompt_version` | (`prompt_id`, `version`) | UNIQUE | 同一 Prompt 版本号唯一 ★ |
| `segments` | `uq_segments_document_position` | (`document_id`, `position`) | UNIQUE | 同一文档分段序号唯一 ★ |
| `tools` | `uq_tools_name` | `name` | UNIQUE | 工具名称唯一 |
| `agent_versions` | `uq_agent_versions_agent_version` | (`agent_id`, `version`) | UNIQUE | 同一 Agent 版本号唯一 ★ |

> ★ 标记为本次物理设计在 ORM 之外**新增的唯一约束**。ORM 当前未声明这 3 个唯一约束；上线前需通过 Alembic 迁移（或等价 DDL）与 ORM 模型同步，否则 SQLAlchemy `create_all` 生成的 SQLite 库与 `script.sql` 生成的 MySQL 库会存在约束差异。

### 6.2 二级索引（查询优化）

| 表 | 索引名 | 列 | 支撑查询 |
|----|--------|----|----------|
| `user_roles` | `idx_user_roles_role_id` | `role_id` | 按角色反查用户 |
| `role_permissions` | `idx_role_permissions_permission_id` | `permission_id` | 按权限反查角色 |
| `model_providers` | `idx_model_providers_name` | `name` | 业务层名称查重（`40001`） |
| `models` | `idx_models_provider_id` | `provider_id` | 按供应商筛选模型（`GET /models?provider_id=`）、删除级联 |
| `models` | `idx_models_is_default` | `is_default` | 默认模型选择 |
| `prompts` | `idx_prompts_status` | `status` | 状态筛选 |
| `prompts` | `idx_prompts_category` | `category` | 分类筛选 |
| `prompt_versions` | `idx_prompt_versions_current` | (`prompt_id`, `is_current`) | 查询当前版本 |
| `knowledge_bases` | `idx_knowledge_bases_status` | `status` | 状态筛选 |
| `documents` | `idx_documents_knowledge_base_id` | `knowledge_base_id` | 文档列表分页、级联 |
| `documents` | `idx_documents_status` | `status` | 待处理/失败文档筛选与重试 |
| `segments` | `idx_segments_knowledge_base_id` | `knowledge_base_id` | 分段列表按知识库过滤、级联 |
| `tools` | `idx_tools_status` | `status` | 启用/禁用筛选 |
| `agents` | `idx_agents_model_id` | `model_id` | 按模型统计/筛选、SET NULL 级联 |
| `agents` | `idx_agents_status` | `status` | 状态筛选 |
| `agents` | `idx_agents_type` | `type` | 类型筛选 |
| `agent_versions` | `idx_agent_versions_current` | (`agent_id`, `is_current`) | 查询当前版本 |

> 说明：`segments.document_id` 的索引由唯一约束 `uq_segments_document_position` 的最左前缀提供；`prompt_versions.prompt_id`、`agent_versions.agent_id` 的索引由对应唯一约束最左前缀提供；`models.provider_id`、`agents.model_id`、`documents.knowledge_base_id` 等外键列均有显式索引，避免 InnoDB 隐式建索引命名不可控。

### 6.3 外键与删除策略矩阵

| 子表.列 | 父表.列 | ON DELETE | ON UPDATE | 业务影响 |
|---------|---------|-----------|-----------|----------|
| `user_roles.user_id` | `users.id` | CASCADE | RESTRICT | 删除用户自动清理角色关联 |
| `user_roles.role_id` | `roles.id` | CASCADE | RESTRICT | 删除角色自动清理用户关联 |
| `role_permissions.role_id` | `roles.id` | CASCADE | RESTRICT | 删除角色自动清理权限关联 |
| `role_permissions.permission_id` | `permissions.id` | CASCADE | RESTRICT | 删除权限自动清理角色关联 |
| `models.provider_id` | `model_providers.id` | CASCADE | RESTRICT | 删除供应商级联删除其模型（需前端二次确认提示影响范围） |
| `agents.model_id` | `models.id` | SET NULL | RESTRICT | 删除模型后 Agent 保留但解除模型绑定 |
| `prompt_versions.prompt_id` | `prompts.id` | CASCADE | RESTRICT | 删除 Prompt 级联删除全部版本 |
| `documents.knowledge_base_id` | `knowledge_bases.id` | CASCADE | RESTRICT | 删除知识库级联删除文档与分段（应用层需同步清理 MinIO 对象） |
| `segments.document_id` | `documents.id` | CASCADE | RESTRICT | 删除文档级联删除分段 |
| `segments.knowledge_base_id` | `knowledge_bases.id` | CASCADE | RESTRICT | 冗余外键，随知识库级联删除 |
| `agent_versions.agent_id` | `agents.id` | CASCADE | RESTRICT | 删除 Agent 级联删除全部版本 |

### 6.4 表级 CHECK 约束

| 表 | 约束名 | 规则 |
|----|--------|------|
| `permissions` | `ck_permissions_code_format` | `code` 匹配 `模块:操作` / `模块:*` 格式 |
| `model_providers` | `ck_model_providers_type` / `ck_model_providers_status` | 枚举白名单 |
| `models` | `ck_models_prices_non_negative` | `input_price >= 0 AND output_price >= 0` |
| `prompts` | `ck_prompts_status` | `draft` / `published` |
| `knowledge_bases` | `ck_knowledge_bases_status`、`ck_knowledge_bases_chunk_method`、`ck_knowledge_bases_retrieval_strategy`、`ck_knowledge_bases_chunk_size`、`ck_knowledge_bases_chunk_overlap`、`ck_knowledge_bases_top_k`、`ck_knowledge_bases_similarity_threshold` | 状态/策略枚举 + 数值范围（100–2000、0–500、1–20、0–1） |
| `documents` | `ck_documents_status` | `pending` / `processing` / `completed` / `failed` |
| `tools` | `ck_tools_type`、`ck_tools_status`、`ck_tools_success_rate` | 枚举白名单 + 成功率 0–100 |
| `agents` | `ck_agents_type`、`ck_agents_status`、`ck_agents_success_rate` | 枚举白名单 + 成功率 0–100 |

> 兼容性提示：MySQL 8.0.16+ 与 SQLite 3.37+ 均支持 `CHECK` 约束。当前本地 SQLite 库由 ORM `create_all` 生成，不含这些 `CHECK`；上线 MySQL 时才会由 `script.sql` 生效。注意 `ck_agents_type` 会提前暴露 PRD P-13 问题：前端创建页默认值 `conversational` 与 `analytical` 不在枚举内，实施前必须修正（见 12.2）。

---

## 7. 状态枚举与业务规则映射

### 7.1 状态与枚举汇总

| 实体 | 字段 | 取值 |
|------|------|------|
| `users` | `is_active` / `is_superuser` | `0` / `1` |
| `model_providers` | `type` | `openai` / `anthropic` / `aliyun` / `azure` / `local` / `custom` |
| `model_providers` | `status` | `connected` / `disconnected` / `error` |
| `models` | `status` | `available` / `unavailable` / `rate_limited` |
| `prompts` | `status` | `draft` / `published` |
| `prompt_versions` | `is_current` | `0` / `1`（同一 `prompt_id` 至多一条为 1） |
| `knowledge_bases` | `status` | `ready` / `indexing` / `error` / `empty` |
| `knowledge_bases` | `chunk_method` | `fixed` / `sentence` / `paragraph` |
| `knowledge_bases` | `retrieval_strategy` | `vector` / `fulltext` / `hybrid` |
| `documents` | `status` | `pending` / `processing` / `completed` / `failed` |
| `tools` | `type` | `builtin` / `http_api` / `custom_function` |
| `tools` | `status` | `enabled` / `disabled` / `error` |
| `agents` | `type` | `conversation` / `tool` / `analysis` / `creative` / `workflow` |
| `agents` | `status` | `active` / `inactive` / `error` / `draft` |
| `agent_versions` | `is_current` | `0` / `1`（同一 `agent_id` 至多一条为 1） |

### 7.2 跨行一致性规则（由 Service 事务保证）

| 规则 | 涉及表 | 说明 / 改进建议 |
|------|--------|------------------|
| 全局唯一默认模型 | `models.is_default` | 创建/更新 `is_default=1` 时，同事务将其他模型置 0 |
| 唯一当前版本 | `prompt_versions.is_current`、`agent_versions.is_current` | 发布/回滚时同事务清空旧标记并设置新标记；可考虑使用生成列 + 唯一索引在 DB 层强制（MySQL 8.0 可加 `current_key` 生成列） |
| 版本号递增 | `prompts.version`、`agents.version`、版本表 `version` | 需在事务内串行更新；配合唯一约束 `(entity_id, version)` 防止并发冲突 |
| 计数冗余 | `knowledge_bases.document_count/segment_count`、`documents.segment_count` | 文档上传/删除、分段编辑/删除时同事务更新；建议增加定期核对任务 |
| 文档重试 | `documents.status` | 仅 `failed` 可重试，重试重置为 `pending` 并清零分段计数（否则 `43011`） |
| 发布后状态 | `agents.status` | 发布新版本后置为 `inactive`，需手动启动 |
| 逻辑引用 | `agents.config` | `prompt` / `rag` / `tools` 无外键；删除 Prompt/知识库/工具时建议增加引用检查或提示 |

---

## 8. 初始化数据设计

### 8.1 RBAC 初始化（对应 PRD 6.9 / 6.10）

| 数据 | 数量 | 说明 |
|------|------|------|
| `permissions` | 46 | 9 个模块的细粒度权限码：user 5、role 5、permission 4、provider 5、model 4、prompt 5、knowledge 7、tool 6、agent 5。新库不创建 `模块:*` 通配记录；既有库中的通配记录保留 |
| `roles` | 2 | `admin`（管理员）、`operator`（运营人员） |
| `role_permissions` | 78 | `admin` 46 项全部权限；`operator` 32 项业务模块权限（provider 5 + model 4 + prompt 5 + knowledge 7 + tool 6 + agent 5），不含 `user:*`、`role:*`、`permission:*` |
| `users` | 2 | `admin` / `123456`（`is_superuser=1`、关联 `admin` 角色）；`operator` / `123456`（`is_superuser=0`、关联 `operator` 角色）。脚本仅保存 bcrypt 哈希 |
| `user_roles` | 2 | admin→admin、operator→operator |

权限清单（46 项）：

| 模块 | 权限码 |
|------|--------|
| user（5） | `user:list`、`user:create`、`user:update`（预留）、`user:delete`、`user:assign` |
| role（5） | `role:list`、`role:create`、`role:update`、`role:delete`、`role:assign` |
| permission（4） | `permission:list`、`permission:create`、`permission:update`、`permission:delete` |
| provider（5） | `provider:list`、`provider:create`、`provider:update`、`provider:delete`、`provider:test` |
| model（4） | `model:list`、`model:create`、`model:update`、`model:delete` |
| prompt（5） | `prompt:list`、`prompt:create`、`prompt:update`、`prompt:delete`、`prompt:publish` |
| knowledge（7） | `knowledge:list`、`knowledge:create`、`knowledge:update`、`knowledge:delete`、`knowledge:document`、`knowledge:segment`、`knowledge:test` |
| tool（6） | `tool:list`、`tool:create`、`tool:update`、`tool:delete`、`tool:operate`、`tool:test` |
| agent（5） | `agent:list`、`agent:create`、`agent:update`、`agent:delete`、`agent:operate` |

### 8.2 业务演示数据（对齐 `init_data.py` 现状）

| 表 | 条数 | 内容概要 |
|----|------|----------|
| `model_providers` | 5 | OpenAI、Anthropic、阿里云通义千问、智谱AI、DeepSeek |
| `models` | 10 | GPT-4o（默认）、GPT-4o Mini、Claude 3.5 Sonnet/Haiku、Qwen-Max/Plus、GLM-4/4-Flash、DeepSeek Chat/Coder |
| `prompts` | 4 | 智能客服助手、代码审查专家、文案润色助手、多语言翻译 |
| `prompt_versions` | 4 | 每个 Prompt 一条 `v1.0` 当前版本快照 |
| `knowledge_bases` | 3 | 产品帮助中心、公司规章制度、技术知识库 |
| `documents` | 4 | 快速入门指南.md、常见问题FAQ.md（产品帮助中心），员工考勤制度.pdf（公司规章制度），后端架构设计.md（技术知识库） |
| `segments` | 8 | 文档分段内容（产品帮助中心 4 段、公司规章制度 2 段、技术知识库 2 段；每段含位置序号、字数、Token 数、命中次数） |
| `tools` | 4 | 天气查询、网络搜索、计算器、代码执行器 |
| `agents` | 4 | 智能客服助手（conversation）、代码审查助手（analysis）、营销文案生成器（creative）、数据分析助手（analysis） |
| `agent_versions` | 4 | 每个 Agent 一条当前版本快照 |

> 核对：`init_data.py` 中 `KNOWLEDGE_DEFS` 共 3 个知识库，文档为 2 + 1 + 1 = 4 篇，分段为 4 + 2 + 2 = 8 段，与知识库表 `document_count/segment_count` 种子值（2/4、1/2、1/2）一致。上线后建议由 Service 层统一维护冗余计数。

### 8.3 幂等策略（`init_data.sql`）

1. **权限**：`INSERT ... ON DUPLICATE KEY UPDATE` 按 `code` 增量补齐并更新名称/描述，不删除自定义权限。
2. **角色**：按 `code` upsert `admin`、`operator`，不覆盖其他自定义角色。
3. **默认角色权限**：仅清除 `admin`、`operator` 两个默认角色的 `role_permissions` 后按清单重建（等价于差量修正），自定义角色权限不受影响。
4. **账号**：`WHERE NOT EXISTS` 仅创建缺失的 `admin` / `operator` 账号，不覆盖既有密码与启用状态；`user_roles` 使用 `INSERT IGNORE` 幂等关联。
5. **业务演示数据**：仅在对应主表为空时写入（`WHERE NOT EXISTS (SELECT 1 FROM 表)`）；`models` 额外使用 `INSERT IGNORE` 按唯一 `model_id` 防重；版本、文档、分段使用自然键 + `NOT EXISTS` 逐条幂等。
6. **演示账号建议**：`operator` 为 PRD 6.10 建议项；`init_data.sql` 已纳入，便于验收权限隔离。

### 8.4 与现有 `init_data.py` 的差异及整改建议

| 差异点 | 现状 `init_data.py`（截至 2026-12-17） | `init_data.sql`（本设计） | 建议 |
|--------|-----------------------------------------|---------------------------|------|
| 权限数量 | 12 项（含 5 个 `模块:*` 通配） | 46 项细粒度权限码 + 兼容既有通配记录 | 按 PRD V2/V3 改造 `init_data.py` 的 `seed_auth` |
| 幂等条件 | `seed_auth` 在 `User` 表非空时直接返回 | 按权限码/角色/账号逐项幂等补齐 | 消除“有用户即跳过”导致的升级不可重复问题 |
| 默认角色权限 | `operator` 仅 3 个查看权限 | `operator` 32 个业务模块权限 | 以 PRD 6.10 为准更新 |
| 演示运营账号 | 无 | `operator` / `123456`（非超管） | 补充创建逻辑 |
| `user:assign`、`role:create` 等 | 缺失 | 已包含 | 同步权限清单 |

> 上线或演示环境在已有 SQLite/MySQL 库上执行 `init_data.sql` 后，应同时核对 `role_permissions` 数量（78）与 `permissions` 数量（46）。本地开发若仍以 `init_data.py` 初始化，应在实施 RBAC 任务时同步更新该脚本，避免与新库初始化口径不一致。

---

## 9. Redis（NoSQL）设计

### 9.1 键空间清单

| 键模式 | 类型 | 值 | TTL | 写入方 | 读取/删除方 | 现状 |
|--------|------|----|-----|--------|-------------|------|
| `captcha:{uuid}` | `STRING` | 4 位验证码字符串（大写字母+数字，去混淆 0/1/5） | 300 秒 | `CaptchaService.create_captcha()` | `CaptchaService.verify_captcha()`（校验后删除） | ✅ 已实现（`src/modules/captcha/service.py`） |

设计约束：

- **一次性使用**：校验通过（或校验失败/过期）后删除键，防止重放；TTL 300 秒由 `CAPTCHA_EXPIRE` 控制。
- **DB 索引**：`REDIS_DB=0`（`src/core/config.py`）。
- **序列化**：纯字符串值，无 JSON 包装。
- **不存储**：JWT 本体、用户会话、权限集合、刷新令牌、黑名单（PRD 3.2 明确刷新 token / 服务端黑名单 / 多端互斥为范围外；授权计划明确不新增权限缓存，保证权限变更下次请求即时生效）。

### 9.2 部署与持久化

| 项 | 当前开发（fakeredis） | 生产（Docker Redis） |
|----|----------------------|----------------------|
| 实现 | `fakeredis.aioredis.FakeRedis(decode_responses=True)` | `redis:latest`，`redis-server --requirepass 123456 --appendonly yes` |
| 持久化 | 无（进程退出即丢失） | AOF（`appendonly yes`）；验证码本身为短生命周期数据，丢失可重新获取 |
| 认证 | 无 | `requirepass`（建议通过环境变量注入强密码，不复用示例密码） |
| 内存策略 | — | 建议 `maxmemory` + `maxmemory-policy volatile-ttl`（仅淘汰带 TTL 的键；不建议 `allkeys-lru` 误伤未来可能新增的持久缓存键） |
| 网络 | 本机内存 | 仅内网暴露 6379；生产不建议公网映射端口 |

### 9.3 演进预留（不在本期实现）

| 预留键模式 | 用途 | 备注 |
|------------|------|------|
| `rate_limit:{scope}:{identifier}` | 登录/验证码接口限流（`INCR` + `EXPIRE`） | 后续安全加固项，不属于 PRD V3 本期范围 |
| `cache:rbac:user_perms:{user_id}` | 权限缓存（**当前明确禁用**） | 会破坏“权限变更下一次请求生效”；如未来启用需提供失效通道 |

---

## 10. SQLite 开发形态与 MySQL 上线切换

### 10.1 形态差异对照

| 维度 | SQLite（当前开发） | MySQL 8.4（上线目标） | 处理方式 |
|------|--------------------|------------------------|----------|
| 主键自增 | `INTEGER PRIMARY KEY` 才自增 | `BIGINT AUTO_INCREMENT` | ORM 使用 `BigInteger().with_variant(Integer, "sqlite")`；`script.sql` 直接使用 `BIGINT AUTO_INCREMENT` |
| 连接串 | `sqlite+aiosqlite:///./chenguang.db` | `mysql+asyncmy://user:pass@host:3306/chenguang?charset=utf8mb4` | `core/config.py:DATABASE_URL` 当前硬编码 SQLite，上线切换需改为读取 `DB_*` 环境变量（或新增 `DATABASE_URL` 配置项） |
| 布尔 | 0/1 | `TINYINT(1)` | SQLAlchemy 自动映射 |
| 时间默认值 | `CURRENT_TIMESTAMP` | `CURRENT_TIMESTAMP` + `ON UPDATE CURRENT_TIMESTAMP` | ORM `onupdate=func.now()` 在应用层更新；MySQL DDL 额外提供数据库层兜底（直连 SQL 更新时也会刷新） |
| 外键级联 | 需 `PRAGMA foreign_keys=ON` | InnoDB 默认强制 | 建议在 `src/infra/database.py` 的 SQLite 连接事件中执行 `PRAGMA foreign_keys=ON`，否则应用层 `delete_by_id` 可能残留关联行（PRD 7.3 注意项） |
| JSON | 文本存储 + JSON 函数 | 原生 `JSON` 类型 | 均为合法 JSON 文本；MySQL 可后续按需增加生成列索引 |
| CHECK 约束 | 3.37+ 支持，但 ORM `create_all` 未生成 | `script.sql` 已包含 | 建议补充 Alembic 迁移以保持两端结构一致 |
| 索引命名 | 全局唯一 | 表内唯一 | `script.sql` 索引名已全局唯一，避免迁移冲突 |
| 字符集/排序规则 | 默认 BINARY/UTF-8 | `utf8mb4_unicode_ci` | 新建库统一指定；需注意 MySQL 默认 collation 比较不区分大小写（与 SQLite 唯一约束大小写敏感行为不同） |

### 10.2 上线切换步骤（建议）

1. 修订 `src/core/config.py`：`DATABASE_URL` 支持环境变量（或按 `APP_ENV` 切换 SQLite/MySQL），准备 `DB_HOST/DB_PORT/DB_USER/DB_PASSWORD/DB_NAME`。
2. 在 MySQL 实例执行 `script.sql` 建库建表 → 执行 `init_data.sql` 初始化 RBAC 与演示数据。
3. 逐模块回归 `pytest` 与接口冒烟（重点：分页查询、JSON 字段读写、外键删除级联/SET NULL、Decimal 字段精度）。
4. 同步 ORM 模型与 Alembic 迁移，使新增的唯一约束、CHECK 约束、二级索引在开发库与生产库保持一致（Alembic `autogenerate` 后人工校对）。
5. 对象存储 MinIO 与 Redis 切换为真实服务，校验验证码生成/校验链路。
6. 备份原 SQLite 文件 `chenguang.db` 归档。

### 10.3 本地开发执行顺序（推荐）

```bash
# 开发（SQLite）：现有方式
python init_data.py          # 建表 + 演示数据（待按 PRD 更新权限初始化）
# 或
python bootstrap_db.py       # 迁移/损坏备份重建
# 上线（MySQL）
mysql -u root -p < docs/design/db/script.sql
mysql -u root -p chenguang < docs/design/db/init_data.sql
```

---

## 11. 安全、备份与运维建议

### 11.1 安全

| 项 | 要求 |
|----|------|
| 密码存储 | 仅存 bcrypt 哈希（`$2b$...`）；`hashed_password` 不出现在任何响应 Schema |
| 敏感配置 | `model_providers.api_key` 为敏感字段，响应 Schema `ProviderRead` 不返回；生产建议在应用层加密后落库（当前演示数据为明文占位） |
| 数据库账号 | 应用使用最小权限账号（仅业务库 `SELECT/INSERT/UPDATE/DELETE` + 必要外键权限），DDL 与迁移使用独立账号；禁止应用使用 root |
| Redis | 强制 `requirepass`，密码经环境变量注入；不暴露公网；禁用危险命令（`FLUSHALL`、`CONFIG` 等 rename-command，按运维规范） |
| JWT 密钥 | 现状 `src/utils/jwt_utils.py` 硬编码 `SECRET_KEY`（PRD P-08），与数据库凭据同属上线前必须整改项：改为 `.env` 配置项（如 `JWT_SECRET_KEY`）并从仓库移除 |
| 初始化脚本 | `init_data.sql` 不含明文密码，仅 bcrypt 哈希；演示账号 (123456) 仅用于演示，上线后应强制修改或禁用 |
| SQL 注入 | 应用层统一使用 SQLAlchemy 参数化；`init_data.sql` 为静态数据脚本，不拼接用户输入 |

### 11.2 备份与恢复

- **MySQL**：每日全量 `mysqldump --single-transaction --routines --triggers --default-character-set=utf8mb4 chenguang`，保留 ≥7 天；上线前执行恢复演练。业务表规模较小，全量备份可满足；如后续日志/统计数据增长，再评估 binlog 增量。
- **Redis**：AOF 已开启；验证码键可重建，不属于必须备份的数据。
- **MinIO**：知识库文件与 `documents.minio_path` 关联，对象存储需独立备份策略（版本化/跨桶复制），删除文档时应用层需同步删除对象并保持事务补偿。

### 11.3 监控与容量

- 预估核心表增长：`users/roles/permissions` 百级；`agents/prompts/tools/knowledge_bases` 百～千级；`documents/segments` 万～十万级；`prompt_versions/agent_versions` 随发布次数线性增长。当前索引与 `BIGINT` 主键可支撑。
- 建议监控：慢查询（`long_query_time=0.5s`）、连接数、`segments`/`documents` 表大小、Redis 内存与淘汰键数、验证码接口 QPS。
- 列表接口统一由 `PageParams` 限制 `page_size ≤ 100`，避免全表扫描。

---

## 12. 已知差异、风险与改进建议

| 编号 | 类型 | 描述 | 影响 | 建议 |
|------|------|------|------|------|
| R-01 | 运行时配置 | `core/config.py:DATABASE_URL` 硬编码 `sqlite+aiosqlite:///./chenguang.db`，未读取 `DB_*` 环境变量 | 无法直接切换到 MySQL | 上线前改为可配置（见 10.2） |
| R-02 | 数据契约 | Agent 配置结构前后端不一致（PRD P-10）：`AgentConfigSchema` 仅声明 `model/prompt/rag/tools/advanced` 顶层键，前端与种子数据使用扁平 snake_case 键，Pydantic 默认忽略未声明字段，保存可能丢配置 | 配置回填/回归失败，JSON 数据形状不统一 | 统一契约：后端 Schema 兼容扁平键，或前后端统一为嵌套结构并迁移种子数据 |
| R-03 | 枚举一致性 | 前端 Agent 类型默认 `conversational` 并含 `analytical`，不在 `ck_agents_type` 枚举内（PRD P-13） | MySQL 启用 CHECK 后创建 Agent 可能失败 | 修正前端默认值与下拉选项为约定枚举（`conversation` 等） |
| R-04 | 版本回滚参数 | 前端 `rollbackAgent/rollbackPrompt` 发送 `{ version }` 字符串，后端要求 `{ version_id }` 整数（PRD P-11） | 回滚接口 422 | 修复前端传参或后端契约 |
| R-05 | 约束差异 | ORM 未声明新增的 3 个唯一约束与 CHECK 约束；SQLite 开发库由 `create_all` 创建 | MySQL 与 SQLite 约束不一致，历史库升级缺约束 | 通过 Alembic 迁移同步，或在开发库执行等价 DDL |
| R-06 | SQLite 外键 | SQLite 默认 `foreign_keys=OFF`，ORM `delete_by_id` 直接批量删除可能残留关联行（PRD 7.3） | 开发环境数据不一致 | 在 SQLite 连接建立时执行 `PRAGMA foreign_keys=ON` |
| R-07 | 初始化脚本 | 现有 `init_data.py` 仍为 V1 口径（12 项权限含通配、`operator` 仅 3 项、有用户即跳过、无 `operator` 演示账号） | 用 `init_data.py` 新建库后与 PRD V3 不一致 | 按第 8.4 节改造 `init_data.py`；已有库执行 `init_data.sql` 或迁移 |
| R-08 | 敏感信息 | `SECRET_KEY` 硬编码（P-08）；`model_providers.api_key` 现有演示数据为明文占位；演示账号密码简单 | 安全风险 | 密钥入环境变量；`api_key` 加密存储；演示账号限制 |
| R-09 | 逻辑引用 | `agents.config` 对 Prompt / 知识库 / 工具为 JSON 逻辑引用，无外键 | 删除被引用对象后产生悬空引用 | 应用层删除前校验引用；文档化为已知限制 |
| R-10 | 冗余计数 | `knowledge_bases.document_count/segment_count`、`documents.segment_count` 为应用维护 | 并发/异常可能导致计数漂移 | Service 同事务维护 + 定期核对修复任务 |
| R-11 | 演示数据统计 | `init_data.py` 的 `KNOWLEDGE_DEFS` 中 `document_count`、`segment_count` 为静态声明值；`init_data.sql` 按数组实际内容生成文档 4 篇、分段 8 段，与声明一致（产品帮助中心 2 篇/4 段，公司规章制度 1 篇/2 段，技术知识库 1 篇/2 段） | 无 | 保持由 Service 维护计数；初始化脚本与 `init_data.py` 同源生成 |
| R-12 | 模型供应商名称唯一 | `model_providers.name` 无数据库唯一约束，仅业务层校验（`40001`） | 并发创建可能产生重名 | 建议后续增加唯一索引（需先清理存量重名数据）并在 ORM 声明 |
| R-13 | PRD 数据模型假设 | PRD V3 4.2 称 15 张表 = 5 张 RBAC + 10 张业务；本报告按域将 10 张业务表细分为 模型 2 + Prompt 2 + 知识库 3 + 工具 1 + Agent 2 | 文档口径差异 | 以本报告 4.2 表清单为准，建议 PRD 后续同步表述 |
| R-14 | 时区 | `DATETIME` 无时区，应用层混用本地时间与 UTC（如 JWT `iat/exp` 为 UTC，DB 时间由 `func.now()`/`datetime.now()` 生成） | 跨时区部署或夏令时存在偏差 | 约定统一 UTC 存储并在接口层转换，或改用 `TIMESTAMP`/时区字段 |

---

## 13. 交付物清单与使用说明

| 文件 | 类型 | 说明 |
|------|------|------|
| `script.sql` | MySQL 8.4 DDL | 建库 `chenguang` + 15 张表 + 索引 + CHECK 约束 + Redis 键空间说明注释；可重复执行（`CREATE TABLE IF NOT EXISTS`） |
| `init_data.sql` | MySQL 8.4 DML | 46 项权限、2 个默认角色及 78 条角色权限、2 个演示账号、业务演示数据（供应商 5、模型 10、Prompt 4 + 版本 4、知识库 3、文档 4、分段 8、工具 4、Agent 4 + 版本 4）；幂等可重复执行 |
| `DATABASE_DESIGN_REPORT.md` | Markdown | 本报告 |
| `er-conceptual.png` / `er-conceptual.html` | PNG（3520×2800）/ HTML | 概念模型 ER 图（高清、居中、含 HTML 源文件可交互查看） |
| `er-physical.png` / `er-physical.html` | PNG（4480×2880）/ HTML | 物理模型 ER 图（列类型、PK/FK/UQ/NN 标签、列级外键连线与 `ON DELETE` 动作） |

### 13.1 执行方式

```bash
# 1) 建库建表（MySQL 8.4）
mysql -u root -p < docs/design/db/script.sql
# 2) 初始化数据（可重复执行）
mysql -u root -p chenguang < docs/design/db/init_data.sql
# 3) 校验
mysql -u root -p chenguang -e "
  SELECT COUNT(*) AS tables_cnt FROM information_schema.tables WHERE table_schema='chenguang';
  SELECT COUNT(*) AS perms FROM permissions;
  SELECT r.code, COUNT(*) AS perms FROM role_permissions rp JOIN roles r ON r.id=rp.role_id GROUP BY r.code;
"
# 期望：tables_cnt=15（不含 alembic_version，若由 Alembic 管理则为 16）；perms=46；admin=46、operator=32
```

### 13.2 设计校验记录

- 概念模型与物理模型 ER 图由 `diagram-design` 技能生成，已通过该技能自带的 `self_check.py` 与 `verify_geometry.py` 检查（2 个文件、0 个问题）。
- 图形校验说明：本机 Python 环境未安装 Playwright，PNG 采用 Chrome Headless（2× 设备像素比、居中视口）渲染并人工目视检查；已确认无文本重叠、连线交叉或裁切问题，输出为高清居中图。
- `init_data.sql` 已完成结构化自检：46 个权限码唯一、admin 角色 46 项、operator 角色 32 项、全部 JSON 字面量可被解析、bcrypt 哈希可校验 `123456`、各语句引号成对。
- `script.sql` 未在本机实际 MySQL 实例执行（本机未安装 Docker/MySQL），上线前建议在测试 MySQL 8.4 实例执行一次并核对 `SHOW CREATE TABLE` 结果。

---

## 14. 评审与变更记录

| 版本 | 日期 | 说明 |
|------|------|------|
| V1.0 | 2026-12-18 | 初版：完成概念模型、物理模型、MySQL DDL/初始化脚本、Redis 键空间设计与数据库设计报告 |
