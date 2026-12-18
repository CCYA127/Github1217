-- =============================================================================
-- 辰光 Agent 平台 — 数据库建库与建表脚本（MySQL 8.4 生产形态）
-- -----------------------------------------------------------------------------
-- 文档版本 : V3.0（配套 docs/prd/PROJECT_SPEC_V3.md）
-- 编制日期 : 2026-12-18
-- 目标引擎 : MySQL 8.4 · InnoDB · utf8mb4 / utf8mb4_unicode_ci
-- 本脚本包含 :
--   1. 数据库 chenguang 创建
--   2. 15 张物理表（5 张 RBAC 表 + 10 张业务表），与 SQLAlchemy ORM 模型逐列一致
--   3. 补充索引（按实际查询路径设计）
--   4. 表级 CHECK 约束（MySQL 8.0.16+ 生效；SQLite 同样支持）
--   5. Redis 键空间说明（非关系型存储，不在 SQL 内创建）
-- 不包含 : 初始化数据（见同目录 init_data.sql）、Alembic 版本表 alembic_version
--          （由 Alembic 工具自动维护，见 docs/design/db/README 与报告 3.2 节）
-- 执行方式 : mysql -u root -p < script.sql
-- 开发形态 : 本地开发使用 SQLite（chenguang.db），ORM 模型通过
--            `BigInteger().with_variant(Integer, "sqlite")` 兼容自增主键；
--            本脚本面向上线后的 MySQL 形态。
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 1;

-- -----------------------------------------------------------------------------
-- 1. 建库
-- -----------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS `chenguang`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE `chenguang`;

-- -----------------------------------------------------------------------------
-- 2. RBAC 权限域（5 张表：users / roles / permissions / user_roles / role_permissions）
-- -----------------------------------------------------------------------------
-- 本期（RBAC）不新增表、不修改表结构；以下结构与 ORM 完全一致。

CREATE TABLE IF NOT EXISTS `users` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `username`        VARCHAR(50)  NOT NULL COMMENT '用户名（唯一）',
  `email`           VARCHAR(100) NOT NULL COMMENT '邮箱（唯一）',
  `hashed_password` VARCHAR(255) NOT NULL COMMENT 'bcrypt 密码哈希（不得出现在任何响应中）',
  `is_active`       TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '是否启用，默认 true',
  `is_superuser`    TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '是否超级管理员，默认 false；超管绕过权限码校验',
  `last_login`      DATETIME     NULL     DEFAULT NULL COMMENT '最后登录时间',
  `created_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `ix_users_username` (`username`),
  UNIQUE KEY `ix_users_email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表（RBAC）';

CREATE TABLE IF NOT EXISTS `roles` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `code`        VARCHAR(100) NOT NULL COMMENT '角色编码（唯一），如 admin / operator',
  `name`        VARCHAR(100) NOT NULL COMMENT '角色名称',
  `description` VARCHAR(200) NULL     DEFAULT NULL COMMENT '角色描述',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='角色表（RBAC）';

CREATE TABLE IF NOT EXISTS `permissions` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `code`        VARCHAR(100) NOT NULL COMMENT '权限编码（唯一），格式 模块:操作 或 模块:*',
  `name`        VARCHAR(100) NOT NULL COMMENT '权限名称',
  `description` VARCHAR(200) NULL     DEFAULT NULL COMMENT '权限描述',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_code` (`code`),
  CONSTRAINT `ck_permissions_code_format`
    CHECK (`code` REGEXP '^[a-z][a-z0-9_]*:(\\*|[a-z][a-z0-9_]*)$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='权限表（RBAC）；新建权限记录不会自动保护任何接口，接口所需权限码由路由显式声明';

CREATE TABLE IF NOT EXISTS `user_roles` (
  `user_id` BIGINT NOT NULL COMMENT '用户 ID（复合主键，级联删除）',
  `role_id` BIGINT NOT NULL COMMENT '角色 ID（复合主键，级联删除）',
  PRIMARY KEY (`user_id`, `role_id`),
  KEY `idx_user_roles_role_id` (`role_id`),
  CONSTRAINT `fk_user_roles_user_id`
    FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `fk_user_roles_role_id`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户—角色关联表（M:N，复合主键防重复）';

CREATE TABLE IF NOT EXISTS `role_permissions` (
  `role_id`       BIGINT NOT NULL COMMENT '角色 ID（复合主键，级联删除）',
  `permission_id` BIGINT NOT NULL COMMENT '权限 ID（复合主键，级联删除）',
  PRIMARY KEY (`role_id`, `permission_id`),
  KEY `idx_role_permissions_permission_id` (`permission_id`),
  CONSTRAINT `fk_role_permissions_role_id`
    FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `fk_role_permissions_permission_id`
    FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='角色—权限关联表（M:N，复合主键防重复）';

-- -----------------------------------------------------------------------------
-- 3. 模型域（2 张表：model_providers / models）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `model_providers` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`        VARCHAR(100) NOT NULL COMMENT '供应商名称（业务层校验唯一，重复返回 40001）',
  `type`        VARCHAR(50)  NOT NULL COMMENT '供应商类型: openai/anthropic/aliyun/azure/local/custom',
  `status`      VARCHAR(50)  NOT NULL DEFAULT 'disconnected' COMMENT '连接状态: connected/disconnected/error',
  `endpoint`    VARCHAR(500) NOT NULL COMMENT 'API 端点地址',
  `api_key`     TEXT         NULL     COMMENT 'API 密钥（敏感，加密存储；ProviderRead 不包含）',
  `description` VARCHAR(500) NULL     DEFAULT NULL COMMENT '供应商描述',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_model_providers_name` (`name`),
  CONSTRAINT `ck_model_providers_type`
    CHECK (`type` IN ('openai', 'anthropic', 'aliyun', 'azure', 'local', 'custom')),
  CONSTRAINT `ck_model_providers_status`
    CHECK (`status` IN ('connected', 'disconnected', 'error'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='模型供应商表';

CREATE TABLE IF NOT EXISTS `models` (
  `id`             BIGINT        NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`           VARCHAR(100)  NOT NULL COMMENT '模型显示名称',
  `model_id`       VARCHAR(100)  NOT NULL COMMENT '模型标识符，如 gpt-4o（唯一）',
  `provider_id`    BIGINT        NOT NULL COMMENT '所属供应商 ID（ON DELETE CASCADE）',
  `capabilities`   VARCHAR(500)  NULL     DEFAULT NULL COMMENT '能力标签，逗号分隔: function_call,vision,streaming',
  `context_length` INT           NOT NULL DEFAULT 4096 COMMENT '上下文窗口大小（tokens）',
  `status`         VARCHAR(50)   NOT NULL DEFAULT 'available' COMMENT '状态: available/unavailable/rate_limited',
  `input_price`    DECIMAL(10,6) NOT NULL DEFAULT 0 COMMENT '输入价格（每 1K tokens）',
  `output_price`   DECIMAL(10,6) NOT NULL DEFAULT 0 COMMENT '输出价格（每 1K tokens）',
  `currency`       VARCHAR(10)   NOT NULL DEFAULT 'USD' COMMENT '货币单位',
  `is_default`     TINYINT(1)    NOT NULL DEFAULT 0 COMMENT '是否为默认模型',
  `description`    TEXT          NULL     COMMENT '模型描述',
  `created_at`     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_models_model_id` (`model_id`),
  KEY `idx_models_provider_id` (`provider_id`),
  KEY `idx_models_is_default` (`is_default`),
  CONSTRAINT `fk_models_provider_id`
    FOREIGN KEY (`provider_id`) REFERENCES `model_providers` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `ck_models_prices_non_negative`
    CHECK (`input_price` >= 0 AND `output_price` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='大语言模型表';

-- -----------------------------------------------------------------------------
-- 4. Prompt 域（2 张表：prompts / prompt_versions）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `prompts` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`        VARCHAR(200) NOT NULL COMMENT 'Prompt 名称',
  `description` VARCHAR(500) NULL     DEFAULT NULL COMMENT '描述',
  `category`    VARCHAR(50)  NOT NULL DEFAULT 'general' COMMENT '分类',
  `tags`        JSON         NULL     COMMENT '标签列表（JSON 数组，如 ["客服","问答"]）',
  `content`     TEXT         NOT NULL COMMENT 'Prompt 正文内容（含 {{变量}} 占位符）',
  `variables`   JSON         NULL     COMMENT '变量定义（JSON 数组：[{name,type,description,default_value,required}]）',
  `version`     VARCHAR(50)  NOT NULL DEFAULT 'v0.1' COMMENT '当前版本号（v主.次）',
  `status`      VARCHAR(50)  NOT NULL DEFAULT 'draft' COMMENT '状态: draft/published',
  `created_by`  VARCHAR(100) NULL     DEFAULT NULL COMMENT '创建者（用户名）',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_prompts_status` (`status`),
  KEY `idx_prompts_category` (`category`),
  CONSTRAINT `ck_prompts_status`
    CHECK (`status` IN ('draft', 'published'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Prompt 模板表';

CREATE TABLE IF NOT EXISTS `prompt_versions` (
  `id`           BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `prompt_id`    BIGINT       NOT NULL COMMENT '所属 Prompt ID（ON DELETE CASCADE）',
  `version`      VARCHAR(50)  NOT NULL COMMENT '版本号（v主.次）',
  `content`      TEXT         NOT NULL COMMENT '该版本的内容快照',
  `changelog`    VARCHAR(500) NULL     DEFAULT NULL COMMENT '变更说明',
  `is_current`   TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '是否为当前版本（同一 prompt 仅一条为 1）',
  `published_by` VARCHAR(100) NULL     DEFAULT NULL COMMENT '发布者',
  `published_at` DATETIME     NULL     DEFAULT NULL COMMENT '发布时间',
  `created_at`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_prompt_versions_prompt_version` (`prompt_id`, `version`),
  KEY `idx_prompt_versions_current` (`prompt_id`, `is_current`),
  CONSTRAINT `fk_prompt_versions_prompt_id`
    FOREIGN KEY (`prompt_id`) REFERENCES `prompts` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Prompt 版本表（发布快照）';

-- -----------------------------------------------------------------------------
-- 5. 知识库域（3 张表：knowledge_bases / documents / segments）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `knowledge_bases` (
  `id`                   BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`                 VARCHAR(200) NOT NULL COMMENT '知识库名称',
  `description`          VARCHAR(500) NULL     DEFAULT NULL COMMENT '描述',
  `status`               VARCHAR(50)  NOT NULL DEFAULT 'empty' COMMENT '状态: ready/indexing/error/empty',
  `document_count`       INT          NOT NULL DEFAULT 0 COMMENT '文档数量（冗余计数）',
  `segment_count`        INT          NOT NULL DEFAULT 0 COMMENT '分段数量（冗余计数）',
  `embedding_model`      VARCHAR(100) NOT NULL DEFAULT 'text-embedding-ada-002' COMMENT '向量化模型',
  `chunk_method`         VARCHAR(20)  NOT NULL DEFAULT 'fixed' COMMENT '分段方式: fixed/sentence/paragraph',
  `chunk_size`           INT          NOT NULL DEFAULT 500 COMMENT '分段大小（tokens），范围 100~2000',
  `chunk_overlap`        INT          NOT NULL DEFAULT 50 COMMENT '重叠大小（tokens），范围 0~500',
  `retrieval_strategy`   VARCHAR(20)  NOT NULL DEFAULT 'hybrid' COMMENT '检索策略: vector/fulltext/hybrid',
  `top_k`                INT          NOT NULL DEFAULT 5 COMMENT '返回结果数，范围 1~20',
  `similarity_threshold` FLOAT        NOT NULL DEFAULT 0.7 COMMENT '相似度阈值，范围 0~1',
  `created_by`           VARCHAR(100) NULL     DEFAULT NULL COMMENT '创建者',
  `created_at`           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_knowledge_bases_status` (`status`),
  CONSTRAINT `ck_knowledge_bases_status`
    CHECK (`status` IN ('ready', 'indexing', 'error', 'empty')),
  CONSTRAINT `ck_knowledge_bases_chunk_method`
    CHECK (`chunk_method` IN ('fixed', 'sentence', 'paragraph')),
  CONSTRAINT `ck_knowledge_bases_retrieval_strategy`
    CHECK (`retrieval_strategy` IN ('vector', 'fulltext', 'hybrid')),
  CONSTRAINT `ck_knowledge_bases_chunk_size`
    CHECK (`chunk_size` BETWEEN 100 AND 2000),
  CONSTRAINT `ck_knowledge_bases_chunk_overlap`
    CHECK (`chunk_overlap` BETWEEN 0 AND 500),
  CONSTRAINT `ck_knowledge_bases_top_k`
    CHECK (`top_k` BETWEEN 1 AND 20),
  CONSTRAINT `ck_knowledge_bases_similarity_threshold`
    CHECK (`similarity_threshold` BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='知识库表（RAG）';

CREATE TABLE IF NOT EXISTS `documents` (
  `id`                BIGINT        NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `knowledge_base_id` BIGINT        NOT NULL COMMENT '所属知识库 ID（ON DELETE CASCADE）',
  `file_name`         VARCHAR(500)  NOT NULL COMMENT '文件名',
  `file_type`         VARCHAR(50)   NOT NULL COMMENT '文件类型: pdf/docx/md/txt/html/csv 等',
  `file_size`         VARCHAR(50)   NULL     DEFAULT NULL COMMENT '文件大小（展示字符串，如 4.2 KB）',
  `minio_path`        VARCHAR(1000) NULL     DEFAULT NULL COMMENT 'MinIO 存储路径 kb/{kb_id}/{uuid}.{ext}',
  `status`            VARCHAR(50)   NOT NULL DEFAULT 'pending' COMMENT '处理状态: pending/processing/completed/failed',
  `segment_count`     INT           NOT NULL DEFAULT 0 COMMENT '分段数量',
  `word_count`        INT           NOT NULL DEFAULT 0 COMMENT '字数',
  `error_message`     TEXT          NULL     COMMENT '处理失败时的错误信息',
  `uploaded_by`       VARCHAR(100)  NULL     DEFAULT NULL COMMENT '上传者',
  `processed_at`      DATETIME      NULL     DEFAULT NULL COMMENT '处理完成时间',
  `created_at`        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（接口字段 uploaded_at）',
  `updated_at`        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_documents_knowledge_base_id` (`knowledge_base_id`),
  KEY `idx_documents_status` (`status`),
  CONSTRAINT `fk_documents_knowledge_base_id`
    FOREIGN KEY (`knowledge_base_id`) REFERENCES `knowledge_bases` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `ck_documents_status`
    CHECK (`status` IN ('pending', 'processing', 'completed', 'failed'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='知识库文档表';

CREATE TABLE IF NOT EXISTS `segments` (
  `id`                BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `knowledge_base_id` BIGINT NOT NULL COMMENT '所属知识库 ID（冗余归属，ON DELETE CASCADE）',
  `document_id`       BIGINT NOT NULL COMMENT '所属文档 ID（ON DELETE CASCADE）',
  `position`          INT    NOT NULL COMMENT '在文档中的位置序号（从 1 开始）',
  `content`           TEXT   NOT NULL COMMENT '分段内容',
  `word_count`        INT    NOT NULL DEFAULT 0 COMMENT '字数',
  `token_count`       INT    NOT NULL DEFAULT 0 COMMENT 'Token 数',
  `hit_count`         INT    NOT NULL DEFAULT 0 COMMENT '检索命中次数',
  `created_at`        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_segments_document_position` (`document_id`, `position`),
  KEY `idx_segments_knowledge_base_id` (`knowledge_base_id`),
  CONSTRAINT `fk_segments_knowledge_base_id`
    FOREIGN KEY (`knowledge_base_id`) REFERENCES `knowledge_bases` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `fk_segments_document_id`
    FOREIGN KEY (`document_id`) REFERENCES `documents` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文档分段表';

-- -----------------------------------------------------------------------------
-- 6. 工具域（1 张表：tools）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tools` (
  `id`                  BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`                VARCHAR(200) NOT NULL COMMENT '工具名称（唯一）',
  `description`         TEXT         NULL     COMMENT '工具描述',
  `type`                VARCHAR(50)  NOT NULL COMMENT '工具类型: builtin/http_api/custom_function',
  `status`              VARCHAR(50)  NOT NULL DEFAULT 'disabled' COMMENT '状态: enabled/disabled/error',
  `config`              JSON         NULL     COMMENT '工具配置（因类型而异：HTTP 配置/内置参数等）',
  `function_definition` JSON         NULL     COMMENT 'Function Calling 定义（OpenAI 格式）',
  `call_count_7d`       INT          NOT NULL DEFAULT 0 COMMENT '近 7 天调用次数',
  `success_rate`        DECIMAL(5,2) NOT NULL DEFAULT 0 COMMENT '成功率 %',
  `avg_latency`         INT          NOT NULL DEFAULT 0 COMMENT '平均延迟（ms）',
  `created_by`          VARCHAR(100) NULL     DEFAULT NULL COMMENT '创建者',
  `created_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_tools_name` (`name`),
  KEY `idx_tools_status` (`status`),
  CONSTRAINT `ck_tools_type`
    CHECK (`type` IN ('builtin', 'http_api', 'custom_function')),
  CONSTRAINT `ck_tools_status`
    CHECK (`status` IN ('enabled', 'disabled', 'error')),
  CONSTRAINT `ck_tools_success_rate`
    CHECK (`success_rate` BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='工具表（注册与编排）';

-- -----------------------------------------------------------------------------
-- 7. Agent 域（2 张表：agents / agent_versions）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `agents` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `name`          VARCHAR(200) NOT NULL COMMENT 'Agent 名称',
  `description`   TEXT         NULL     COMMENT '描述',
  `type`          VARCHAR(50)  NOT NULL COMMENT '类型: conversation/tool/analysis/creative/workflow',
  `status`        VARCHAR(50)  NOT NULL DEFAULT 'draft' COMMENT '状态: active/inactive/error/draft',
  `model_id`      BIGINT       NULL     DEFAULT NULL COMMENT '关联模型 ID（ON DELETE SET NULL）',
  `config`        JSON         NULL     COMMENT 'Agent 完整配置（model/prompt/rag/tools/advanced 嵌套结构）',
  `success_rate`  DECIMAL(5,2) NOT NULL DEFAULT 0 COMMENT '成功率 %',
  `call_count_7d` INT          NOT NULL DEFAULT 0 COMMENT '近 7 天调用次数',
  `version`       VARCHAR(50)  NOT NULL DEFAULT 'v0.1' COMMENT '当前版本号（v主.次）',
  `created_by`    VARCHAR(100) NULL     DEFAULT NULL COMMENT '创建者',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_agents_model_id` (`model_id`),
  KEY `idx_agents_status` (`status`),
  KEY `idx_agents_type` (`type`),
  CONSTRAINT `fk_agents_model_id`
    FOREIGN KEY (`model_id`) REFERENCES `models` (`id`) ON DELETE SET NULL ON UPDATE RESTRICT,
  CONSTRAINT `ck_agents_type`
    CHECK (`type` IN ('conversation', 'tool', 'analysis', 'creative', 'workflow')),
  CONSTRAINT `ck_agents_status`
    CHECK (`status` IN ('active', 'inactive', 'error', 'draft')),
  CONSTRAINT `ck_agents_success_rate`
    CHECK (`success_rate` BETWEEN 0 AND 100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Agent 表';

CREATE TABLE IF NOT EXISTS `agent_versions` (
  `id`           BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键，自增',
  `agent_id`     BIGINT       NOT NULL COMMENT '所属 Agent ID（ON DELETE CASCADE）',
  `version`      VARCHAR(50)  NOT NULL COMMENT '版本号（v主.次）',
  `config`       JSON         NULL     COMMENT '该版本的配置快照',
  `changelog`    VARCHAR(500) NULL     DEFAULT NULL COMMENT '变更说明',
  `is_current`   TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '是否为当前版本（同一 agent 仅一条为 1）',
  `published_by` VARCHAR(100) NULL     DEFAULT NULL COMMENT '发布者',
  `published_at` DATETIME     NULL     DEFAULT NULL COMMENT '发布时间',
  `created_at`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_agent_versions_agent_version` (`agent_id`, `version`),
  KEY `idx_agent_versions_current` (`agent_id`, `is_current`),
  CONSTRAINT `fk_agent_versions_agent_id`
    FOREIGN KEY (`agent_id`) REFERENCES `agents` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Agent 版本表（发布快照）';

-- -----------------------------------------------------------------------------
-- 8. Redis（NoSQL）键空间说明 —— 非 SQL，仅作契约登记，不创建于关系库
-- -----------------------------------------------------------------------------
-- 生产形态 : Docker redis:latest（redis-server --requirepass ... --appendonly yes，AOF 持久化）
-- 本地形态 : fakeredis.aioredis.FakeRedis（内存实现，接口一致，进程退出即失效）
-- DB 索引  : REDIS_DB=0
-- 键模式   : captcha:{uuid}
--   类型   : STRING
--   值     : 4 位验证码字符串（去除易混淆字符 0/1/5 → O/I/S），不区分大小写比较
--   TTL    : 300 秒（CAPTCHA_EXPIRE=5 分钟）；校验通过后立即 DELETE（一次性使用）
--   写入方 : CaptchaService.create_captcha；读取方 : CaptchaService.verify_captcha
--   生命周期: 登录成功或验证码错误后删除；过期自动淘汰
-- 设计说明 : 本期不做服务端权限缓存、不做 refresh token / 黑名单；JWT 为无状态令牌（HS256，30 分钟）
-- 不建议存储: access_token、用户会话对象（无状态认证，不落 Redis）
