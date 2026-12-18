# 辰光 Agent 平台数据库设计报告

> 版本：V1.0  
> 日期：2026-12-18  
> 生产目标：MySQL 8.4 + Redis  
> 本地开发：SQLite 3 + fakeredis  
> 设计依据：[PROJECT_SPEC_V3](../../prd/PROJECT_SPEC_V3.md)、[模块计划书](../plans/)、实际 SQLAlchemy ORM 与初始化代码

## 1. 交付范围与结论

本次覆盖后端已经实现的 11 个模块，共 **15 张关系表、11 个外键约束、51 项权限码**。Conversations 与 Analytics 尚无对应后端持久化实现，不虚构表结构，待需求与 ORM 落地后另行设计。

| 产物 | 文件 | 状态 |
|---|---|---|
| MySQL 8.4 全新建库建表脚本 | [script.sql](script.sql) | 已完成；未在真实 MySQL 实例执行 |
| SQLite 3 开发建表脚本 | [script_sqlite.sql](script_sqlite.sql) | 已完成并实跑通过 |
| MySQL / SQLite 通用幂等初始化数据 | [init_data.sql](init_data.sql) | 已完成；SQLite 连续执行两次通过 |
| 生产必需 RBAC 种子（不含演示用户） | [init_rbac.sql](init_rbac.sql) | 已完成；SQLite 实跑通过 |
| 概念数据模型 | [conceptual-er.html](conceptual-er.html) | 自动结构、几何检查通过 |
| 物理模型：RBAC | [physical-rbac.html](physical-rbac.html) | 自动结构、几何检查通过 |
| 物理模型：模型与 Agent | [physical-model-agent.html](physical-model-agent.html) | 自动结构、几何检查通过 |
| 物理模型：内容与知识库 | [physical-content-knowledge.html](physical-content-knowledge.html) | 自动结构、几何检查通过 |
| 高清 PNG | `conceptual-er.png`、三个对应物理图 PNG | **未生成：环境没有 Playwright 与兼容浏览器** |

PNG 导出严格遵循 diagram-design 技能的运行时约束，不自动安装依赖。当前状态为：**automated checks passed; not visually reviewed**。HTML 页面已水平居中，宽图在局部容器内横向滚动；环境 provision 后应使用技能自带 `export_png.py` 按 2 倍尺度导出，再进行视觉复检。

### 1.1 技术选型

| 存储 | 选型 | 用途与边界 |
|---|---|---|
| 关系数据库 | **MySQL 8.4 / InnoDB** | 生产事务数据、RBAC、模型目录、版本快照、知识库元数据与分段 |
| 开发数据库 | **SQLite 3** | 免 Docker 本地开发；表名、字段名和关系语义与 MySQL 对齐 |
| NoSQL | **Redis** | 当前仅承载有 TTL 的图形验证码；不是业务事实数据源 |
| 开发缓存 | **fakeredis** | 进程内模拟 Redis 接口，不持久化、不跨进程共享 |
| 对象存储 | **MinIO** | 知识库原始文件；关系库只保存对象键和文档元数据 |

MySQL 数据库名为 `chenguang`，字符集为 `utf8mb4`，排序规则为 `utf8mb4_unicode_ci`。所有业务表使用 InnoDB，以支持事务和外键。

## 2. 概念设计模型

<div align="center">
  <a href="conceptual-er.html"><strong>打开概念设计模型（A3 横向 HTML / SVG）</strong></a>
</div>

概念图包含 13 个领域实体。`User ↔ Role ↔ Permission` 是两个多对多关系，概念层不展开关联实体；物理层由 `user_roles`、`role_permissions` 实现，因此总计 15 张表。

关键建模决策：

1. **RBAC 是授权主线**：用户不直接绑定权限，权限通过角色聚合，便于审计和批量调整。
2. **模型供应商与模型分离**：供应商保存连接信息和密钥密文，模型保存业务标识、能力、价格和默认标记。
3. **Prompt 与 Agent 都保留版本快照**：主表表示当前状态，版本表保存不可变发布快照及操作者信息。
4. **知识库是文档与分段的聚合根**：文档保存 MinIO 对象键，分段保存可检索正文及统计值。
5. **Agent 只有 `model_id` 是真实外键**：`config` 中的 Prompt、RAG、工具引用是 JSON 逻辑引用，概念图使用虚线，物理图不伪装成 FK。
6. **操作者字段是用户名快照**：`created_by`、`published_by`、`uploaded_by` 不关联 `users.id`，避免用户名变化或用户删除破坏历史语义；也因此不能依赖它们做数据库级权限控制。

概念图使用实体名（如 `ModelProvider`、`LLMModel`），物理图与 DDL 使用表名（`model_providers`、`models`）；两者语义一一对应。

## 3. 物理设计模型

受单图密度约束，物理模型按子域拆为三张，每图不超过 5 张表、每表最多 8 个展示行。`+ N more columns` 明确表示省略字段，完整定义以本报告和 DDL 为准。

<div align="center">
  <p><a href="physical-rbac.html"><strong>物理模型 1：RBAC 权限子域</strong></a></p>
  <p><a href="physical-model-agent.html"><strong>物理模型 2：模型目录与 Agent 编排</strong></a></p>
  <p><a href="physical-content-knowledge.html"><strong>物理模型 3：内容版本与知识库</strong></a></p>
</div>

物理图锚定到具体字段行，展示 MySQL 类型、PK/FK/UQ 和删除动作。SQLite 对应类型见第 8 节。

## 4. 通用设计规范

- 除两个关联表外，所有主表都具有 `id`、`created_at`、`updated_at`。
- MySQL 主键为 `BIGINT AUTO_INCREMENT`；SQLite 主键为 `INTEGER PRIMARY KEY AUTOINCREMENT`。
- MySQL 时间戳默认 `CURRENT_TIMESTAMP`，`updated_at` 带 `ON UPDATE CURRENT_TIMESTAMP`。
- SQLite 的 `updated_at` 由 SQLAlchemy `onupdate=func.now()` 维护；绕过 ORM 的直接 SQL 更新必须显式赋值。
- 时间字段不带时区，应用必须统一采用 UTC，禁止混用服务器本地时间。
- JSON 字段允许 `NULL`；调用方必须区分“未配置”与空对象/空数组。
- 状态、类型目前使用 `VARCHAR`，保留扩展性；合法值由 Service/Pydantic 校验，DDL 的 CHECK 主要强化数值范围。
- 逻辑删除尚未引入；当前删除是物理删除，必须结合第 6 节的级联规则审查。

字段约束缩写：**PK** 主键，**FK** 外键，**UQ** 唯一，**NN** 非空，**NULL** 可空。

## 5. 完整字段字典

### 5.1 RBAC

#### `users` — 用户表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 用户 ID |
| `username` | VARCHAR(50) | NN, UQ | 登录用户名 |
| `email` | VARCHAR(100) | NN, UQ | 邮箱 |
| `hashed_password` | VARCHAR(255) | NN | bcrypt 哈希，禁止明文 |
| `is_active` | BOOLEAN | NN, DEFAULT TRUE | 是否启用 |
| `is_superuser` | BOOLEAN | NN, DEFAULT FALSE | 超管标记；仍需与角色授权策略保持一致 |
| `last_login` | DATETIME | NULL | 最后登录时间 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `roles` — 角色表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 角色 ID |
| `code` | VARCHAR(100) | NN, UQ | 稳定角色编码，如 `admin` |
| `name` | VARCHAR(100) | NN | 显示名称 |
| `description` | VARCHAR(200) | NULL | 描述 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `permissions` — 权限表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 权限 ID |
| `code` | VARCHAR(100) | NN, UQ | 权限码，格式 `module:action` |
| `name` | VARCHAR(100) | NN | 权限名称 |
| `description` | VARCHAR(200) | NULL | 权限说明 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `user_roles` — 用户角色关联表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `user_id` | BIGINT | PK 的一部分, FK → `users.id` | 用户 ID，删除用户时 CASCADE |
| `role_id` | BIGINT | PK 的一部分, FK → `roles.id` | 角色 ID，删除角色时 CASCADE |

复合主键 `(user_id, role_id)` 同时防止重复绑定。该表没有独立 `id` 和时间戳。

#### `role_permissions` — 角色权限关联表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `role_id` | BIGINT | PK 的一部分, FK → `roles.id` | 角色 ID，删除角色时 CASCADE |
| `permission_id` | BIGINT | PK 的一部分, FK → `permissions.id` | 权限 ID，删除权限时 CASCADE |

复合主键 `(role_id, permission_id)` 防止重复授权。该表没有独立 `id` 和时间戳。

### 5.2 模型目录

#### `model_providers` — 模型供应商表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 供应商 ID |
| `name` | VARCHAR(100) | NN, UQ | 供应商名称；唯一约束是本次 DDL 强化项 |
| `type` | VARCHAR(50) | NN | `openai/anthropic/aliyun/azure/local/custom` |
| `status` | VARCHAR(50) | NN, DEFAULT `disconnected` | `connected/disconnected/error` |
| `endpoint` | VARCHAR(500) | NN | API 端点 |
| `api_key` | TEXT | NULL | 目标为应用层加密后落库；当前未实现，生产禁止写入真实明文 |
| `description` | VARCHAR(500) | NULL | 描述 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `models` — 大语言模型表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 模型记录 ID |
| `name` | VARCHAR(100) | NN | 显示名称 |
| `model_id` | VARCHAR(100) | NN, UQ | 上游模型业务标识，如 `gpt-4o` |
| `provider_id` | BIGINT | NN, FK → `model_providers.id` | 删除供应商时 CASCADE |
| `capabilities` | VARCHAR(500) | NULL | 逗号分隔能力标签 |
| `context_length` | INT | NN, DEFAULT 4096, CHECK > 0 | 上下文窗口 |
| `status` | VARCHAR(50) | NN, DEFAULT `available` | `available/unavailable/rate_limited` |
| `input_price` | DECIMAL(10,6) | NN, DEFAULT 0, CHECK ≥ 0 | 每 1K 输入 tokens 价格 |
| `output_price` | DECIMAL(10,6) | NN, DEFAULT 0, CHECK ≥ 0 | 每 1K 输出 tokens 价格 |
| `currency` | VARCHAR(10) | NN, DEFAULT `USD` | 货币单位 |
| `is_default` | BOOLEAN | NN, DEFAULT FALSE | 全局默认模型标记；唯一性需事务内保证，当前 Service 未加锁（见 11.1） |
| `description` | TEXT | NULL | 模型描述 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

### 5.3 Prompt 与版本

#### `prompts` — Prompt 模板表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | Prompt ID |
| `name` | VARCHAR(200) | NN | 名称；当前业务不按名称建唯一约束 |
| `description` | VARCHAR(500) | NULL | 描述 |
| `category` | VARCHAR(50) | NN, DEFAULT `general` | 分类 |
| `tags` | JSON | NULL | 标签数组 |
| `content` | TEXT | NN | 当前正文 |
| `variables` | JSON | NULL | 变量定义数组 |
| `version` | VARCHAR(50) | NN, DEFAULT `v0.1` | 当前版本号 |
| `status` | VARCHAR(50) | NN, DEFAULT `draft` | `draft/published` |
| `created_by` | VARCHAR(100) | NULL | 创建者用户名快照 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `prompt_versions` — Prompt 版本快照表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 版本记录 ID |
| `prompt_id` | BIGINT | NN, FK → `prompts.id` | 删除 Prompt 时 CASCADE |
| `version` | VARCHAR(50) | NN | 版本号 |
| `content` | TEXT | NN | 内容快照 |
| `changelog` | VARCHAR(500) | NULL | 变更说明 |
| `is_current` | BOOLEAN | NN, DEFAULT FALSE | 当前版本标记，每父记录唯一性需事务内保证，当前 Service 未加锁（见 11.1） |
| `published_by` | VARCHAR(100) | NULL | 发布者用户名快照 |
| `published_at` | DATETIME | NULL | 发布时间 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

`(prompt_id, version)` 唯一约束是本次 DDL 强化项。

### 5.4 知识库、文档与分段

#### `knowledge_bases` — 知识库表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 知识库 ID |
| `name` | VARCHAR(200) | NN | 名称；当前业务不按名称建唯一约束 |
| `description` | VARCHAR(500) | NULL | 描述 |
| `status` | VARCHAR(50) | NN, DEFAULT `empty` | `ready/indexing/error/empty` |
| `document_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 文档数冗余统计 |
| `segment_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 分段数冗余统计 |
| `embedding_model` | VARCHAR(100) | NN, DEFAULT `text-embedding-ada-002` | 向量化模型标识 |
| `chunk_method` | VARCHAR(20) | NN, DEFAULT `fixed` | `fixed/sentence/paragraph` |
| `chunk_size` | INT | NN, DEFAULT 500, CHECK > 0 | 分段大小 |
| `chunk_overlap` | INT | NN, DEFAULT 50 | 重叠大小，CHECK 要求 `0 ≤ overlap < size` |
| `retrieval_strategy` | VARCHAR(20) | NN, DEFAULT `hybrid` | `vector/fulltext/hybrid` |
| `top_k` | INT | NN, DEFAULT 5, CHECK > 0 | 返回数量 |
| `similarity_threshold` | DOUBLE | NN, DEFAULT 0.7, CHECK 0～1 | 相似度阈值 |
| `created_by` | VARCHAR(100) | NULL | 创建者用户名快照 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `documents` — 文档元数据表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 文档 ID |
| `knowledge_base_id` | BIGINT | NN, FK → `knowledge_bases.id` | 删除知识库时 CASCADE |
| `file_name` | VARCHAR(500) | NN | 文件名 |
| `file_type` | VARCHAR(50) | NN | 扩展名 |
| `file_size` | VARCHAR(50) | NULL | 展示用大小字符串，与现有 ORM 一致 |
| `minio_path` | VARCHAR(1000) | NULL | MinIO 对象键，不保存文件二进制 |
| `status` | VARCHAR(50) | NN, DEFAULT `pending` | `pending/processing/completed/failed` |
| `segment_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 分段数冗余统计 |
| `word_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 字数 |
| `error_message` | TEXT | NULL | 失败原因 |
| `uploaded_by` | VARCHAR(100) | NULL | 上传者用户名快照 |
| `processed_at` | DATETIME | NULL | 处理完成时间 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `segments` — 文档分段表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 分段 ID |
| `knowledge_base_id` | BIGINT | NN, FK → `knowledge_bases.id` | 冗余知识库 ID，删除知识库时 CASCADE |
| `document_id` | BIGINT | NN, FK → `documents.id` | 删除文档时 CASCADE |
| `position` | INT | NN, CHECK > 0 | 文档内序号，从 1 开始 |
| `content` | TEXT | NN | 分段正文 |
| `word_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 字数 |
| `token_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | Token 数 |
| `hit_count` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 命中次数 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

`(document_id, position)` 唯一约束是本次 DDL 强化项。两个 FK 分别保证知识库和文档存在，但**不能单独保证文档确实属于该知识库**；写入服务必须在同一事务中校验二者归属。若要求完全由数据库强制，可在后续迁移中为 `documents(id, knowledge_base_id)` 增加唯一键，并把分段到文档的引用改为匹配该键的复合外键，同时同步修改 ORM。

### 5.5 工具与 Agent

#### `tools` — 工具注册表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 工具 ID |
| `name` | VARCHAR(200) | NN, UQ | 工具名称 |
| `description` | TEXT | NULL | 描述 |
| `type` | VARCHAR(50) | NN | `builtin/http_api/custom_function` |
| `status` | VARCHAR(50) | NN, DEFAULT `disabled` | `enabled/disabled/error` |
| `config` | JSON | NULL | 连接与运行配置；目标为敏感值加密或引用密钥管理器，当前未实现 |
| `function_definition` | JSON | NULL | Function Calling 定义 |
| `call_count_7d` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 近 7 天调用次数 |
| `success_rate` | DECIMAL(5,2) | NN, DEFAULT 0, CHECK 0～100 | 成功率百分比 |
| `avg_latency` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 平均延迟，毫秒 |
| `created_by` | VARCHAR(100) | NULL | 创建者用户名快照 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `agents` — 智能体表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | Agent ID |
| `name` | VARCHAR(200) | NN | 名称 |
| `description` | TEXT | NULL | 描述 |
| `type` | VARCHAR(50) | NN | `conversation/tool/analysis/creative/workflow` |
| `status` | VARCHAR(50) | NN, DEFAULT `draft` | `active/inactive/error/draft` |
| `model_id` | BIGINT | NULL, FK → `models.id` | 删除模型时 SET NULL |
| `config` | JSON | NULL | Prompt、RAG、工具及运行参数的逻辑配置 |
| `success_rate` | DECIMAL(5,2) | NN, DEFAULT 0, CHECK 0～100 | 成功率百分比 |
| `call_count_7d` | INT | NN, DEFAULT 0, CHECK ≥ 0 | 近 7 天调用次数 |
| `version` | VARCHAR(50) | NN, DEFAULT `v0.1` | 当前版本号 |
| `created_by` | VARCHAR(100) | NULL | 创建者用户名快照 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

#### `agent_versions` — Agent 版本快照表

| 字段 | MySQL 类型 | 约束 / 默认值 | 说明 |
|---|---|---|---|
| `id` | BIGINT | PK, AUTO_INCREMENT | 版本记录 ID |
| `agent_id` | BIGINT | NN, FK → `agents.id` | 删除 Agent 时 CASCADE |
| `version` | VARCHAR(50) | NN | 语义化版本字符串 |
| `config` | JSON | NULL | 发布时完整配置快照 |
| `changelog` | VARCHAR(500) | NULL | 变更说明 |
| `is_current` | BOOLEAN | NN, DEFAULT FALSE | 当前版本标记，每 Agent 唯一性需事务内保证，当前 Service 未加锁（见 11.1） |
| `published_by` | VARCHAR(100) | NULL | 发布者用户名快照 |
| `published_at` | DATETIME | NULL | 发布时间 |
| `created_at` | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | 创建时间 |
| `updated_at` | DATETIME | NN, 自动更新 | 更新时间 |

`(agent_id, version)` 唯一约束是本次 DDL 强化项。

## 6. 外键、删除动作与事务边界

| 子表字段 | 父表字段 | ON DELETE | ON UPDATE | 设计理由 |
|---|---|---|---|---|
| `user_roles.user_id` | `users.id` | CASCADE | CASCADE | 用户不存在时成员关系无意义 |
| `user_roles.role_id` | `roles.id` | CASCADE | CASCADE | 删除角色只清理用户关联 |
| `role_permissions.role_id` | `roles.id` | CASCADE | CASCADE | 删除角色只清理授权关联 |
| `role_permissions.permission_id` | `permissions.id` | CASCADE | CASCADE | 删除权限清理所有角色引用 |
| `models.provider_id` | `model_providers.id` | CASCADE | RESTRICT | 供应商下的模型记录随供应商删除 |
| `prompt_versions.prompt_id` | `prompts.id` | CASCADE | RESTRICT | 版本不能脱离 Prompt 存在 |
| `documents.knowledge_base_id` | `knowledge_bases.id` | CASCADE | RESTRICT | 文档元数据属于知识库 |
| `segments.knowledge_base_id` | `knowledge_bases.id` | CASCADE | RESTRICT | 清理按库冗余引用 |
| `segments.document_id` | `documents.id` | CASCADE | RESTRICT | 删除文档清理其分段 |
| `agents.model_id` | `models.id` | SET NULL | RESTRICT | 保留 Agent，等待重新选模型 |
| `agent_versions.agent_id` | `agents.id` | CASCADE | RESTRICT | 版本快照随 Agent 生命周期 |

**生产删除仍需慎重：** 删除供应商会间接删除模型，并把引用这些模型的 Agent 的 `model_id` 置空；删除知识库会删除文档和分段元数据，但不会自动删除 MinIO 对象。建议 Service 在破坏性操作前返回影响范围，并对生产数据保留备份或延迟清理机制。

`document_count`、`segment_count`、调用统计等是冗余/运行统计字段，必须与明细写入放在同一事务中更新，或通过可靠任务重建；不能以 Redis 作为这些事实数据的唯一来源。

## 7. 索引与约束清单

| 表 | 唯一键 / 主键 | 辅助索引 |
|---|---|---|
| `users` | PK(`id`)；UQ(`username`)；UQ(`email`) | 无 |
| `roles` | PK(`id`)；UQ(`code`) | 无 |
| `permissions` | PK(`id`)；UQ(`code`) | 无 |
| `user_roles` | PK(`user_id`, `role_id`) | `idx_user_roles_role_id(role_id)` |
| `role_permissions` | PK(`role_id`, `permission_id`) | `idx_role_permissions_permission_id(permission_id)` |
| `model_providers` | PK(`id`)；UQ(`name`) | 无 |
| `models` | PK(`id`)；UQ(`model_id`) | `idx_models_provider_id`；`idx_models_status` |
| `prompts` | PK(`id`) | `idx_prompts_category_status(category, status)` |
| `prompt_versions` | PK(`id`)；UQ(`prompt_id`, `version`) | 复合唯一键最左列已支持按 `prompt_id` 查询 |
| `knowledge_bases` | PK(`id`) | `idx_knowledge_bases_status(status)` |
| `documents` | PK(`id`) | `idx_documents_kb_status(knowledge_base_id, status)` |
| `segments` | PK(`id`)；UQ(`document_id`, `position`) | `idx_segments_kb_id(knowledge_base_id)` |
| `tools` | PK(`id`)；UQ(`name`) | `idx_tools_type_status(type, status)` |
| `agents` | PK(`id`) | `idx_agents_model_id`；`idx_agents_type_status(type, status)` |
| `agent_versions` | PK(`id`)；UQ(`agent_id`, `version`) | 复合唯一键最左列已支持按 `agent_id` 查询 |

数值 CHECK 覆盖模型上下文和价格、知识库计数/分段/检索参数、文档与分段计数、工具和 Agent 运行指标。`is_default` 与 `is_current` 的“每组最多一个”没有直接建唯一索引，因为 MySQL/SQLite 的跨行条件唯一性方案不同；发布和设默认操作必须在事务内锁定目标集合并验证并发行为。

MySQL 的 `utf8mb4_unicode_ci` 通常不区分大小写，而 SQLite 默认 `BINARY` 比较区分大小写。用户名、邮箱、角色码、权限码和模型标识必须在应用层统一规范化，避免切换数据库后唯一性语义变化。

## 8. MySQL 与 SQLite 方言差异

| 项目 | MySQL 8.4 | SQLite 3 | 切换注意事项 |
|---|---|---|---|
| 主键 | BIGINT AUTO_INCREMENT | INTEGER PRIMARY KEY AUTOINCREMENT | 不直接复制数据库文件；按 ID 或映射表迁移 |
| 布尔 | BOOLEAN 映射 TINYINT(1) | 通常以 0/1 存储 | 导入时归一化为 0/1 |
| 小数 | DECIMAL 保持定点语义 | NUMERIC 采用动态类型 | 金额/价格需抽查精度，不在应用中使用浮点累计价格 |
| JSON | 原生 JSON，自动校验 | TEXT 存储；DDL 使用 `json_valid` CHECK | 导出时必须生成合法 JSON，而非 Python 字面量 |
| VARCHAR 长度 | 强制长度和排序规则 | 通常不强制声明长度 | Pydantic/Service 必须始终校验长度 |
| 外键 | InnoDB 强制 | 每个连接都要 `PRAGMA foreign_keys=ON` | 应用连接也需监听 connect 事件开启，不能只依赖建表脚本 |
| `updated_at` | ON UPDATE CURRENT_TIMESTAMP | ORM `onupdate` 维护 | 直接 SQL UPDATE 时显式赋值 |
| 并发 | 支持多写入者、行锁 | 写入锁粒度较大 | `busy_timeout` 是连接级设置，生产不能依赖 SQLite 行为推断 MySQL 并发 |

`script.sql` 面向**全新 MySQL 数据库**，`CREATE TABLE IF NOT EXISTS` 不会修复已有的不兼容表。既有数据库必须使用经过审核的 Alembic 增量迁移，不得把全量脚本当作升级脚本。

## 9. Redis 设计

### 9.1 当前键规范

| 项目 | 设计 |
|---|---|
| Key | `captcha:{uuid}`，例如 `captcha:7b0d...` |
| 类型 | String |
| Value | 4 位大写字母/数字验证码 |
| TTL | 300 秒 |
| 写入 | `SET key code EX 300` |
| 读取 | 按验证码 ID `GET` |
| 成功验证 | 比较时忽略大小写，成功后 `DELETE` |
| 过期 | Redis 自动淘汰；业务按“验证码不存在或已过期”处理 |

验证码图片以 data URL 返回，不写关系数据库。真实 Redis 需要密码/TLS、内存上限、淘汰策略与监控；验证码带 TTL，不应依赖持久化恢复。fakeredis 仅适合单进程开发/测试，重启即丢失，不能模拟真实 Redis 的并发、网络和持久化特性。

当前实现是“GET → 比较 → 成功后 DELETE”，正常单请求下具备一次性语义，但并发请求可能同时读到相同值。若生产要求严格一次性，应使用原子 Lua 脚本在 Redis 内完成比较与成功删除，并增加失败次数、IP/账号限流；同时避免在日志中输出验证码明文或用户输入。

## 10. 初始化数据设计

初始化数据分两个文件，职责分离：

- [init_rbac.sql](init_rbac.sql) —— **生产必需**：只写入 51 项权限、`admin` / `operator` 两个角色，以及 admin（51 项）与 operator（9 项 `*:read`）的角色权限绑定。不创建用户、不内置演示密码。初始管理员由应用/运维用安全流程创建后绑定 `admin` 角色。
- [init_data.sql](init_data.sql) —— **本地/演示专用**：在 `init_rbac.sql` 内容之上补充演示管理员、5 个供应商、10 个模型、Prompt/Agent 版本、知识库和工具。不要在生产执行。

两个脚本都使用 `INSERT ... SELECT ... WHERE NOT EXISTS`，只补充缺失数据，不清空业务表、不删除自定义权限、不覆盖已有管理员密码。`init_data.sql` 全新库初始化后的数量如下：

| 数据 | 数量 | 数据 | 数量 |
|---|---:|---|---:|
| 权限 | 51 | 角色 | 2 |
| 用户 | 1 | 用户角色关联 | 1 |
| 角色权限关联 | 60（admin 51 + operator 9） | 供应商 | 5 |
| 模型 | 10 | Prompt / Prompt 版本 | 4 / 4 |
| 知识库 | 3 | 文档 / 分段 | 4 / 8 |
| 工具 | 4 | Agent / Agent 版本 | 4 / 4 |

- 本地演示账号为 `admin / 123456`；bcrypt 哈希已用本项目依赖校验通过。该账号只属于演示脚本，生产不得复用。
- 演示脚本每次重跑都会把名为 `admin` 的账号重新置为 `is_superuser=1`（不覆盖密码）；若环境中该用户名已被降权或另有用途，需在重跑前确认。
- `operator` 只绑定 9 项 `*:read` 权限；`admin` 绑定全部 51 项。
- 所有供应商 `api_key` 为 `NULL`。密钥加密当前**未实现**，生产禁止写入真实明文密钥（见第 11.1 节）。
- 与 SQL 种子不同，仓库现有 `init_data.py` 仍会写入以 `sk-` 开头、含 `demo` 的明文演示密钥（如 `sk-ant-demo-key`）；本报告只规范 SQL 产物，未改动 Python 种子，二者差异需在后续应用改造中统一。
- 知识库文档只初始化元数据，`demo/...` 对象键不代表 MinIO 中已有真实文件。
- 演示脚本保留“全局唯一默认模型 / 每父记录唯一当前版本”：默认模型仅在库中尚无默认模型时设置；版本快照仅在其父记录仍指向该版本时标记为当前，因此不会覆盖已有自定义默认模型或当前版本。
- 脚本应在单个初始化任务中执行；多个任务并发运行时，`NOT EXISTS` 不是锁，需依靠唯一约束、事务和冲突处理。
- 对已有环境，若 `admin@example.com` 已被其他用户名占用而 `admin` 不存在，脚本不会抢占邮箱，需人工处理该冲突后再初始化管理员。

## 11. 上线与迁移方案

### 11.1 应用配置前置改造

当前代码仍是本地优先实现，**只改 `.env` 不会切换生产存储**：

1. [src/core/config.py](../../../src/core/config.py) 的 `DATABASE_URL` 目前固定返回 `sqlite+aiosqlite:///./chenguang.db`，需改为按环境生成 `mysql+asyncmy://...`（或项目审核后的 `aiomysql` URL）。
2. [requirements.txt](../../../requirements.txt) 当前没有 MySQL 异步驱动，需在独立应用变更中加入并锁定经批准的驱动。
3. [src/infra/redis_cache.py](../../../src/infra/redis_cache.py) 当前固定创建 `FakeRedis`，需按环境切换真实 `redis.asyncio` 客户端并使用已有 Redis 配置。
4. [bootstrap_db.py](../../../bootstrap_db.py) 只处理 SQLite 文件，不能用于 MySQL 初始化或备份。
5. 替换示例密码、JWT 密钥、MinIO 密钥；生产数据库账号只授予必要权限，不使用 root 运行业务。
6. 实现供应商密钥的应用层加密与密钥管理；当前 [src/modules/provider/service.py](../../../src/modules/provider/service.py) 直接保存 `api_key` 明文，未实现加密。
7. 统一时间基准为 UTC：MySQL 会话/服务器时区、应用 `datetime` 调用（当前多处使用 `datetime.now()`）都要改造，禁止混用本地时间。
8. 为默认模型切换、Prompt/Agent 发布与回滚补上事务内集合锁；当前 Service 没有对“唯一默认 / 唯一当前版本”加锁，不能只依赖 `clear_current` 的先后执行。
9. 移除验证码明文日志（[src/modules/captcha/service.py](../../../src/modules/captcha/service.py) 目前打印存储值与输入值），并加失败次数与限流。

### 11.2 全新生产环境

1. 创建 MySQL 8.4、Redis、MinIO，配置访问控制、网络策略、备份和监控。
2. 使用审核后的账号执行 `script.sql`，再执行生产必需种子 `init_rbac.sql`。`script.sql` 自带 `CREATE DATABASE` 与 `USE chenguang`，不要给它加 `--database`；`init_rbac.sql` 不含 `USE`，必须由命令行选定库。两条都指定 utf8mb4：
   ```bash
   mysql --default-character-set=utf8mb4 < docs/design/db/script.sql
   mysql --default-character-set=utf8mb4 --database=chenguang < docs/design/db/init_rbac.sql
   ```
   初始管理员由应用/运维用安全流程创建（不含公共默认密码）后绑定 `admin` 角色；`init_data.sql` 仅用于本地演示，不进生产。
3. 将 DDL 强化约束固化为 Alembic 基线/迁移。只有确认数据库结构与迁移头一致后才执行 `alembic stamp head`，不能盲目盖章。
4. 完成应用配置与驱动改造，运行 Alembic、集成测试、权限测试和并发发布测试。
5. 验证字符集、15 表结构、11 个 FK、索引、JSON、时间戳、连接池与 Redis TTL，再切换流量。
6. 保留回滚配置与备份；回滚不得丢弃切换后新增数据。

### 11.3 已有 SQLite 数据迁移到 MySQL

1. 暂停写入并备份 SQLite 文件，记录迁移版本、行数与校验摘要。
2. 按依赖顺序导出：主数据 → 模型/文档 → 关联、版本与分段；保留原 ID，或显式维护旧新 ID 映射。
3. 转换日期到 UTC `DATETIME`、布尔到 0/1、JSON 文本到合法 JSON，并检查 DECIMAL 精度。
4. 在 MySQL 事务中按序导入，完成后启用应用；不得直接复制 `.db` 文件。
5. 对 15 表逐表核对行数，验证外键、默认模型、当前版本、知识库归属和抽样业务内容。
6. 保留原库只读备份直至验收期结束；MinIO 对象另行做对象级一致性校验。

## 12. 与当前 ORM / Alembic 的差异

本次 DDL 以现有 ORM 为字段基线，并做生产强化，不能假设现有迁移已经包含以下约束：

- 新增数据库级 `model_providers.name` 唯一约束；现状主要依赖 Service 校验。
- 新增 `(prompt_id, version)`、`(agent_id, version)`、`(document_id, position)` 唯一约束。
- 新增数值范围 CHECK、更多辅助索引和明确的服务器默认值；多数 ORM `default=` 原本只在应用 INSERT 时生效。
- MySQL 的 `updated_at ON UPDATE CURRENT_TIMESTAMP` 是数据库行为；SQLite 仍由 ORM 维护。
- RBAC 关联增加 `ON UPDATE CASCADE`；其他外键为 `ON UPDATE RESTRICT`。
- `agents.model_id` 在 SQLite 脚本中使用 INTEGER，以匹配 SQLite 自增主键；现有 ORM 对该 FK 直接声明 BigInteger，依赖 SQLite 类型亲和性兼容。
- `knowledge_bases.similarity_threshold`：ORM 用 `Float`（MySQL 下为单精度 FLOAT），本 DDL 写成 `DOUBLE`，存在类型漂移，`alembic autogenerate` 会报差异；需在迁移中统一为 `DOUBLE` 或 `FLOAT` 后再固化基线。

后续应通过 Alembic 审核并落地这些强化项，而不是只保留文档中的 SQL。对已有部署先检查冲突数据，再添加唯一键/CHECK；无法立即落地的差异应保留在本节并设置负责人和期限。

## 13. 验证记录与上线前检查

### 已执行

- SQLite 全量 DDL + 初始化脚本连续执行两次：通过，数量与第 10 节一致。
- `PRAGMA foreign_key_check`：无违规；默认模型恰好 1 个；JSON 数据有效。
- 删除角色：角色权限关联正确清理。
- 删除 OpenAI 供应商：其模型级联删除，智能客服 Agent 的 `model_id` 置为 `NULL`。
- 删除 Prompt：无孤立版本；删除知识库：无孤立文档或分段。
- 四张 HTML/SVG 图的 `self_check.py` 与 `verify_geometry.py`：全部通过，0 findings。
- 初始化脚本中的 admin bcrypt 哈希：通过 `123456` 校验。

### 未执行 / 环境阻塞

- 未在真实 MySQL 8.4 实例执行，不能据此声明 MySQL 兼容性与性能已验证。
- 未连接真实 Redis / MinIO 做集成测试。
- Playwright 与兼容浏览器不可用，未导出 PNG，未进行渲染后的视觉复检。

### 上线前必须通过

- 在 MySQL 8.4 全新库执行 DDL/DML，并在既有库副本上演练 Alembic 升级与回滚。
- 验证真实连接均启用外键、UTC、所需隔离级别和合理锁超时。
- 压测用户权限查询、模型列表、知识库文档分页和分段检索；根据真实慢查询补充索引。
- 并发验证默认模型切换、Prompt/Agent 发布与回滚、初始化任务冲突处理。
- 演练数据库备份恢复、Redis 故障、MinIO 不可用和对象/元数据不一致修复。
- 为 DB、Redis、MinIO 配置最小权限、密钥轮换、日志脱敏、监控告警与容量阈值。
