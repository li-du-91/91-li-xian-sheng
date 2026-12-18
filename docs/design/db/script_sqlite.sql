-- =============================================================================
-- 辰光 Agent 平台 · SQLite 3 本地开发建表脚本
-- 与 script.sql（MySQL 8.4）保持相同表名、字段名、关系和约束语义。
-- 用法示例：sqlite3 chenguang.db < script_sqlite.sql
-- 注意：PRAGMA foreign_keys 是连接级设置；应用每个连接也必须显式开启。
-- =============================================================================

PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;

CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username VARCHAR(50) NOT NULL,
  email VARCHAR(100) NOT NULL,
  hashed_password VARCHAR(255) NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  is_superuser BOOLEAN NOT NULL DEFAULT FALSE,
  last_login DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_users_username UNIQUE (username),
  CONSTRAINT uq_users_email UNIQUE (email)
);

CREATE TABLE IF NOT EXISTS roles (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code VARCHAR(100) NOT NULL,
  name VARCHAR(100) NOT NULL,
  description VARCHAR(200),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_roles_code UNIQUE (code)
);

CREATE TABLE IF NOT EXISTS permissions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code VARCHAR(100) NOT NULL,
  name VARCHAR(100) NOT NULL,
  description VARCHAR(200),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_permissions_code UNIQUE (code)
);

CREATE TABLE IF NOT EXISTS user_roles (
  user_id INTEGER NOT NULL,
  role_id INTEGER NOT NULL,
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_user_roles_user_id FOREIGN KEY (user_id)
    REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_user_roles_role_id FOREIGN KEY (role_id)
    REFERENCES roles (id) ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_user_roles_role_id ON user_roles (role_id);

CREATE TABLE IF NOT EXISTS role_permissions (
  role_id INTEGER NOT NULL,
  permission_id INTEGER NOT NULL,
  PRIMARY KEY (role_id, permission_id),
  CONSTRAINT fk_role_permissions_role_id FOREIGN KEY (role_id)
    REFERENCES roles (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_role_permissions_permission_id FOREIGN KEY (permission_id)
    REFERENCES permissions (id) ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_role_permissions_permission_id
  ON role_permissions (permission_id);

CREATE TABLE IF NOT EXISTS model_providers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(100) NOT NULL,
  type VARCHAR(50) NOT NULL,
  status VARCHAR(50) NOT NULL DEFAULT 'disconnected',
  endpoint VARCHAR(500) NOT NULL,
  api_key TEXT,
  description VARCHAR(500),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_model_providers_name UNIQUE (name)
);

CREATE TABLE IF NOT EXISTS models (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(100) NOT NULL,
  model_id VARCHAR(100) NOT NULL,
  provider_id INTEGER NOT NULL,
  capabilities VARCHAR(500),
  context_length INT NOT NULL DEFAULT 4096,
  status VARCHAR(50) NOT NULL DEFAULT 'available',
  input_price NUMERIC(10,6) NOT NULL DEFAULT 0,
  output_price NUMERIC(10,6) NOT NULL DEFAULT 0,
  currency VARCHAR(10) NOT NULL DEFAULT 'USD',
  is_default BOOLEAN NOT NULL DEFAULT FALSE,
  description TEXT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_models_model_id UNIQUE (model_id),
  CONSTRAINT fk_models_provider_id FOREIGN KEY (provider_id)
    REFERENCES model_providers (id) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT ck_models_context_length CHECK (context_length > 0),
  CONSTRAINT ck_models_prices CHECK (input_price >= 0 AND output_price >= 0)
);
CREATE INDEX IF NOT EXISTS idx_models_provider_id ON models (provider_id);
CREATE INDEX IF NOT EXISTS idx_models_status ON models (status);

CREATE TABLE IF NOT EXISTS prompts (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(200) NOT NULL,
  description VARCHAR(500),
  category VARCHAR(50) NOT NULL DEFAULT 'general',
  tags JSON CHECK (tags IS NULL OR json_valid(tags)),
  content TEXT NOT NULL,
  variables JSON CHECK (variables IS NULL OR json_valid(variables)),
  version VARCHAR(50) NOT NULL DEFAULT 'v0.1',
  status VARCHAR(50) NOT NULL DEFAULT 'draft',
  created_by VARCHAR(100),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_prompts_category_status ON prompts (category, status);

CREATE TABLE IF NOT EXISTS prompt_versions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  prompt_id INTEGER NOT NULL,
  version VARCHAR(50) NOT NULL,
  content TEXT NOT NULL,
  changelog VARCHAR(500),
  is_current BOOLEAN NOT NULL DEFAULT FALSE,
  published_by VARCHAR(100),
  published_at DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_prompt_versions_prompt_version UNIQUE (prompt_id, version),
  CONSTRAINT fk_prompt_versions_prompt_id FOREIGN KEY (prompt_id)
    REFERENCES prompts (id) ON DELETE CASCADE ON UPDATE RESTRICT
);

CREATE TABLE IF NOT EXISTS knowledge_bases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(200) NOT NULL,
  description VARCHAR(500),
  status VARCHAR(50) NOT NULL DEFAULT 'empty',
  document_count INT NOT NULL DEFAULT 0,
  segment_count INT NOT NULL DEFAULT 0,
  embedding_model VARCHAR(100) NOT NULL DEFAULT 'text-embedding-ada-002',
  chunk_method VARCHAR(20) NOT NULL DEFAULT 'fixed',
  chunk_size INT NOT NULL DEFAULT 500,
  chunk_overlap INT NOT NULL DEFAULT 50,
  retrieval_strategy VARCHAR(20) NOT NULL DEFAULT 'hybrid',
  top_k INT NOT NULL DEFAULT 5,
  similarity_threshold DOUBLE NOT NULL DEFAULT 0.7,
  created_by VARCHAR(100),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT ck_knowledge_bases_counts CHECK (document_count >= 0 AND segment_count >= 0),
  CONSTRAINT ck_knowledge_bases_chunk CHECK (
    chunk_size > 0 AND chunk_overlap >= 0 AND chunk_overlap < chunk_size
  ),
  CONSTRAINT ck_knowledge_bases_retrieval CHECK (
    top_k > 0 AND similarity_threshold >= 0 AND similarity_threshold <= 1
  )
);
CREATE INDEX IF NOT EXISTS idx_knowledge_bases_status ON knowledge_bases (status);

CREATE TABLE IF NOT EXISTS documents (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  knowledge_base_id INTEGER NOT NULL,
  file_name VARCHAR(500) NOT NULL,
  file_type VARCHAR(50) NOT NULL,
  file_size VARCHAR(50),
  minio_path VARCHAR(1000),
  status VARCHAR(50) NOT NULL DEFAULT 'pending',
  segment_count INT NOT NULL DEFAULT 0,
  word_count INT NOT NULL DEFAULT 0,
  error_message TEXT,
  uploaded_by VARCHAR(100),
  processed_at DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_documents_knowledge_base_id FOREIGN KEY (knowledge_base_id)
    REFERENCES knowledge_bases (id) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT ck_documents_counts CHECK (segment_count >= 0 AND word_count >= 0)
);
CREATE INDEX IF NOT EXISTS idx_documents_kb_status ON documents (knowledge_base_id, status);

CREATE TABLE IF NOT EXISTS segments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  knowledge_base_id INTEGER NOT NULL,
  document_id INTEGER NOT NULL,
  position INT NOT NULL,
  content TEXT NOT NULL,
  word_count INT NOT NULL DEFAULT 0,
  token_count INT NOT NULL DEFAULT 0,
  hit_count INT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_segments_document_position UNIQUE (document_id, position),
  CONSTRAINT fk_segments_knowledge_base_id FOREIGN KEY (knowledge_base_id)
    REFERENCES knowledge_bases (id) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT fk_segments_document_id FOREIGN KEY (document_id)
    REFERENCES documents (id) ON DELETE CASCADE ON UPDATE RESTRICT,
  CONSTRAINT ck_segments_position CHECK (position > 0),
  CONSTRAINT ck_segments_counts CHECK (
    word_count >= 0 AND token_count >= 0 AND hit_count >= 0
  )
);
CREATE INDEX IF NOT EXISTS idx_segments_kb_id ON segments (knowledge_base_id);

CREATE TABLE IF NOT EXISTS tools (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(200) NOT NULL,
  description TEXT,
  type VARCHAR(50) NOT NULL,
  status VARCHAR(50) NOT NULL DEFAULT 'disabled',
  config JSON CHECK (config IS NULL OR json_valid(config)),
  function_definition JSON CHECK (
    function_definition IS NULL OR json_valid(function_definition)
  ),
  call_count_7d INT NOT NULL DEFAULT 0,
  success_rate NUMERIC(5,2) NOT NULL DEFAULT 0,
  avg_latency INT NOT NULL DEFAULT 0,
  created_by VARCHAR(100),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_tools_name UNIQUE (name),
  CONSTRAINT ck_tools_metrics CHECK (
    call_count_7d >= 0 AND avg_latency >= 0
    AND success_rate >= 0 AND success_rate <= 100
  )
);
CREATE INDEX IF NOT EXISTS idx_tools_type_status ON tools (type, status);

CREATE TABLE IF NOT EXISTS agents (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name VARCHAR(200) NOT NULL,
  description TEXT,
  type VARCHAR(50) NOT NULL,
  status VARCHAR(50) NOT NULL DEFAULT 'draft',
  model_id INTEGER,
  config JSON CHECK (config IS NULL OR json_valid(config)),
  success_rate NUMERIC(5,2) NOT NULL DEFAULT 0,
  call_count_7d INT NOT NULL DEFAULT 0,
  version VARCHAR(50) NOT NULL DEFAULT 'v0.1',
  created_by VARCHAR(100),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_agents_model_id FOREIGN KEY (model_id)
    REFERENCES models (id) ON DELETE SET NULL ON UPDATE RESTRICT,
  CONSTRAINT ck_agents_metrics CHECK (
    call_count_7d >= 0 AND success_rate >= 0 AND success_rate <= 100
  )
);
CREATE INDEX IF NOT EXISTS idx_agents_model_id ON agents (model_id);
CREATE INDEX IF NOT EXISTS idx_agents_type_status ON agents (type, status);

CREATE TABLE IF NOT EXISTS agent_versions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  agent_id INTEGER NOT NULL,
  version VARCHAR(50) NOT NULL,
  config JSON CHECK (config IS NULL OR json_valid(config)),
  changelog VARCHAR(500),
  is_current BOOLEAN NOT NULL DEFAULT FALSE,
  published_by VARCHAR(100),
  published_at DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_agent_versions_agent_version UNIQUE (agent_id, version),
  CONSTRAINT fk_agent_versions_agent_id FOREIGN KEY (agent_id)
    REFERENCES agents (id) ON DELETE CASCADE ON UPDATE RESTRICT
);

-- updated_at 由 SQLAlchemy 的 onupdate=func.now() 维护；直接 SQL 更新时需自行赋值。
-- 初始化数据见 init_data.sql（同一文件可在 SQLite 与 MySQL 8.4 执行）。
