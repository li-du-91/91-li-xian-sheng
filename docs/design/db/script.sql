-- =============================================================================
-- 辰光 Agent 平台 · MySQL 8.4 生产目标建库建表脚本
-- 依据：PROJECT_SPEC_V3、docs/design/plans、src/modules/*/model.py
-- 范围：11 个已实现模块，共 15 张表；不含尚未实现的对话与分析模块。
-- 说明：本脚本用于全新数据库，不替代既有数据库的 Alembic 增量迁移。
-- =============================================================================

CREATE DATABASE IF NOT EXISTS `chenguang`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;

USE `chenguang`;
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;

-- -----------------------------------------------------------------------------
-- 1. RBAC：用户、角色、权限
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `users` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `username` VARCHAR(50) NOT NULL COMMENT '用户名',
  `email` VARCHAR(100) NOT NULL COMMENT '邮箱',
  `hashed_password` VARCHAR(255) NOT NULL COMMENT 'bcrypt 密码哈希',
  `is_active` BOOLEAN NOT NULL DEFAULT TRUE COMMENT '是否启用',
  `is_superuser` BOOLEAN NOT NULL DEFAULT FALSE COMMENT '是否超级管理员',
  `last_login` DATETIME NULL COMMENT '最后登录时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_users_username` (`username`),
  UNIQUE KEY `uq_users_email` (`email`)
) ENGINE=InnoDB COMMENT='用户表';

CREATE TABLE IF NOT EXISTS `roles` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `code` VARCHAR(100) NOT NULL COMMENT '角色编码',
  `name` VARCHAR(100) NOT NULL COMMENT '角色名称',
  `description` VARCHAR(200) NULL COMMENT '角色描述',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_roles_code` (`code`)
) ENGINE=InnoDB COMMENT='角色表';

CREATE TABLE IF NOT EXISTS `permissions` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `code` VARCHAR(100) NOT NULL COMMENT '权限码：模块:动作',
  `name` VARCHAR(100) NOT NULL COMMENT '权限名称',
  `description` VARCHAR(200) NULL COMMENT '权限描述',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_permissions_code` (`code`)
) ENGINE=InnoDB COMMENT='权限表';

CREATE TABLE IF NOT EXISTS `user_roles` (
  `user_id` BIGINT NOT NULL COMMENT '用户 ID',
  `role_id` BIGINT NOT NULL COMMENT '角色 ID',
  PRIMARY KEY (`user_id`, `role_id`),
  KEY `idx_user_roles_role_id` (`role_id`),
  CONSTRAINT `fk_user_roles_user_id` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_user_roles_role_id` FOREIGN KEY (`role_id`)
    REFERENCES `roles` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='用户-角色关联表';

CREATE TABLE IF NOT EXISTS `role_permissions` (
  `role_id` BIGINT NOT NULL COMMENT '角色 ID',
  `permission_id` BIGINT NOT NULL COMMENT '权限 ID',
  PRIMARY KEY (`role_id`, `permission_id`),
  KEY `idx_role_permissions_permission_id` (`permission_id`),
  CONSTRAINT `fk_role_permissions_role_id` FOREIGN KEY (`role_id`)
    REFERENCES `roles` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_role_permissions_permission_id` FOREIGN KEY (`permission_id`)
    REFERENCES `permissions` (`id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB COMMENT='角色-权限关联表';

-- -----------------------------------------------------------------------------
-- 2. 模型供应商与模型
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `model_providers` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(100) NOT NULL COMMENT '供应商名称',
  `type` VARCHAR(50) NOT NULL COMMENT 'openai/anthropic/aliyun/azure/local/custom',
  `status` VARCHAR(50) NOT NULL DEFAULT 'disconnected'
    COMMENT 'connected/disconnected/error',
  `endpoint` VARCHAR(500) NOT NULL COMMENT 'API 端点',
  `api_key` TEXT NULL COMMENT '供应商密钥：目标为应用层加密后落库，当前未实现，生产禁止写入真实明文',
  `description` VARCHAR(500) NULL COMMENT '供应商描述',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_model_providers_name` (`name`)
) ENGINE=InnoDB COMMENT='模型供应商表';

CREATE TABLE IF NOT EXISTS `models` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(100) NOT NULL COMMENT '模型显示名称',
  `model_id` VARCHAR(100) NOT NULL COMMENT '模型业务标识，如 gpt-4o',
  `provider_id` BIGINT NOT NULL COMMENT '所属供应商 ID',
  `capabilities` VARCHAR(500) NULL COMMENT '逗号分隔的能力标签',
  `context_length` INT NOT NULL DEFAULT 4096 COMMENT '上下文窗口',
  `status` VARCHAR(50) NOT NULL DEFAULT 'available'
    COMMENT 'available/unavailable/rate_limited',
  `input_price` DECIMAL(10,6) NOT NULL DEFAULT 0.000000 COMMENT '每 1K 输入 tokens 价格',
  `output_price` DECIMAL(10,6) NOT NULL DEFAULT 0.000000 COMMENT '每 1K 输出 tokens 价格',
  `currency` VARCHAR(10) NOT NULL DEFAULT 'USD' COMMENT '货币单位',
  `is_default` BOOLEAN NOT NULL DEFAULT FALSE COMMENT '是否默认模型；唯一性由事务内业务逻辑保证',
  `description` TEXT NULL COMMENT '模型描述',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_models_model_id` (`model_id`),
  KEY `idx_models_provider_id` (`provider_id`),
  KEY `idx_models_status` (`status`),
  CONSTRAINT `fk_models_provider_id` FOREIGN KEY (`provider_id`)
    REFERENCES `model_providers` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `ck_models_context_length` CHECK (`context_length` > 0),
  CONSTRAINT `ck_models_prices` CHECK (`input_price` >= 0 AND `output_price` >= 0)
) ENGINE=InnoDB COMMENT='大语言模型表';

-- -----------------------------------------------------------------------------
-- 3. Prompt 与版本快照
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `prompts` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(200) NOT NULL COMMENT 'Prompt 名称',
  `description` VARCHAR(500) NULL COMMENT '描述',
  `category` VARCHAR(50) NOT NULL DEFAULT 'general' COMMENT '分类',
  `tags` JSON NULL COMMENT '标签 JSON 数组',
  `content` TEXT NOT NULL COMMENT '当前 Prompt 正文',
  `variables` JSON NULL COMMENT '变量定义 JSON 数组',
  `version` VARCHAR(50) NOT NULL DEFAULT 'v0.1' COMMENT '当前版本号',
  `status` VARCHAR(50) NOT NULL DEFAULT 'draft' COMMENT 'draft/published',
  `created_by` VARCHAR(100) NULL COMMENT '创建者用户名快照',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_prompts_category_status` (`category`, `status`)
) ENGINE=InnoDB COMMENT='Prompt 模板表';

CREATE TABLE IF NOT EXISTS `prompt_versions` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `prompt_id` BIGINT NOT NULL COMMENT '所属 Prompt ID',
  `version` VARCHAR(50) NOT NULL COMMENT '版本号',
  `content` TEXT NOT NULL COMMENT '内容快照',
  `changelog` VARCHAR(500) NULL COMMENT '变更说明',
  `is_current` BOOLEAN NOT NULL DEFAULT FALSE COMMENT '是否当前版本；由业务事务保证每个 Prompt 仅一个',
  `published_by` VARCHAR(100) NULL COMMENT '发布者用户名快照',
  `published_at` DATETIME NULL COMMENT '发布时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_prompt_versions_prompt_version` (`prompt_id`, `version`),
  CONSTRAINT `fk_prompt_versions_prompt_id` FOREIGN KEY (`prompt_id`)
    REFERENCES `prompts` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB COMMENT='Prompt 版本快照表';

-- -----------------------------------------------------------------------------
-- 4. 知识库、文档与分段
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `knowledge_bases` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(200) NOT NULL COMMENT '知识库名称',
  `description` VARCHAR(500) NULL COMMENT '描述',
  `status` VARCHAR(50) NOT NULL DEFAULT 'empty' COMMENT 'ready/indexing/error/empty',
  `document_count` INT NOT NULL DEFAULT 0 COMMENT '文档数量冗余统计',
  `segment_count` INT NOT NULL DEFAULT 0 COMMENT '分段数量冗余统计',
  `embedding_model` VARCHAR(100) NOT NULL DEFAULT 'text-embedding-ada-002'
    COMMENT '向量化模型',
  `chunk_method` VARCHAR(20) NOT NULL DEFAULT 'fixed' COMMENT 'fixed/sentence/paragraph',
  `chunk_size` INT NOT NULL DEFAULT 500 COMMENT '分段大小（tokens）',
  `chunk_overlap` INT NOT NULL DEFAULT 50 COMMENT '重叠大小（tokens）',
  `retrieval_strategy` VARCHAR(20) NOT NULL DEFAULT 'hybrid'
    COMMENT 'vector/fulltext/hybrid',
  `top_k` INT NOT NULL DEFAULT 5 COMMENT '检索返回数量',
  `similarity_threshold` DOUBLE NOT NULL DEFAULT 0.7 COMMENT '相似度阈值，0~1',
  `created_by` VARCHAR(100) NULL COMMENT '创建者用户名快照',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_knowledge_bases_status` (`status`),
  CONSTRAINT `ck_knowledge_bases_counts` CHECK (`document_count` >= 0 AND `segment_count` >= 0),
  CONSTRAINT `ck_knowledge_bases_chunk` CHECK (
    `chunk_size` > 0 AND `chunk_overlap` >= 0 AND `chunk_overlap` < `chunk_size`
  ),
  CONSTRAINT `ck_knowledge_bases_retrieval` CHECK (
    `top_k` > 0 AND `similarity_threshold` >= 0 AND `similarity_threshold` <= 1
  )
) ENGINE=InnoDB COMMENT='知识库表';

CREATE TABLE IF NOT EXISTS `documents` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `knowledge_base_id` BIGINT NOT NULL COMMENT '所属知识库 ID',
  `file_name` VARCHAR(500) NOT NULL COMMENT '文件名',
  `file_type` VARCHAR(50) NOT NULL COMMENT '文件扩展名',
  `file_size` VARCHAR(50) NULL COMMENT '文件大小显示值；与现有 ORM 保持一致',
  `minio_path` VARCHAR(1000) NULL COMMENT 'MinIO 对象键，不保存二进制文件',
  `status` VARCHAR(50) NOT NULL DEFAULT 'pending'
    COMMENT 'pending/processing/completed/failed',
  `segment_count` INT NOT NULL DEFAULT 0 COMMENT '分段数量冗余统计',
  `word_count` INT NOT NULL DEFAULT 0 COMMENT '字数',
  `error_message` TEXT NULL COMMENT '处理失败原因',
  `uploaded_by` VARCHAR(100) NULL COMMENT '上传者用户名快照',
  `processed_at` DATETIME NULL COMMENT '处理完成时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_documents_kb_status` (`knowledge_base_id`, `status`),
  CONSTRAINT `fk_documents_knowledge_base_id` FOREIGN KEY (`knowledge_base_id`)
    REFERENCES `knowledge_bases` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `ck_documents_counts` CHECK (`segment_count` >= 0 AND `word_count` >= 0)
) ENGINE=InnoDB COMMENT='知识库文档元数据表';

CREATE TABLE IF NOT EXISTS `segments` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `knowledge_base_id` BIGINT NOT NULL COMMENT '所属知识库 ID（冗余，便于按库查询）',
  `document_id` BIGINT NOT NULL COMMENT '所属文档 ID',
  `position` INT NOT NULL COMMENT '文档内位置序号',
  `content` TEXT NOT NULL COMMENT '分段正文',
  `word_count` INT NOT NULL DEFAULT 0 COMMENT '字数',
  `token_count` INT NOT NULL DEFAULT 0 COMMENT 'Token 数',
  `hit_count` INT NOT NULL DEFAULT 0 COMMENT '检索命中次数',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_segments_document_position` (`document_id`, `position`),
  KEY `idx_segments_kb_id` (`knowledge_base_id`),
  CONSTRAINT `fk_segments_knowledge_base_id` FOREIGN KEY (`knowledge_base_id`)
    REFERENCES `knowledge_bases` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `fk_segments_document_id` FOREIGN KEY (`document_id`)
    REFERENCES `documents` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT `ck_segments_position` CHECK (`position` > 0),
  CONSTRAINT `ck_segments_counts` CHECK (
    `word_count` >= 0 AND `token_count` >= 0 AND `hit_count` >= 0
  )
) ENGINE=InnoDB COMMENT='知识库文档分段表';

-- -----------------------------------------------------------------------------
-- 5. 工具
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `tools` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(200) NOT NULL COMMENT '工具名称',
  `description` TEXT NULL COMMENT '工具描述',
  `type` VARCHAR(50) NOT NULL COMMENT 'builtin/http_api/custom_function',
  `status` VARCHAR(50) NOT NULL DEFAULT 'disabled' COMMENT 'enabled/disabled/error',
  `config` JSON NULL COMMENT '工具配置 JSON',
  `function_definition` JSON NULL COMMENT 'OpenAI Function Calling 定义 JSON',
  `call_count_7d` INT NOT NULL DEFAULT 0 COMMENT '近 7 天调用次数',
  `success_rate` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '成功率百分比，0~100',
  `avg_latency` INT NOT NULL DEFAULT 0 COMMENT '平均延迟（ms）',
  `created_by` VARCHAR(100) NULL COMMENT '创建者用户名快照',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_tools_name` (`name`),
  KEY `idx_tools_type_status` (`type`, `status`),
  CONSTRAINT `ck_tools_metrics` CHECK (
    `call_count_7d` >= 0 AND `avg_latency` >= 0
    AND `success_rate` >= 0 AND `success_rate` <= 100
  )
) ENGINE=InnoDB COMMENT='工具注册表';

-- -----------------------------------------------------------------------------
-- 6. Agent 与版本快照
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `agents` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` VARCHAR(200) NOT NULL COMMENT 'Agent 名称',
  `description` TEXT NULL COMMENT '描述',
  `type` VARCHAR(50) NOT NULL COMMENT 'conversation/tool/analysis/creative/workflow',
  `status` VARCHAR(50) NOT NULL DEFAULT 'draft' COMMENT 'active/inactive/error/draft',
  `model_id` BIGINT NULL COMMENT '关联模型 ID；Prompt/RAG/工具引用保存在 config JSON',
  `config` JSON NULL COMMENT 'Agent 完整配置 JSON',
  `success_rate` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '成功率百分比，0~100',
  `call_count_7d` INT NOT NULL DEFAULT 0 COMMENT '近 7 天调用次数',
  `version` VARCHAR(50) NOT NULL DEFAULT 'v0.1' COMMENT '当前版本号',
  `created_by` VARCHAR(100) NULL COMMENT '创建者用户名快照',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_agents_model_id` (`model_id`),
  KEY `idx_agents_type_status` (`type`, `status`),
  CONSTRAINT `fk_agents_model_id` FOREIGN KEY (`model_id`)
    REFERENCES `models` (`id`) ON DELETE SET NULL ON UPDATE RESTRICT,
  CONSTRAINT `ck_agents_metrics` CHECK (
    `call_count_7d` >= 0 AND `success_rate` >= 0 AND `success_rate` <= 100
  )
) ENGINE=InnoDB COMMENT='智能体表';

CREATE TABLE IF NOT EXISTS `agent_versions` (
  `id` BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
  `agent_id` BIGINT NOT NULL COMMENT '所属 Agent ID',
  `version` VARCHAR(50) NOT NULL COMMENT '版本号',
  `config` JSON NULL COMMENT '配置快照 JSON',
  `changelog` VARCHAR(500) NULL COMMENT '变更说明',
  `is_current` BOOLEAN NOT NULL DEFAULT FALSE COMMENT '是否当前版本；由业务事务保证每个 Agent 仅一个',
  `published_by` VARCHAR(100) NULL COMMENT '发布者用户名快照',
  `published_at` DATETIME NULL COMMENT '发布时间',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_agent_versions_agent_version` (`agent_id`, `version`),
  CONSTRAINT `fk_agent_versions_agent_id` FOREIGN KEY (`agent_id`)
    REFERENCES `agents` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB COMMENT='Agent 版本快照表';

-- 初始化数据见 init_data.sql；SQLite 开发库使用 script_sqlite.sql。
