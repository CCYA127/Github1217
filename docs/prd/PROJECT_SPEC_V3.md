# 辰光 Agent 平台 — 产品需求文档（PRD）V3.0（全量整合版）

| 项目 | 内容 |
|------|------|
| 文档名称 | 辰光 Agent 平台产品需求文档（Full Version） |
| 文档版本 | V3.0（全量整合版） |
| 编制日期 | 2026-12-18 |
| 整合基线 | `docs/PROJECT_SPEC_V1.md`（V1 项目说明书）、`docs/prd/PROJECT_SPEC_V2.md`（V2 RBAC 增量 PRD） |
| 文档状态 | 整合稿，待人工评审 |
| 文档主题 | 平台全量需求基线：V1 已交付能力 + V2 RBAC 模块需求 + 后续版本规划占位 |

---

## 1. 文档说明

### 1.1 目的

本文档是辰光 Agent 平台的全量产品需求基线（Full Version），用于统一产品、设计、开发、测试对平台整体能力与本期（RBAC）需求的理解。本文档在整合 V1 项目说明书与 V2 RBAC 增量 PRD 的基础上，完整覆盖：

- 平台定位、技术架构、目录结构与工程约定（来源：V1）；
- 各业务功能模块的页面、接口、数据模型与业务规则（来源：V1 与现有实现基线）；
- RBAC 权限体系（认证补齐 + 接口级授权 + 前端菜单/路由/按钮级权限控制）的完整需求（来源：V2）；
- 非功能需求、验收标准、实施范围、风险与交付物（来源：V2，并整合 V1 规范）；
- 后续版本规划占位（智能助手等，来源：V2 第 9 章及 V1 遗留项）。

### 1.2 文档来源与整合原则

| 维度 | 处理原则 |
|------|----------|
| 来源文档 | `docs/PROJECT_SPEC_V1.md` 保留为历史基线（V1 文档路径由 `docs/PROJECT_SPEC.md` 迁移而来）；`docs/prd/PROJECT_SPEC_V2.md` 保留为 RBAC 增量需求；本文档（V3.0）为二者的整合全量版，生效后作为当前 PRD 基线 |
| 架构与工程约定 | 沿用 V1 的项目概述、目录结构、后端分层与基类、前端 Mock/API 服务层、开发规范与环境搭建说明 |
| 现状基线 | 以时间更近的 V2 第 2 章（截至 2026-12-17）为准：业务模块后端已实现；V1 文档中“业务模块后端待实现”的状态描述不再适用 |
| V1 修正项 | 采纳 V2 对 V1 的修正：V1 所述“RBAC 模块 ✅ 已实现”仅指**数据模型、管理 CRUD 与登录认证**已实现；**授权（权限校验）链路并未实现** |
| RBAC 需求 | V2 第 4～8、10～13 章及附录 A/B/C 完整纳入本文档第 6～9、11～13 章及附录 |
| 命名说明 | 本文档版本号 **V3.0** 指“文档第 3 版（全量整合版）”；V2 文档第 9 章所称“V3 规划”指**平台产品后续版本**的智能助手规划。为避免混淆，本文档第 10 章使用“后续版本规划（智能助手）”表述，并说明其与版本号的关系 |
| 去重与引用 | V1 与 V2 重复的术语、响应格式、权限说明统一在对应章节维护一次，其余位置以章节号引用。各模块设计计划书（`docs/design/plans/*-plan.md`）基于 V2 文档章节编号编写，引用 V3 时请按上方映射表对应 |

**内容映射速查**：

| V1 / V2 内容 | V3 对应章节 |
|--------------|------------|
| V1 一、项目概述 | 第 2 章 |
| V1 二、目录结构 | 4.4 |
| V1 三、后端架构详解 | 4.2、第 8 章 |
| V1 四、前端架构详解 | 4.3、附录 C |
| V1 五、数据模型速查 | 第 7 章 |
| V1 六、开发约定与规范 | 12.3、12.4 |
| V1 七、环境搭建 | 12.5、附录 D |
| V1 八、关键依赖清单 | 4.5 |
| V1 九、待实现功能清单 | 2.3、10.2、10.3 |
| V1 十、API 接口规范 | 第 8 章 |
| V1 十一、设计文档索引 | 附录 B |
| V1 十二、变更记录 | 附录 F |
| V2 1～3 章（文档说明、现状、范围） | 第 1～3 章 |
| V2 4～7 章（RBAC 设计、认证、授权、前端） | 第 6 章 |
| V2 第 8 章（非功能需求） | 第 9 章 |
| V2 第 9 章（智能助手占位） | 10.1 |
| V2 第 10 章（验收标准） | 第 11 章 |
| V2 第 11 章（影响范围与约束） | 第 12 章 |
| V2 第 12 章（风险与待确认项） | 12.6 |
| V2 第 13 章（交付物） | 第 13 章 |
| V2 附录 A～C | 附录 A、B、E |

**细粒度章节对应**：V2 4.x → V3 6.1～6.5；V2 第 5 章 → V3 6.6；V2 6.2.x → V3 6.8.x（如 6.2.1 → 6.8.1、6.2.5 → 6.8.5）；V2 7.4 → V3 6.14、7.5 → 6.15、7.6 → 6.16；V2 10.2 → V3 11.2；V2 11.x → V3 12.x；V2 12.x → V3 12.6。

### 1.3 修订记录

| 版本 | 日期 | 作者 | 变更摘要 |
|------|------|------|----------|
| V1.0 | 2026-03-20 | — | 项目基础架构、RBAC 基础模块与业务模块初版 |
| V2.0 | 2026-12-17 | 系统分析 | 新增 RBAC 模块完整需求（认证补齐 + 接口级授权 + 前端菜单/按钮级权限控制）；新增智能助手后续版本规划占位；更新现状基线与验收标准 |
| V3.0 | 2026-12-18 | 系统分析 | 全量整合版：合并 V1 项目说明书与 V2 RBAC 增量 PRD，补齐平台总体架构、业务模块全量需求、数据模型、接口规范、开发约定、环境搭建与历史变更记录；统一现状基线、术语、权限与验收体系 |

### 1.4 术语表

| 术语 | 说明 |
|------|------|
| 认证（Authentication） | 验证用户身份的过程，本平台即“登录”：验证码 + 用户名/密码 → JWT token |
| 授权（Authorization） | 判断已认证用户是否有权对某资源执行某操作的过程 |
| RBAC | Role-Based Access Control，基于角色的访问控制；本平台实现用户—角色—权限三级模型（未实现角色继承；V2 文档原文称 RBAC1） |
| 权限码 | 标识一项具体操作权限的字符串，格式为 `模块:操作` |
| 通配权限 | `模块:*` 形式的权限码，匹配该模块下所有权限 |
| 超级管理员 | `is_superuser = true` 的用户，拥有绕过权限码校验的全部权限 |
| 受保护接口 | 除公共白名单外，需要登录且校验权限的业务接口 |
| 仅登录接口 | 只需登录（有效 token 且账号启用）、不要求额外权限码的接口，如 `GET /api/v1/auth/me`、`GET /api/v1/users/me` |
| 公共白名单 | 无需登录即可访问的接口集合（见 6.4） |
| Mock 模式 | 前端 `VITE_USE_MOCK` 未显式设为 `false` 时的数据模式，使用前端内存模拟数据与服务 |
| 业务码 | 响应体 `code` 字段的值；业务异常通过 HTTP 200 + 非 200 业务码返回 |
| Agent | 平台管理的智能体实体，含模型/提示词/知识库/工具等配置与版本快照 |
| RAG | Retrieval-Augmented Generation，检索增强生成 |

### 1.5 目标读者

产品经理、系统分析员、前后端开发工程师、测试工程师、项目评审人。

---

## 2. 项目概述与现状基线

### 2.1 产品定位

辰光 Agent 平台是一个**企业级 AI Agent 管理平台**，提供 Agent 全生命周期管理、知识库（RAG）管理、Prompt 工程、模型与供应商管理、工具编排、对话日志分析、数据统计、系统管理等能力。

平台采用**前后端分离**架构：

- **后端**：Python 3.13 + FastAPI（异步），位于根目录 `src/`；
- **前端**：React 19 + TypeScript + Vite，位于 `app/` 目录；
- **数据层**：SQLAlchemy 2.0 异步 ORM；本地开发默认使用 SQLite（`chenguang.db`），可选 Docker 提供 MySQL/Redis/MinIO；
- **缓存层**：本地开发使用 fakeredis（内存实现，接口与 Redis 一致）；验证码存储等；
- **文件存储**：MinIO（知识库文档上传，可选 Docker 提供）；
- **数据库迁移**：Alembic；
- **统一响应格式**：`{"code": 200, "message": "success", "data": ...}`；业务异常返回 HTTP 200 + 非 200 业务码（`BizException`）。

### 2.2 技术架构概览

| 层次 | 技术选型 |
|------|----------|
| 前端框架 | React 19 + TypeScript 5.9（严格模式）+ Vite 7 |
| 前端路由 | React Router v7 |
| UI 组件 | Shadcn UI（Radix UI）+ Tailwind CSS v4 + Lucide React |
| 前端数据层 | 原生 `fetch` 封装 `apiClient`；`services/` 按 `VITE_USE_MOCK` 在 Mock/API 实现间切换 |
| 后端框架 | FastAPI（异步）+ Uvicorn |
| 后端 ORM | SQLAlchemy 2.0 异步（`aiosqlite` / `asyncmy`） |
| 数据校验 | Pydantic v2 + pydantic-settings |
| 认证 | PyJWT（HS256，30 分钟）+ bcrypt |
| 验证码 | captcha + Pillow；Redis/fakeredis 存储 |
| 文件存储 | MinIO（`minio` SDK），本地不可用时不影响其他功能 |
| 日志 | Loguru |
| 测试 | pytest + pytest-asyncio（`@pytest.mark.asyncio`） |
| 迁移 | Alembic（异步环境） |

### 2.3 当前交付状态（截至 2026-12-17）

> 说明：下表以 V2 第 2 章基线为准，并修正 V1 中的滞后状态描述。前端权限控制与后端授权链路属于本期（RBAC）待交付需求。

| 能力域 | 现状 | 说明 |
|--------|------|------|
| 基础架构 | ✅ 已实现 | FastAPI 应用工厂、中间件、全局异常处理、配置管理、SQLite/fakeredis/MinIO 基础设施、Alembic 迁移 |
| 登录认证 | ✅ 已实现 | `POST /api/v1/auth/login`：验证码校验 → 用户/密码校验 → JWT（HS256，30 分钟）签发；`get_current_user` 可解析 token |
| 用户/角色/权限管理 | ✅ 已实现（后端 + 前端） | 用户、角色、权限 CRUD；`user_roles`、`role_permissions` M:N 关系；给用户分配角色、给角色分配权限；前端用户/角色/权限管理页对接真实后端 |
| 业务模块后端 | ✅ 已实现 | provider、model、prompt、knowledge、tool、agent 的 CRUD 及业务操作接口 |
| 前端页面 | ✅ 已实现（Mock 模式功能完整；构建/检查现状见 P-14） | 各业务模块与系统管理页面；登录页、`AuthGuard`、API 客户端 token 注入、Mock/API 切换；业务页面已对接新 API 类型。仅 Mock 模块（工作台、对话日志、数据统计、系统管理扩展四页）在真实后端模式下存在 API 实现缺口，见 P-09 |
| 接口鉴权（授权） | ❌ 未实现 | 76 个后端路由中仅 2 个接口使用 `get_current_user`（`GET /users/me`、知识库上传文档），无任何权限码校验 |
| 前端权限控制 | ❌ 未实现 | `AuthGuard` 仅判断 localStorage 是否存在 token；无当前用户权限加载、无菜单过滤、无按钮级控制 |
| 智能助手 | ❌ 后续版本规划 | 仅作规划占位，不纳入本期范围（见 10.1） |

**V1 文档待实现清单的现状核对**：

| V1 清单项 | 现状（V2 基线 / 代码） |
|-----------|------------------------|
| 后端 Agent/模型/Prompt/知识库/工具/对话日志/数据统计/系统管理扩展 | Agent、模型（含供应商）、Prompt、知识库、工具已实现；对话日志、数据统计、API 密钥、审计日志、告警规则、系统配置仍仅为前端 Mock，无后端模块 |
| 前端 API 客户端增强、登录页对接、路由守卫、错误处理（401） | ✅ 已完成（V1 变更记录 2026-03-19） |
| 用户/角色/权限管理页对接 | ✅ 已完成（V1 变更记录 2026-03-19、2026-03-19 二） |
| 业务模块页面对接新 API 类型 | ✅ 已完成（V1 变更记录 2026-03-20、2026-03-20 二） |
| 表单校验（React Hook Form + Zod） | ❌ 未引入，列为后续优化项（见 10.3） |
| 图表集成（Recharts） | ❌ 未引入，列为后续优化项（见 10.3） |
| 接口级授权 / 前端权限控制 | ❌ 未实现，为本文档第 6 章需求范围 |

### 2.4 现状问题清单

| 编号 | 问题 | 影响 |
|------|------|------|
| P-01 | 绝大多数业务接口无需登录即可访问 | 任意匿名用户可增删改业务数据 |
| P-02 | 无接口级权限码校验，已分配的“角色—权限”数据未被使用 | 权限管理形同虚设，无法实现最小权限原则 |
| P-03 | 缺少返回当前用户完整角色与权限的接口 | 前端无法获知当前用户能做什么 |
| P-04 | 前端菜单与操作按钮固定展示，不随权限变化 | 无权限用户可见/可点无效入口，体验与安全性均不足 |
| P-05 | `BizException` 返回 HTTP 200 + 业务码，但前端 `apiClient` 仅对 HTTP 401 跳转登录 | token 过期时不会自动跳转登录页 |
| P-06 | 初始化权限数据不完整且通配权限（`模块:*`）无匹配逻辑 | 角色权限无法覆盖全部接口 |
| P-07 | `GET /users/me` 仅返回基础信息，不含角色/权限 | 个人资料接口无法支撑权限判定 |
| P-08 | JWT 签名密钥 `SECRET_KEY` 硬编码于 `src/utils/jwt_utils.py`，未通过环境变量配置 | 密钥存在泄露风险；不满足 6.6.4 / 9.1 安全要求，需整改 |
| P-09 | 仅前端 Mock 模块在真实后端模式下不可用：`api/dashboard.ts`、`api/analytics.ts`、`api/conversation.ts` 调用不存在的后端端点；`api/system.ts` 缺少 API 密钥/审计日志/告警/系统配置方法（页面却调用 `systemService.getApiKeys/getAuditLogs/getSystemAlerts/getSettings` 等）；当前 `app/.env.local` 为 `VITE_USE_MOCK=false` | 真实后端模式下这些页面会请求 404 或方法未定义；Mock 模式正常；本期验收需按 11.2 说明区分环境 |
| P-10 | Agent 配置结构前后端不一致：前端创建/编辑页与初始化种子数据使用扁平 snake_case 子字段（`system_prompt`、`temperature`、`max_tokens`、`rag_enabled` 等），后端 `AgentConfigSchema` 仅声明 `model`/`prompt`/`rag`/`tools`/`advanced` 五个顶层键；Pydantic 默认忽略未声明字段 | 扁平配置经创建/更新校验后可能丢失，影响配置回填与回归；需统一前后端契约（见 5.10、R-13） |
| P-11 | Agent/Prompt 版本回滚参数不一致：前端 `api/agent.ts`、`api/prompt.ts` 的 `rollbackAgent/rollbackPrompt` 发送 `{ version }`（字符串），后端 `RollbackRequest` 要求 `{ version_id }`（整数） | 回滚接口当前会返回 422 校验错误；需修复前端传参或后端契约（见 5.7、5.10、R-14） |
| P-12 | 业务错误码不统一：角色服务以位置参数传字符串给 `BizException`（`code` 变为字符串、`message` 为默认“业务异常”）；用户/权限/模型等模块错误码各自编号（30001、400、404、40003、41001 等） | 前端错误处理与错误码文档需按现状登记；建议后续统一（见 8.3、R-15） |
| P-13 | 前端 Agent 创建页默认 `type: 'conversational'` 且下拉提供 `analytical`，均不在基线枚举（`conversation`/`tool`/`analysis`/`creative`/`workflow`）内 | 新建 Agent 的类型值可能与约定枚举不一致；需在回归/后续修复中统一（见 5.10、R-13） |
| P-14 | 前端基线构建与代码检查未通过：`npx tsc -p tsconfig.app.json --noEmit` 报大量 TS 错误（约 185 个），`npx eslint .` 报 74 errors / 24 warnings；涉及 `analytics/`、`conversation/`、`Dashboard.tsx`、`system/ApiKeys.tsx`、`system/Audit.tsx`、`system/Alerts.tsx`、`system/Settings.tsx`、`mock/data/system.ts` 等 Mock 模块，以及 `system/Roles.tsx`、`system/Permissions.tsx`、`knowledge/Detail.tsx`、`tool/Detail.tsx`、`mock/model.ts`、`mock/agent.ts`、`mock/prompt.ts` 等本期范围内页面/服务 | 与 11.3 `npm run build`/`npm run lint` 门禁冲突；实施本期前需修复基线错误或在评审中明确处理口径（见 R-16） |
| P-15 | 供应商 `ProviderRead.model_count` 描述为“Service 层计算”，但当前 `list_providers` 直接 `model_validate`，未计算关联模型数量，响应恒为默认 0 | 供应商列表关联模型数显示为 0；属现状差异（见 5.5、R-16） |

### 2.5 总体目标与成功标准

**总体目标**：

1. **认证闭环**：登录、当前用户信息（含角色与权限）、登录态失效处理、退出登录全链路可用。
2. **授权落地**：所有业务接口统一执行“登录校验 + 权限码校验”，超级管理员与通配权限规则生效。
3. **前端感知权限**：菜单、路由、操作按钮按权限控制；无权限时给出清晰反馈，后端仍是最终裁决方。
4. **可维护**：权限码集中定义、权限判定逻辑统一复用、初始化数据幂等且兼容既有数据。
5. **基线稳定**：V1 已交付的页面、接口与数据模型保持兼容；Mock 模式保持可用。

**成功标准**：

- 使用仅有“运营人员（operator）”角色的账号登录，只能看到并调用业务模块中授权的功能，无法访问用户/角色/权限管理等系统管理接口与页面；
- 使用 `admin` 登录后，V1 全部功能回归通过；
- 未登录访问任一受保护接口返回业务码 401，越权调用返回业务码 403；
- Mock 模式下既有页面正常打开，不受权限改造影响。

---

## 3. 版本范围与模块边界

### 3.1 本期（RBAC）范围内

| 编号 | 需求项 | 说明 |
|------|--------|------|
| CHG-01 | 认证链路补齐 | 新增 `GET /api/v1/auth/me`；登录态加载与失效处理；前端认证上下文 |
| CHG-02 | 后端接口级授权 | 统一权限校验依赖；除仅登录接口外的受保护接口绑定权限码；公共白名单明确 |
| CHG-03 | 权限模型与初始化数据 | 权限码规范、通配匹配、超管放行；补全权限清单与默认角色权限；`init_data.py` 幂等初始化 |
| CHG-04 | 前端认证上下文与路由守卫 | 登录后拉取当前用户权限；`AuthGuard` 校验登录态并做页面权限判断；新增 403 无权限页 |
| CHG-05 | 前端菜单级权限控制 | 侧边栏一级菜单、系统管理子菜单按权限过滤 |
| CHG-06 | 前端按钮/操作级权限控制 | 提供统一的权限判断 Hook / 组件；各页面操作按钮按权限显隐 |
| CHG-07 | 错误处理适配 | API 客户端统一处理业务码 401/403；403 不退出登录、给出提示 |
| CHG-08 | 测试与验收 | 后端鉴权测试用例、前端手工验收清单、V1 功能回归 |

### 3.2 非目标（Out of Scope）

- **智能助手**的任何设计、开发与联调（仅保留后续版本规划占位，见 10.1）。
- 组织/部门、数据权限、行级/字段级权限、权限申请与审批流。
- 第三方认证（OAuth2、SSO、LDAP、企业微信/钉钉等）、刷新 token、服务端 token 黑名单/强制下线、多端登录互斥。
- 动态路由后端下发（前端静态路由配置 + 权限码过滤即可满足本期）。
- 修改各业务模块的 CRUD 业务逻辑与数据模型（仅追加鉴权依赖）。
- 为仅有前端 Mock 的模块（对话日志、数据统计、API 密钥、审计日志、告警规则、系统配置）新增后端实现；本期这些页面仅要求“登录后可访问”，不做权限码校验。
- 数据库表结构变更（复用现有用户/角色/权限表）。
- 移动端 / 鸿蒙 / Android / iOS / 微信小程序（平台仅 PC Web）。

### 3.3 模块边界矩阵

| 模块 | 本期后端接口鉴权 | 本期前端页面权限 | 说明 |
|------|----------------|----------------|------|
| 认证、用户、角色、权限 | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | 认证白名单与仅登录接口见 6.4 |
| 供应商、模型、Prompt、知识库、工具、Agent | ✅ 接口级权限码校验 | ✅ 菜单 + 路由 + 按钮 | 关联数据加载另受对应 `list` 权限约束 |
| 工作台、个人资料、个人设置 | 无后端模块，登录即可 | 登录即可 | 前端展示数据 |
| 对话日志、数据统计 | 无后端模块 | 登录即可 | 前端 Mock/本地数据 |
| 系统管理扩展（API 密钥、审计日志、告警规则、系统配置） | 无后端模块 | 登录即可 | 前端 Mock/本地数据 |

> 现状说明：上述仅前端 Mock 模块在 **Mock 模式**（`VITE_USE_MOCK` 未显式为 `'false'`）下可正常使用；真实后端模式下，工作台、对话日志、数据统计调用不存在的后端端点，系统管理扩展页调用的 `systemService` 方法在 `apiSystemService` 中不存在（见 2.4 P-09）。本期不要求为这些模块新增后端实现，仅要求登录后可访问；验收环境口径见 11.2 说明。

### 3.4 版本演进规划

```
V1（2026-03）           V2（2026-12）                    后续版本（规划）
基础架构 + RBAC CRUD  →  RBAC 认证补齐与授权链路落地  →  智能助手（V2 文档所称 V3 规划）
业务模块后端与前端页     本文档第 6 章需求范围              仅占位，不作为本期交付
```

| 阶段 | 内容 | 状态 |
|------|------|------|
| V1 | 基础架构、登录认证、用户/角色/权限 CRUD、业务模块后端、前端全部页面与 Mock/真实对接 | 已交付（历史基线） |
| V2 | RBAC 模块：认证补齐 + 接口级授权 + 前端认证上下文/菜单/路由/按钮级权限控制 | 本文档需求基线，待实施/验收 |
| 后续（原 V2 文档所称 V3） | 智能助手；仅 Mock 模块后端化；表单校验与图表集成等体验优化 | 规划占位，不在本期范围 |

---

## 4. 系统总体架构

### 4.1 架构总览（前后端分离）

```
┌────────────────────────────────────────────────────────────────────┐
│                        PC Web 浏览器（仅 PC）                        │
│   React 19 + TypeScript + Vite + React Router v7 + Tailwind v4     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ 页面层 pages/  （工作台 / Agent / 模型 / Prompt / 知识库 /     │  │
│  │               工具 / 对话日志 / 数据统计 / 系统管理 / 登录 / 403）│  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 认证与权限层  AuthContext · usePermission · <Permission> ·     │  │
│  │              AuthGuard（登录态 + 页面权限）· DashboardLayout   │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 数据服务层 services/   Mock 实现 ←→ API 实现（VITE_USE_MOCK）  │  │
│  │              api/client.ts：token 注入 · 401/403 业务码处理    │  │
│  └──────────────────────────────────────────────────────────────┘  │
└───────────────────────────────┬────────────────────────────────────┘
                                │ HTTP JSON
                                │ Authorization: Bearer <JWT>
                                ▼
┌────────────────────────────────────────────────────────────────────┐
│                   FastAPI 后端（/api/v1 统一前缀）                   │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ 路由层 api.py  路由声明 + 依赖注入（get_current_user /         │  │
│  │                require_permission(code)）                     │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 业务层 service.py  业务规则、校验、ORM → Schema 转换            │  │
│  ├──────────────────────────────────────────────────────────────┤  │
│  │ 数据层 repository.py（继承 BaseRepository）→ SQLAlchemy 异步   │  │
│  └──────────────────────────────────────────────────────────────┘  │
│  core/（配置、依赖、异常、日志、基类）  infra/（DB、Redis、MinIO）    │
│  middlewares/（请求日志）                                           │
└───────────────────────────────┬────────────────────────────────────┘
                                ▼
        SQLite（本地默认）/ MySQL（可选 Docker） · fakeredis / Redis · MinIO
```

### 4.2 后端架构

#### 4.2.1 启动入口与中间件（`src/main.py`）

```bash
uvicorn src.main:app --port 8080 --reload
```

`create_app()` 中：

1. 创建 FastAPI 实例（`APP_NAME`、版本、`APP_DEBUG`、`lifespan`）；
2. 注册 `LoggingMiddleware`（请求耗时日志）与 `CORSMiddleware`（允许 `http://localhost:3000`、`http://localhost:5173`）；
3. 注册全局异常处理器（`BizException` → HTTP 200 + 业务码；`Exception` → HTTP 500）；
4. 注册各模块路由（统一 `/api/v1` 前缀）；
5. `lifespan` 上下文管理器负责启动时初始化日志、尝试确保 MinIO 桶存在，关闭时释放数据库连接池；
6. 根级健康检查路由 `GET /health` 返回 `{"status": "ok"}`。

#### 4.2.2 已注册的 API 路由（含本期新增）

| 前缀 | 模块 | 关键接口 |
|------|------|---------|
| `/api/v1/auth` | 认证 | `POST /login`、`GET /me`（本期新增） |
| `/api/v1/captcha` | 验证码 | `GET /api/v1/captcha`（获取）、`POST /api/v1/captcha`（验证） |
| `/api/v1/users` | 用户 | 创建/查询/删除、`GET /me`、`GET /search`、`PUT /{id}/roles`、`GET /{id}/roles`（无用户更新接口） |
| `/api/v1/roles` | 角色 | CRUD、`GET /search`、`PUT /{id}/permissions` |
| `/api/v1/permissions` | 权限 | CRUD、`GET /search` |
| `/api/v1/providers` | 模型供应商 | CRUD、`POST /{id}/test` |
| `/api/v1/models` | 模型 | CRUD |
| `/api/v1/prompts` | Prompt | CRUD、`POST /{id}/publish`、`GET /{id}/versions`、`POST /{id}/rollback` |
| `/api/v1/knowledge-bases` | 知识库 | CRUD、配置、文档上传/删除/重试、分段、检索测试 |
| `/api/v1/tools` | 工具 | CRUD、`POST /{id}/enable`、`POST /{id}/disable`、`POST /{id}/test` |
| `/api/v1/agents` | Agent | CRUD、`POST /{id}/start`、`POST /{id}/stop`、`POST /{id}/publish`、`POST /{id}/rollback`、`GET /{id}/versions` |

> 完整接口与权限码映射见 6.8；各模块功能说明见第 5 章。`GET /api/v1/auth/me` 为本期新增需求，当前代码尚未注册（现状 `auth` 路由仅 `POST /login`）。

#### 4.2.3 分层架构

每个业务模块统一结构：

```
modules/<module_name>/
├── api.py          # 路由层：接收请求 → 调用 Service → 封装 ResponseSchema 返回；声明鉴权依赖
├── service.py      # 业务层：业务逻辑 + 校验 → 调用 Repository
├── repository.py   # 数据层：继承 BaseRepository，提供模块特定查询方法
├── model.py        # ORM 模型：继承 BaseModel（自带 id/created_at/updated_at）
└── schema.py       # Pydantic 模型：请求体（Create/Update）+ 响应体（Read）
```

**依赖注入链**：

```
API 层 ← Depends(get_xxx_service)
  └── Service ← __init__(db: AsyncSession)
        └── Repository ← __init__(Model, db)
              └── BaseRepository（通用 CRUD + 分页搜索）
```

本期在 API 层追加 `Depends(require_permission(code))`（见 6.7），不改变 Service/Repository 既有逻辑。

#### 4.2.4 核心基类与通用约定

**BaseModel**（`src/core/base_model.py`）：

- 所有 ORM 模型继承此类；
- 自带字段：`id`（BigInteger 自增主键）、`created_at`、`updated_at`（数据库自动维护）。

**BaseRepository**（`src/core/base_repository.py`）：

- 泛型类 `BaseRepository[T]`，T 必须是 BaseModel 子类；
- 提供：`get_by_id`、`get_all`、`create`、`update`、`delete`、`delete_by_id`；
- 核心方法 `get_page(offset, limit, keyword, search_fields)` → 通用分页 + 模糊搜索。

**ResponseSchema**（`src/core/base_schema.py`）：

```python
class ResponseSchema(BaseModel, Generic[T]):
    code: int = 200
    message: str = "success"
    data: Optional[T] = None

class PageResult(BaseModel, Generic[T]):
    items: list[T] = []
    total: int = 0
    page: int = 1
    page_size: int = 20
```

**BizException**（`src/core/exceptions.py`）：

```python
raise BizException(code=10001, message="验证码不存在或已过期")
# 返回 HTTP 200，body: {"code": 10001, "message": "...", "data": null}
```

**分页参数 `PageParams`**（`src/core/deps.py`）：

- `page`（≥1，默认 1）、`page_size`（1～100，默认 10）、`keyword`（可选）；
- `offset = (page - 1) * page_size`。

#### 4.2.5 配置管理与数据层

配置通过 `.env` + `pydantic-settings` 管理，`core/config.py:get_settings()` 为 `lru_cache` 单例。

```env
APP_NAME=辰光Agent
APP_ENV=dev
APP_DEBUG=true
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASSWORD=123456
DB_NAME=chenguang
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_PASSWORD=123456
REDIS_DB=0
MINIO_ENDPOINT=localhost:9000
MINIO_ACCESS_KEY=minioadmin
MINIO_SECRET_KEY=minioadmin
MINIO_BUCKET=knowledge-docs
MINIO_SECURE=false
LOG_LEVEL=DEBUG
LOG_DIR=logs
```

> 现状补充：`src/utils/jwt_utils.py` 的 `SECRET_KEY` 当前硬编码于源码，尚未纳入 `.env` 与 `Settings`；本期安全要求将其改为环境变量配置（如 `JWT_SECRET`，见 6.6.4、9.1、12.1、附录 D）。

**本地开发免 Docker 约定**（以 V2 基线与当前代码为准）：

- `Settings.DATABASE_URL` 当前返回 `sqlite+aiosqlite:///./chenguang.db`（SQLite 文件库）；
- `src/infra/redis_cache.py` 默认使用 `fakeredis.aioredis.FakeRedis`（内存实现，接口与 Redis 一致）；
- MinIO 客户端在 `src/infra/minio_client.py`，启动时尝试创建桶；不可用时记录错误但不阻断应用启动；
- `docker/docker-compose.yaml` 仅提供可选的 MySQL/Redis/MinIO 真实服务。

> V1 文档中“数据库：MySQL + Redis”为早期部署形态；当前基线以本地 SQLite + fakeredis 为默认，Docker 服务为可选。生产化部署可在保持接口契约不变的前提下切回 MySQL/Redis。

#### 4.2.6 数据库迁移（Alembic）

```bash
# 生成迁移脚本
alembic revision --autogenerate -m "描述本次变更"
# 执行迁移
alembic upgrade head
# 回滚
alembic downgrade -1
```

- `alembic/env.py` 已配置异步引擎，复用 `settings.DATABASE_URL`；
- 新增模型需在 `alembic/env.py` 中导入；
- 本期（RBAC）**不涉及表结构变更，无需 Alembic 迁移**。

### 4.3 前端架构

#### 4.3.1 技术栈

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | React + TypeScript | React 19, TS 5.9（`strict`、`noUnusedLocals`、`noUnusedParameters`） |
| 构建 | Vite | 7.x |
| 路由 | React Router | v7 |
| UI 组件库 | Shadcn UI（Radix UI） | 最新 |
| 样式 | Tailwind CSS | v4 |
| 图标 | Lucide React | 最新 |
| 状态管理 | React 状态（本期新增 `AuthContext` 全局认证上下文） | — |
| HTTP 客户端 | 原生 `fetch` 封装 `apiClient` | — |
| 代码检查 | ESLint 扁平配置（`js.configs.recommended`、`tseslint.configs.recommended`、`react-hooks`、`react-refresh`） | — |

**启动方式**：

```bash
cd app
npm install
npm run dev          # 未显式设置 VITE_USE_MOCK=false 时使用 Mock 模式（若 .env.local 覆盖则以覆盖为准）

# 连接真实后端
VITE_USE_MOCK=false VITE_API_BASE=http://localhost:8080/api/v1 npm run dev
```

> 环境说明：`app/.env.local` 当前设 `VITE_API_BASE=http://localhost:8080/api/v1`、`VITE_USE_MOCK=false`；代码默认 `API_BASE` 为 `http://localhost:8080/api`（注意默认值缺少 `/v1`，连接真实后端时应显式设置 `VITE_API_BASE=http://localhost:8080/api/v1`），`USE_MOCK` 仅在 `VITE_USE_MOCK` 显式为 `'false'` 时关闭。完整路由表见附录 C。
>
> Windows 提示：Windows CMD/PowerShell 不支持下列 Bash 行内环境变量写法；可直接在 `app/.env.local` 中配置 `VITE_USE_MOCK=false` 与 `VITE_API_BASE=http://localhost:8080/api/v1`，再执行 `npm.cmd run dev`（或使用 Git Bash 执行示例命令）。

#### 4.3.2 路由结构（`App.tsx`）

- `/login`：登录页（独立页面，无侧边栏，不受认证守卫保护）；
- `/`：`DashboardLayout` 包裹，受 `AuthGuard` 保护；
  - 工作台与个人：`/`、`/profile`、`/settings`；
  - Agent：`/agents`、`/agents/create`、`/agents/:id`、`/agents/:id/edit`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor`；
  - 模型：`/models`、`/models/create`、`/models/:id/edit`、`/models/:id/test`、`/models/providers`；
  - Prompt：`/prompts`、`/prompts/create`、`/prompts/:id/edit`、`/prompts/:id/versions`；
  - 知识库：`/knowledge`、`/knowledge/create`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test`；
  - 工具：`/tools`、`/tools/create`、`/tools/:id`；
  - 对话日志：`/conversations`、`/conversations/:id`；
  - 数据统计：`/analytics`、`/analytics/costs`、`/analytics/evaluation`；
  - 系统管理：`/system/users`、`/system/roles`、`/system/permissions`、`/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings`；
  - 未匹配路由：`*` 显示“页面开发中...”。
- 本期新增：`/403` 无权限页面（见 6.14）；`AuthGuard` 扩展为登录态 + 页面权限校验。

#### 4.3.3 数据服务层（Mock/API 无缝切换）

这是前端核心架构设计：

```
app/src/services/
├── config.ts              # USE_MOCK 开关 + API_BASE
├── agent.ts               # 对外暴露：export const agentService = USE_MOCK ? mock : api
├── model.ts               # 同上模式
├── prompt.ts
├── knowledge.ts
├── tool.ts
├── conversation.ts
├── analytics.ts
├── dashboard.ts
├── system.ts
├── auth.ts                # 认证服务 Mock/API 切换入口
├── types/                 # TypeScript 类型定义（领域数据结构）
│   ├── common.ts          # ApiResponse, PaginatedResponse, PaginationParams
│   ├── agent.ts / model.ts / prompt.ts / knowledge.ts / tool.ts
│   ├── conversation.ts / analytics.ts / dashboard.ts / system.ts
├── mock/                  # Mock 实现（带模拟延迟，内存数据操作）
│   ├── agent.ts / model.ts / ... / auth.ts
│   └── data/              # Mock 静态数据（中文内容，15-20 条/列表）
└── api/                   # 真实 API 实现（调用 apiClient）
    ├── client.ts          # fetch 封装（GET/POST/PUT/DELETE，自动解析 data 字段）
    ├── agent.ts / model.ts / ... / auth.ts
```

**切换原理**：

```typescript
// services/config.ts
export const USE_MOCK = import.meta.env.VITE_USE_MOCK !== 'false'
export const API_BASE = import.meta.env.VITE_API_BASE || 'http://localhost:8080/api'

// services/agent.ts（每个模块都是这个模式）
import { USE_MOCK } from './config'
import { mockAgentService } from './mock/agent'
import { apiAgentService } from './api/agent'
export const agentService = USE_MOCK ? mockAgentService : apiAgentService
```

**页面调用方式**（所有页面统一）：

```typescript
import { agentService } from '@/services/agent'
const data = await agentService.getAgents({ page: 1, page_size: 20 })
```

#### 4.3.4 API 客户端与 Token 管理（`services/api/client.ts`）

基于原生 `fetch` 封装的 `ApiClient` 类：

- 支持 `get`、`post`、`put`、`delete`；GET 自动拼接 query params；`post` 支持 `FormData`（不设置 `Content-Type` 时由浏览器生成 boundary）；
- 自动解析响应中的 `data` 字段；统一 JSON 请求头；
- **自动注入 `Authorization: Bearer <token>`**（从 `localStorage` 读取）；
- 业务错误码（`code !== 200`）抛出错误；
- 401 处理：当前实现为 HTTP 401 时清除 token 并跳转 `/login`；本期按 6.13 扩展为同时处理业务码 401/403。

Token 管理通过 `tokenStorage` 统一操作：

```typescript
import { tokenStorage } from '@/services/api/client'
tokenStorage.set(token)   // 登录后存储
tokenStorage.get()        // 读取
tokenStorage.remove()     // 退出时清除
```

#### 4.3.5 认证服务（`services/auth.ts`）

统一管理登录/登出/验证码/当前用户：

```typescript
import { authService } from '@/services/auth'

const captcha = await authService.getCaptcha()          // { key, image }
await authService.login({ username, password, captcha_key, captcha_code })
const me = await authService.me()                       // 本期新增：当前用户与权限
authService.logout()
authService.isLoggedIn()
```

- Mock 模式下：验证码前端自生成（4 位随机字符）或返回固定占位，登录不校验密码强度，直接生成 mock token；
- 本期新增：`me` 方法对接 `GET /api/v1/auth/me`；Mock 实现返回超管用户（`is_superuser: true`、`permissions: ["*"]`）；登出同时清理用户信息缓存。

#### 4.3.6 主布局与页面组件模式

**主布局**（`layouts/DashboardLayout.tsx`）：

- 左侧固定侧边栏：平台功能导航（工作台/Agent 管理/模型管理/Prompt 管理/知识库/工具管理/对话日志/数据统计）+ 系统管理子菜单；
- 顶部面包屑导航（根据路由自动生成）；
- 右上角用户头像下拉菜单（个人信息/设置/退出）；
- 内容区通过 `<Outlet />` 渲染子路由；
- 本期：菜单按权限过滤（6.15）；用户区改为读取认证上下文（不再硬编码“管理员 / admin@example.com”）；退出登录调用认证上下文的 `logout()`。

**页面组件结构**：

- 页面文件位于 `app/src/pages/<module>/`，通过 `index.ts` 统一导出（如 `AgentList`、`AgentCreate`、`AgentDetail` 等）；
- 页面通用模式：`useState` 管理本地状态 → `useEffect` 调用 service 加载数据 → 使用 Shadcn UI 组件（Card、Table、Badge、Button 等）构建 UI → 列表页支持搜索、筛选、分页 → 详情页支持编辑、删除确认对话框；
- 路径别名：`@/` 映射到 `app/src/`；
- 本期：各页面操作入口使用统一的 `Permission` 组件 / `usePermission` Hook 控制显隐（6.16），并处理业务码 403 提示。

### 4.4 目录结构

```
chenguang-agent-platform/
├── .env / .env.example          # 后端环境变量
├── alembic.ini                  # Alembic 配置
├── alembic/                     # 数据库迁移脚本
│   ├── env.py                   # 迁移环境（异步引擎）
│   └── versions/                # 迁移版本文件
├── requirements.txt             # Python 依赖
├── init_data.py                 # 演示数据初始化（幂等）
├── bootstrap_db.py              # 建库/迁移/损坏时备份重建
├── start.bat                    # 一键启动（必须保持 GBK 编码 + CRLF 换行）
├── docker/docker-compose.yaml   # 可选 MySQL/Redis/MinIO
├── src/                         # ===== 后端源码 =====
│   ├── main.py                  # FastAPI 入口，注册路由/中间件/异常处理/生命周期
│   ├── core/                    # 核心基础设施
│   │   ├── config.py            # 配置管理（pydantic-settings）
│   │   ├── base_model.py        # ORM 基类（id + created_at + updated_at）
│   │   ├── base_repository.py   # 通用 Repository（CRUD + 分页搜索）
│   │   ├── base_schema.py       # 通用响应 Schema（ResponseSchema + PageResult）
│   │   ├── deps.py              # 依赖注入（get_current_user、PageParams；本期新增 require_permission）
│   │   ├── exceptions.py        # 业务异常 + 全局异常处理器
│   │   ├── logger.py            # Loguru 日志配置
│   │   └── permissions.py       # 本期新增：权限码常量集中定义
│   ├── infra/                   # 基础设施
│   │   ├── database.py          # SQLAlchemy 异步引擎 + 会话工厂
│   │   ├── redis_cache.py       # Redis/fakeredis 异步客户端
│   │   └── minio_client.py      # MinIO 客户端与文件上传
│   ├── middlewares/
│   │   └── logging.py           # 请求日志中间件
│   ├── modules/                 # ===== 业务模块 =====
│   │   ├── auth/                # 认证
│   │   ├── captcha/             # 验证码
│   │   ├── user/                # 用户
│   │   ├── role/                # 角色
│   │   ├── permission/          # 权限
│   │   ├── provider/            # 模型供应商
│   │   ├── model/               # 模型
│   │   ├── prompt/              # Prompt
│   │   ├── knowledge/           # 知识库
│   │   ├── tool/                # 工具
│   │   └── agent/               # Agent
│   └── utils/
│       ├── jwt_utils.py         # JWT 编解码
│       └── password_utils.py    # bcrypt 密码加密
├── test/                        # 后端测试（pytest）
├── app/                         # ===== 前端源码 =====
│   ├── .env / .env.local        # 前端环境变量（VITE_USE_MOCK / VITE_API_BASE）
│   ├── package.json             # 前端依赖与脚本
│   ├── src/
│   │   ├── main.tsx             # 入口
│   │   ├── App.tsx              # 路由定义（本期接入 AuthProvider 与 /403 路由）
│   │   ├── layouts/
│   │   │   └── DashboardLayout.tsx  # 主布局（侧边栏 + 面包屑 + 内容区）
│   │   ├── components/
│   │   │   ├── ui/              # Shadcn UI 组件
│   │   │   ├── AuthGuard.tsx    # 路由守卫（本期扩展页面权限）
│   │   │   ├── Permission.tsx   # 本期新增：权限包装组件
│   │   │   └── Pagination.tsx   # 通用分页组件
│   │   ├── contexts/AuthContext.tsx # 本期新增：认证上下文
│   │   ├── hooks/               # 自定义 Hooks（本期新增 usePermission.ts）
│   │   ├── pages/               # 页面组件（按模块分目录）
│   │   ├── services/            # 数据服务层（Mock/API 切换）
│   │   └── lib/                 # 工具函数
│   └── docs/                    # 前端设计文档（各模块详细设计）
└── docs/                        # 项目文档
    ├── PROJECT_SPEC_V1.md       # V1 项目说明书（历史基线）
    ├── prd/PROJECT_SPEC_V2.md   # V2 RBAC 增量 PRD（历史基线）
    ├── prd/PROJECT_SPEC_V3.md   # 本文档（全量整合版）
    ├── design/                  # 设计计划书与 UI 设计
    └── ui/                      # 静态原型
```

### 4.5 关键依赖清单

**后端（Python）**：

| 包 | 用途 |
|---|---|
| fastapi | Web 框架 |
| uvicorn | ASGI 服务器 |
| sqlalchemy | 异步 ORM |
| asyncmy / aiosqlite | MySQL / SQLite 异步驱动 |
| alembic | 数据库迁移 |
| pydantic / pydantic-settings | 数据校验 / 配置管理 |
| redis / fakeredis | 异步 Redis 客户端 / 本地内存实现 |
| PyJWT | JWT 编解码 |
| bcrypt | 密码加密 |
| captcha + pillow | 图片验证码生成 |
| minio | 对象存储（知识库文档） |
| loguru | 日志 |
| pytest / pytest-asyncio | 测试 |

**前端（Node.js）**：

| 包 | 用途 |
|---|---|
| react / react-dom | UI 框架 |
| react-router-dom | 路由 |
| radix-ui | 无样式 UI 原语（Shadcn 底层） |
| tailwindcss | 原子 CSS |
| lucide-react | 图标库 |
| class-variance-authority + clsx + tailwind-merge | 样式工具 |
| vite | 构建工具 |
| typescript | 类型系统 |
| eslint + typescript-eslint + react-hooks + react-refresh | 代码检查 |

---

## 5. 功能需求（业务模块全量）

> 本章整合 V1 的模块与数据模型说明以及当前后端/前端实现基线，给出各业务模块的页面、接口、数据模型与关键业务规则。所有受保护接口的权限码以第 6 章 6.8 为准。标记“前端 Mock”的模块无后端实现，本期仅要求登录后可访问。

### 5.1 认证与验证码

**目标**：提供验证码获取/校验与账号密码登录能力，签发 JWT；本期补齐当前用户信息接口。

**页面与路由**：

| 页面 | 路由 | 说明 |
|------|------|------|
| 登录页 | `/login` | 验证码图片 + 用户名/密码登录；独立页面（无侧边栏） |

**后端接口**：

| 方法 | 路径 | 说明 | 鉴权 |
|------|------|------|------|
| GET | `/api/v1/captcha` | 获取验证码：4 位随机字符 + UUID key；存入 Redis/fakeredis（`captcha:{uuid}`，5 分钟过期）；返回 base64 图片 + key | 公共白名单 |
| POST | `/api/v1/captcha` | 验证码校验（登录流程内部接口，保持公开兼容） | 公共白名单 |
| POST | `/api/v1/auth/login` | 用户登录 | 公共白名单 |
| GET | `/api/v1/auth/me` | 获取当前用户信息（含角色与权限码） | 仅登录（本期新增） |

**关键业务规则**（详见 6.6）：

- 登录请求体：`{ username, password, captcha_key, captcha_code }`；响应：`{ access_token, token_type: "bearer" }`；
- 流程：校验验证码 → 查询用户 → 校验 `is_active` → bcrypt 校验密码 → 更新 `last_login` → 签发 JWT（HS256，30 分钟，`sub` 为用户 ID 字符串，附带 `username`、`email`）；
- 错误码沿用（V2 基线）：`10001` 验证码不存在或已过期/错误、`10002` 用户不存在、`10003` 密码错误、`10004` 用户已被禁用；
- 验证码校验逻辑与 `captcha` 模块一致；现状 `CaptchaService.verify_captcha` 对“验证码错误”返回业务码 `10002`，与登录“用户不存在”的 `10002` 冲突，本期实施时按 V2 基线统一为 `10001`（修改 `src/modules/captcha/service.py`，见 8.3、12.1）；
- 已登录访问登录页不作为强制拦截项；登录成功后的跳转与权限加载见 6.11、6.14。
- 前端 Mock 模式：`getCaptcha` 返回固定 `mock-captcha-key` 与空图片，登录不校验验证码，直接生成 mock token（见 4.3.5）。

**登录态生命周期**：见 6.6.3。

### 5.2 用户管理

**目标**：管理平台用户账号、启用状态与角色分配。

**页面与路由**：`/system/users`（用户管理列表、创建用户、分配角色、删除用户、分页搜索）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| POST | `/api/v1/users` | 创建用户 | `user:create` |
| GET | `/api/v1/users/search` | 分页搜索用户 | `user:list` |
| GET | `/api/v1/users` | 获取所有用户 | `user:list` |
| GET | `/api/v1/users/me` | 获取当前登录用户信息 | 仅登录 |
| GET | `/api/v1/users/{user_id}` | 获取用户详情（含角色） | `user:list` |
| GET | `/api/v1/users/{user_id}/roles` | 获取用户角色列表 | `user:list` |
| PUT | `/api/v1/users/{user_id}/roles` | 给用户分配角色（`role_ids`） | `user:assign` |
| DELETE | `/api/v1/users/{user_id}` | 删除用户 | `user:delete` |

**数据模型（`users` / `User`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 用户 ID |
| `username` | string unique | 用户名 |
| `email` | string unique | 邮箱 |
| `hashed_password` | string | 密码哈希（bcrypt，不得出现在任何响应中） |
| `is_active` | bool | 是否启用（默认 true） |
| `is_superuser` | bool | 是否超级管理员（默认 false） |
| `last_login` | datetime | 最后登录时间 |
| `roles` | M:N | 角色列表（`lazy="selectin"` 立即加载） |

**请求/响应 Schema**：

- `UserCreate`：`username`、`email`（EmailStr）、`password`；
- `UserRead`：`id`、`username`、`email`、`is_active`；
- `UserWithRolesRead`：在 `UserRead` 基础上增加 `roles: RoleRead[]`；
- `UserAssignRoles`：`role_ids: int[]`。

**关键业务规则**：

- 用户列表页支持分页（前端 `PAGE_SIZE=5`）、关键词搜索、创建用户（用户名/邮箱/密码）、分配角色、删除（二次确认）；
- 用户名/邮箱唯一；创建用户密码使用 bcrypt 哈希存储；
- `GET /users/me` 保持原返回结构（`UserRead`），仅登录可访问；权限信息的权威来源为 `GET /auth/me`；
- 分配角色与删除用户需有对应权限码（6.8.1）；用户管理页“分配角色”需加载角色列表，依赖 `role:list` 权限（跨模块依赖见 6.8 说明）；
- 接口层注意现有 `get_current_user` 命名遮蔽问题（建议调整端点函数名避免歧义）。

### 5.3 角色管理

**目标**：管理角色及其权限分配。

**页面与路由**：`/system/roles`（角色列表、分页搜索、创建/编辑/删除、分配权限）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/roles/search` | 分页搜索角色 | `role:list` |
| GET | `/api/v1/roles/` | 获取所有角色 | `role:list` |
| GET | `/api/v1/roles/{role_id}` | 获取角色详情 | `role:list` |
| POST | `/api/v1/roles` | 创建角色 | `role:create` |
| PUT | `/api/v1/roles/{role_id}` | 更新角色（名称/描述） | `role:update` |
| DELETE | `/api/v1/roles/{role_id}` | 删除角色 | `role:delete` |
| PUT | `/api/v1/roles/{role_id}/permissions` | 给角色分配权限（`permission_ids`） | `role:assign` |

**数据模型（`roles` / `Role`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 角色 ID |
| `code` | string unique | 角色编码（如 `admin`、`operator`） |
| `name` | string | 角色名称 |
| `description` | string nullable | 角色描述 |
| `permissions` | M:N | 权限列表（`lazy="selectin"` 立即加载） |

**请求/响应 Schema**：

- `RoleCreate`：`code`、`name`、`description`；
- `RoleUpdate`：`name`、`description`（均可选）；
- `RoleRead`：`id`、`code`、`name`、`description`、`permissions: PermissionRead[]`；
- `RoleAssignPermissions`：`permission_ids: int[]`。

**关键业务规则**：

- 角色编码唯一；角色管理页支持分页（`PAGE_SIZE=5`）、关键词搜索、编辑/删除/分配权限；
- 角色列表嵌套返回权限；删除角色需二次确认并提示影响范围；
- “分配权限”弹窗需加载权限列表，依赖 `permission:list` 权限（跨模块依赖见 6.8 说明）；
- 既有路由 `GET /roles/` 末尾斜杠保持现状，不调整路径（R-06）。

### 5.4 权限管理

**目标**：维护权限项（权限码、名称、描述），供角色分配与接口鉴权使用。

**页面与路由**：`/system/permissions`（权限列表、模块分类标签、分页搜索、创建/编辑/删除）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/permissions/search` | 分页搜索权限 | `permission:list` |
| GET | `/api/v1/permissions/` | 获取所有权限 | `permission:list` |
| GET | `/api/v1/permissions/{permission_id}` | 获取权限详情 | `permission:list` |
| POST | `/api/v1/permissions` | 创建权限 | `permission:create` |
| PUT | `/api/v1/permissions/{permission_id}` | 更新权限（名称/描述） | `permission:update` |
| DELETE | `/api/v1/permissions/{permission_id}` | 删除权限 | `permission:delete` |

**数据模型（`permissions` / `Permission`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 权限 ID |
| `code` | string unique | 权限编码，格式 `模块:操作` |
| `name` | string | 权限名称 |
| `description` | string nullable | 权限描述 |

**请求/响应 Schema**：

- `PermissionCreate`：`code`、`name`、`description`；
- `PermissionUpdate`：`name`、`description`（`code` 不允许修改）；
- `PermissionRead`：`id`、`code`、`name`、`description`。

**关键业务规则**：

- 权限列表页展示 ID、模块标签（颜色区分）、权限编码、名称、描述；搜索按编码/名称过滤，搜索时自动回到第 1 页；创建时填写编码（建议格式 `模块:操作`）、名称、描述；编辑仅可修改名称和描述；删除需二次确认并提示影响范围；统计卡片展示总权限数及当前页前 3 个模块的权限数；
- **新建权限记录不会自动保护任何接口**；接口所需权限码必须由代码在路由上显式声明并绑定（见 6.2、6.7）；
- 权限清单与默认角色权限见 6.9、6.10。

### 5.5 模型供应商管理

**目标**：管理大模型供应商（端点、密钥、连接状态），为模型提供归属。

**页面与路由**：`/models/providers`（供应商列表、新建/编辑/删除、测试连接；由路由守卫按 `provider:list` 校验，不单独设菜单项）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/providers` | 供应商列表（分页） | `provider:list` |
| GET | `/api/v1/providers/{provider_id}` | 供应商详情 | `provider:list` |
| POST | `/api/v1/providers` | 创建供应商 | `provider:create` |
| PUT | `/api/v1/providers/{provider_id}` | 更新供应商 | `provider:update` |
| DELETE | `/api/v1/providers/{provider_id}` | 删除供应商 | `provider:delete` |
| POST | `/api/v1/providers/{provider_id}/test` | 测试连接 | `provider:test` |

**数据模型（`model_providers` / `ModelProvider`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 供应商 ID |
| `name` | string | 供应商名称（业务层创建时校验唯一，重复返回 `40001`；模型字段无 DB 唯一约束） |
| `type` | string | 类型：`openai` / `anthropic` / `aliyun` / `azure` / `local` / `custom` |
| `status` | string | 状态：`connected` / `disconnected` / `error` |
| `endpoint` | string | API 端点地址 |
| `api_key` | string nullable | API 密钥（不返回给前端响应） |
| `description` | string nullable | 描述 |

**请求/响应 Schema**：

- `ProviderCreate`：`name`、`type`、`endpoint`、`api_key`、`description`；
- `ProviderUpdate`：所有字段可选；
- `ProviderRead`：`id`、`name`、`type`、`status`、`endpoint`、`description`、`model_count`（字段定义为关联模型数量；现状 Service 未计算，响应恒为默认 0，见 2.4 P-15）。

**关键业务规则**：

- 供应商名称重复返回业务异常 `40001`；不存在返回 `40002`；
- 新建供应商默认状态 `disconnected`；
- 测试连接更新供应商状态为 `connected` 或 `error`，并返回测试结果；
- 供应商页面按钮权限：新建 / 编辑 / 删除 / 测试连接分别受 `provider:create` / `provider:update` / `provider:delete` / `provider:test` 控制。

### 5.6 模型管理

**目标**：管理接入平台的大模型（能力、上下文长度、价格、默认模型等）。

**页面与路由**：`/models`（模型列表）、`/models/create`（添加模型）、`/models/:id/edit`（编辑模型）、`/models/:id/test`（模型测试页，前端展示/本地能力）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/models` | 模型列表（分页） | `model:list` |
| GET | `/api/v1/models/{model_id}` | 模型详情 | `model:list` |
| POST | `/api/v1/models` | 添加模型 | `model:create` |
| PUT | `/api/v1/models/{model_id}` | 更新模型 | `model:update` |
| DELETE | `/api/v1/models/{model_id}` | 删除模型 | `model:delete` |

**数据模型（`models` / `LLMModel`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 模型记录 ID |
| `name` | string | 模型显示名称 |
| `model_id` | string | 模型标识（如 `gpt-4o`） |
| `provider_id` | bigint FK | 所属供应商 |
| `capabilities` | string | 能力列表（存储为逗号分隔字符串，响应转为数组） |
| `context_length` | int | 上下文长度（tokens） |
| `status` | string | 状态（如 `active` / `inactive`） |
| `input_price` | float | 输入价格 |
| `output_price` | float | 输出价格 |
| `currency` | string | 币种（默认 USD） |
| `is_default` | bool | 是否默认模型 |
| `description` | string nullable | 描述 |

**请求/响应 Schema**：

- `ModelCreate`：`name`、`model_id`、`provider_id`、`capabilities[]`、`context_length`（默认 4096）、`input_price`、`output_price`、`currency`（默认 USD）、`is_default`、`description`；
- `ModelUpdate`：`name`、`capabilities`、`context_length`、`status`、`input_price`、`output_price`、`currency`、`is_default`、`description`（均可选）；
- `ModelRead`：在创建字段基础上增加 `provider_name`、`status`。

**关键业务规则**：

- 模型归属供应商；列表/详情响应返回 `provider_name`；`capabilities` 在存储（逗号分隔）与响应（数组）间转换；
- `model_id` 唯一，重复返回 `41001`；供应商不存在返回 `41002`；模型不存在返回 `41003`；
- 默认模型标记 `is_default` 用于平台默认模型选择；创建或更新时若设为默认模型，自动取消其他模型的默认标记；
- `GET /api/v1/models` 支持按 `provider_id` 查询参数筛选（筛选时返回该供应商全部模型）；
- 模型创建页需加载供应商列表，依赖 `provider:list` 权限（跨模块依赖见 6.8 说明）；
- 模型列表按钮权限：添加模型 / 编辑 / 删除分别受 `model:create` / `model:update` / `model:delete` 控制；
- `/models/:id/test` 页面在 V1 中已存在，本期路由守卫要求 `model:list`，页面内不新增后端测试接口。

### 5.7 Prompt 管理

**目标**：Prompt 工程化管理：编辑模板内容与变量、发布版本、版本回滚。

**页面与路由**：`/prompts`（列表）、`/prompts/create`（创建）、`/prompts/:id/edit`（编辑/发布复用创建页）、`/prompts/:id/versions`（版本管理，查看版本内容、回滚）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/prompts` | Prompt 列表（分页） | `prompt:list` |
| GET | `/api/v1/prompts/{prompt_id}` | Prompt 详情 | `prompt:list` |
| GET | `/api/v1/prompts/{prompt_id}/versions` | 版本列表 | `prompt:list` |
| POST | `/api/v1/prompts` | 创建 Prompt | `prompt:create` |
| PUT | `/api/v1/prompts/{prompt_id}` | 更新 Prompt | `prompt:update` |
| DELETE | `/api/v1/prompts/{prompt_id}` | 删除 Prompt | `prompt:delete` |
| POST | `/api/v1/prompts/{prompt_id}/publish` | 发布新版本（请求体 `{ changelog }`） | `prompt:publish` |
| POST | `/api/v1/prompts/{prompt_id}/rollback` | 回滚版本（请求体 `{ version_id }`） | `prompt:publish` |

**数据模型（`prompts` / `Prompt`、`prompt_versions` / `PromptVersion`）**：

| 表 | 字段 | 说明 |
|----|------|------|
| `prompts` | `name`、`description`、`category`、`tags`、`content`、`variables`、`version`、`status`、`created_by` | 当前 Prompt 内容与状态 |
| `prompt_versions` | `prompt_id`、`version`、`content`、`changelog`、`is_current`、`published_by`、`published_at` | 版本快照 |

**变量结构 `PromptVariableSchema`**：`name`、`type`（`string` / `number` / `boolean` / `text`）、`description`、`default_value`、`required`。

**请求/响应 Schema**：

- `PromptCreate`：`name`、`description`、`category`（默认 `general`）、`tags[]`、`content`、`variables[]`；
- `PromptUpdate`：上述字段均可选；
- `PromptRead`：`id`、`name`、`description`、`category`、`tags`、`content`、`variables`、`version`、`status`、`created_by`；
- `PromptVersionRead`：`id`、`prompt_id`、`version`、`content`、`changelog`、`is_current`、`published_by`、`published_at`；
- `PublishRequest`：`changelog`（默认空字符串）；`RollbackRequest`：`version_id`。

**关键业务规则**：

- 新建 Prompt 默认版本 `v0.1`、状态 `draft`；
- 发布：当前版本号递增生成新版本（`v主.次` 次版本 +1），将当前内容与配置快照写入 `prompt_versions`，将之前的版本 `is_current` 置为 false，新版本 `is_current = true`，Prompt 状态更新为 `published`，同时更新版本号；
- 回滚：按 `version_id` 找到目标版本（须属于该 Prompt），恢复 Prompt 内容与版本号并将目标版本设为当前版本（清空其他版本的当前标记）；回滚不新建版本记录，版本号回退为目标版本号；版本不存在返回业务异常 `42002`；Prompt 不存在返回 `42001`；
- 版本管理页调用真实 `getPromptVersions` + `rollbackPrompt` API，支持点击版本查看内容与回滚；**现状提示**：前端 `rollbackPrompt` 发送 `{ version }`（字符串），而后端 `RollbackRequest` 要求 `{ version_id }`（整数），回滚接口当前会返回 422，需按接口契约修复（见 2.4 P-11、R-14）；
- 创建/编辑页使用 `PromptVariableSchema` 类型，支持变量管理与预览；发布按钮对应 `prompt:publish`。

### 5.8 知识库管理

**目标**：知识库（RAG）管理：知识库配置、文档上传/处理、分段管理、检索测试。

**页面与路由**：`/knowledge`（列表）、`/knowledge/create`（创建：左侧基本信息 + Embedding，右侧分段策略 + 检索策略）、`/knowledge/:id`（详情：文档管理 Tab、概览 Tab、配置 Tab）、`/knowledge/:id/documents`（文档列表与分段预览抽屉）、`/knowledge/:id/segments`（分段列表，支持按文档过滤）、`/knowledge/:id/test`（检索测试，左右两栏）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/knowledge-bases` | 知识库列表（分页） | `knowledge:list` |
| GET | `/api/v1/knowledge-bases/{kb_id}` | 知识库详情 | `knowledge:list` |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents` | 文档列表（分页） | `knowledge:list` |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | 文档分段列表 | `knowledge:list` |
| GET | `/api/v1/knowledge-bases/{kb_id}/segments` | 分段列表（支持 `document_id` 过滤） | `knowledge:list` |
| POST | `/api/v1/knowledge-bases` | 创建知识库 | `knowledge:create` |
| PUT | `/api/v1/knowledge-bases/{kb_id}` | 更新知识库 | `knowledge:update` |
| PUT | `/api/v1/knowledge-bases/{kb_id}/config` | 更新分段/检索配置 | `knowledge:update` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}` | 删除知识库 | `knowledge:delete` |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents` | 上传文档（multipart 文件） | `knowledge:document` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | 删除文档 | `knowledge:document` |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | 重试失败文档 | `knowledge:document` |
| PUT | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 编辑分段（请求体 `{ content }`） | `knowledge:segment` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 删除分段 | `knowledge:segment` |
| POST | `/api/v1/knowledge-bases/{kb_id}/retrieval-test` | 检索测试 | `knowledge:test` |

**数据模型**：

| 表 | 关键字段 | 说明 |
|----|---------|------|
| `knowledge_bases` | `name`、`description`、`status`、`document_count`、`segment_count`、`embedding_model`、`chunk_method`、`chunk_size`、`chunk_overlap`、`retrieval_strategy`、`top_k`、`similarity_threshold`、`created_by` | 知识库及分段/检索配置 |
| `documents` | `knowledge_base_id`、`file_name`、`file_type`、`file_size`、`minio_path`、`status`、`segment_count`、`word_count`、`error_message`、`uploaded_by`、`processed_at` | 文档（上传至 MinIO） |
| `segments` | `knowledge_base_id`、`document_id`、`position`、`content`、`word_count`、`token_count`、`hit_count` | 文档分段 |

**状态约定**：

- 知识库 `status`：`ready` / `indexing` / `error` / `empty`；
- 文档 `status`：`pending` / `processing` / `completed` / `failed`；
- 分段策略 `chunk_method` 默认 `fixed`；`chunk_size` 默认 500（范围 100～2000）；`chunk_overlap` 默认 50（范围 0～500）；检索策略 `retrieval_strategy` 默认 `hybrid`；`top_k` 默认 5（1～20）；`similarity_threshold` 默认 0.7（0～1）。

**请求/响应 Schema 要点**：

- `KnowledgeBaseCreate`：`name`、`description`、`embedding_model`（默认 `text-embedding-ada-002`）、分段与检索配置（默认值/范围同上）；
- `KnowledgeBaseUpdate`：`name`、`description`、`embedding_model`；
- `KnowledgeBaseConfigUpdate`：`embedding_model`、`chunk_method`、`chunk_size`、`chunk_overlap`、`retrieval_strategy`、`top_k`、`similarity_threshold`（均可选）；
- `KnowledgeBaseRead`：`id`、`name`、`description`、`status`、`document_count`、`segment_count`、`embedding_model`、`chunk_method`、`chunk_size`、`chunk_overlap`、`retrieval_strategy`、`top_k`、`similarity_threshold`、`created_by`、`created_at`、`updated_at`；
- `DocumentRead`：`id`、`knowledge_base_id`、`file_name`、`file_type`、`file_size`、`minio_path`、`status`、`segment_count`、`word_count`、`error_message`、`uploaded_by`、`uploaded_at`（对应 `created_at`）、`processed_at`；
- `SegmentRead`：`id`、`knowledge_base_id`、`document_id`、`position`、`content`、`word_count`、`token_count`、`hit_count`、`created_at`、`updated_at`；
- `RetrievalTestRequest`：`query`、`strategy`（默认 `hybrid`）、`top_k`、`similarity_threshold`；
- `RetrievalTestResult`：`segment_id`、`document_id`、`document_name`、`content`、`score`、`position`。

**关键业务规则**：

- 文档上传：校验知识库存在（否则 `43001`）；按 MIME 白名单校验文件类型（PDF、Word、纯文本、Markdown、HTML、CSV、Excel 等，否则 `43002`）；文件以 `kb/{kb_id}/{uuid}.{ext}` 上传至 MinIO，记录 `minio_path`；文档初始状态 `pending`，知识库 `document_count` +1；
- 文档处理（分段）为异步任务（当前预留后台任务接口，后续接入向量化/分段处理）；失败文档可重试（仅 `failed` 状态可重试，否则 `43011`），重试后重置为 `pending`、分段计数清零；
- 删除文档同时删除 MinIO 对象并更新文档/知识库计数；编辑分段更新内容；删除分段同步减少文档与知识库的 `segment_count`；
- 检索测试返回命中的分段与相似度分数（生产环境可替换为 pgvector 向量检索，参考 `app/docs/知识库文档管理使用指南.md`）；
- 权限：文档管理（上传/删除/重试）使用 `knowledge:document`；分段管理使用 `knowledge:segment`；检索测试使用 `knowledge:test`；上传文档接口现有代码已引用 `get_current_user`，本期需补充 `knowledge:document` 权限校验；
- 前端页面按钮权限：知识库新建/编辑配置/删除（`knowledge:create`/`knowledge:update`/`knowledge:delete`）；文档页上传/删除/重试（`knowledge:document`）；分段页编辑/删除（`knowledge:segment`）；测试页执行检索（`knowledge:test`）。

### 5.9 工具管理

**目标**：工具注册与编排：登记内置工具、HTTP API 工具或自定义函数，支持启停与测试。

**页面与路由**：`/tools`（列表）、`/tools/create`（注册工具）、`/tools/:id`（详情与 JSON 参数测试）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/tools` | 工具列表（分页） | `tool:list` |
| GET | `/api/v1/tools/{tool_id}` | 工具详情 | `tool:list` |
| POST | `/api/v1/tools` | 注册工具 | `tool:create` |
| PUT | `/api/v1/tools/{tool_id}` | 更新工具 | `tool:update` |
| DELETE | `/api/v1/tools/{tool_id}` | 删除工具 | `tool:delete` |
| POST | `/api/v1/tools/{tool_id}/enable` | 启用工具 | `tool:operate` |
| POST | `/api/v1/tools/{tool_id}/disable` | 禁用工具 | `tool:operate` |
| POST | `/api/v1/tools/{tool_id}/test` | 测试工具（请求体 `{ input: {...} }`） | `tool:test` |

**数据模型（`tools` / `Tool`）**：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | bigint PK | 工具 ID |
| `name` | string unique | 工具名称 |
| `description` | string nullable | 描述 |
| `type` | string | `builtin` / `http_api` / `custom_function` |
| `status` | string | `enabled` / `disabled` |
| `config` | JSON | 工具配置（HTTP 配置 / 自定义函数配置等） |
| `function_definition` | JSON | OpenAI Function Calling 格式定义（`name`、`description`、`parameters`） |
| `call_count_7d` | int | 近 7 天调用次数 |
| `success_rate` | float | 成功率 |
| `avg_latency` | int | 平均延迟（ms） |
| `created_by` | string nullable | 创建人 |

**请求/响应 Schema**：

- `ToolCreate`：`name`、`description`、`type`、`config`、`function_definition`（`FunctionDefinitionSchema`）；
- `ToolUpdate`：`name`、`description`、`config`、`function_definition`（均可选）；
- `ToolRead`：上述字段 + `status`、统计字段、`created_by`；
- `ToolTestRequest`：`input: dict`；`ToolTestResponse`：`success`、`output`、`error`、`latency_ms`。

**关键业务规则**：

- 工具名称唯一，重复返回 `44001`；不存在返回 `44002`；
- 新建工具默认状态 `disabled`；启用/禁用分别置为 `enabled` / `disabled`；
- 创建页自动生成 `function_definition`；详情页支持 JSON 格式参数输入并调用 `testTool` API；
- 按钮权限：注册（`tool:create`）、编辑（`tool:update`）、删除（`tool:delete`）、启用/禁用（`tool:operate`）、测试（`tool:test`）。

### 5.10 Agent 管理

**目标**：Agent 全生命周期管理：创建/编辑、详情、启动/停止、发布与版本回滚、测试与监控页面。

**页面与路由**：`/agents`（列表）、`/agents/create`（创建）、`/agents/:id/edit`（编辑，复用创建页）、`/agents/:id`（详情，含版本历史列表）、`/agents/:id/test`（测试）、`/agents/:id/versions`（版本列表与回滚）、`/agents/:id/monitor`（监控）。

**后端接口**：

| 方法 | 路径 | 说明 | 权限码 |
|------|------|------|--------|
| GET | `/api/v1/agents` | Agent 列表（分页） | `agent:list` |
| GET | `/api/v1/agents/{agent_id}` | Agent 详情 | `agent:list` |
| GET | `/api/v1/agents/{agent_id}/versions` | 版本列表 | `agent:list` |
| POST | `/api/v1/agents` | 创建 Agent | `agent:create` |
| PUT | `/api/v1/agents/{agent_id}` | 更新 Agent | `agent:update` |
| DELETE | `/api/v1/agents/{agent_id}` | 删除 Agent | `agent:delete` |
| POST | `/api/v1/agents/{agent_id}/start` | 启动 Agent | `agent:operate` |
| POST | `/api/v1/agents/{agent_id}/stop` | 停止 Agent | `agent:operate` |
| POST | `/api/v1/agents/{agent_id}/publish` | 发布版本（请求体 `{ changelog }`） | `agent:operate` |
| POST | `/api/v1/agents/{agent_id}/rollback` | 回滚版本（请求体 `{ version_id }`） | `agent:operate` |

**数据模型（`agents` / `Agent`、`agent_versions` / `AgentVersion`）**：

| 表 | 字段 | 说明 |
|----|------|------|
| `agents` | `name`、`description`、`type`、`status`、`model_id`、`config`、`success_rate`、`call_count_7d`、`version`、`created_by` | Agent 实体与当前配置 |
| `agent_versions` | `agent_id`、`version`、`config`、`changelog`、`is_current`、`published_by`、`published_at` | 版本快照 |

**配置结构（`config` JSON 字段）**：

后端 `AgentConfigSchema`（`src/modules/agent/schema.py`）当前仅声明以下 5 个可选顶层键（各为 `dict | None`，内部结构不约束）：

| 顶层键 | 用途（Schema 注释原意） |
|--------|--------------------------|
| `model` | 模型参数 |
| `prompt` | 系统提示词/提示词模板 |
| `rag` | 知识库检索配置 |
| `tools` | 工具配置 |
| `advanced` | 欢迎语/建议问题/超时等 |

**当前实际数据形态（前端创建/编辑页与初始化种子数据）**：使用**扁平 snake_case 子字段**：`temperature`、`max_tokens`、`top_p`、`system_prompt`、`rag_enabled`、`retrieval_strategy`、`top_k`、`similarity_threshold`、`tools_enabled`、`welcome_message`、`max_turns`、`timeout`（种子数据另含 `knowledge_base`）。前端创建/编辑页提交与回填这些扁平字段。

> 已知不一致（见 2.4 P-10、R-13）：后端 `AgentConfigSchema` 声明的顶层键与前端/种子数据的扁平键不一致；Pydantic 默认忽略未声明的额外字段，扁平配置经 `AgentCreate/AgentUpdate` 校验后可能丢失。本期回归与后续实现需统一契约（推荐后端 Schema 接受扁平字段，或前后端统一为约定的嵌套结构），不得在未修复前把当前后端校验结果当作配置持久化成功依据。

**枚举约定**：

- Agent `type`：`conversation`（对话）/ `tool`（工具）/ `analysis`（分析）/ `creative`（创作）/ `workflow`（工作流）；前端创建页当前默认 `conversational`，且下拉提供 `analytical`，两值均不在该枚举内（见 2.4 P-13）；
- Agent `status`：`active`（运行中）/ `inactive`（已停止）/ `error`（异常）/ `draft`（草稿）。

**请求/响应 Schema**：

- `AgentCreate`：`name`、`description`、`type`、`model_id`、`config`（`AgentConfigSchema`）；
- `AgentUpdate`：`name`、`description`、`type`、`model_id`、`config`（均可选）；
- `AgentRead`：`id`、`name`、`description`、`type`、`status`、`model_id`、`config`、`success_rate`、`call_count_7d`、`version`、`created_by`、`created_at`、`updated_at`；
- `AgentVersionRead`：`id`、`agent_id`、`version`、`config`、`changelog`、`is_current`、`published_by`、`published_at`；
- `PublishRequest`：`changelog`；`RollbackRequest`：`version_id`。

**关键业务规则**：

- 新建 Agent 默认状态 `draft`、版本 `v0.1`；
- 启动：状态置为 `active`；已在运行中返回 `45002`；
- 停止：状态置为 `inactive`；已停止返回 `45003`；
- 发布：版本号递增（`v主.次` 次版本 +1），清空旧版本当前标记，创建新版本快照（`config`、`changelog`、`published_by`、`published_at`、`is_current = true`），Agent 版本号更新，状态置为 `inactive`（发布后默认停止，需手动启动）；
- 回滚：按 `version_id` 找到目标版本（须属于该 Agent；否则 `45004`），恢复 Agent 的 `config` 与 `version`，目标版本设为当前版本（清空其他版本的当前标记）；回滚不新建版本记录，版本号回退为目标版本号；Agent 不存在返回 `45001`；
- 创建/编辑页使用 snake_case 字段（`model_id`、`config.system_prompt` 等），编辑模式加载已有 Agent 数据回填；详情页展示 `call_count_7d`/`success_rate` 与版本历史；版本页支持回滚（入口已实现，但前端传参与后端 `version_id` 不一致，见 2.4 P-11、R-14）；测试/监控页为前端展示能力；
- 创建页/弹窗加载模型/知识库/Prompt/工具列表时，受 `model:list`、`knowledge:list`、`prompt:list`、`tool:list` 权限约束（跨模块依赖见 6.8 说明）；**现状**：`Create.tsx` 仅调用 `agentService`，尚未加载上述关联列表，表单也无模型选择控件（`model_id` 无法在页面设置），后续补齐时需按跨模块权限约束处理；
- 按钮权限：新建（`agent:create`）、编辑（`agent:update`）、删除（`agent:delete`）、启动/停止/发布/回滚（`agent:operate`）。

### 5.11 工作台 / 个人资料 / 个人设置

**定位**：登录后的默认工作区与个人账户页面；无后端模块，登录即可访问。

| 页面 | 路由 | 核心内容（V1 基线） | 权限 |
|------|------|---------------------|------|
| 工作台 | `/` | 今日调用量 / Token 消耗 / 费用估算 / 活跃 Agent 统计卡片；调用量趋势与 Token 消耗趋势；Agent 排行榜；最近告警；资源用量（Token 配额、存储空间、并发数）；数据来自 `dashboardService`（Mock/API 切换；真实后端模式下 API 实现指向不存在的 `/dashboard/*` 端点，仅 Mock 模式可用，见 2.4 P-09） | 仅登录 |
| 个人资料 | `/profile` | 头像（本地预览）、基本信息（用户名/邮箱/部门/职位/简介）、账户统计、最近活动；编辑资料本地保存；用户名/邮箱本期改为读取认证上下文 `useAuth().user`（现状硬编码“管理员 / admin@example.com”，见 6.11、12.2） | 仅登录 |
| 个人设置 | `/settings` | 修改密码（当前/新/确认，前端校验）、安全设置开关、通知设置开关、偏好设置（语言/主题/时区）；保存/重置为本地模拟 | 仅登录 |

**要求**：

- 登录态校验期间由 `AuthGuard` 展示整页加载态，不渲染受保护内容；
- 工作台菜单始终对已登录用户可见；
- 个人资料/设置页按钮均不新增权限码控制；
- 侧边栏用户区显示当前用户信息（用户名/邮箱），不再硬编码；
- 工作台等仅 Mock 模块在真实后端模式下的可用性缺口见 2.4 P-09，本期不要求补齐后端。

### 5.12 对话日志（前端 Mock，无后端模块）

**页面与路由**：

| 页面 | 路由 | 核心内容 |
|------|------|---------|
| 对话日志列表 | `/conversations` | 统计卡片（对话总数/总成本/平均满意度/成功率）；搜索（Agent 或用户名）+ 状态筛选（进行中/完成/异常）；对话表格（ID、Agent、用户、轮次、Token、成本、时长、满意度、状态、开始时间、操作）；分页；导出为本地模拟 |
| 对话详情/链路追踪 | `/conversations/:id` | 头部信息；统计卡片（轮数/Token/费用/总耗时）；Tab：对话内容 / 链路追踪（`receive`、`retrieval`、`tool_call`、`prompt_build`、`llm_call`、`response` 步骤、Token 与耗时）；质量评分、标签、备注标注（本地模拟保存）；导出 |

**需求与权限**：

- 数据由 `conversationService`（Mock/API 切换；Mock 模式下可用，真实后端模式下无后端接口且 `api/conversation.ts` 指向不存在端点，见 2.4 P-09）提供，本期不新增后端接口与数据库表；
- 本期权限为**仅登录**（`/conversations`、`/conversations/:id`），无权限码校验，后续后端化时再补充权限码（见 10.2）；
- 无效对话 ID 显示“对话不存在”与返回列表按钮；加载/空/错误状态友好提示。

### 5.13 数据统计（前端 Mock，无后端模块）

**页面与路由**：

| 页面 | 路由 | 核心内容 |
|------|------|---------|
| 用量统计 | `/analytics` | 统计卡片（总调用量/总 Token 消耗/总费用/平均响应时间）；按 Agent 统计表格 |
| 费用分析 | `/analytics/costs` | 统计卡片（本月费用/日均费用/预计月费/预算剩余）；费用构成；按模型统计表格；导出报表（本地模拟） |
| 效果评估 | `/analytics/evaluation` | 统计卡片（平均满意度/评价总数/平均评分/需优化）；评分分布；Agent 效果排行 |

**需求与权限**：

- 数据由 `analyticsService`（Mock/API 切换；Mock 模式下可用，真实后端模式下无后端接口且 `api/analytics.ts` 指向不存在端点，见 2.4 P-09）提供，本期不新增后端接口与数据库表；
- 本期权限为**仅登录**；图表库 Recharts 尚未引入，列为后续优化项（10.3）。

### 5.14 系统管理扩展（前端 Mock，无后端模块）

**页面与路由**：

| 页面 | 路由 | 核心内容 |
|------|------|---------|
| API 密钥 | `/system/api-keys` | 统计卡片（Key 总数/活跃 Key/总调用量/即将过期）；状态筛选；API Key 列表；创建/禁用/删除/查看操作；使用说明 |
| 审计日志 | `/system/audit` | 统计卡片（今日操作/总记录数/活跃用户/删除操作）；搜索、操作类型/模块筛选；日志表格；导出；操作统计 |
| 告警规则 | `/system/alerts` | 统计卡片（活跃告警/已确认/已解决/告警总数）；Tab（活跃告警/告警规则/历史记录）；确认/解决/静默操作；规则列表 |
| 系统配置 | `/system/settings` | Tab（基本设置/模型配置/邮件配置）：系统名称/描述/默认语言、默认模型/Temperature/Max Tokens、SMTP 服务器/端口/发件人邮箱；保存 |

**需求与权限**：

- 四个页面当前为 Mock/本地数据，本期不新增后端接口与数据库表；现状 `apiSystemService` 缺少这些页面所需的 `getApiKeys`/`getAuditLogs`/`getSystemAlerts`/`getSettings` 等方法，真实后端模式下不可用（见 2.4 P-09），仅 Mock 模式可用；
- 本期权限为**仅登录**；系统管理子菜单中用户/角色/权限三项按对应 `list` 权限过滤，扩展四项仅登录可见；
- 后续后端化时再补充对应权限码（见 10.2）。

### 5.15 功能实现状态汇总

| 功能域 | 后端 | 前端 | 本期（RBAC）变更 |
|--------|------|------|------------------|
| 认证/验证码 | ✅ | ✅ | 新增 `/auth/me`；登录后加载权限；业务码 401/403 处理 |
| 用户/角色/权限 | ✅ | ✅ | 接口权限绑定；页面按钮权限；菜单/路由权限 |
| 模型供应商/模型 | ✅ | ✅ | 接口权限绑定；页面按钮权限；路由权限 |
| Prompt / 知识库 / 工具 / Agent | ✅ | ✅ | 接口权限绑定；页面按钮权限；菜单/路由权限 |
| 工作台/个人资料/个人设置 | 无（前端） | ⚠️ 工作台仅 Mock 模式可用（P-09）；个人资料/设置可用 | 仅登录；读取认证上下文 |
| 对话日志 / 数据统计 | 无（前端 Mock） | ⚠️ 仅 Mock 模式可用（P-09） | 仅登录 |
| 系统管理扩展（API 密钥等） | 无（前端 Mock） | ⚠️ 仅 Mock 模式可用（P-09） | 仅登录 |

---

## 6. RBAC 权限体系需求

> 本章整合 V2 第 4～7 章，是平台认证与授权的完整需求基线。

### 6.1 权限模型

沿用现有 RBAC 数据结构（用户—角色—权限，未实现角色继承；V2 原文称 RBAC1），**不新增表、不修改表结构**：

```
Users ──M:N──> Roles ──M:N──> Permissions
       (user_roles)     (role_permissions)
```

| 表 | 关键字段 | 说明 |
|----|---------|------|
| `users` | `id`, `username`, `email`, `hashed_password`, `is_active`, `is_superuser`, `last_login` | 用户 |
| `roles` | `id`, `code`, `name`, `description` | 角色 |
| `permissions` | `id`, `code`（唯一）, `name`, `description` | 权限项 |
| `user_roles` | `user_id`, `role_id`（复合主键，级联删除） | 用户—角色关联 |
| `role_permissions` | `role_id`, `permission_id`（复合主键，级联删除） | 角色—权限关联 |

### 6.2 权限码规范

- 格式：`<模块>:<操作>`，全小写，冒号分隔。
- 模块取值：`user`、`role`、`permission`、`provider`、`model`、`prompt`、`knowledge`、`tool`、`agent`。
- 操作取值：
  - 通用：`list`（查看列表/详情）、`create`（新增）、`update`（修改）、`delete`（删除）
  - 特殊：`assign`（分配关联）、`operate`（状态/发布等运营操作）、`publish`（发布/回滚）、`test`（连接/检索/调用测试）、`document`（文档管理）、`segment`（分段管理）
- 通配权限：`<模块>:*`，匹配该模块下所有权限码（如 `agent:*` 覆盖 `agent:list`、`agent:create` 等）。
- 全局超级权限仅由 `users.is_superuser = true` 表达，不通过权限码 `*` 分配。
- 权限码统一在代码常量/初始化数据中维护（建议 `src/core/permissions.py`），避免各接口散落硬编码字符串。
- 权限记录由权限管理页维护；**新建权限记录不会自动保护任何接口**，接口所需权限码必须由代码在路由上显式声明并绑定。

**权限码清单**（46 个细粒度权限码）：

| 模块 | 权限码 |
|------|--------|
| 用户（`user`） | `user:list`、`user:create`、`user:update`（预留）、`user:delete`、`user:assign` |
| 角色（`role`） | `role:list`、`role:create`、`role:update`、`role:delete`、`role:assign` |
| 权限（`permission`） | `permission:list`、`permission:create`、`permission:update`、`permission:delete` |
| 供应商（`provider`） | `provider:list`、`provider:create`、`provider:update`、`provider:delete`、`provider:test` |
| 模型（`model`） | `model:list`、`model:create`、`model:update`、`model:delete` |
| Prompt（`prompt`） | `prompt:list`、`prompt:create`、`prompt:update`、`prompt:delete`、`prompt:publish` |
| 知识库（`knowledge`） | `knowledge:list`、`knowledge:create`、`knowledge:update`、`knowledge:delete`、`knowledge:document`、`knowledge:segment`、`knowledge:test` |
| 工具（`tool`） | `tool:list`、`tool:create`、`tool:update`、`tool:delete`、`tool:operate`、`tool:test` |
| Agent（`agent`） | `agent:list`、`agent:create`、`agent:update`、`agent:delete`、`agent:operate` |

### 6.3 权限判定规则

对每个受保护请求，按以下顺序判定：

1. **登录校验**：从 `Authorization: Bearer <token>` 解析 JWT；token 缺失、非法、过期 → 业务码 `401`。
2. **用户校验**：按 `user_id` 查询用户；用户不存在或 `is_active = false` → 业务码 `401`。
3. **超级管理员放行**：`is_superuser = true` → 直接放行（不再校验权限码）。
4. **权限聚合**：取用户所有角色关联的权限码集合（去重）。
5. **权限匹配**：存在与接口所需权限码完全相同的权限码，或存在同模块通配权限 `<模块>:*` → 放行；否则 → 业务码 `403`。
6. **权限变更生效时机**：角色权限、用户角色的变更在**下一次请求**即生效（本期不做服务端权限缓存）。

**说明**：

- 无权限时记录日志（用户 ID、请求路径、所需权限码），便于审计排查；响应消息不暴露内部权限码清单。
- 判定需 fail-closed：无角色、无权限、权限码异常（大小写/空格/空字符串）均默认拒绝，不得异常放行；通配匹配不得越过模块边界（例如 `agent:*` 不匹配 `agentx:list`）。
- 权限查询使用现有的 `lazy="selectin"` 立即加载，单次请求鉴权总计不超过 3 条 SQL（用户 1 条 + 角色 1 条 + 权限 1 条；相对用户查询额外 2 条）。

### 6.4 公共白名单

以下接口无需登录即可访问：

| 接口 | 说明 |
|------|------|
| `GET /health` | 健康检查 |
| `GET /api/v1/captcha` | 获取验证码图片 |
| `POST /api/v1/captcha` | 验证码校验（登录流程内部接口，保持公开兼容） |
| `POST /api/v1/auth/login` | 用户登录 |

**仅登录接口**（需有效登录态，不要求额外权限码）：

| 接口 | 说明 |
|------|------|
| `GET /api/v1/users/me` | 当前登录用户基础信息 |
| `GET /api/v1/auth/me` | 当前用户信息、角色与权限码（本期新增） |

除白名单与仅登录接口外的所有 `/api/v1/**` 接口均要求登录并校验对应权限码。

**路由覆盖口径**：现有 76 个 `/api/v1` 路由（不含 `GET /health`）= 3 个白名单（登录、验证码获取/校验）+ 73 个受保护路由；加上新增 `/auth/me` 后共 74 个受保护接口 = 72 个权限码接口 + 2 个仅登录接口。连同 `GET /health`，公共白名单共 4 项。

### 6.5 鉴权错误码

沿用项目“业务异常返回 HTTP 200 + 业务码”的约定：

| 业务码 | 场景 | 提示文案 |
|--------|------|----------|
| 401 | 未携带 token、token 非法/过期、用户不存在、账号已禁用 | “未登录或 token 已过期” / “账号已被禁用”（沿用现有文案） |
| 403 | 已登录但缺少接口所需权限 | “无权限执行该操作” |

前端需根据响应体中的 `code` 字段（而非仅 HTTP 状态码）区分 401 与 403（见 6.13）。

> 实现要点：`oauth2_scheme` 建议使用 `auto_error=False`，使缺失 token 进入 `get_current_user` 并抛出 `BizException(code=401)`；鉴权失败统一以 HTTP 200 + 业务码返回。

### 6.6 认证需求（CHG-01）

#### 6.6.1 登录（保留现有能力）

`POST /api/v1/auth/login`

- 请求体不变：`{ username, password, captcha_key, captcha_code }`
- 流程不变：校验验证码（Redis/fakeredis，5 分钟有效）→ 查询用户 → 校验 `is_active` → bcrypt 校验密码 → 更新 `last_login` → 签发 JWT（HS256，30 分钟，`sub` 为用户 ID 字符串）。
- 响应体不变：`{ access_token, token_type: "bearer" }`。
- 错误码沿用：`10001` 验证码不存在或已过期/错误、`10002` 用户不存在、`10003` 密码错误、`10004` 用户已被禁用。

#### 6.6.2 获取当前用户信息（新增）

`GET /api/v1/auth/me`

- 鉴权：仅需登录（不要求额外权限码）。
- 用途：前端在登录成功后、页面刷新/重新进入应用时拉取当前用户信息，作为认证上下文与权限判定的数据源。
- 响应 `data` 结构：

```json
{
  "id": 1,
  "username": "admin",
  "email": "admin@example.com",
  "is_active": true,
  "is_superuser": true,
  "roles": [
    { "id": 1, "code": "admin", "name": "管理员" }
  ],
  "permissions": ["*"]
}
```

字段说明：

| 字段 | 类型 | 说明 |
|------|------|------|
| `id` | int | 用户 ID |
| `username` | string | 用户名 |
| `email` | string | 邮箱 |
| `is_active` | bool | 是否启用 |
| `is_superuser` | bool | 是否超级管理员 |
| `roles` | array | 角色列表（`id`、`code`、`name`） |
| `permissions` | string[] | 去重后的权限码集合；**超级管理员固定返回 `["*"]`**；普通用户返回其所有角色的权限码原始值（可能包含 `模块:*` 通配形式），前端需支持精确匹配与通配匹配 |

补充约定：

- 现有 `GET /api/v1/users/me` 保留并保持原返回结构（`UserRead`），不破坏已有调用；权限信息的权威来源为 `GET /api/v1/auth/me`。
- 任何响应均不得包含 `hashed_password` 等敏感字段。
- Mock 模式下 `authService` 需提供等价的 `me` 方法：返回 Mock 管理员用户，`is_superuser: true`、`permissions: ["*"]`，保证 Mock 模式既有页面可正常使用。

#### 6.6.3 登录态生命周期

| 场景 | 期望行为 |
|------|----------|
| 登录成功 | 保存 token；拉取 `/auth/me` 成功后再进入系统（进入原目标页或工作台） |
| 刷新页面 / 重新进入 | 有 token 时调用 `/auth/me` 校验并恢复用户/权限信息；校验期间展示加载态，不渲染受保护内容 |
| token 过期或非法 | 接口返回业务码 401；清除本地 token 与用户信息缓存，跳转 `/login`（可携带原路径用于登录后回跳） |
| 账号被禁用 | 后续请求返回 401；前端同 token 失效处理 |
| 退出登录 | 清除本地 token 与用户信息缓存，跳转 `/login`（本期不做服务端 token 失效） |
| 并发 401 | 多个请求同时返回 401 时只跳转一次登录页，避免重复跳转/循环 |

#### 6.6.4 安全要求

- **JWT 密钥整改（现状与要求）**：现状 `src/utils/jwt_utils.py` 将 `SECRET_KEY` 硬编码于源码，`src/core/config.py` 与 `.env.example` 尚无对应配置项（见 2.4 P-08）；本期安全要求：新增 JWT 密钥配置项（如 `JWT_SECRET`），改为从环境变量读取，移除源码硬编码，并在 `.env.example` 补充示例（见 12.1、附录 D）。
- 密码哈希与其他敏感字段（`hashed_password`、供应商 `api_key` 等）不得出现在任何接口响应中。
- 前端权限控制仅用于体验优化，所有权限判定的最终执行方为后端。

### 6.7 后端统一鉴权实现要求

- 在现有 `src/core/deps.py` 的 `get_current_user` 基础上，新增可复用的权限校验依赖工厂，例如 `require_permission(code: str)`，职责为：完成登录校验（复用 `get_current_user`）→ 读取用户角色与权限 → 按 6.3 规则判定 → 不通过抛出业务码 403 的 `BizException`。
- 权限码集中定义（建议 `src/core/permissions.py` 常量/枚举），接口依赖声明清晰可查；权限判定逻辑单一实现，复用于接口、菜单、路由、按钮（同一套权限码语义）。
- 所有受保护接口（除 6.4 白名单与仅登录接口）必须显式绑定所需权限码；禁止仅依赖前端隐藏或仅校验登录。
- 新增/修改接口时必须同步声明对应权限码，并在权限清单中登记。
- 不修改各模块 Service/Repository 的既有业务逻辑；鉴权在 API 层通过依赖注入完成。
- 接口的请求参数与成功响应结构保持 V1 定义不变。
- 无权限拒绝时记录日志（用户 ID、请求路径、所需权限码）；响应消息不暴露内部权限码清单。
- 路由覆盖需可通过测试验证：72 个权限码接口均声明 `require_permission`，2 个仅登录接口不声明权限码，白名单接口不要求登录。

### 6.8 接口与权限码映射（受保护接口清单）

> 跨模块依赖说明：页面/弹窗加载关联数据时也受对应模块的 `list` 权限约束。例如用户管理页“分配角色”需加载角色列表（依赖 `role:list`）、角色管理页“分配权限”需加载权限列表（依赖 `permission:list`）、模型创建页需加载供应商列表（依赖 `provider:list`）。若某业务角色需要执行此类操作，应同时授予相应查看权限；后端不做跨权限自动放行，前端在关联数据加载失败（403）时应提示无权限而不是视为空列表。
>
> **现状提示**：当前 Agent 创建页（`app/src/pages/agent/Create.tsx`）仅调用 `agentService`，尚未加载模型/知识库/Prompt/工具列表，表单也无模型选择控件；若后续补齐关联数据加载，需按 `model:list`、`knowledge:list`、`prompt:list`、`tool:list` 约束并对 403 给出无权限提示。

#### 6.8.1 用户 / 角色 / 权限

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/users/search` | `user:list` |
| `GET /api/v1/users` | `user:list` |
| `GET /api/v1/users/{user_id}` | `user:list` |
| `GET /api/v1/users/{user_id}/roles` | `user:list` |
| `POST /api/v1/users` | `user:create` |
| `PUT /api/v1/users/{user_id}/roles` | `user:assign` |
| `DELETE /api/v1/users/{user_id}` | `user:delete` |
| `GET /api/v1/roles/search` | `role:list` |
| `GET /api/v1/roles/` | `role:list` |
| `GET /api/v1/roles/{role_id}` | `role:list` |
| `POST /api/v1/roles` | `role:create` |
| `PUT /api/v1/roles/{role_id}` | `role:update` |
| `DELETE /api/v1/roles/{role_id}` | `role:delete` |
| `PUT /api/v1/roles/{role_id}/permissions` | `role:assign` |
| `GET /api/v1/permissions/search` | `permission:list` |
| `GET /api/v1/permissions/` | `permission:list` |
| `GET /api/v1/permissions/{permission_id}` | `permission:list` |
| `POST /api/v1/permissions` | `permission:create` |
| `PUT /api/v1/permissions/{permission_id}` | `permission:update` |
| `DELETE /api/v1/permissions/{permission_id}` | `permission:delete` |
| `GET /api/v1/users/me` | 仅登录 |
| `GET /api/v1/auth/me` | 仅登录 |

#### 6.8.2 模型供应商 / 模型

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/providers` | `provider:list` |
| `GET /api/v1/providers/{provider_id}` | `provider:list` |
| `POST /api/v1/providers` | `provider:create` |
| `PUT /api/v1/providers/{provider_id}` | `provider:update` |
| `DELETE /api/v1/providers/{provider_id}` | `provider:delete` |
| `POST /api/v1/providers/{provider_id}/test` | `provider:test` |
| `GET /api/v1/models` | `model:list` |
| `GET /api/v1/models/{model_id}` | `model:list` |
| `POST /api/v1/models` | `model:create` |
| `PUT /api/v1/models/{model_id}` | `model:update` |
| `DELETE /api/v1/models/{model_id}` | `model:delete` |

#### 6.8.3 Prompt

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/prompts` | `prompt:list` |
| `GET /api/v1/prompts/{prompt_id}` | `prompt:list` |
| `GET /api/v1/prompts/{prompt_id}/versions` | `prompt:list` |
| `POST /api/v1/prompts` | `prompt:create` |
| `PUT /api/v1/prompts/{prompt_id}` | `prompt:update` |
| `DELETE /api/v1/prompts/{prompt_id}` | `prompt:delete` |
| `POST /api/v1/prompts/{prompt_id}/publish` | `prompt:publish` |
| `POST /api/v1/prompts/{prompt_id}/rollback` | `prompt:publish` |

#### 6.8.4 知识库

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

> 知识库上传文档接口现有代码已引用 `get_current_user`，本期需在此基础上补充 `knowledge:document` 权限校验。

#### 6.8.5 工具 / Agent

| 接口 | 权限码 |
|------|--------|
| `GET /api/v1/tools` | `tool:list` |
| `GET /api/v1/tools/{tool_id}` | `tool:list` |
| `POST /api/v1/tools` | `tool:create` |
| `PUT /api/v1/tools/{tool_id}` | `tool:update` |
| `DELETE /api/v1/tools/{tool_id}` | `tool:delete` |
| `POST /api/v1/tools/{tool_id}/enable` | `tool:operate` |
| `POST /api/v1/tools/{tool_id}/disable` | `tool:operate` |
| `POST /api/v1/tools/{tool_id}/test` | `tool:test` |
| `GET /api/v1/agents` | `agent:list` |
| `GET /api/v1/agents/{agent_id}` | `agent:list` |
| `GET /api/v1/agents/{agent_id}/versions` | `agent:list` |
| `POST /api/v1/agents` | `agent:create` |
| `PUT /api/v1/agents/{agent_id}` | `agent:update` |
| `DELETE /api/v1/agents/{agent_id}` | `agent:delete` |
| `POST /api/v1/agents/{agent_id}/start` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/stop` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/publish` | `agent:operate` |
| `POST /api/v1/agents/{agent_id}/rollback` | `agent:operate` |

### 6.9 权限初始清单

初始化数据需包含以下权限码（名称与描述可按现有数据保持中文）：

| 模块 | 权限码 | 名称 |
|------|--------|------|
| 用户 | `user:list` | 查看用户 |
| 用户 | `user:create` | 创建用户 |
| 用户 | `user:update` | 修改用户（预留：当前无对应接口，保留权限项供后续使用） |
| 用户 | `user:delete` | 删除用户 |
| 用户 | `user:assign` | 分配用户角色 |
| 角色 | `role:list` | 查看角色 |
| 角色 | `role:create` | 创建角色 |
| 角色 | `role:update` | 修改角色 |
| 角色 | `role:delete` | 删除角色 |
| 角色 | `role:assign` | 分配角色权限 |
| 权限 | `permission:list` | 查看权限 |
| 权限 | `permission:create` | 创建权限 |
| 权限 | `permission:update` | 修改权限 |
| 权限 | `permission:delete` | 删除权限 |
| 供应商 | `provider:list` | 查看模型供应商 |
| 供应商 | `provider:create` | 创建模型供应商 |
| 供应商 | `provider:update` | 修改模型供应商 |
| 供应商 | `provider:delete` | 删除模型供应商 |
| 供应商 | `provider:test` | 测试供应商连接 |
| 模型 | `model:list` | 查看模型 |
| 模型 | `model:create` | 添加模型 |
| 模型 | `model:update` | 修改模型 |
| 模型 | `model:delete` | 删除模型 |
| Prompt | `prompt:list` | 查看 Prompt |
| Prompt | `prompt:create` | 创建 Prompt |
| Prompt | `prompt:update` | 修改 Prompt |
| Prompt | `prompt:delete` | 删除 Prompt |
| Prompt | `prompt:publish` | 发布/回滚 Prompt |
| 知识库 | `knowledge:list` | 查看知识库/文档/分段 |
| 知识库 | `knowledge:create` | 创建知识库 |
| 知识库 | `knowledge:update` | 修改知识库及配置 |
| 知识库 | `knowledge:delete` | 删除知识库 |
| 知识库 | `knowledge:document` | 管理知识库文档（上传/删除/重试） |
| 知识库 | `knowledge:segment` | 管理知识库分段（编辑/删除） |
| 知识库 | `knowledge:test` | 知识库检索测试 |
| 工具 | `tool:list` | 查看工具 |
| 工具 | `tool:create` | 注册工具 |
| 工具 | `tool:update` | 修改工具 |
| 工具 | `tool:delete` | 删除工具 |
| 工具 | `tool:operate` | 启用/禁用工具 |
| 工具 | `tool:test` | 测试工具 |
| Agent | `agent:list` | 查看 Agent |
| Agent | `agent:create` | 创建 Agent |
| Agent | `agent:update` | 修改 Agent |
| Agent | `agent:delete` | 删除 Agent |
| Agent | `agent:operate` | 启动/停止/发布/回滚 Agent |

通配兼容：新库初始化仅创建细粒度权限码，不主动创建通配权限记录；既有数据库中已存在的 `模块:*` 权限记录（如 `agent:*`、`model:*`、`prompt:*`、`knowledge:*`、`tool:*`）保留有效，权限校验按 6.3 规则支持通配匹配。

### 6.10 默认角色与初始化数据

| 角色 | 角色编码 | 初始权限 |
|------|---------|---------|
| 管理员 | `admin` | 全部细粒度权限码（6.9 全部权限项） |
| 运营人员 | `operator` | 授予 6.9 中 `provider`、`model`、`prompt`、`knowledge`、`tool`、`agent` 模块的全部细粒度权限码；**不含** `user:*`、`role:*`、`permission:*` |

初始化要求：

1. `init_data.py` 执行后：`admin` 用户（`is_superuser = true`）关联 `admin` 角色；`admin` 角色拥有全部权限；`operator` 角色拥有上述业务权限。
2. 初始化必须**幂等**：重复执行不产生重复权限、不覆盖用户自定义角色/权限、不删除已有数据；已存在的权限记录按 `code` 补齐/更新名称与描述。仅重置 `admin`、`operator` 两个默认角色的权限集合，其他自定义角色及其权限保留不变。
3. 兼容已有数据库：对已执行过 V1 初始化的数据库，再次执行 `init_data.py` 后应补齐缺失权限码并修正 `admin`/`operator` 默认角色的权限集合；保留其他自定义角色及其权限。
4. 演示账号保持 `admin` / `123456`；建议在初始化数据中补充一个运营人员演示账号（如 `operator` / `123456`，关联 `operator` 角色、非超管），便于验收权限隔离。该演示账号为建议项，若与既有账号冲突则跳过创建。
5. 需要特别注意 V1 当前 `init_data.py` 的 `seed_auth` 在用户已存在时直接返回、且权限清单仅 12 项（含 5 个通配项），本期需改为按权限码增量补齐并修正默认角色权限，而非“有用户即跳过”。
6. 三者关系说明：演示账号 `admin` 是超级管理员用户（`is_superuser = true`）且关联 `admin` 角色；`admin` 角色本身拥有全部 46 个细粒度权限码；超管即使未被授予权限码也按 6.3 规则放行。运营演示账号 `operator` 为非超管用户，关联 `operator` 角色。

### 6.11 前端认证上下文（CHG-04）

新增统一认证上下文（如 `AuthContext` + `useAuth`，或等价模块），在 `AuthGuard` / `DashboardLayout` 外层提供，管理：

- `user`：当前用户信息（来自 `/auth/me`）
- `roles`：角色列表
- `permissions`：权限码集合
- `isSuperuser`：是否超级管理员
- `loading`：是否正在校验/加载登录态
- `refreshUser()`：重新拉取 `/auth/me`
- `logout()`：清除登录态并跳转登录页

要求：

1. 登录成功后先调用 `/auth/me` 加载权限信息，再进入系统页面。
2. 应用加载（刷新）时若本地存在 token，先调用 `/auth/me` 校验并恢复上下文；加载期间展示加载态，不渲染受保护页面。
3. `/auth/me` 返回 401 时按登录失效处理：清除 token 与用户信息，跳转 `/login`。
4. 侧边栏用户区显示当前用户信息（用户名/邮箱），不再硬编码为“管理员 / admin@example.com”。
5. Mock 模式下提供等价的 Mock 认证上下文数据（超管 + `permissions: ["*"]`），保证 Mock 模式既有页面正常打开。

### 6.12 权限判断工具

提供统一的权限判断能力，供菜单、路由、按钮复用：

- `usePermission()` Hook：返回 `hasPermission(code: string): boolean`（以及 `isSuperuser`）。
- `<Permission code="agent:create">...</Permission>` 组件（或内容级封装）：无权限时不渲染子内容。

匹配规则（与后端一致）：

1. 超级管理员（`isSuperuser = true` 或 `permissions` 含 `"*"`）→ 恒为 `true`。
2. `permissions` 中存在与 `code` 完全相同的项 → `true`。
3. `permissions` 中存在 `code` 所属模块的通配项 `<模块>:*` → `true`（例如 `agent:*` 匹配 `agent:create`）。
4. 其他 → `false`。

### 6.13 API 客户端错误处理（CHG-07）

更新 `app/src/services/api/client.ts` 的响应处理：

| 条件 | 行为 |
|------|------|
| HTTP 401，或响应体 `code === 401` | 清除本地 token 与用户信息缓存；单次跳转 `/login`（防重复跳转）；抛出认证错误 |
| HTTP 403，或响应体 `code === 403` | **不清除 token、不退出登录**；抛出带 `code = 403` 的错误对象，由页面/全局提示“无权限执行该操作” |
| 其他 HTTP 错误 | 保持现有处理：抛出错误 |
| 其他业务码（`code !== 200` 且存在） | 保持现有处理：抛出带后端 `message` 的错误 |

要求：

- 错误对象需保留业务 `code`（如 `ApiError`），便于调用方/全局拦截器区分 401 与 403；
- 并发多个 401 只跳转一次 `/login`；
- 登录页/验证码等白名单请求不触发 401 跳转循环。

### 6.14 路由守卫与页面权限（CHG-04）

1. `AuthGuard` 扩展为同时判断登录态与页面所需权限：
   - 无 token / 未认证 → 跳转 `/login`（记录来源路径，登录后回跳）；
   - 已认证且无页面权限 → 跳转 `/403` 无权限页（或渲染无权限提示，不展示页面内容）；
   - 加载中 → 展示加载态，不渲染受保护页面内容。
2. 新增 `/403` 无权限页面：展示“无权限访问”提示与“返回首页”操作，允许已登录用户访问。
3. 页面入口权限映射（访问对应路由所需的最低权限）：

| 路由 | 所需权限 |
|------|---------|
| `/`（工作台） | 仅登录 |
| `/profile`、`/settings` | 仅登录 |
| `/agents`、`/agents/:id`、`/agents/:id/test`、`/agents/:id/versions`、`/agents/:id/monitor` | `agent:list` |
| `/agents/create` | `agent:create` |
| `/agents/:id/edit` | `agent:update` |
| `/models`、`/models/:id/test` | `model:list` |
| `/models/create` | `model:create` |
| `/models/:id/edit` | `model:update` |
| `/models/providers` | `provider:list` |
| `/prompts`、`/prompts/:id/versions` | `prompt:list` |
| `/prompts/create` | `prompt:create` |
| `/prompts/:id/edit` | `prompt:update` |
| `/knowledge`、`/knowledge/:id`、`/knowledge/:id/documents`、`/knowledge/:id/segments`、`/knowledge/:id/test` | `knowledge:list` |
| `/knowledge/create` | `knowledge:create` |
| `/tools`、`/tools/:id` | `tool:list` |
| `/tools/create` | `tool:create` |
| `/conversations`、`/conversations/:id` | 仅登录（本期无后端模块） |
| `/analytics`、`/analytics/costs`、`/analytics/evaluation` | 仅登录（本期无后端模块） |
| `/system/users` | `user:list` |
| `/system/roles` | `role:list` |
| `/system/permissions` | `permission:list` |
| `/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings` | 仅登录（本期无后端模块） |

> 说明：页面内更细的操作权限（新增/编辑/删除/发布等）由按钮级控制与后端接口校验共同保证。例如 `/knowledge/:id/test`、`/agents/:id/test`、`/models/:id/test`、`/agents/:id/monitor` 等测试/监控页面路由仅要求 `list` 权限即可查看，页面内“执行检索测试/测试工具/测试连接”等操作另需 `knowledge:test` / `tool:test` / `provider:test`。菜单隐藏不等于拦截，直接输入 URL 仍由路由守卫与后端接口校验兜底。供应商页无独立菜单项，拥有 `provider:list` 的用户可直接访问 `/models/providers`。

### 6.15 菜单级权限控制（CHG-05）

侧边栏菜单项声明所需权限，按当前用户权限过滤：

| 菜单 | 所需权限 |
|------|---------|
| 工作台 | 仅登录 |
| Agent 管理 | `agent:list` |
| 模型管理 | `model:list`（供应商页 `/models/providers` 由路由守卫按 `provider:list` 校验，不单独设菜单项） |
| Prompt 管理 | `prompt:list` |
| 知识库 | `knowledge:list` |
| 工具管理 | `tool:list` |
| 对话日志 | 仅登录 |
| 数据统计 | 仅登录 |
| 系统管理 → 用户管理 | `user:list` |
| 系统管理 → 角色管理 | `role:list` |
| 系统管理 → 权限管理 | `permission:list` |
| 系统管理 → API 密钥 / 审计日志 / 告警规则 / 系统配置 | 仅登录 |

要求：

- “系统管理”分组：仅当至少一个子菜单项对当前用户可见时才显示；所有子项均无权限时隐藏整个分组。
- 用户权限变更后，前端在下次刷新/重新登录拉取 `/auth/me` 时更新菜单（后端接口权限即时生效）。
- 菜单隐藏不等于拦截，直接输入 URL 仍由 6.14 路由守卫与后端接口校验兜底。

### 6.16 按钮/操作级权限控制（CHG-06）

各页面使用统一的 `Permission` 组件 / `usePermission` Hook 控制操作入口，**无权限时隐藏**（不渲染），有权限时保持 V1 原行为：

| 页面 | 操作按钮 | 所需权限 |
|------|---------|---------|
| Agent 列表 | 新建 Agent | `agent:create` |
| Agent 详情 | 编辑 / 删除 | `agent:update` / `agent:delete` |
| Agent 详情/版本/监控 | 启动、停止、发布、回滚 | `agent:operate` |
| 供应商页面 | 新建 / 编辑 / 删除 / 测试连接 | `provider:create` / `provider:update` / `provider:delete` / `provider:test` |
| 模型列表 | 添加模型 / 编辑 / 删除 | `model:create` / `model:update` / `model:delete` |
| Prompt 列表/详情 | 新建 / 编辑 / 删除 / 发布、回滚 | `prompt:create` / `prompt:update` / `prompt:delete` / `prompt:publish`（发布与回滚共用） |
| 知识库列表/详情 | 新建 / 编辑配置 / 删除 | `knowledge:create` / `knowledge:update` / `knowledge:delete` |
| 知识库文档页 | 上传文档 / 删除文档 / 重试 | `knowledge:document` |
| 知识库分段页 | 编辑分段 / 删除分段 | `knowledge:segment` |
| 知识库测试页 | 执行检索测试 | `knowledge:test` |
| 工具列表/详情 | 注册 / 编辑 / 删除 / 启用、禁用 / 测试 | `tool:create` / `tool:update` / `tool:delete` / `tool:operate` / `tool:test` |
| 用户管理 | 创建用户 / 分配角色 / 删除用户 | `user:create` / `user:assign` / `user:delete` |
| 角色管理 | 创建角色 / 编辑 / 删除 / 分配权限 | `role:create` / `role:update` / `role:delete` / `role:assign` |
| 权限管理 | 创建权限 / 编辑 / 删除 | `permission:create` / `permission:update` / `permission:delete` |

要求：

- 列表/表单页面中因无权限而不可见的入口，不得导致页面报错或布局异常。
- 用户若仅有查看权限，应能正常浏览列表/详情数据，只是看不到写操作入口。
- 任何前端按钮隐藏均不能替代后端接口校验（越权直接调用接口必须返回 403）。
- 跨模块关联数据加载失败（403）时提示无权限，不静默视为空列表。

---

## 7. 数据模型与数据库设计

### 7.1 数据关系总览

```
Users ──M:N──> Roles ──M:N──> Permissions
       (user_roles)     (role_permissions)

ModelProvider ──1:N──> LLMModel ──1:N──> Agent (model_id, 可空)
KnowledgeBase ──1:N──> Document ──1:N──> Segment

Prompt ──1:N──> PromptVersion
Agent  ──1:N──> AgentVersion
Tool （独立实体）
```

### 7.2 数据库表清单

| 表名 | 模型类 | 模块 | 关键字段 |
|------|--------|------|---------|
| `users` | `User` | user | `username`、`email`、`hashed_password`、`is_active`、`is_superuser`、`last_login`、`roles`(M:N) |
| `roles` | `Role` | role | `code`(唯一)、`name`、`description`、`permissions`(M:N) |
| `permissions` | `Permission` | permission | `code`(唯一)、`name`、`description` |
| `user_roles` | 关联表 | user/role | `user_id`、`role_id`（复合主键，级联删除） |
| `role_permissions` | 关联表 | role/permission | `role_id`、`permission_id`（复合主键，级联删除） |
| `model_providers` | `ModelProvider` | provider | `name`、`type`、`status`、`endpoint`、`api_key`、`description` |
| `models` | `LLMModel` | model | `name`、`model_id`、`provider_id`(FK)、`capabilities`、`context_length`、`status`、`input_price`、`output_price`、`currency`、`is_default`、`description` |
| `prompts` | `Prompt` | prompt | `name`、`description`、`category`、`tags`、`content`、`variables`、`version`、`status`、`created_by` |
| `prompt_versions` | `PromptVersion` | prompt | `prompt_id`(FK)、`version`、`content`、`changelog`、`is_current`、`published_by`、`published_at` |
| `knowledge_bases` | `KnowledgeBase` | knowledge | `name`、`description`、`status`、`document_count`、`segment_count`、`embedding_model`、`chunk_method`、`chunk_size`、`chunk_overlap`、`retrieval_strategy`、`top_k`、`similarity_threshold`、`created_by` |
| `documents` | `Document` | knowledge | `knowledge_base_id`(FK)、`file_name`、`file_type`、`file_size`、`minio_path`、`status`、`segment_count`、`word_count`、`error_message`、`uploaded_by`、`processed_at` |
| `segments` | `Segment` | knowledge | `knowledge_base_id`(FK)、`document_id`(FK)、`position`、`content`、`word_count`、`token_count`、`hit_count` |
| `tools` | `Tool` | tool | `name`(唯一)、`description`、`type`、`status`、`config`、`function_definition`、`call_count_7d`、`success_rate`、`avg_latency`、`created_by` |
| `agents` | `Agent` | agent | `name`、`description`、`type`、`status`、`model_id`、`config`、`success_rate`、`call_count_7d`、`version`、`created_by` |
| `agent_versions` | `AgentVersion` | agent | `agent_id`(FK)、`version`、`config`、`changelog`、`is_current`、`published_by`、`published_at` |

> 所有业务表均继承 `BaseModel`，包含 `id`（自增主键）、`created_at`、`updated_at`。`lazy="selectin"` 用于 `User.roles`、`Role.permissions` 等关联关系。

### 7.3 核心表字段与约束说明

**RBAC 表（本期不改结构）**：

- `users.username`、`users.email` 唯一索引；`hashed_password` 存储 bcrypt 哈希；
- `roles.code`、`permissions.code` 唯一；
- `user_roles`、`role_permissions` 复合主键 + 级联删除；
- 关联表 `user_roles`、`role_permissions` 定义为复合主键 + 级联删除；MySQL 开启外键约束时删除用户/角色/权限会自动清理关联行；本地默认 SQLite 需确认 `PRAGMA foreign_keys=ON`，否则 `BaseRepository.delete_by_id` 的批量删除可能残留关联行（现状注意项）。

**业务表要点**：

- `model_providers.api_key` 为敏感配置，响应 Schema `ProviderRead` 不包含该字段；
- `models.capabilities` 以逗号分隔字符串存储，Schema 层转为 `list[str]`；
- `prompt_versions` 与 `agent_versions` 通过 `is_current` 标记当前版本，同一实体同时仅一个 `is_current = true`；
- `documents.minio_path` 记录对象存储路径；`documents.status` 取值 `pending`/`processing`/`completed`/`failed`；
- `knowledge_bases` 分段与检索配置字段有默认值及范围校验（见 5.8）；
- `segments.position` 为在文档中的位置序号；`hit_count` 为命中次数统计。

### 7.4 前端领域模型（TypeScript 类型速查）

前端 `app/src/services/types/` 与各模块 API 服务的类型镜像后端 Pydantic Schema：

| 领域 | 类型 | 核心字段 |
|------|------|----------|
| 通用 | `ApiResponse<T>`、`PaginatedResponse<T>`、`PaginationParams` | `code`、`message`、`data`；`data`/`total`/`page`/`pageSize` |
| Agent | `Agent`、`AgentConfig`、`AgentVersion`、`AgentStats` | 见 5.10（API 类型使用 snake_case：`model_id`、`call_count_7d`、`success_rate` 等；`avg_latency` 属 Tool，非 Agent 字段） |
| 模型 | `Model`、`ModelProvider`、`ModelCapability` | 见 5.5、5.6 |
| Prompt | `Prompt`、`PromptVariable`、`PromptVersion` | 见 5.7 |
| 知识库 | `KnowledgeBase`、`Document`、`Segment`、`RetrievalResult` | 见 5.8 |
| 工具 | `Tool`、`ToolDetail`、`HttpApiConfig`、`FunctionDefinition` | 见 5.9 |
| 对话 | `Conversation`、`ConversationTurn`、`TurnTrace` | `id`、`agentId`、`agentName`、`turnCount`、`totalTokens`、`totalCost`、`satisfaction`；步骤 `receive`/`retrieval`/`tool_call`/`prompt_build`/`llm_call`/`response` |
| 数据统计 | `AnalyticsOverview`、`DailyStats`、`CostAnalysis`、`Evaluation` | 见 5.13 |
| 工作台 | `DashboardStats`、`TrendData`、`AgentRanking`、`Alert` | 见 5.11 |
| 系统 | `User`、`Role`、`Permission`、`ApiKey`、`AuditLog`、`AlertRule`、`SystemSettings` | 见 5.2～5.4、5.14 |

> 说明：V1 的 `services/types/` 为早期领域类型；对已对接真实后端的管理/业务页面，类型以各模块 `services/api/<module>.ts` 导出的 `xxxRead`/`xxxCreate` 为准（snake_case 字段），旧 `services/types/` 目录保留兼容。旧类型中的字段（如 `KnowledgeBase.vectorCount`/`storageSize`、`Segment.keywords`、`Prompt.usageCount`、`AgentStats.avgLatency` 等）以该目录内定义为准，本文不逐一展开。

### 7.5 枚举与状态约定

| 实体 | 字段 | 取值 |
|------|------|------|
| Agent | `type` | `conversation` / `tool` / `analysis` / `creative` / `workflow` |
| Agent | `status` | `active` / `inactive` / `error` / `draft` |
| Prompt | `status` | `draft` / `published` |
| ModelProvider | `type` | `openai` / `anthropic` / `aliyun` / `azure` / `local` / `custom` |
| ModelProvider | `status` | `connected` / `disconnected` / `error` |
| KnowledgeBase | `status` | `ready` / `indexing` / `error` / `empty` |
| KnowledgeBase | `chunk_method` | `fixed`（默认，其他分段方式可扩展） |
| KnowledgeBase | `retrieval_strategy` | `hybrid`（默认）等 |
| Document | `status` | `pending` / `processing` / `completed` / `failed` |
| Document | `file_type` | `pdf` / `docx` / `md` / `txt` / `html` / `csv` 等（按扩展名，上传 MIME 白名单校验） |
| Tool | `type` | `builtin` / `http_api` / `custom_function` |
| Tool | `status` | `enabled` / `disabled` |
| User | `is_active` / `is_superuser` | bool |
| 业务异常 | `code` | 401（认证）、403（授权）、登录 10001～10004、权限 30001/40003、用户 400/404/30001/30002、供应商 40001/40002、模型 41001/41002/41003、Prompt 42001/42002、知识库 43001/43002/43003/43011、工具 44001/44002、Agent 45001～45004（完整汇总与现状差异见 8.3） |

### 7.6 迁移与初始化策略

- **表结构**：本期 RBAC 不新增表、不修改表结构、无需 Alembic 迁移；业务表现有模型由历史迁移脚本维护（`alembic/versions/`）；
- **初始化脚本**：`init_data.py` 负责建表（`Base.metadata.create_all`）与演示数据初始化（用户/角色/权限、供应商/模型、Prompt、知识库、工具、Agent 等）；
- **本期初始化变更**：权限清单由当前 12 项（含通配）升级为 6.9 的 46 项细粒度权限码；`admin` 角色拥有全部细粒度权限，`operator` 角色拥有业务模块（provider/model/prompt/knowledge/tool/agent）全部细粒度权限；支持在已有数据库上幂等补齐并修正默认角色权限（6.10）；
- **演示数据**：保留 `admin` / `123456`（超管）；建议增加 `operator` / `123456`（运营人员演示账号，非超管）；
- **`bootstrap_db.py`**：负责建库/迁移/损坏时备份重建；`start.bat` 一键启动脚本必须保持 **GBK 编码 + CRLF 换行**，否则 CMD 解析错乱。注意：`bootstrap_db.py` 在已有数据库（含 `alembic_version`）上仅执行 `alembic upgrade head`，不会重新运行 `init_data.py`；已有 V1 数据库升级时需手动执行幂等 `init_data.py`（见 12.5）。

---

## 8. 接口规范与前后端集成

### 8.1 统一响应格式

所有接口统一返回：

```json
{
  "code": 200,
  "message": "success",
  "data": { ... }
}
```

- 成功：`code = 200`，`data` 为业务数据；
- 业务异常：`BizException(code, message)` → HTTP 200 + 非 200 业务码 + `data = null`；
- 系统异常：HTTP 500。

前端 `apiClient` 自动提取 `response.data`，页面拿到的就是 `data` 部分。

### 8.2 分页约定

**分页请求**：`page`（默认 1，≥1）、`page_size`（默认 10，1～100）、`keyword`（可选，模糊搜索）。

**分页响应**：

```json
{
  "code": 200,
  "message": "success",
  "data": {
    "items": [],
    "total": 100,
    "page": 1,
    "page_size": 10
  }
}
```

**前端 Mock 层简化版**（`PaginatedResponse<T>`）：`{ data: T[], total, page, pageSize }`（仅部分 Mock 服务使用；`services/types/common.ts` 的通用类型为嵌套形状，具体以各服务实现为准）。

### 8.3 业务异常与错误码

**认证 / 授权（本期目标）**：

| 场景 | 业务码 | 说明 |
|------|--------|------|
| 认证失败 | 401 | 未携带/非法/过期 token、用户不存在、账号禁用 |
| 授权失败 | 403 | 已登录但缺少权限码；提示“无权限执行该操作” |

**登录 / 验证码**：

| 场景 | 业务码 | 说明 |
|------|--------|------|
| 验证码（V2 目标） | 10001 | 验证码不存在或已过期/错误（本期按要求统一） |
| 验证码（现状） | 10001 / 10002 | 不存在/已过期为 `10001`；错误为 `10002`（与登录“用户不存在”冲突，实施时按目标统一为 `10001`，见 5.1） |
| 登录 | 10002 / 10003 / 10004 | 用户不存在 / 密码错误 / 用户已被禁用 |

**业务模块（现状代码基线汇总）**：

| 模块 | 业务码 | 说明 |
|------|--------|------|
| 用户 | 400 / 404 / 30001 / 30002 | 用户名已存在、邮箱已存在 / 用户不存在 / 用户不存在（角色分配相关） / 有部分角色不存在 |
| 角色 | 现状异常 code 为字符串 | `role/service.py` 以位置参数直接传字符串给 `BizException`（如“角色 … 已经存在”“角色 … 不存在”“权限 ID 列表中包含无效 ID”），`code` 字段为字符串、`message` 为默认“业务异常”（见 2.4 P-12、R-15，建议后续改为数值业务码） |
| 权限 | 30001 / 40003 | 权限码已存在 / 权限不存在 |
| 供应商 | 40001 / 40002 | 供应商名称已存在 / 供应商不存在 |
| 模型 | 41001 / 41002 / 41003 | 模型 `model_id` 已存在 / 供应商不存在 / 模型不存在 |
| Prompt | 42001 / 42002 | Prompt 不存在 / 版本不存在 |
| 知识库 | 43001 / 43002 / 43003 / 43011 | 知识库不存在 / 不支持的文件类型或文档不存在 / 分段不存在 / 只有失败的文档才能重试 |
| 工具 | 44001 / 44002 | 工具已存在 / 工具不存在 |
| Agent | 45001 / 45002 / 45003 / 45004 | Agent 不存在 / 已运行中 / 已停止 / 版本不存在 |

> 上表按当前代码基线汇总并标注现状差异；新增模块需在本文档与常量中同步登记。角色异常传参缺陷与错误码不统一已登记为 P-12、R-15。

### 8.4 认证与 Token

- **登录**：`POST /api/v1/auth/login` 返回 `{ access_token, token_type: "bearer" }`；
- **Token 使用**：请求头 `Authorization: Bearer <token>`；前端 `tokenStorage` 存储于 `localStorage.access_token`；
- **JWT 载荷**：`sub`（用户 ID 字符串）、`username`、`email`；HS256，30 分钟有效期；
- **校验**：`get_current_user` 解析 JWT → 查询用户 → 校验 `is_active` → 返回 `User`（含角色权限，`selectin` 加载）；
- **前端恢复**：页面加载时调用 `GET /api/v1/auth/me` 恢复用户与权限；401 清除登录态并跳转登录页。

### 8.5 API 路由前缀与模块总览

| 前缀 | 模块 | 后端实现 | 前端服务 |
|------|------|---------|---------|
| `/api/v1/auth` | 认证 | ✅ | `services/auth.ts` |
| `/api/v1/captcha` | 验证码 | ✅ | `services/auth.ts` |
| `/api/v1/users` | 用户 | ✅ | `services/api/system.ts` |
| `/api/v1/roles` | 角色 | ✅ | `services/api/system.ts` |
| `/api/v1/permissions` | 权限 | ✅ | `services/api/system.ts` |
| `/api/v1/providers` | 模型供应商 | ✅ | `services/api/model.ts` |
| `/api/v1/models` | 模型 | ✅ | `services/api/model.ts` |
| `/api/v1/prompts` | Prompt | ✅ | `services/api/prompt.ts` |
| `/api/v1/knowledge-bases` | 知识库 | ✅ | `services/api/knowledge.ts` |
| `/api/v1/tools` | 工具 | ✅ | `services/api/tool.ts` |
| `/api/v1/agents` | Agent | ✅ | `services/api/agent.ts` |
| （无） | 对话日志 / 数据统计 / 工作台 | — | `services/mock/*`（真实后端模式下 API 实现不完整，见 2.4 P-09） |
| （无） | API 密钥 / 审计日志 / 告警规则 / 系统配置 | — | Mock/本地状态（`apiSystemService` 缺少对应方法，真实后端模式下不可用，见 P-09） |

> 前端各业务模块同时保留 Mock/API 双实现，由 `services/config.ts:USE_MOCK` 切换。仅 Mock 模块在真实后端模式下的可用性缺口见 2.4 P-09，不属本期 RBAC 交付范围。

### 8.6 前端数据服务层与 Mock/API 切换

- 切换开关：`services/config.ts` 中 `USE_MOCK = import.meta.env.VITE_USE_MOCK !== 'false'`；`API_BASE = import.meta.env.VITE_API_BASE || 'http://localhost:8080/api'`（默认值缺少 `/v1`，真实后端模式应显式配置 `VITE_API_BASE=http://localhost:8080/api/v1`）；
- 每个模块入口（如 `services/agent.ts`）导出 `USE_MOCK ? mockXxxService : apiXxxService`；
- Mock 实现带模拟延迟，内存数据操作，中文静态数据每列表 15～20 条；
- API 实现调用 `apiClient`，类型镜像后端 Schema（snake_case）；
- 本期要求：Mock 模式提供 `/auth/me` 等价实现（超管 + `["*"]`），保证 Mock 模式既有页面正常打开；真实后端模式严格按 6.11～6.16 执行权限控制。

### 8.7 跨域、健康检查与运行配置

- CORS 允许来源：`http://localhost:3000`、`http://localhost:5173`；允许携带凭证与全部方法/头部；
- 健康检查：`GET http://localhost:8080/health` → `{"status": "ok"}`；
- 后端运行：`uvicorn src.main:app --port 8080 --reload`；
- 前端运行：`cd app && npm run dev`（本机执行策略禁 `npm.ps1` 时用 `npm.cmd run dev`）；
- 环境变量：后端 `.env`（见 4.2.5 / 附录 D）；前端 `app/.env.local`（`VITE_API_BASE=http://localhost:8080/api/v1`、`VITE_USE_MOCK=false`）。

### 8.8 接口规范参考

前端已定义的完整 API 接口列表与数据结构详见 `app/docs/10-API接口规范.md`。后端实现遵循本文档 6.8 与第 5 章；后端返回 `{"code": 200, "message": "success", "data": {...}}` 即可，前端自动解包 `data`。

---

## 9. 非功能需求

### 9.1 安全性

- 所有受保护接口必须经过后端登录与权限校验；公共白名单仅包含 6.4 所列接口。
- 鉴权失败响应不暴露权限清单、数据库结构等内部信息；拒绝访问需记录日志（用户 ID、路径、所需权限码）。
- 不引入新的安全漏洞：权限码不得由请求参数直接决定校验目标（服务端按路由声明固定权限码）。
- 敏感配置继续通过环境变量管理；`hashed_password`、供应商 `api_key` 等敏感字段不得出现在接口响应中。
- JWT 密钥不得硬编码于仓库；现状 `SECRET_KEY` 硬编码于 `src/utils/jwt_utils.py`，本期按 6.6.4 整改为环境变量读取（P-08）。

### 9.2 性能

- 单次请求鉴权总计不超过 3 条 SQL（用户 1 条 + 角色 1 条 + 权限 1 条；相对用户查询额外 2 条，复用 `selectin` 加载）；本地开发环境应满足现有页面交互无明显卡顿。
- 不引入额外网络调用（不依赖外部权限服务）。
- 前端 `/auth/me` 仅在登录后与应用加载时调用，不做高频轮询。

### 9.3 兼容性

- 现有接口路径、请求体、成功响应结构保持兼容；仅新增 `/auth/me` 与鉴权错误（业务码 401/403）。
- 现有前端页面在 `admin`（超管）账号下行为与 V1 保持一致。
- Mock 模式（`VITE_USE_MOCK` 未显式设为 `'false'`，见 4.3.3）保持可用，不因权限改造导致页面无法加载。
- 数据库无需结构迁移；已有数据库执行 `init_data.py` 即可补齐权限数据。
- 仅 PC Web 浏览器适配；不要求移动端。

### 9.4 可维护性

- 权限码集中定义（如 `src/core/permissions.py` 常量/枚举），接口依赖声明清晰可查。
- 权限判定逻辑单一实现，菜单、路由、按钮、接口复用同一套权限码语义。
- 新增业务模块时按“权限码登记 → 接口绑定 → 前端配置 → 初始化数据”流程扩展。
- 分层职责清晰：API 层声明依赖与权限码，Service/Repository 保持业务逻辑独立。

### 9.5 可用性

- 无权限时展示明确提示（无权限页或“无权限执行该操作”），不出现空白页或静默失败。
- 登录态校验期间展示加载态，避免受保护页面闪现。
- 401 自动跳转登录页并保留来源路径（登录后回跳）；并发 401 不重复跳转。
- 列表/表单页面中无权限而隐藏的入口不导致布局异常；只读用户可正常浏览数据。

---

## 10. 后续版本规划

> 本章内容不纳入本期（RBAC）设计、开发、测试与验收范围，仅作为平台后续版本的需求演进依据。

### 10.1 智能助手（后续版本规划占位）

> 来源：V2 文档第 9 章。**注意**：V2 文档中将智能助手称为“V3 规划占位”，指平台产品后续版本；本文档版本号 V3.0 为“全量整合文档版”，二者不是同一含义。

- **定位**：平台内置的智能助手能力，作为后续版本候选需求。
- **范围**：具体目标用户、业务场景、交互形态（入口位置、对话/任务形式）、与平台 Agent/知识库/工具的集成方式、数据模型、接口与权限要求，统一在后续需求阶段单独调研并形成需求文档。
- **本期约束**：
  - 本期不实现智能助手相关页面、接口、数据表与权限码。
  - RBAC 模型需保持可扩展：后续可通过新增权限码（如 `assistant:*`）接入授权体系，无需修改现有用户—角色—权限模型与权限判定逻辑。
  - 不在菜单、路由、接口中预留占位入口，避免误导用户。

### 10.2 仅前端 Mock 模块后端化

以下模块当前仅有前端页面与 Mock 数据，后续按需补齐后端实现、数据库表与权限码：

| 模块 | 页面 | 后续需补充 |
|------|------|-----------|
| 对话日志 | `/conversations`、`/conversations/:id` | 对话记录采集与落库、链路追踪数据、标注、导出接口与权限码（如 `conversation:*`） |
| 数据统计 | `/analytics`、`/analytics/costs`、`/analytics/evaluation` | 用量/费用/评估统计接口与权限码（如 `analytics:*`） |
| API 密钥 | `/system/api-keys` | 密钥 CRUD、鉴权/限流接入与权限码 |
| 审计日志 | `/system/audit` | 操作审计采集、查询与导出 |
| 告警规则 | `/system/alerts` | 规则配置、告警检测与处置 |
| 系统配置 | `/system/settings` | 配置持久化与生效机制 |

> 扩展方式：按“权限码登记 → 接口绑定 → 前端配置 → 初始化数据”流程接入现有 RBAC 体系。

### 10.3 V1 遗留体验优化项

| 优化项 | 说明 | 现状 |
|--------|------|------|
| 表单校验 | 集成 React Hook Form + Zod，统一表单校验与错误提示 | 未引入 |
| 图表集成 | 集成 Recharts 展示工作台/数据统计趋势图 | 未引入 |
| 用户编辑接口 | `user:update` 权限已预留，后续新增用户编辑接口时复用 | 预留 |
| 其他 | 按评审与用户反馈持续补充（如业务模块通知、导出等） | — |

---

## 11. 验收标准

### 11.1 后端验收标准

| 编号 | 验收项 | 预期结果 |
|------|--------|---------|
| AC-01 | 未登录调用任一受保护接口（如 `GET /api/v1/agents`、`POST /api/v1/users`） | HTTP 200，业务码 `401`，无数据泄露 |
| AC-02 | 公共白名单接口在未登录时调用 | 正常返回（健康检查、获取验证码、验证验证码、登录） |
| AC-03 | 正确账号密码 + 验证码登录 | 返回 `access_token`；携带 token 调用 `GET /api/v1/auth/me` 返回用户信息、角色列表、权限码集合 |
| AC-04 | 超级管理员（`admin`）调用任意受保护接口 | 放行（无需逐项分配权限码） |
| AC-05 | 普通用户调用其角色拥有的权限对应接口 | 放行，返回正常业务数据 |
| AC-06 | 普通用户调用其角色未授权的接口（如运营人员调用 `POST /api/v1/users`） | HTTP 200，业务码 `403`，业务数据未被修改 |
| AC-07 | 角色拥有通配权限 `agent:*` | 可调用全部 `agent:*` 操作接口；不可调用 `model:*` 接口（除非另有授权） |
| AC-08 | 禁用账号（`is_active=false`）持有有效 token | 请求返回业务码 `401` |
| AC-09 | token 过期/伪造 | 请求返回业务码 `401` |
| AC-10 | 角色权限/用户角色变更后 | 下一次请求即按新权限判定（无需重启服务） |
| AC-11 | 执行 `init_data.py` 两次 | 无重复权限记录；默认角色权限集合正确；不删除已有自定义角色/数据 |
| AC-12 | 初始化后的角色权限 | `admin` 角色含全部权限；`operator` 角色含业务模块权限、不含 `user:*`/`role:*`/`permission:*` |
| AC-13 | 原有业务接口以 `admin` 调用 | 请求参数、成功响应结构与 V1 完全一致，V1 功能回归通过 |

### 11.2 前端验收标准

| 编号 | 验收项 | 预期结果 |
|------|--------|---------|
| AC-14 | 未登录访问任意受保护页面 | 跳转 `/login`；登录后回跳原页面 |
| AC-15 | 登录成功 | 加载当前用户信息与权限后再进入页面；侧边栏展示当前用户信息 |
| AC-16 | 刷新页面 | 重新拉取 `/auth/me`，权限上下文恢复；加载期间不闪现受保护内容 |
| AC-17 | 运营人员登录 | 菜单不显示用户管理/角色管理/权限管理及无权限业务模块；直接访问 `/system/users` 等显示 `/403` 无权限页；已授权业务模块可正常访问；工作台等仅 Mock 模块按 11.2 说明区分环境 |
| AC-18 | 仅拥有 `agent:list` 的用户进入 Agent 列表 | 可查看列表；不显示“新建/编辑/删除/启停/发布/回滚”等操作按钮 |
| AC-19 | 用户角色权限变更后刷新页面 | 菜单、路由权限与按钮显隐按新权限更新 |
| AC-20 | 接口返回业务码 403 | 页面提示“无权限执行该操作”；本地 token 保留，不跳转登录页 |
| AC-21 | 接口返回业务码 401（token 过期） | 清除本地登录态并跳转 `/login`；并发多个 401 不重复跳转 |
| AC-22 | 退出登录 | 清除本地登录态并跳转 `/login`；再次访问受保护页面被拦截 |
| AC-23 | Mock 模式启动前端 | 以 Mock 超管身份正常进入各页面，既有功能不受影响 |

> 验收环境说明：工作台、对话日志、数据统计、系统管理扩展四页当前仅有 Mock 模式可用（真实后端模式下无后端端点或前端 API 方法缺失，见 2.4 P-09）。因此 AC-17、AC-23 中这些页面的正常访问在 **Mock 模式** 下验收；真实后端模式验收范围为本期接入后端的认证、用户/角色/权限、业务模块与系统管理页（`/system/users`、`/system/roles`、`/system/permissions`）、`/403` 页及路由/菜单权限控制。

### 11.3 测试要求

1. **后端 pytest**：覆盖登录、`/auth/me`、公共白名单、401/403、超管放行、通配权限匹配、禁用用户、权限变更即时生效；至少对用户、角色、权限、Agent、模型、Prompt、知识库、工具各选取代表性接口验证。异步测试使用 `@pytest.mark.asyncio`。
2. **路由覆盖**：验证 72 个权限码接口均绑定 `require_permission`、2 个仅登录接口仅要求登录、4 项白名单不要求登录；无漏绑（漏绑定视为权限绕过）。
3. **前端**：`npm run build` 与 `npm run lint` 通过（注意：当前基线存在 2.4 P-14 所列 TS/ESLint 错误，实施本期前需先修复或在评审中明确处理口径；验收以修复后通过为准）；按 11.2 手工验收清单执行；Mock 与真实后端两种模式均验证（仅 Mock 模块的真实后端可用性见 11.2 说明）。
4. **回归**：以 `admin` 账号回归 V1 各模块主要功能，确保无破坏。
5. **数据初始化验证**：在全新数据库与已有 V1 数据两种场景分别验证 `init_data.py` 幂等性（AC-11、AC-12）；已有库需手动重新执行 `init_data.py`（见 12.5）。
6. **安全回归**：验证任何响应不包含 `hashed_password`；验证 `agent:*` 不匹配 `agentx:*`/`agent` 等边界；验证无角色/无权限用户默认拒绝。
7. **验证码错误码**：验证码不存在/过期/错误统一返回业务码 `10001`；`10002` 仅表示登录用户不存在（见 5.1、12.1）。

---

## 12. 实施范围与开发约束

### 12.1 后端涉及范围

| 文件/位置 | 变更内容 |
|-----------|---------|
| `src/core/deps.py` | 保留 `get_current_user`；新增权限校验依赖（如 `require_permission(code)`）与权限判定逻辑 |
| `src/core/permissions.py`（新增） | 权限码常量集中定义（46 个细粒度权限码） |
| `src/modules/auth/api.py`、`service.py`、`schema.py` | 新增 `GET /auth/me` 及响应 Schema；汇总角色与权限码 |
| `src/modules/*/api.py`（user、role、permission、provider、model、prompt、knowledge、tool、agent） | 为受保护接口绑定权限码依赖 |
| `src/modules/user/api.py` | `/users/me` 保持仅登录；其他接口补充权限码；注意现有 `get_current_user` 命名遮蔽问题（建议调整端点函数名避免歧义） |
| `init_data.py` | 补全权限定义、默认角色权限集合、幂等初始化逻辑、可选运营演示账号 |
| `src/utils/jwt_utils.py`、`src/core/config.py`、`.env.example` | 现状 `SECRET_KEY` 硬编码于 `jwt_utils.py`；本期安全要求新增 JWT 密钥配置项（如 `JWT_SECRET`）从环境变量读取，移除硬编码并补充 `.env.example` 示例 |
| `src/modules/captcha/service.py` | 验证码错误返回码由现状 `10002` 统一为 `10001`（与登录错误码 `10002` 冲突；见 5.1、8.3、11.3） |
| `bootstrap_db.py`、`start.bat`（可选） | 视升级方案在已有库启动流程中调用幂等 `init_data.py`（或由运维按 12.5 手动执行）；如改动 `start.bat` 必须保持 GBK + CRLF |
| 测试目录 `test/` | 新增鉴权相关测试用例 |
| 数据库 | 无表结构变更，无需 Alembic 迁移 |

### 12.2 前端涉及范围

| 文件/位置 | 变更内容 |
|-----------|---------|
| `app/src/services/auth.ts`、`api/auth.ts`、`mock/auth.ts` | 新增当前用户信息（`/auth/me`）接口及 Mock 实现；登出清理用户信息 |
| 新增认证上下文与权限工具（如 `contexts/AuthContext.tsx`、`hooks/usePermission.ts`、`components/Permission.tsx`） | 用户/权限状态管理、权限判断 Hook、按钮包装组件 |
| `app/src/services/api/client.ts` | 业务码 401/403 处理与错误对象增强 |
| `app/src/components/AuthGuard.tsx` | 扩展登录态校验、权限校验、加载态；新增页面权限映射 |
| `app/src/App.tsx` | 接入认证上下文提供者；新增 `/403` 路由；受保护路由声明所需权限 |
| `app/src/layouts/DashboardLayout.tsx` | 菜单按权限过滤；用户信息改为读取认证上下文 |
| `app/src/pages/Login.tsx` | 登录后拉取 `/auth/me` 再跳转；支持来源路径回跳 |
| 各业务页面（agent/model/prompt/knowledge/tool/system 的用户/角色/权限/供应商） | 操作按钮接入权限控制；处理 403 提示 |
| 新增 403 页面 | `app/src/pages/Forbidden.tsx`（或等价命名） |

### 12.3 开发约束

- 遵循 `CLAUDE.md` / `AGENTS.md` 既有约定：后端 PEP 8、类型提示、`ResponseSchema`、`BizException`、Service/Repository 分层；前端 TypeScript 严格模式、`strict`/`noUnusedLocals`/`noUnusedParameters`、服务单例、snake_case API 字段。
- 保持接口响应结构与前端 `apiClient` 自动解包 `data` 的约定一致。
- 不修改 V1 业务数据模型与既有业务规则。
- `start.bat` 如有改动必须保持 GBK + CRLF（本期预计无需改动）。
- 提交为单行中文摘要（如“知识库文件上传完成”、“rbac 模块基础功能完成”）；分支命名 `Feat_xxx`；PR 流程：Fork → 功能分支 → 提交 → 创建 PR；产物提交前需走项目审查流程（`/rongchuang-review-commit-push`）。
- 后端测试在 `test/`，异步测试使用 `@pytest.mark.asyncio`（无全局 pytest 配置文件）。

### 12.4 开发规范

#### 12.4.1 新增业务模块的标准步骤（后端）

1. 在 `src/modules/` 下创建模块目录；
2. 创建 `model.py`（继承 `BaseModel`）；
3. 创建 `schema.py`（Pydantic：`XxxCreate`、`XxxUpdate`、`XxxRead`）；
4. 创建 `repository.py`（继承 `BaseRepository[Model]`，定义 `SEARCH_FIELDS`）；
5. 创建 `service.py`（注入 Repository，实现业务逻辑）；
6. 创建 `api.py`（定义路由，通过 `Depends` 注入 Service，并按 6.8 规范绑定权限码依赖）；
7. 在 `src/main.py` 中注册路由：`app.include_router(router, prefix="/api/v1")`；
8. 在 `alembic/env.py` 中导入新模型；
9. 执行 `alembic revision --autogenerate -m "xxx"` + `alembic upgrade head`；
10. 在 `src/core/permissions.py` 登记权限码，更新本文档 6.2 / 6.8 / 6.9 / 附录 A 及 `init_data.py`。

#### 12.4.2 新增页面与服务接口的标准步骤（前端）

**新增页面**：

1. 在 `app/src/pages/<module>/` 下创建页面组件；
2. 在 `index.ts` 中导出；
3. 在 `App.tsx` 中添加路由（按 6.14 声明所需权限）；
4. 在 `DashboardLayout.tsx` 中添加导航菜单项（按 6.15 声明所需权限，如需要）；
5. 页面操作按钮按 6.16 接入 `Permission` / `usePermission`。

**新增服务接口**：

1. 在 `services/types/<module>.ts` 或 `services/api/<module>.ts` 中定义类型；
2. 在 `services/mock/<module>.ts` 中实现 Mock 版本；
3. 在 `services/api/<module>.ts` 中实现 API 版本；
4. 在 `services/<module>.ts` 中做 Mock/API 切换导出。

#### 12.4.3 命名与路径约定

- 页面组件：PascalCase（`AgentList.tsx`）；
- 服务文件：camelCase（`agent.ts`）；
- 类型文件：camelCase（`agent.ts`）；
- 路径别名：`@/` 映射到 `app/src/`；
- 后端文件：小写下划线（`jwt_utils.py`、`base_repository.py`）；模块目录小写（`knowledge`、`provider`）；
- API 字段：后端与前端 API 类型统一 snake_case（如 `call_count_7d`、`success_rate`、`page_size`）。

### 12.5 环境搭建与启动

**后端**：

```bash
# 1. 创建 Python 环境（可选；也可直接使用 start.bat，自动创建 .venv）
conda create -n chenguang python=3.13
conda activate chenguang

# 2. 安装依赖
pip install -r requirements.txt

# 3. 配置环境变量
cp .env.example .env
# 编辑 .env，填入数据库/Redis/MinIO 等连接信息（本地默认 SQLite + fakeredis，可直接运行）

# 4. 初始化/升级数据库（二选一，推荐方式 A）
# 方式 A（推荐，与 start.bat 一致）：统一由 bootstrap_db.py 处理建表、演示数据、迁移标记与损坏重建
python bootstrap_db.py

# 方式 B（全新本地 SQLite 库）：直接写入演示数据（init_data.py 会 create_all 建表）
# 注意：执行 init_data.py 后不要再直接执行 alembic upgrade head（表已存在会失败）；
#       如需让 Alembic 知晓当前版本，应执行 alembic stamp head
python init_data.py
alembic stamp head   # 可选：标记迁移版本为最新

# 5. 启动
uvicorn src.main:app --port 8080 --reload
```

> 已有 V1 数据库升级：`bootstrap_db.py` 在库已存在且含 `alembic_version` 时仅执行 `alembic upgrade head`，不会重新运行 `init_data.py`。已有库升级本期权限数据时，需额外执行 `python init_data.py`（改造后应幂等补齐 46 项细粒度权限、修正 `admin`/`operator` 默认角色权限并可选创建 `operator` 演示账号）；或在 `bootstrap_db.py` / `start.bat` 中增加对已有库调用幂等 `init_data.py` 的步骤（见 12.1）。

**前端**：

```bash
cd app
npm install
npm run dev    # 访问 http://localhost:5173（注意：当前 app/.env.local 已设 VITE_USE_MOCK=false，直接运行会连接真实后端；如需 Mock 模式请修改/移除该配置）

# 连接真实后端（Git Bash 写法；Windows CMD/PowerShell 推荐直接通过 app/.env.local 配置后执行 npm run dev）
VITE_USE_MOCK=false VITE_API_BASE=http://localhost:8080/api/v1 npm run dev
```

> Windows 提示：本仓库当前 `app/.env.local` 已配置 `VITE_USE_MOCK=false`、`VITE_API_BASE=http://localhost:8080/api/v1`，直接 `npm run dev` / `npm.cmd run dev` 即连接真实后端；切回 Mock 模式需将 `VITE_USE_MOCK` 改为非 `'false'` 的值或移除该项。推荐新手直接使用根目录 `start.bat` 一键启动。

**常用命令**：

| 任务 | 命令 |
|------|------|
| 一键启动（前后端 + 数据库） | `start.bat` |
| 后端开发服务器 | `uvicorn src.main:app --port 8080 --reload` |
| 前端开发服务器 | `cd app && npm run dev`（或 `npm.cmd run dev`） |
| 前端构建 | `cd app && npm run build` |
| 前端代码检查 | `cd app && npm run lint` |
| 运行后端测试 | `pytest` |
| 运行单个测试 | `pytest test/test_jwt.py::test_encode_jwt` |
| 生成数据库迁移 | `alembic revision --autogenerate -m "msg"` |
| 应用数据库迁移 | `alembic upgrade head` |
| 启动可选基础设施 | `docker compose -f docker/docker-compose.yaml up -d` |

**健康检查**：

- 后端：`GET http://localhost:8080/health`
- 前端：浏览器访问 `http://localhost:5173`

### 12.6 风险与待评审确认项

| 编号 | 事项 | 本版处理 | 影响 |
|------|------|---------|------|
| R-01 | 运营人员默认权限范围（业务模块全部权限，不含系统管理） | 按 6.10 默认设计 | 若需更细粒度，可在权限管理页调整角色权限 |
| R-02 | 无权限操作入口采用“隐藏”而非“禁用” | 按 6.16 默认隐藏 | 交互更简洁；变更需同步调整前端组件 |
| R-03 | `user:update` 权限为预留项，当前无对应接口 | 保留权限项 | 后续新增用户编辑接口时直接复用 |
| R-04 | 前端 Mock 模式权限策略（Mock 用户为超管） | 保持 Mock 易用性 | Mock 模式不验证细粒度权限，仅真实后端模式验收 |
| R-05 | 仅前端 Mock 的模块（对话日志、数据统计、系统管理扩展页）本期不做权限码 | 登录即可访问（Mock 模式下验收；真实后端模式现状见 R-11） | 后续后端实现这些模块时再补充权限码与前端控制（见 10.2） |
| R-06 | 业务模块现有接口字段/权限命名差异（如 `GET /roles/` 末尾斜杠） | 沿用现有路由定义，不调整路径 | 避免破坏兼容性 |
| R-07 | 权限变更与前端界面生效存在“刷新后生效”的时差 | 后端即时生效；前端下次加载 `/auth/me` 更新 | 可接受；如有需要后续增加主动刷新 |
| R-08 | 初始化权限清单变更与旧数据兼容（当前 `init_data.py` 仅 12 项权限且用户存在即跳过） | 按 6.10 改造为按权限码增量补齐、修正默认角色权限 | 需在全新库与已有库上分别验证幂等 |
| R-09 | 本地默认 SQLite/fakeredis 与生产 MySQL/Redis 的差异 | 本期沿用本地默认；接口与配置保持可切换 | 生产部署时需切换 `DATABASE_URL` 与缓存实现并做回归 |
| R-10 | 知识库检索测试/文档异步处理当前为预留/TODO | 本期不扩展其业务逻辑，仅追加权限绑定 | 后续 RAG 能力完善时另行排期 |
| R-11 | 仅前端 Mock 模块在真实后端模式下不可用（P-09）：工作台/对话日志/数据统计的 API 服务指向不存在端点，系统管理扩展页调用的 `apiSystemService` 方法缺失；当前 `app/.env.local` 为 `VITE_USE_MOCK=false` | 本期不补齐；这些页面在 Mock 模式下验收，真实后端模式验收范围见 11.2 说明 | 真实后端模式访问这些页面会失败；若需真实后端演示，应临时切回 Mock 模式或后续补齐 API 服务 |
| R-12 | JWT 密钥硬编码于 `src/utils/jwt_utils.py`（P-08） | 本期安全要求改为环境变量读取（6.6.4、12.1） | 涉及配置项新增与 `.env.example` 更新；实施后需回归登录/token 校验 |
| R-13 | Agent 配置结构前后端不一致（P-10）与创建页类型枚举不一致（P-13：默认 `conversational`、下拉含 `analytical`，基线枚举为 `conversation`/`analysis`） | 本期登记现状；回归时注意配置回填/保存是否丢失，后续统一契约 | 当前后端校验可能丢弃扁平配置；新建 Agent 类型值需与枚举对齐 |
| R-14 | Agent/Prompt 版本回滚参数不一致：前端发送 `{ version }`，后端要求 `{ version_id }`（P-11） | 本期登记现状；修复前端传参或调整后端契约后再验收回滚功能 | 当前回滚接口返回 422；版本回滚功能不可用 |
| R-15 | 业务错误码不统一：角色服务 `BizException` 位置参数传字符串，用户/权限/模型等错误码各自编号（P-12） | 本期登记现状；鉴权新增错误码（401/403）按本文档统一 | 前端按 `code` 处理错误时需兼容字符串 code；后续建议统一为数值业务码 |
| R-16 | 前端基线构建与检查未通过（P-14：TS 错误约 185 个、ESLint 74 errors / 24 warnings）；供应商 `model_count` 未计算恒为 0（P-15） | 本期登记为已知基线问题；实施 RBAC 前端前需先修复基线错误或由评审明确处理口径（11.3 门禁） | 未处理则 `npm run build`/`npm run lint` 无法通过，影响 11.3 验收；`model_count` 显示为 0 |

---

## 13. 交付物清单

| 交付物 | 路径 | 说明 |
|--------|------|------|
| 全量需求文档（本文档） | `docs/prd/PROJECT_SPEC_V3.md` | V3.0 全量整合版 PRD |
| 历史基线文档 | `docs/PROJECT_SPEC_V1.md`、`docs/prd/PROJECT_SPEC_V2.md` | 保留为历史基线，不再作为当前需求依据 |
| 后端实现与测试 | `src/`、`test/`、`init_data.py` | 按第 5～9、11、12 章实现 |
| 前端实现 | `app/src/` | 按第 4、6、11、12 章实现 |
| 设计计划书 | `docs/design/plans/*-plan.md` | 各模块详细设计与实施计划（见附录 B） |
| 评审记录 | 本文档附录 E | 自审 + 人工评审 |

---

## 附录 A：权限码速查表

| 模块 | 权限码列表 |
|------|-----------|
| 用户 | `user:list`、`user:create`、`user:update`（预留）、`user:delete`、`user:assign` |
| 角色 | `role:list`、`role:create`、`role:update`、`role:delete`、`role:assign` |
| 权限 | `permission:list`、`permission:create`、`permission:update`、`permission:delete` |
| 供应商 | `provider:list`、`provider:create`、`provider:update`、`provider:delete`、`provider:test` |
| 模型 | `model:list`、`model:create`、`model:update`、`model:delete` |
| Prompt | `prompt:list`、`prompt:create`、`prompt:update`、`prompt:delete`、`prompt:publish` |
| 知识库 | `knowledge:list`、`knowledge:create`、`knowledge:update`、`knowledge:delete`、`knowledge:document`、`knowledge:segment`、`knowledge:test` |
| 工具 | `tool:list`、`tool:create`、`tool:update`、`tool:delete`、`tool:operate`、`tool:test` |
| Agent | `agent:list`、`agent:create`、`agent:update`、`agent:delete`、`agent:operate` |

通配规则：`模块:*` 匹配该模块全部权限码；超级管理员由 `is_superuser` 标识，固定返回 `permissions: ["*"]`。

**默认角色速查**：

| 角色 | 编码 | 权限 |
|------|------|------|
| 管理员 | `admin` | 附录 A 全部细粒度权限码 |
| 运营人员 | `operator` | `provider`、`model`、`prompt`、`knowledge`、`tool`、`agent` 模块全部细粒度权限码 |

**公共白名单与仅登录接口速查**：

| 类型 | 接口 |
|------|------|
| 白名单（无需登录） | `GET /health`、`GET /api/v1/captcha`、`POST /api/v1/captcha`、`POST /api/v1/auth/login` |
| 仅登录 | `GET /api/v1/users/me`、`GET /api/v1/auth/me` |
| 其余 `/api/v1/**` | 登录 + 对应权限码 |

---

## 附录 B：设计文档索引

**前端设计文档（`app/docs/`）**：

| 文件 | 内容 |
|------|------|
| `00-架构总览.md` | 系统架构、路由、技术栈、数据服务层设计、开发约定 |
| `01-工作台.md` | Dashboard 数据大盘设计 |
| `02-Agent管理.md` | Agent 全生命周期管理设计 |
| `03-模型管理.md` | 模型和供应商管理设计 |
| `04-Prompt管理.md` | Prompt 工程化管理设计 |
| `05-知识库管理.md` | RAG 知识库全流程设计 |
| `06-工具管理.md` | 工具注册和编排设计 |
| `07-对话日志.md` | 对话记录和链路追踪设计 |
| `08-数据统计.md` | 用量、费用、效果评估设计 |
| `09-系统管理.md` | 用户、角色、安全、审计设计 |
| `10-API接口规范.md` | 完整接口定义、Mock 层设计、切换方案 |
| `app/docs/知识库文档管理使用指南.md` | 知识库文档上传、MinIO 存储与管理使用说明（原 V1 提及的《知识库后端开发流程.md》未在当前仓库中，可参考本文件与 5.8） |

**设计计划书（`docs/design/plans/`）**：

| 文件 | 内容 |
|------|------|
| `总体架构-plan.md` | 平台总体架构与实施计划 |
| `认证模块-plan.md` | 认证与验证码模块计划 |
| `授权模块-plan.md` | 后端统一鉴权机制计划 |
| `用户模块-plan.md`、`角色模块-plan.md`、`权限模块-plan.md` | RBAC 管理模块计划 |
| `模型供应商模块-plan.md`、`模型模块-plan.md`、`Prompt模块-plan.md`、`知识库模块-plan.md`、`工具模块-plan.md`、`Agent模块-plan.md` | 业务模块计划 |
| `前端权限控制模块-plan.md` | 前端认证上下文、路由/菜单/按钮权限控制计划 |
| `工作台模块-plan.md`、`对话日志模块-plan.md`、`数据统计模块-plan.md`、`系统管理扩展模块-plan.md` | 其他页面模块计划 |

**UI 设计文档**：

| 文件 | 内容 |
|------|------|
| `docs/design/ui/ChenguangAgentDesign.md` | UI 设计说明 |
| `docs/ui/*.html` | 页面静态原型（dashboard、agents、models、prompts、kb、tools、conversations、analytics、system） |

**其他参考**：

- `docs/PROJECT_SPEC_V1.md`（V1 项目说明书）
- `docs/prd/PROJECT_SPEC_V2.md`（V2 RBAC 增量 PRD）
- `CLAUDE.md` / `AGENTS.md`（开发规范与命令）
- `docs/openapi.json`、`docs/全模块更新后crud.json`（接口与数据参考）

---

## 附录 C：前端路由全表

| 路由 | 页面组件 | 所属模块 | 所需权限（见 6.14） |
|------|---------|---------|---------------------|
| `/login` | `Login` | 认证 | 无需登录（独立页面） |
| `/` | `Dashboard` | 工作台 | 仅登录 |
| `/profile` | `Profile` | 个人资料 | 仅登录 |
| `/settings` | `Settings` | 个人设置 | 仅登录 |
| `/agents` | `AgentList` | Agent 管理 | `agent:list` |
| `/agents/create` | `AgentCreate` | Agent 管理 | `agent:create` |
| `/agents/:id` | `AgentDetail` | Agent 管理 | `agent:list` |
| `/agents/:id/edit` | `AgentCreate`（复用） | Agent 管理 | `agent:update` |
| `/agents/:id/test` | `AgentTest` | Agent 管理 | `agent:list` |
| `/agents/:id/versions` | `AgentVersions` | Agent 管理 | `agent:list` |
| `/agents/:id/monitor` | `AgentMonitor` | Agent 管理 | `agent:list` |
| `/models` | `ModelList` | 模型管理 | `model:list` |
| `/models/create` | `ModelCreate` | 模型管理 | `model:create` |
| `/models/:id/edit` | `ModelCreate`（复用） | 模型管理 | `model:update` |
| `/models/:id/test` | `ModelTest` | 模型管理 | `model:list` |
| `/models/providers` | `ModelProviders` | 模型供应商 | `provider:list` |
| `/prompts` | `PromptList` | Prompt 管理 | `prompt:list` |
| `/prompts/create` | `PromptCreate` | Prompt 管理 | `prompt:create` |
| `/prompts/:id/edit` | `PromptCreate`（复用） | Prompt 管理 | `prompt:update` |
| `/prompts/:id/versions` | `PromptVersions` | Prompt 管理 | `prompt:list` |
| `/knowledge` | `KnowledgeList` | 知识库 | `knowledge:list` |
| `/knowledge/create` | `KnowledgeCreate` | 知识库 | `knowledge:create` |
| `/knowledge/:id` | `KnowledgeDetail` | 知识库 | `knowledge:list` |
| `/knowledge/:id/documents` | `KnowledgeDocuments` | 知识库 | `knowledge:list` |
| `/knowledge/:id/segments` | `KnowledgeSegments` | 知识库 | `knowledge:list` |
| `/knowledge/:id/test` | `KnowledgeTest` | 知识库 | `knowledge:list` |
| `/tools` | `ToolList` | 工具管理 | `tool:list` |
| `/tools/create` | `ToolCreate` | 工具管理 | `tool:create` |
| `/tools/:id` | `ToolDetail` | 工具管理 | `tool:list` |
| `/conversations` | `ConversationList` | 对话日志 | 仅登录 |
| `/conversations/:id` | `ConversationDetail` | 对话日志 | 仅登录 |
| `/analytics` | `AnalyticsUsage` | 数据统计 | 仅登录 |
| `/analytics/costs` | `AnalyticsCosts` | 数据统计 | 仅登录 |
| `/analytics/evaluation` | `AnalyticsEvaluation` | 数据统计 | 仅登录 |
| `/system/users` | `SystemUsers` | 系统管理 | `user:list` |
| `/system/roles` | `SystemRoles` | 系统管理 | `role:list` |
| `/system/permissions` | `SystemPermissions` | 系统管理 | `permission:list` |
| `/system/api-keys` | `SystemApiKeys` | 系统管理扩展 | 仅登录 |
| `/system/audit` | `SystemAudit` | 系统管理扩展 | 仅登录 |
| `/system/alerts` | `SystemAlerts` | 系统管理扩展 | 仅登录 |
| `/system/settings` | `SystemSettings` | 系统管理扩展 | 仅登录 |
| `/403` | `Forbidden`（本期新增） | 权限 | 仅登录 |
| `*` | 占位提示页 | — | 登录后可达 |

---

## 附录 D：环境变量配置参考

**后端 `.env`**（示例，以 `.env.example` 为准）：

| 变量 | 示例值 | 说明 |
|------|--------|------|
| `APP_NAME` | `辰光Agent` | 应用名称 |
| `APP_ENV` | `dev` | 运行环境 |
| `APP_DEBUG` | `true` | 调试模式 |
| `DB_HOST` / `DB_PORT` | `127.0.0.1` / `3306` | 数据库地址与端口（Docker MySQL） |
| `DB_USER` / `DB_PASSWORD` / `DB_NAME` | `root` / `123456` / `chenguang` | 数据库账号与库名 |
| `REDIS_HOST` / `REDIS_PORT` | `localhost` / `6379` | Redis 地址与端口 |
| `REDIS_PASSWORD` / `REDIS_DB` | `123456` / `0` | Redis 密码与库号 |
| `MINIO_ENDPOINT` | `localhost:9000` | MinIO 端点 |
| `MINIO_ACCESS_KEY` / `MINIO_SECRET_KEY` | `minioadmin` / `minioadmin` | MinIO 凭证 |
| `MINIO_BUCKET` | `knowledge-docs` | 知识库文档桶 |
| `MINIO_SECURE` | `false` | 是否使用 HTTPS |
| `LOG_LEVEL` / `LOG_DIR` | `DEBUG` / `logs` | 日志级别与目录 |
| `JWT_SECRET`（本期新增，名称以实现为准） | — | 现状未配置：`SECRET_KEY` 硬编码于 `src/utils/jwt_utils.py`；本期安全要求改为从环境变量读取并移除硬编码（见 6.6.4、12.1） |

**前端环境变量**：

| 变量 | 说明 |
|------|------|
| `VITE_USE_MOCK` | 仅当显式为 `'false'` 时关闭 Mock，连接真实后端 |
| `VITE_API_BASE` | 后端 API 基础地址，建议配置 `http://localhost:8080/api/v1`（代码默认 `http://localhost:8080/api`，缺少 `/v1`，见 4.3.1） |

---

## 附录 E：评审记录

### E.1 V2 自审记录（来源：V2 文档附录 C）

> 本节为 V2 文档附录 C 原文摘录，表中章节编号均指 **V2 文档章节**（不是 V3 章节）；对应到本文档（V3）的章节为：V2 第 5 章 → V3 6.6，V2 第 6 章 → V3 6.7～6.10，V2 第 7 章 → V3 6.11～6.16，V2 4.4 → V3 6.4，V2 6.2 → V3 6.8，V2 第 12 章 → V3 12.6（V3 已扩展为 R-01～R-16）。

| 检查项 | 结论 | 说明（括号内为 V2 原编号） |
|--------|------|------|
| 需求范围是否明确（含非目标） | 通过 | V2 第 3 章明确 V2 范围、非目标与模块边界 |
| 是否覆盖认证与授权两个用例 | 通过 | 认证补齐见 V2 第 5 章；接口级授权见 V2 第 6 章；前端权限控制见 V2 第 7 章 |
| 是否与现有代码基线一致 | 通过 | 权限码与路由逐一对照 `src/modules/*/api.py` 现有 76 个路由整理 |
| 权限清单与接口映射是否无遗漏 | 通过 | V2 6.2 覆盖全部受保护接口；白名单见 V2 4.4 |
| 验收标准是否可测试 | 通过 | V2 第 10 章逐条给出可验证步骤与预期结果 |
| 是否保持向后兼容 | 通过 | 不修改表结构、不改变既有接口请求/成功响应结构、保留 V1 功能 |
| 智能助手边界是否清晰 | 通过 | V2 第 9 章仅作 V3 规划占位，不纳入 V2 交付 |
| 风险与待确认项是否列出 | 通过 | V2 第 12 章列出 7 项默认决策供评审确认（V3 12.6 已扩展为 R-01～R-16） |

自审结论：**通过，提交人工评审。**

自审发现并已修正的事项（V2）：

1. 移除 `/auth/me` 响应中现有 User 表不存在的 `nickname` 字段，避免实现歧义。
2. 统一“模型管理”菜单权限判定为 `model:list`，消除 `model:list` / `provider:list` 二选一的模糊表述；供应商页由路由守卫按 `provider:list` 校验。
3. 明确新库初始化不创建通配权限记录、既有通配记录保留生效；细化 `operator` 默认角色授予的权限范围。
4. 补充跨模块权限依赖说明（分配角色、Agent 创建页等关联数据加载所需 `list` 权限）。
5. 明确“新建权限记录不会自动保护接口，接口权限码必须由代码绑定”。
6. 逐项核对接口映射：现有 76 个路由 = 3 个白名单（登录、验证码获取/校验）+ 73 个受保护路由，加新增 `/auth/me` 共 74 个受保护接口，均已在 6.2 列出；另 `/health` 为白名单。

### E.2 V3 整合自审（V3.0 新增）

| 检查项 | 结论 | 说明 |
|--------|------|------|
| V1 与 V2 内容是否全部纳入 | 通过 | 通过 1.2 映射表核对 V1 全部章节与 V2 全部章节均可在 V3 对应章节找到 |
| 现状描述是否一致 | 通过（差异已登记） | 以 V2（2026-12-17）基线覆盖 V1 滞后状态；已逐项核对当前代码（76 路由、仅 2 处 `get_current_user`、无 `require_permission`、`init_data.py` 当前 12 项权限、JWT 密钥硬编码、Mock 模块 API 缺口、Agent 配置/回滚参数差异、前端基线构建/检查失败、`model_count` 未计算等），差异已补充至 2.4（P-08～P-15）与 12.6（R-11～R-16） |
| 重复内容是否去重 | 通过 | 术语、响应格式、错误码、权限说明统一在对应章节维护，其余引用章节号 |
| 版本命名是否冲突 | 通过 | 1.2 与 10.1 明确区分“文档版本 V3.0”与“V2 文档所称平台后续版本 V3（智能助手）” |
| 业务模块需求是否覆盖全量页面与接口 | 通过 | 第 5 章覆盖 11 个后端模块 + 4 类前端 Mock 页面；6.8 覆盖 72 个权限码接口 + 2 个仅登录接口 |
| 数据模型是否与代码一致 | 通过 | 第 7 章核对 `src/modules/*/model.py` 全部 15 张表及关键字段 |
| 验收标准是否可测试 | 通过 | 第 11 章保留 AC-01～AC-23 并补充路由覆盖、安全回归与幂等验证要求 |
| 风险项是否保留并补充 | 通过 | 保留 R-01～R-07，新增 R-08～R-16（初始化改造、环境差异、知识库 TODO、Mock 模块缺口、JWT 密钥、Agent 配置/枚举、回滚参数、错误码统一、基线构建/检查失败与 model_count） |

自审结论：**通过，提交人工评审。**

### E.3 人工评审

| 评审人 | 日期 | 结论（通过 / 需修改） | 意见 |
|--------|------|----------------------|------|
| （待填写） | （待填写） | （待填写） | （待填写） |

---

## 附录 F：V1 历史变更记录（摘录）

> 以下内容摘自 `docs/PROJECT_SPEC_V1.md` 第 12 章，用于保留平台历史演进记录；当前需求以本文档正文为准。

### F.1 2026-03-19 — 前端对接真实后端（认证 + 系统管理）

> 历史记录：下述命令中的 `VITE_API_BASE=http://localhost:8080/api` 为当时取值；当前基线建议配置为 `http://localhost:8080/api/v1`（见 4.3.1）。

**涉及文件**：

| 文件 | 变更内容 |
|------|---------|
| `app/src/services/api/client.ts` | 重写：自动注入 JWT token、401 自动跳转登录、业务错误码处理 |
| `app/src/services/api/auth.ts` | 新增：对接 `/api/v1/captcha`、`/api/v1/auth/login` |
| `app/src/services/mock/auth.ts` | 新增：Mock 认证服务（前端自生成验证码） |
| `app/src/services/auth.ts` | 新增：Mock/API 切换入口 |
| `app/src/services/api/system.ts` | 重写：对接真实后端用户/角色/权限 CRUD 接口 |
| `app/src/services/system.ts` | 更新：导出真实后端类型 |
| `app/src/components/AuthGuard.tsx` | 新增：路由守卫，未登录跳转 `/login` |
| `app/src/App.tsx` | 更新：所有受保护路由包裹 `AuthGuard` |
| `app/src/pages/Login.tsx` | 重写：对接真实验证码图片 + 登录接口，Mock 模式兼容 |
| `app/src/pages/system/Users.tsx` | 重写：支持真实后端分页搜索、创建用户、分配角色 |
| `app/src/pages/system/Roles.tsx` | 重写：支持真实后端 CRUD、分配权限 |
| `app/src/layouts/DashboardLayout.tsx` | 更新：退出登录调用 `authService.logout()` |

**接口对应关系**：

| 功能 | 前端调用 | 后端接口 |
|------|---------|---------|
| 获取验证码 | `authService.getCaptcha()` | `GET /api/v1/captcha` |
| 用户登录 | `authService.login(...)` | `POST /api/v1/auth/login` |
| 用户列表（分页） | `apiSystemService.getUsers(...)` | `GET /api/v1/users/search` |
| 创建用户 | `apiSystemService.createUser(...)` | `POST /api/v1/users` |
| 删除用户 | `apiSystemService.deleteUser(id)` | `DELETE /api/v1/users/{id}` |
| 分配用户角色 | `apiSystemService.assignUserRoles(...)` | `PUT /api/v1/users/{id}/roles` |
| 角色列表 | `apiSystemService.getRoles()` | `GET /api/v1/roles/` |
| 创建角色 | `apiSystemService.createRole(...)` | `POST /api/v1/roles` |
| 更新角色 | `apiSystemService.updateRole(...)` | `PUT /api/v1/roles/{id}` |
| 删除角色 | `apiSystemService.deleteRole(id)` | `DELETE /api/v1/roles/{id}` |
| 分配角色权限 | `apiSystemService.assignRolePermissions(...)` | `PUT /api/v1/roles/{id}/permissions` |
| 权限列表 | `apiSystemService.getPermissions()` | `GET /api/v1/permissions/` |
| 创建权限 | `apiSystemService.createPermission(...)` | `POST /api/v1/permissions` |
| 更新权限 | `apiSystemService.updatePermission(...)` | `PUT /api/v1/permissions/{id}` |
| 删除权限 | `apiSystemService.deletePermission(id)` | `DELETE /api/v1/permissions/{id}` |

**切换到真实后端**：

```bash
cd app
VITE_USE_MOCK=false VITE_API_BASE=http://localhost:8080/api npm run dev
```

### F.2 2026-03-20 — 业务模块页面全面对接新 API 类型

**涉及文件**：

| 文件 | 变更内容 |
|------|---------|
| `app/src/pages/agent/Create.tsx` | 重写：支持创建/编辑模式，使用 snake_case 字段（`model_id`, `config.system_prompt` 等），加载已有 Agent 数据回填 |
| `app/src/pages/agent/Detail.tsx` | 重写：使用 `AgentRead` 类型，展示 `call_count_7d`/`success_rate`，内嵌版本历史列表 |
| `app/src/pages/agent/Versions.tsx` | 重写：调用真实 `getAgentVersions` + `rollbackAgent` API，支持回滚操作 |
| `app/src/pages/prompt/Create.tsx` | 重写：支持创建/编辑/发布，使用 `PromptVariableSchema` 类型，变量管理 + 预览 |
| `app/src/pages/prompt/Versions.tsx` | 重写：调用真实 `getPromptVersions` + `rollbackPrompt` API，点击版本查看内容 |
| `app/src/pages/knowledge/Create.tsx` | 重写：调用真实 `createKnowledgeBase` API，创建后跳转详情页 |
| `app/src/pages/tool/Create.tsx` | 重写：调用真实 `createTool` API，自动生成 `function_definition` |
| `app/src/pages/tool/Detail.tsx` | 重写：使用 `ToolRead` 类型，展示统计数据，支持 JSON 参数测试工具 |

**关键变化**：

- 所有页面不再引用旧 `@/services/types/` 目录下的类型，改用各模块 API 服务导出的类型（注：本文档 7.4 中旧类型目录仅保留兼容说明）；
- 字段名全部改为 snake_case（`model_id`, `call_count_7d`, `success_rate`, `avg_latency` 等）；
- 版本管理页面（Agent/Prompt）均支持真实回滚操作；
- Tool Detail 支持 JSON 格式参数输入并调用 `testTool` API。

### F.3 2026-03-19（二）— 用户/角色/权限分页 + 权限管理完整页面

**变更内容**：

| 文件 | 变更内容 |
|------|---------|
| `app/src/components/Pagination.tsx` | 新增：通用分页组件，支持省略号、页码跳转 |
| `app/src/pages/system/Users.tsx` | 重写：加入分页（PAGE_SIZE=10），搜索时自动重置页码 |
| `app/src/pages/system/Roles.tsx` | 重写：加入分页，支持关键词搜索，编辑/删除/分配权限 |
| `app/src/pages/system/Permissions.tsx` | 新增：权限完整 CRUD 页面，含分页、模块分类标签、创建/编辑/删除弹窗 |
| `app/src/pages/system/index.ts` | 更新：导出 `SystemPermissions` |
| `app/src/App.tsx` | 更新：注册 `/system/permissions` 路由 |
| `app/src/layouts/DashboardLayout.tsx` | 更新：侧边栏加入「权限管理」菜单项 |
| `app/src/services/mock/system.ts` | 更新：新增 `getRolesPaged`、`getPermissionsPaged`、`createPermission`、`updatePermission`、`deletePermission` |
| `app/src/services/mock/data/system.ts` | 更新：新增 25 条 `mockPermissions` 数据 |

**分页组件使用方式**：

```tsx
import Pagination from '@/components/Pagination'

<Pagination page={page} total={total} pageSize={10} onChange={setPage} />
```

**权限页面功能**：

- 列表展示：ID、模块标签（颜色区分）、权限编码（code 格式）、名称、描述；
- 搜索：按编码/名称关键词过滤，搜索时自动回到第 1 页；
- 创建：填写编码（格式建议 `模块:操作`）、名称、描述；
- 编辑：可修改名称和描述（编码不可改）；
- 删除：二次确认，提示影响范围；
- 统计卡片：总权限数 + 当前页前 3 个模块的权限数。

### F.4 2026-03-20（二）— 知识库管理完整功能（MinIO + 配置 + 分段预览）

**涉及文件**：

| 文件 | 变更内容 |
|------|---------|
| `app/src/services/api/knowledge.ts` | 扩展类型：`KnowledgeBaseRead` 新增分段策略/检索策略字段；`DocumentRead` 新增 `minio_path`；新增 `KnowledgeBaseConfig`、`RetrievalTestResult` 类型；新增 `updateKnowledgeBaseConfig`、`retryDocument`、`getDocumentSegments`、`testRetrieval` 接口 |
| `app/src/services/mock/knowledge.ts` | 对应补充所有新接口的 Mock 实现 |
| `app/src/services/knowledge.ts` | 重新导出新类型和方法 |
| `app/src/pages/knowledge/Create.tsx` | 重写：左右两栏，左=基本信息+Embedding，右=分段策略+检索策略 |
| `app/src/pages/knowledge/Detail.tsx` | 重写：文档管理 Tab（表格+分页+Sheet 分段预览）、概览 Tab、配置 Tab（可编辑） |
| `app/src/pages/knowledge/Documents.tsx` | 重写：文档列表分页，“查看分段”打开 Sheet 抽屉，支持重试失败文档 |
| `app/src/pages/knowledge/Segments.tsx` | 重写：新增文档下拉过滤，支持 `document_id` 参数 |
| `app/src/pages/knowledge/Test.tsx` | 重写：左右两栏，调用真实 `testRetrieval` API |
| `app/docs/知识库后端开发流程.md` | 新增：后端完整开发流程文档（MinIO、异步分段处理、pgvector）（历史记录；该文档未在当前仓库中，可参考 `app/docs/知识库文档管理使用指南.md`） |

**新增 API 接口**：

| 接口 | 说明 |
|------|------|
| `PUT /knowledge-bases/{id}/config` | 更新分段策略/检索策略配置 |
| `POST /knowledge-bases/{kb_id}/documents/{doc_id}/retry` | 重试失败文档 |
| `GET /knowledge-bases/{kb_id}/documents/{doc_id}/segments` | 按文档查询分段 |
| `GET /knowledge-bases/{kb_id}/segments?document_id=` | 按文档过滤分段 |
| `POST /knowledge-bases/{kb_id}/retrieval-test` | 检索测试 |
