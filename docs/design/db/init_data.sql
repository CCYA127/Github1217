-- =============================================================================
-- 辰光 Agent 平台 — 初始化数据脚本（MySQL 8.4 生产形态）
-- -----------------------------------------------------------------------------
-- 文档版本 : V3.0（配套 docs/prd/PROJECT_SPEC_V3.md 第 6.9 / 6.10 节）
-- 编制日期 : 2026-12-18
-- 前置条件 : 已执行同目录 script.sql 建库建表
-- 脚本特性 : 幂等（可重复执行）
--   · 权限按 code 增量 upsert（补齐/更新名称与描述，不删除既有自定义权限）
--   · 默认角色 admin / operator 按 code upsert；权限集合按差量修正，不影响自定义角色
--   · 演示账号 admin / operator 不存在才创建，不覆盖既有密码与角色
--   · 业务演示数据（供应商/模型/Prompt/知识库/工具/Agent）仅在对应表为空时写入
-- 演示账号 : admin    / 123456（超级管理员，关联 admin 角色）
--            operator / 123456（运营人员，非超管，关联 operator 角色）
-- 安全约定 : 脚本仅存放 bcrypt 哈希，不存放明文密码
-- 通配权限 : 新库仅创建 46 个细粒度权限码，不主动创建 模块:* 通配记录；
--            既有库中已存在的通配记录（如 agent:*）保留有效，由后端按通配匹配
-- 执行方式 : mysql -u root -p chenguang < init_data.sql
-- =============================================================================

SET NAMES utf8mb4;
USE `chenguang`;
SET FOREIGN_KEY_CHECKS = 1;

-- -----------------------------------------------------------------------------
-- 1. 权限清单（46 个细粒度权限码）
-- -----------------------------------------------------------------------------
INSERT INTO `permissions` (`code`, `name`, `description`) VALUES
  ('user:list', '查看用户', '用户列表与详情查询'),
  ('user:create', '创建用户', NULL),
  ('user:update', '修改用户', '预留：当前无对应接口，保留权限项供后续使用'),
  ('user:delete', '删除用户', NULL),
  ('user:assign', '分配用户角色', NULL),
  ('role:list', '查看角色', NULL),
  ('role:create', '创建角色', NULL),
  ('role:update', '修改角色', NULL),
  ('role:delete', '删除角色', NULL),
  ('role:assign', '分配角色权限', NULL),
  ('permission:list', '查看权限', NULL),
  ('permission:create', '创建权限', NULL),
  ('permission:update', '修改权限', NULL),
  ('permission:delete', '删除权限', NULL),
  ('provider:list', '查看模型供应商', NULL),
  ('provider:create', '创建模型供应商', NULL),
  ('provider:update', '修改模型供应商', NULL),
  ('provider:delete', '删除模型供应商', NULL),
  ('provider:test', '测试供应商连接', NULL),
  ('model:list', '查看模型', NULL),
  ('model:create', '添加模型', NULL),
  ('model:update', '修改模型', NULL),
  ('model:delete', '删除模型', NULL),
  ('prompt:list', '查看 Prompt', NULL),
  ('prompt:create', '创建 Prompt', NULL),
  ('prompt:update', '修改 Prompt', NULL),
  ('prompt:delete', '删除 Prompt', NULL),
  ('prompt:publish', '发布/回滚 Prompt', NULL),
  ('knowledge:list', '查看知识库/文档/分段', NULL),
  ('knowledge:create', '创建知识库', NULL),
  ('knowledge:update', '修改知识库及配置', NULL),
  ('knowledge:delete', '删除知识库', NULL),
  ('knowledge:document', '管理知识库文档（上传/删除/重试）', NULL),
  ('knowledge:segment', '管理知识库分段（编辑/删除）', NULL),
  ('knowledge:test', '知识库检索测试', NULL),
  ('tool:list', '查看工具', NULL),
  ('tool:create', '注册工具', NULL),
  ('tool:update', '修改工具', NULL),
  ('tool:delete', '删除工具', NULL),
  ('tool:operate', '启用/禁用工具', NULL),
  ('tool:test', '测试工具', NULL),
  ('agent:list', '查看 Agent', NULL),
  ('agent:create', '创建 Agent', NULL),
  ('agent:update', '修改 Agent', NULL),
  ('agent:delete', '删除 Agent', NULL),
  ('agent:operate', '启动/停止/发布/回滚 Agent', NULL)
ON DUPLICATE KEY UPDATE
  `name`        = VALUES(`name`),
  `description` = VALUES(`description`),
  `updated_at`  = CURRENT_TIMESTAMP;

-- -----------------------------------------------------------------------------
-- 2. 默认角色（admin / operator）
-- -----------------------------------------------------------------------------
INSERT INTO `roles` (`code`, `name`, `description`) VALUES
  ('admin',    '管理员',   '系统管理员，拥有全部细粒度权限'),
  ('operator', '运营人员', '日常业务操作人员，仅拥有业务模块权限（不含 user/role/permission）')
ON DUPLICATE KEY UPDATE
  `name`        = VALUES(`name`),
  `description` = VALUES(`description`),
  `updated_at`  = CURRENT_TIMESTAMP;

-- -----------------------------------------------------------------------------
-- 3. 默认角色权限集合（按集合差量修正）
-- -----------------------------------------------------------------------------
-- 3.1 仅清空 admin / operator 两个默认角色的权限关联（其他自定义角色权限保留不变）
DELETE rp
FROM `role_permissions` rp
JOIN `roles` r ON r.`id` = rp.`role_id`
WHERE r.`code` IN ('admin', 'operator');

-- 3.2 admin 角色：全部 46 个细粒度权限码
INSERT INTO `role_permissions` (`role_id`, `permission_id`)
SELECT r.`id`, p.`id`
FROM `roles` r
JOIN `permissions` p ON p.`code` IN (

  'user:list',
  'user:create',
  'user:update',
  'user:delete',
  'user:assign',
  'role:list',
  'role:create',
  'role:update',
  'role:delete',
  'role:assign',
  'permission:list',
  'permission:create',
  'permission:update',
  'permission:delete',
  'provider:list',
  'provider:create',
  'provider:update',
  'provider:delete',
  'provider:test',
  'model:list',
  'model:create',
  'model:update',
  'model:delete',
  'prompt:list',
  'prompt:create',
  'prompt:update',
  'prompt:delete',
  'prompt:publish',
  'knowledge:list',
  'knowledge:create',
  'knowledge:update',
  'knowledge:delete',
  'knowledge:document',
  'knowledge:segment',
  'knowledge:test',
  'tool:list',
  'tool:create',
  'tool:update',
  'tool:delete',
  'tool:operate',
  'tool:test',
  'agent:list',
  'agent:create',
  'agent:update',
  'agent:delete',
  'agent:operate'
)
WHERE r.`code` = 'admin';

-- 3.3 operator 角色：provider / model / prompt / knowledge / tool / agent 模块全部细粒度权限码（32 项）
INSERT INTO `role_permissions` (`role_id`, `permission_id`)
SELECT r.`id`, p.`id`
FROM `roles` r
JOIN `permissions` p ON p.`code` IN (
  'provider:list',
  'provider:create',
  'provider:update',
  'provider:delete',
  'provider:test',
  'model:list',
  'model:create',
  'model:update',
  'model:delete',
  'prompt:list',
  'prompt:create',
  'prompt:update',
  'prompt:delete',
  'prompt:publish',
  'knowledge:list',
  'knowledge:create',
  'knowledge:update',
  'knowledge:delete',
  'knowledge:document',
  'knowledge:segment',
  'knowledge:test',
  'tool:list',
  'tool:create',
  'tool:update',
  'tool:delete',
  'tool:operate',
  'tool:test',
  'agent:list',
  'agent:create',
  'agent:update',
  'agent:delete',
  'agent:operate'
)
WHERE r.`code` = 'operator';

-- -----------------------------------------------------------------------------
-- 4. 演示账号（不存在才创建；已存在不覆盖密码与角色）
-- -----------------------------------------------------------------------------
-- 4.1 admin：超级管理员（is_superuser = 1）
INSERT INTO `users` (`username`, `email`, `hashed_password`, `is_active`, `is_superuser`)
SELECT 'admin', 'admin@example.com', '$2b$12$LURigUBRojN7IiNOsDhWSOSn2rcNiYfgz3CW1eJA9O7H9SJmBn26G', 1, 1
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `users` WHERE `username` = 'admin');

-- 4.2 operator：运营人员演示账号（非超管）
INSERT INTO `users` (`username`, `email`, `hashed_password`, `is_active`, `is_superuser`)
SELECT 'operator', 'operator@example.com', '$2b$12$LURigUBRojN7IiNOsDhWSOSn2rcNiYfgz3CW1eJA9O7H9SJmBn26G', 1, 0
FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM `users` WHERE `username` = 'operator');

-- 4.3 用户—角色关联（幂等：复合主键冲突即忽略）
INSERT IGNORE INTO `user_roles` (`user_id`, `role_id`)
SELECT u.`id`, r.`id`
FROM `users` u JOIN `roles` r ON r.`code` = 'admin'
WHERE u.`username` = 'admin';

INSERT IGNORE INTO `user_roles` (`user_id`, `role_id`)
SELECT u.`id`, r.`id`
FROM `users` u JOIN `roles` r ON r.`code` = 'operator'
WHERE u.`username` = 'operator';

-- -----------------------------------------------------------------------------
-- 5. 业务演示数据（仅当对应主表为空时写入，重复执行不产生重复数据）
-- -----------------------------------------------------------------------------
-- 5.1 模型供应商（5 条）
INSERT INTO `model_providers` (`name`, `type`, `status`, `endpoint`, `api_key`, `description`)
SELECT t.`name`, t.`type`, t.`status`, t.`endpoint`, t.`api_key`, t.`description`
FROM (
  SELECT 'OpenAI' AS `name`, 'openai' AS `type`, 'connected' AS `status`, 'https://api.openai.com/v1' AS `endpoint`, 'sk-demo-openai-key' AS `api_key`, 'OpenAI 官方 API，支持 GPT-4o 等模型' AS `description`
  UNION ALL
  SELECT 'Anthropic' AS `name`, 'anthropic' AS `type`, 'connected' AS `status`, 'https://api.anthropic.com' AS `endpoint`, 'sk-ant-demo-key' AS `api_key`, 'Anthropic Claude 系列模型' AS `description`
  UNION ALL
  SELECT '阿里云通义千问' AS `name`, 'aliyun' AS `type`, 'connected' AS `status`, 'https://dashscope.aliyuncs.com/compatible-mode/v1' AS `endpoint`, 'sk-demo-aliyun-key' AS `api_key`, '阿里云通义千问大模型服务' AS `description`
  UNION ALL
  SELECT '智谱AI' AS `name`, 'custom' AS `type`, 'connected' AS `status`, 'https://open.bigmodel.cn/api/paas/v4' AS `endpoint`, 'sk-demo-zhipu-key' AS `api_key`, '智谱 AI GLM 系列模型' AS `description`
  UNION ALL
  SELECT 'DeepSeek' AS `name`, 'custom' AS `type`, 'connected' AS `status`, 'https://api.deepseek.com' AS `endpoint`, 'sk-demo-deepseek-key' AS `api_key`, '深度求索 DeepSeek 大模型' AS `description`

) t
WHERE NOT EXISTS (SELECT 1 FROM `model_providers`);

-- 5.2 大语言模型（10 条；provider_id 按供应商名称关联，model_id 唯一冲突则忽略）
INSERT IGNORE INTO `models` (`name`, `model_id`, `provider_id`, `capabilities`, `context_length`, `status`, `input_price`, `output_price`, `currency`, `is_default`, `description`)
  SELECT 'GPT-4o', 'gpt-4o', (SELECT `id` FROM `model_providers` WHERE `name` = 'OpenAI' LIMIT 1), 'function_call,vision,streaming', 128000, 'available', 5.0, 15.0, 'USD', 1, 'OpenAI 旗舰多模态模型，支持视觉与工具调用'
  UNION ALL
  SELECT 'GPT-4o Mini', 'gpt-4o-mini', (SELECT `id` FROM `model_providers` WHERE `name` = 'OpenAI' LIMIT 1), 'function_call,streaming', 128000, 'available', 0.15, 0.6, 'USD', 0, '轻量高效，适合日常对话与简单任务'
  UNION ALL
  SELECT 'Claude 3.5 Sonnet', 'claude-3-5-sonnet-20241022', (SELECT `id` FROM `model_providers` WHERE `name` = 'Anthropic' LIMIT 1), 'function_call,streaming', 200000, 'available', 3.0, 15.0, 'USD', 0, 'Anthropic 新一代主力模型，长上下文表现优秀'
  UNION ALL
  SELECT 'Claude 3.5 Haiku', 'claude-3-5-haiku-20241022', (SELECT `id` FROM `model_providers` WHERE `name` = 'Anthropic' LIMIT 1), 'streaming', 200000, 'available', 0.8, 4.0, 'USD', 0, 'Anthropic 轻量快速模型'
  UNION ALL
  SELECT '通义千问 Qwen-Max', 'qwen-max', (SELECT `id` FROM `model_providers` WHERE `name` = '阿里云通义千问' LIMIT 1), 'function_call,streaming', 32000, 'available', 0.8, 2.0, 'USD', 0, '阿里云旗舰推理模型'
  UNION ALL
  SELECT '通义千问 Qwen-Plus', 'qwen-plus', (SELECT `id` FROM `model_providers` WHERE `name` = '阿里云通义千问' LIMIT 1), 'function_call,streaming', 128000, 'available', 0.28, 0.92, 'USD', 0, '通义千问高性价比模型'
  UNION ALL
  SELECT '智谱 GLM-4', 'glm-4', (SELECT `id` FROM `model_providers` WHERE `name` = '智谱AI' LIMIT 1), 'function_call,streaming', 128000, 'available', 1.0, 1.0, 'USD', 0, '智谱 AI 通用大模型'
  UNION ALL
  SELECT '智谱 GLM-4-Flash', 'glm-4-flash', (SELECT `id` FROM `model_providers` WHERE `name` = '智谱AI' LIMIT 1), 'streaming', 128000, 'available', 0.05, 0.05, 'USD', 0, '智谱免费轻量模型'
  UNION ALL
  SELECT 'DeepSeek Chat', 'deepseek-chat', (SELECT `id` FROM `model_providers` WHERE `name` = 'DeepSeek' LIMIT 1), 'function_call,streaming', 64000, 'available', 0.05, 0.28, 'USD', 0, 'DeepSeek 通用对话模型'
  UNION ALL
  SELECT 'DeepSeek Coder', 'deepseek-coder', (SELECT `id` FROM `model_providers` WHERE `name` = 'DeepSeek' LIMIT 1), 'function_call,streaming', 128000, 'available', 0.14, 0.28, 'USD', 0, 'DeepSeek 代码生成专用模型';

-- 5.3 Prompt 模板（4 条）
INSERT INTO `prompts` (`name`, `description`, `category`, `tags`, `content`, `variables`, `version`, `status`, `created_by`)
SELECT t.* FROM (
  SELECT '智能客服助手' AS `name`, '通用智能客服系统提示词' AS `description`, 'customer_service' AS `category`, '["客服", "问答", "通用"]' AS `tags`, '你是一位专业、耐心的智能客服助手。\n请遵循以下原则：\n1. 始终使用礼貌、友好的语气回复用户。\n2. 当不确定答案时，诚实告知并建议联系人工客服。\n3. 优先使用知识库中的信息回答，不要编造事实。\n4. 回复简洁明了，避免长篇大论。\n\n用户问题：{{question}}' AS `content`, '[{"name": "question", "description": "用户提出的问题", "type": "string"}]' AS `variables`, 'v1.0' AS `version`, 'published' AS `status`, 'admin' AS `created_by`
  UNION ALL
  SELECT '代码审查专家' AS `name`, '对代码进行专业审查并给出改进建议' AS `description`, 'development' AS `category`, '["代码", "审查", "开发"]' AS `tags`, '你是一位资深代码审查专家。请对以下代码进行审查：\n\n代码：\n```{{language}}\n{{code}}\n```\n\n请从以下维度分析：\n1. 正确性：是否存在逻辑错误或边界问题\n2. 性能：是否有可优化的空间\n3. 安全性：是否存在潜在安全隐患\n4. 可读性：命名、结构是否清晰\n5. 给出具体改进建议' AS `content`, '[{"name": "language", "description": "编程语言", "type": "string"}, {"name": "code", "description": "待审查的代码", "type": "text"}]' AS `variables`, 'v1.0' AS `version`, 'published' AS `status`, 'admin' AS `created_by`
  UNION ALL
  SELECT '文案润色助手' AS `name`, '润色和优化中文文案' AS `description`, 'writing' AS `category`, '["文案", "润色", "中文"]' AS `tags`, '你是一位资深中文文案编辑。请对以下文案进行润色优化：\n\n原文：\n{{text}}\n\n要求：\n- 保持原意不变\n- 语言更流畅、专业\n- 突出核心卖点\n- 控制在 {{max_length}} 字以内' AS `content`, '[{"name": "text", "description": "原始文案", "type": "text"}, {"name": "max_length", "description": "最大字数", "type": "number"}]' AS `variables`, 'v1.0' AS `version`, 'published' AS `status`, 'admin' AS `created_by`
  UNION ALL
  SELECT '多语言翻译' AS `name`, '将文本翻译为指定语言' AS `description`, 'translation' AS `category`, '["翻译", "多语言"]' AS `tags`, '你是一位专业翻译。请将以下文本翻译为 {{target_language}}。\n要求：\n- 准确传达原意\n- 符合目标语言表达习惯\n- 保留专业术语\n\n原文：\n{{text}}' AS `content`, '[{"name": "target_language", "description": "目标语言", "type": "string"}, {"name": "text", "description": "待翻译文本", "type": "text"}]' AS `variables`, 'v1.0' AS `version`, 'draft' AS `status`, 'admin' AS `created_by`

) t
WHERE NOT EXISTS (SELECT 1 FROM `prompts`);

-- 5.4 Prompt 初始版本（v1.0，内容与当前 Prompt 一致）
INSERT INTO `prompt_versions` (`prompt_id`, `version`, `content`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT p.`id`, 'v1.0', '你是一位专业、耐心的智能客服助手。\n请遵循以下原则：\n1. 始终使用礼貌、友好的语气回复用户。\n2. 当不确定答案时，诚实告知并建议联系人工客服。\n3. 优先使用知识库中的信息回答，不要编造事实。\n4. 回复简洁明了，避免长篇大论。\n\n用户问题：{{question}}', '初始版本', 1, 'admin', NOW()
FROM `prompts` p
WHERE p.`name` = '智能客服助手'
  AND NOT EXISTS (SELECT 1 FROM `prompt_versions` v WHERE v.`prompt_id` = p.`id` AND v.`version` = 'v1.0');
INSERT INTO `prompt_versions` (`prompt_id`, `version`, `content`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT p.`id`, 'v1.0', '你是一位资深代码审查专家。请对以下代码进行审查：\n\n代码：\n```{{language}}\n{{code}}\n```\n\n请从以下维度分析：\n1. 正确性：是否存在逻辑错误或边界问题\n2. 性能：是否有可优化的空间\n3. 安全性：是否存在潜在安全隐患\n4. 可读性：命名、结构是否清晰\n5. 给出具体改进建议', '初始版本', 1, 'admin', NOW()
FROM `prompts` p
WHERE p.`name` = '代码审查专家'
  AND NOT EXISTS (SELECT 1 FROM `prompt_versions` v WHERE v.`prompt_id` = p.`id` AND v.`version` = 'v1.0');
INSERT INTO `prompt_versions` (`prompt_id`, `version`, `content`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT p.`id`, 'v1.0', '你是一位资深中文文案编辑。请对以下文案进行润色优化：\n\n原文：\n{{text}}\n\n要求：\n- 保持原意不变\n- 语言更流畅、专业\n- 突出核心卖点\n- 控制在 {{max_length}} 字以内', '初始版本', 1, 'admin', NOW()
FROM `prompts` p
WHERE p.`name` = '文案润色助手'
  AND NOT EXISTS (SELECT 1 FROM `prompt_versions` v WHERE v.`prompt_id` = p.`id` AND v.`version` = 'v1.0');
INSERT INTO `prompt_versions` (`prompt_id`, `version`, `content`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT p.`id`, 'v1.0', '你是一位专业翻译。请将以下文本翻译为 {{target_language}}。\n要求：\n- 准确传达原意\n- 符合目标语言表达习惯\n- 保留专业术语\n\n原文：\n{{text}}', '初始版本', 1, 'admin', NOW()
FROM `prompts` p
WHERE p.`name` = '多语言翻译'
  AND NOT EXISTS (SELECT 1 FROM `prompt_versions` v WHERE v.`prompt_id` = p.`id` AND v.`version` = 'v1.0');

-- 5.5 知识库（3 条）
INSERT INTO `knowledge_bases` (`name`, `description`, `status`, `document_count`, `segment_count`, `embedding_model`, `chunk_method`, `chunk_size`, `chunk_overlap`, `retrieval_strategy`, `top_k`, `similarity_threshold`, `created_by`)
SELECT t.* FROM (
  SELECT '产品帮助中心' AS `name`, '产品使用文档、常见问题与操作指南' AS `description`, 'ready' AS `status`, 2 AS `document_count`, 4 AS `segment_count`, 'text-embedding-ada-002' AS `embedding_model`, 'paragraph' AS `chunk_method`, 500 AS `chunk_size`, 50 AS `chunk_overlap`, 'hybrid' AS `retrieval_strategy`, 5 AS `top_k`, 0.7 AS `similarity_threshold`, 'admin' AS `created_by`
  UNION ALL
  SELECT '公司规章制度' AS `name`, '公司内部制度、考勤、报销等规范文档' AS `description`, 'ready' AS `status`, 1 AS `document_count`, 2 AS `segment_count`, 'text-embedding-ada-002' AS `embedding_model`, 'fixed' AS `chunk_method`, 500 AS `chunk_size`, 50 AS `chunk_overlap`, 'vector' AS `retrieval_strategy`, 3 AS `top_k`, 0.75 AS `similarity_threshold`, 'admin' AS `created_by`
  UNION ALL
  SELECT '技术知识库' AS `name`, '研发团队技术文档、架构设计与最佳实践' AS `description`, 'indexing' AS `status`, 1 AS `document_count`, 2 AS `segment_count`, 'text-embedding-ada-002' AS `embedding_model`, 'sentence' AS `chunk_method`, 300 AS `chunk_size`, 30 AS `chunk_overlap`, 'hybrid' AS `retrieval_strategy`, 5 AS `top_k`, 0.7 AS `similarity_threshold`, 'admin' AS `created_by`

) t
WHERE NOT EXISTS (SELECT 1 FROM `knowledge_bases`);

-- 5.6 知识库文档与分段（4 篇文档、8 个分段）
INSERT INTO `documents` (`knowledge_base_id`, `file_name`, `file_type`, `file_size`, `minio_path`, `status`, `segment_count`, `word_count`, `uploaded_by`, `processed_at`)
SELECT kb.`id`, '快速入门指南.md', 'md', '4.2 KB', CONCAT(kb.`id`, '/', '快速入门指南.md'), 'completed', 2, 320, 'admin', NOW()
FROM `knowledge_bases` kb
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `documents` d
    WHERE d.`knowledge_base_id` = kb.`id` AND d.`file_name` = '快速入门指南.md'
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 1, '辰光Agent平台是一个一站式 AI Agent 管理平台，支持模型管理、Prompt 编排、知识库 RAG、工具调用和 Agent 版本发布。登录后，管理员可在左侧导航栏进入各模块。', 92, 46, 7
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '快速入门指南.md'
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 1
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 2, '快速创建第一个 Agent：进入「Agent 管理」点击「新建」，填写名称、选择绑定模型和知识库，配置系统提示词后保存即可。发布版本后可在对话测试中体验效果。', 79, 39, 4
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '快速入门指南.md'
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 2
  );
INSERT INTO `documents` (`knowledge_base_id`, `file_name`, `file_type`, `file_size`, `minio_path`, `status`, `segment_count`, `word_count`, `uploaded_by`, `processed_at`)
SELECT kb.`id`, '常见问题FAQ.md', 'md', '2.8 KB', CONCAT(kb.`id`, '/', '常见问题FAQ.md'), 'completed', 2, 280, 'admin', NOW()
FROM `knowledge_bases` kb
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `documents` d
    WHERE d.`knowledge_base_id` = kb.`id` AND d.`file_name` = '常见问题FAQ.md'
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 1, '如何重置密码？管理员可在「用户管理」中对指定用户执行重置密码操作，重置后密码为 123456，建议用户首次登录后修改。', 59, 29, 7
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '常见问题FAQ.md'
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 1
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 2, '知识库支持哪些文件格式？目前支持 TXT、Markdown、PDF、DOCX、HTML、CSV 六种格式，单个文件建议不超过 10MB。', 68, 34, 4
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '常见问题FAQ.md'
WHERE kb.`name` = '产品帮助中心'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 2
  );
INSERT INTO `documents` (`knowledge_base_id`, `file_name`, `file_type`, `file_size`, `minio_path`, `status`, `segment_count`, `word_count`, `uploaded_by`, `processed_at`)
SELECT kb.`id`, '员工考勤制度.pdf', 'pdf', '156 KB', CONCAT(kb.`id`, '/', '员工考勤制度.pdf'), 'completed', 2, 410, 'admin', NOW()
FROM `knowledge_bases` kb
WHERE kb.`name` = '公司规章制度'
  AND NOT EXISTS (
    SELECT 1 FROM `documents` d
    WHERE d.`knowledge_base_id` = kb.`id` AND d.`file_name` = '员工考勤制度.pdf'
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 1, '公司实行标准工时制，工作日为周一至周五，上午 9:00 至下午 18:00，午休 12:00-13:30。迟到 30 分钟以内扣半天年假，超过 30 分钟计旷工半天。', 83, 41, 7
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '员工考勤制度.pdf'
WHERE kb.`name` = '公司规章制度'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 1
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 2, '报销流程：员工在 OA 系统提交报销单，附发票原件照片，经部门主管审批后转交财务复核，一般 5 个工作日内到账。单次报销超过 5000 元需总监加签。', 75, 37, 4
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '员工考勤制度.pdf'
WHERE kb.`name` = '公司规章制度'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 2
  );
INSERT INTO `documents` (`knowledge_base_id`, `file_name`, `file_type`, `file_size`, `minio_path`, `status`, `segment_count`, `word_count`, `uploaded_by`, `processed_at`)
SELECT kb.`id`, '后端架构设计.md', 'md', '6.5 KB', CONCAT(kb.`id`, '/', '后端架构设计.md'), 'completed', 2, 580, 'admin', NOW()
FROM `knowledge_bases` kb
WHERE kb.`name` = '技术知识库'
  AND NOT EXISTS (
    SELECT 1 FROM `documents` d
    WHERE d.`knowledge_base_id` = kb.`id` AND d.`file_name` = '后端架构设计.md'
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 1, '后端采用 FastAPI + SQLAlchemy 2.0 异步架构，按模块划分 model/schema/repository/service/api 五层结构。数据库支持 MySQL 8.4，缓存使用 Redis，对象存储使用 MinIO。', 122, 61, 7
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '后端架构设计.md'
WHERE kb.`name` = '技术知识库'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 1
  );
INSERT INTO `segments` (`knowledge_base_id`, `document_id`, `position`, `content`, `word_count`, `token_count`, `hit_count`)
SELECT kb.`id`, doc.`id`, 2, '认证采用 JWT Bearer Token，登录态与验证码存储于 Redis。接口统一返回 ResponseSchema 结构 {code, message, data}，业务异常通过 BizException 抛出。', 109, 54, 4
FROM `knowledge_bases` kb
JOIN `documents` doc ON doc.`knowledge_base_id` = kb.`id` AND doc.`file_name` = '后端架构设计.md'
WHERE kb.`name` = '技术知识库'
  AND NOT EXISTS (
    SELECT 1 FROM `segments` sg
    WHERE sg.`document_id` = doc.`id` AND sg.`position` = 2
  );

-- 5.7 工具（4 条）
INSERT INTO `tools` (`name`, `description`, `type`, `status`, `config`, `function_definition`, `call_count_7d`, `success_rate`, `avg_latency`, `created_by`)
SELECT t.* FROM (
  SELECT '天气查询' AS `name`, '查询指定城市的实时天气信息' AS `description`, 'http_api' AS `type`, 'enabled' AS `status`, '{"method": "GET", "url": "https://api.weather.example.com/current", "headers": {"X-API-Key": "demo-key"}}' AS `config`, '{"name": "get_weather", "description": "查询指定城市的天气", "parameters": {"type": "object", "properties": {"city": {"type": "string", "description": "城市名称，如 北京"}}, "required": ["city"]}}' AS `function_definition`, 128 AS `call_count_7d`, 98.5 AS `success_rate`, 230 AS `avg_latency`, 'admin' AS `created_by`
  UNION ALL
  SELECT '网络搜索' AS `name`, '调用搜索引擎获取最新信息' AS `description`, 'http_api' AS `type`, 'enabled' AS `status`, '{"method": "POST", "url": "https://api.search.example.com/v1/search"}' AS `config`, '{"name": "web_search", "description": "搜索互联网信息", "parameters": {"type": "object", "properties": {"query": {"type": "string", "description": "搜索关键词"}, "num": {"type": "integer", "description": "返回结果数", "default": 5}}, "required": ["query"]}}' AS `function_definition`, 356 AS `call_count_7d`, 95.2 AS `success_rate`, 480 AS `avg_latency`, 'admin' AS `created_by`
  UNION ALL
  SELECT '计算器' AS `name`, '执行数学表达式计算' AS `description`, 'builtin' AS `type`, 'enabled' AS `status`, '{"precision": 10}' AS `config`, '{"name": "calculator", "description": "计算数学表达式", "parameters": {"type": "object", "properties": {"expression": {"type": "string", "description": "数学表达式，如 2+3*4"}}, "required": ["expression"]}}' AS `function_definition`, 89 AS `call_count_7d`, 99.8 AS `success_rate`, 12 AS `avg_latency`, 'admin' AS `created_by`
  UNION ALL
  SELECT '代码执行器' AS `name`, '在沙箱环境中执行 Python 代码并返回结果' AS `description`, 'builtin' AS `type`, 'disabled' AS `status`, '{"timeout": 30, "memory_limit": "512M"}' AS `config`, '{"name": "run_code", "description": "执行 Python 代码", "parameters": {"type": "object", "properties": {"code": {"type": "string", "description": "Python 代码"}}, "required": ["code"]}}' AS `function_definition`, 0 AS `call_count_7d`, 0.0 AS `success_rate`, 0 AS `avg_latency`, 'admin' AS `created_by`

) t
WHERE NOT EXISTS (SELECT 1 FROM `tools`);

-- 5.8 Agent（4 条；model_id 按模型标识关联）
INSERT INTO `agents` (`name`, `description`, `type`, `status`, `model_id`, `config`, `success_rate`, `call_count_7d`, `version`, `created_by`)
SELECT t.* FROM (
  SELECT '智能客服助手' AS `name`, '基于知识库的智能客服，回答产品使用问题' AS `description`, 'conversation' AS `type`, 'active' AS `status`, (SELECT `id` FROM `models` WHERE `model_id` = 'gpt-4o' LIMIT 1) AS `model_id`, '{"system_prompt": "你是辰光Agent平台的智能客服助手，请基于知识库回答用户问题。", "temperature": 0.7, "max_tokens": 2048, "knowledge_base": "产品帮助中心"}' AS `config`, 96.8 AS `success_rate`, 1240 AS `call_count_7d`, 'v1.2' AS `version`, 'admin' AS `created_by`
  UNION ALL
  SELECT '代码审查助手' AS `name`, '自动审查代码质量并给出改进建议' AS `description`, 'analysis' AS `type`, 'active' AS `status`, (SELECT `id` FROM `models` WHERE `model_id` = 'deepseek-chat' LIMIT 1) AS `model_id`, '{"system_prompt": "你是资深代码审查专家，从正确性、性能、安全、可读性维度审查代码。", "temperature": 0.3, "max_tokens": 4096}' AS `config`, 92.3 AS `success_rate`, 568 AS `call_count_7d`, 'v1.0' AS `version`, 'admin' AS `created_by`
  UNION ALL
  SELECT '营销文案生成器' AS `name`, '根据产品信息生成营销推广文案' AS `description`, 'creative' AS `type`, 'active' AS `status`, (SELECT `id` FROM `models` WHERE `model_id` = 'qwen-plus' LIMIT 1) AS `model_id`, '{"system_prompt": "你是资深营销文案编辑，擅长撰写吸引人的产品推广文案。", "temperature": 0.9, "max_tokens": 1500}' AS `config`, 88.5 AS `success_rate`, 320 AS `call_count_7d`, 'v1.1' AS `version`, 'admin' AS `created_by`
  UNION ALL
  SELECT '数据分析助手' AS `name`, '帮助分析数据并生成可视化报告建议' AS `description`, 'analysis' AS `type`, 'draft' AS `status`, (SELECT `id` FROM `models` WHERE `model_id` = 'claude-3-5-sonnet-20241022' LIMIT 1) AS `model_id`, '{"system_prompt": "你是数据分析专家，能够解读数据并给出业务洞察。", "temperature": 0.5, "max_tokens": 3000}' AS `config`, 0.0 AS `success_rate`, 0 AS `call_count_7d`, 'v0.1' AS `version`, 'admin' AS `created_by`

) t
WHERE NOT EXISTS (SELECT 1 FROM `agents`);

-- 5.9 Agent 初始版本快照（当前版本）
INSERT INTO `agent_versions` (`agent_id`, `version`, `config`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT ag.`id`, 'v1.2', '{"system_prompt": "你是辰光Agent平台的智能客服助手，请基于知识库回答用户问题。", "temperature": 0.7, "max_tokens": 2048, "knowledge_base": "产品帮助中心"}', '初始发布版本', 1, 'admin', NOW()
FROM `agents` ag
WHERE ag.`name` = '智能客服助手'
  AND NOT EXISTS (
    SELECT 1 FROM `agent_versions` av
    WHERE av.`agent_id` = ag.`id` AND av.`version` = 'v1.2'
  );
INSERT INTO `agent_versions` (`agent_id`, `version`, `config`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT ag.`id`, 'v1.0', '{"system_prompt": "你是资深代码审查专家，从正确性、性能、安全、可读性维度审查代码。", "temperature": 0.3, "max_tokens": 4096}', '初始发布版本', 1, 'admin', NOW()
FROM `agents` ag
WHERE ag.`name` = '代码审查助手'
  AND NOT EXISTS (
    SELECT 1 FROM `agent_versions` av
    WHERE av.`agent_id` = ag.`id` AND av.`version` = 'v1.0'
  );
INSERT INTO `agent_versions` (`agent_id`, `version`, `config`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT ag.`id`, 'v1.1', '{"system_prompt": "你是资深营销文案编辑，擅长撰写吸引人的产品推广文案。", "temperature": 0.9, "max_tokens": 1500}', '初始发布版本', 1, 'admin', NOW()
FROM `agents` ag
WHERE ag.`name` = '营销文案生成器'
  AND NOT EXISTS (
    SELECT 1 FROM `agent_versions` av
    WHERE av.`agent_id` = ag.`id` AND av.`version` = 'v1.1'
  );
INSERT INTO `agent_versions` (`agent_id`, `version`, `config`, `changelog`, `is_current`, `published_by`, `published_at`)
SELECT ag.`id`, 'v0.1', '{"system_prompt": "你是数据分析专家，能够解读数据并给出业务洞察。", "temperature": 0.5, "max_tokens": 3000}', '初始发布版本', 1, 'admin', NOW()
FROM `agents` ag
WHERE ag.`name` = '数据分析助手'
  AND NOT EXISTS (
    SELECT 1 FROM `agent_versions` av
    WHERE av.`agent_id` = ag.`id` AND av.`version` = 'v0.1'
  );

-- -----------------------------------------------------------------------------
-- 6. Redis（NoSQL）说明 — 无需 SQL 初始化
-- -----------------------------------------------------------------------------
-- 验证码键 captcha:{uuid} 为临时一次性数据，由应用运行时写入（TTL 300 秒），
-- 不应由初始化脚本预置。生产 Redis 仅需在 docker/docker-compose.yaml 中启动
-- 并设置 requirepass 与 appendonly yes（见 script.sql 第 8 节）。
-- =============================================================================
