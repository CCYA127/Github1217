/* ==========================================================================
   辰光 Agent 平台 · UI 原型模拟数据（仅用于原型演示，不发起真实请求）
   ========================================================================== */
window.CG_MOCK = {
  generatedAt: '2026-12-18 10:48',
  currentUser: {
    id: 1,
    username: 'admin',
    email: 'admin@example.com',
    is_active: true,
    is_superuser: true,
    roles: [{ id: 1, code: 'admin', name: '管理员' }],
    permissions: ['*']
  },
  demoAccounts: [
    { username: 'admin', password: '123456', role: '超级管理员', note: '全部 46 项细粒度权限 + 超管放行' },
    { username: 'operator', password: '123456', role: '运营人员', note: '业务 6 模块 32 项权限，无系统管理权限' }
  ],
  agents: [
    { id: 1, name: '智能客服 Agent', type: 'conversation', status: 'active', version: 'v1.2', success_rate: 98.5, call_count_7d: 12847, model: 'GPT-4o' },
    { id: 2, name: '代码审查 Agent', type: 'tool', status: 'active', version: 'v2.0', success_rate: 97.1, call_count_7d: 8234, model: 'Claude 3.5 Sonnet' },
    { id: 3, name: '数据分析 Agent', type: 'analysis', status: 'active', version: 'v1.4', success_rate: 95.2, call_count_7d: 5632, model: 'GPT-4o' },
    { id: 4, name: '内容生成 Agent', type: 'creative', status: 'active', version: 'v1.1', success_rate: 92.8, call_count_7d: 3876, model: 'Claude 3.5 Sonnet' },
    { id: 5, name: '邮件处理 Agent', type: 'workflow', status: 'error', version: 'v1.3', success_rate: 88.4, call_count_7d: 1942, model: 'GPT-4o' },
    { id: 6, name: '翻译助手 Agent', type: 'tool', status: 'active', version: 'v1.0', success_rate: 99.1, call_count_7d: 4521, model: 'GPT-4o' },
    { id: 7, name: '合同审查 Agent', type: 'analysis', status: 'inactive', version: 'v0.9', success_rate: 96.3, call_count_7d: 2180, model: 'Claude 3.5 Sonnet' },
    { id: 8, name: '周报生成 Agent', type: 'workflow', status: 'draft', version: 'v0.1', success_rate: 0, call_count_7d: 0, model: 'GPT-4o' }
  ],
  models: [
    { id: 1, name: 'GPT-4o', model_id: 'gpt-4o', provider: 'OpenAI', context_length: 128000, input_price: 5, output_price: 15, currency: 'USD', is_default: true, status: 'available' },
    { id: 2, name: 'GPT-4 Turbo', model_id: 'gpt-4-turbo-preview', provider: 'OpenAI', context_length: 128000, input_price: 10, output_price: 30, currency: 'USD', is_default: false, status: 'available' },
    { id: 3, name: 'GPT-3.5 Turbo', model_id: 'gpt-3.5-turbo', provider: 'OpenAI', context_length: 16385, input_price: 0.5, output_price: 1.5, currency: 'USD', is_default: false, status: 'available' },
    { id: 4, name: 'Claude 3.5 Sonnet', model_id: 'claude-3-5-sonnet', provider: 'Anthropic', context_length: 200000, input_price: 3, output_price: 15, currency: 'USD', is_default: false, status: 'available' },
    { id: 5, name: 'Claude 3 Haiku', model_id: 'claude-3-haiku', provider: 'Anthropic', context_length: 200000, input_price: 0.25, output_price: 1.25, currency: 'USD', is_default: false, status: 'available' },
    { id: 6, name: 'Qwen-Max', model_id: 'qwen-max', provider: '阿里云百炼', context_length: 32768, input_price: 0.02, output_price: 0.06, currency: 'CNY', is_default: false, status: 'available' },
    { id: 7, name: 'Qwen-Plus', model_id: 'qwen-plus', provider: '阿里云百炼', context_length: 131072, input_price: 0.0008, output_price: 0.002, currency: 'CNY', is_default: false, status: 'available' },
    { id: 8, name: 'Llama 3 70B', model_id: 'llama3-70b', provider: '本地 Ollama', context_length: 8192, input_price: 0, output_price: 0, currency: 'CNY', is_default: false, status: 'rate_limited' },
    { id: 9, name: 'text-embedding-3-large', model_id: 'text-embedding-3-large', provider: 'OpenAI', context_length: 8192, input_price: 0.13, output_price: 0, currency: 'USD', is_default: false, status: 'available' },
    { id: 10, name: 'GPT-4o mini', model_id: 'gpt-4o-mini', provider: 'Azure OpenAI', context_length: 128000, input_price: 0.15, output_price: 0.6, currency: 'USD', is_default: false, status: 'unavailable' }
  ],
  providers: [
    { id: 1, name: 'OpenAI', type: 'openai', status: 'connected', endpoint: 'https://api.openai.com/v1', model_count: 4 },
    { id: 2, name: 'Anthropic', type: 'anthropic', status: 'connected', endpoint: 'https://api.anthropic.com/v1', model_count: 2 },
    { id: 3, name: '阿里云百炼', type: 'aliyun', status: 'connected', endpoint: 'https://dashscope.aliyuncs.com/compatible-mode/v1', model_count: 2 },
    { id: 4, name: 'Azure OpenAI', type: 'azure', status: 'disconnected', endpoint: 'https://chenguang.openai.azure.com', model_count: 1 },
    { id: 5, name: '本地 Ollama', type: 'local', status: 'error', endpoint: 'http://127.0.0.1:11434/v1', model_count: 1 }
  ],
  prompts: [
    { id: 1, name: '客服对话模板', category: '客服', version: 'v1.2', status: 'published', variables: ['company', 'product'] },
    { id: 2, name: '代码审查提示词', category: '开发', version: 'v2.0', status: 'published', variables: [] },
    { id: 3, name: '营销文案生成', category: '营销', version: 'v1.5', status: 'published', variables: ['topic', 'type', 'audience', 'tone'] },
    { id: 4, name: '数据分析报告', category: '分析', version: 'v1.3', status: 'published', variables: ['dataset', 'period'] },
    { id: 5, name: 'SQL 生成助手', category: '工具', version: 'v1.1', status: 'published', variables: ['schema', 'question'] },
    { id: 6, name: '会议纪要整理', category: '通用', version: 'v0.3', status: 'draft', variables: ['transcript'] }
  ],
  knowledgeBases: [
    { id: 1, name: '产品文档知识库', status: 'ready', document_count: 156, segment_count: 3420, embedding_model: 'text-embedding-ada-002' },
    { id: 2, name: '客服问答库', status: 'ready', document_count: 89, segment_count: 1567, embedding_model: 'text-embedding-ada-002' },
    { id: 3, name: '技术支持知识库', status: 'indexing', document_count: 234, segment_count: 5678, embedding_model: 'text-embedding-3-large' },
    { id: 4, name: '销售话术库', status: 'ready', document_count: 67, segment_count: 892, embedding_model: 'text-embedding-ada-002' },
    { id: 5, name: '法律法规库', status: 'ready', document_count: 123, segment_count: 2890, embedding_model: 'text-embedding-3-large' }
  ],
  tools: [
    { id: 1, name: '天气查询', type: 'http_api', status: 'enabled', call_count_7d: 15678, success_rate: 98.5, avg_latency: 245 },
    { id: 2, name: '数据库查询', type: 'custom_function', status: 'enabled', call_count_7d: 8934, success_rate: 99.2, avg_latency: 156 },
    { id: 3, name: '邮件发送', type: 'http_api', status: 'enabled', call_count_7d: 23456, success_rate: 97.8, avg_latency: 892 }
  ],
  permissions: [
    { code: 'user:list', name: '查看用户', module: 'user' }, { code: 'user:create', name: '创建用户', module: 'user' },
    { code: 'user:update', name: '修改用户（预留）', module: 'user' }, { code: 'user:delete', name: '删除用户', module: 'user' },
    { code: 'user:assign', name: '分配用户角色', module: 'user' },
    { code: 'role:list', name: '查看角色', module: 'role' }, { code: 'role:create', name: '创建角色', module: 'role' },
    { code: 'role:update', name: '修改角色', module: 'role' }, { code: 'role:delete', name: '删除角色', module: 'role' },
    { code: 'role:assign', name: '分配角色权限', module: 'role' },
    { code: 'permission:list', name: '查看权限', module: 'permission' }, { code: 'permission:create', name: '创建权限', module: 'permission' },
    { code: 'permission:update', name: '修改权限', module: 'permission' }, { code: 'permission:delete', name: '删除权限', module: 'permission' },
    { code: 'provider:list', name: '查看模型供应商', module: 'provider' }, { code: 'provider:create', name: '创建模型供应商', module: 'provider' },
    { code: 'provider:update', name: '修改模型供应商', module: 'provider' }, { code: 'provider:delete', name: '删除模型供应商', module: 'provider' },
    { code: 'provider:test', name: '测试供应商连接', module: 'provider' },
    { code: 'model:list', name: '查看模型', module: 'model' }, { code: 'model:create', name: '添加模型', module: 'model' },
    { code: 'model:update', name: '修改模型', module: 'model' }, { code: 'model:delete', name: '删除模型', module: 'model' },
    { code: 'prompt:list', name: '查看 Prompt', module: 'prompt' }, { code: 'prompt:create', name: '创建 Prompt', module: 'prompt' },
    { code: 'prompt:update', name: '修改 Prompt', module: 'prompt' }, { code: 'prompt:delete', name: '删除 Prompt', module: 'prompt' },
    { code: 'prompt:publish', name: '发布/回滚 Prompt', module: 'prompt' },
    { code: 'knowledge:list', name: '查看知识库/文档/分段', module: 'knowledge' }, { code: 'knowledge:create', name: '创建知识库', module: 'knowledge' },
    { code: 'knowledge:update', name: '修改知识库及配置', module: 'knowledge' }, { code: 'knowledge:delete', name: '删除知识库', module: 'knowledge' },
    { code: 'knowledge:document', name: '管理知识库文档', module: 'knowledge' }, { code: 'knowledge:segment', name: '管理知识库分段', module: 'knowledge' },
    { code: 'knowledge:test', name: '知识库检索测试', module: 'knowledge' },
    { code: 'tool:list', name: '查看工具', module: 'tool' }, { code: 'tool:create', name: '注册工具', module: 'tool' },
    { code: 'tool:update', name: '修改工具', module: 'tool' }, { code: 'tool:delete', name: '删除工具', module: 'tool' },
    { code: 'tool:operate', name: '启用/禁用工具', module: 'tool' }, { code: 'tool:test', name: '测试工具', module: 'tool' },
    { code: 'agent:list', name: '查看 Agent', module: 'agent' }, { code: 'agent:create', name: '创建 Agent', module: 'agent' },
    { code: 'agent:update', name: '修改 Agent', module: 'agent' }, { code: 'agent:delete', name: '删除 Agent', module: 'agent' },
    { code: 'agent:operate', name: '启动/停止/发布/回滚 Agent', module: 'agent' }
  ],
  traceSteps: [
    { type: 'receive', label: '接收用户消息', ms: 2, detail: '消息长度 128 字符，会话轮次 #6' },
    { type: 'retrieval', label: '知识库检索', ms: 142, detail: '产品文档知识库 · 命中 3 条 · 最高相似度 0.95' },
    { type: 'tool_call', label: '工具调用', ms: 156, detail: '数据库查询 · SELECT * FROM orders WHERE order_no = ?' },
    { type: 'prompt_build', label: 'Prompt 拼接', ms: 28, detail: '输入 Token 1,842 · 系统提示词 + 3 个检索片段' },
    { type: 'llm_call', label: '模型调用', ms: 1240, detail: 'GPT-4o · 输出 Token 386 · 首字延迟 420 ms' },
    { type: 'response', label: '返回响应', ms: 18, detail: '流式输出 186 字 · 总耗时 1.59 s（本轮）' }
  ]
};
