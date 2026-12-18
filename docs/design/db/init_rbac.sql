-- =============================================================================
-- 辰光 Agent 平台 · 生产必需 RBAC 种子（MySQL 8.4 / SQLite 3，幂等）
-- 仅写入权限、角色与角色权限绑定；不创建任何用户、不内置演示管理员密码。
-- 初始管理员应由应用/运维用安全流程创建，再绑定 admin 角色。
-- 执行（MySQL）：mysql --default-character-set=utf8mb4 --database=chenguang < init_rbac.sql
-- 执行（SQLite）：sqlite3 chenguang.db < init_rbac.sql（需先建表）
-- =============================================================================

BEGIN;

-- 1. 权限码（51 项，来源：src/core/permissions.py）
INSERT INTO permissions (code, name, description)
SELECT 'user:read', '查看用户', '查看用户列表 / 详情 / 搜索' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'user:read');
INSERT INTO permissions (code, name, description)
SELECT 'user:create', '创建用户', '创建用户' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'user:create');
INSERT INTO permissions (code, name, description)
SELECT 'user:delete', '删除用户', '删除用户' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'user:delete');
INSERT INTO permissions (code, name, description)
SELECT 'user:assign_role', '分配用户角色', '分配 / 撤销用户角色' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'user:assign_role');
INSERT INTO permissions (code, name, description)
SELECT 'role:read', '查看角色', '查看角色' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'role:read');
INSERT INTO permissions (code, name, description)
SELECT 'role:create', '创建角色', '创建角色' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'role:create');
INSERT INTO permissions (code, name, description)
SELECT 'role:update', '编辑角色', '编辑角色' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'role:update');
INSERT INTO permissions (code, name, description)
SELECT 'role:delete', '删除角色', '删除角色' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'role:delete');
INSERT INTO permissions (code, name, description)
SELECT 'role:assign_permission', '分配角色权限', '分配 / 撤销角色权限' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'role:assign_permission');
INSERT INTO permissions (code, name, description)
SELECT 'permission:read', '查看权限', '查看权限' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'permission:read');
INSERT INTO permissions (code, name, description)
SELECT 'permission:create', '创建权限', '创建权限' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'permission:create');
INSERT INTO permissions (code, name, description)
SELECT 'permission:update', '编辑权限', '编辑权限' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'permission:update');
INSERT INTO permissions (code, name, description)
SELECT 'permission:delete', '删除权限', '删除权限' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'permission:delete');
INSERT INTO permissions (code, name, description)
SELECT 'provider:read', '查看供应商', '查看供应商列表 / 详情' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'provider:read');
INSERT INTO permissions (code, name, description)
SELECT 'provider:create', '创建供应商', '创建供应商' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'provider:create');
INSERT INTO permissions (code, name, description)
SELECT 'provider:update', '编辑供应商', '编辑供应商' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'provider:update');
INSERT INTO permissions (code, name, description)
SELECT 'provider:delete', '删除供应商', '删除供应商' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'provider:delete');
INSERT INTO permissions (code, name, description)
SELECT 'provider:test', '测试供应商连接', '测试供应商连接' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'provider:test');
INSERT INTO permissions (code, name, description)
SELECT 'model:read', '查看模型', '查看模型列表 / 详情' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'model:read');
INSERT INTO permissions (code, name, description)
SELECT 'model:create', '添加模型', '添加模型' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'model:create');
INSERT INTO permissions (code, name, description)
SELECT 'model:update', '编辑模型', '编辑模型' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'model:update');
INSERT INTO permissions (code, name, description)
SELECT 'model:delete', '删除模型', '删除模型' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'model:delete');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:read', '查看 Prompt', '查看 Prompt 列表 / 详情 / 版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:read');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:create', '创建 Prompt', '创建 Prompt' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:create');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:update', '编辑 Prompt', '编辑 Prompt' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:update');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:delete', '删除 Prompt', '删除 Prompt' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:delete');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:publish', '发布 Prompt', '发布 Prompt 新版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:publish');
INSERT INTO permissions (code, name, description)
SELECT 'prompt:rollback', '回滚 Prompt', '回滚 Prompt 版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'prompt:rollback');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:read', '查看知识库', '查看知识库 / 文档 / 分段' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:read');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:create', '创建知识库', '创建知识库' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:create');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:update', '编辑知识库', '编辑知识库' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:update');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:delete', '删除知识库', '删除知识库' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:delete');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:config', '更新知识库配置', '更新分段 / 检索配置' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:config');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:document_upload', '上传文档', '上传文档' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:document_upload');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:document_delete', '删除文档', '删除文档' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:document_delete');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:document_retry', '重试文档', '重试失败文档' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:document_retry');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:segment_manage', '管理分段', '编辑 / 删除分段' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:segment_manage');
INSERT INTO permissions (code, name, description)
SELECT 'knowledge:retrieval_test', '检索测试', '检索测试' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'knowledge:retrieval_test');
INSERT INTO permissions (code, name, description)
SELECT 'tool:read', '查看工具', '查看工具列表 / 详情' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:read');
INSERT INTO permissions (code, name, description)
SELECT 'tool:create', '注册工具', '注册工具' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:create');
INSERT INTO permissions (code, name, description)
SELECT 'tool:update', '编辑工具', '编辑工具' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:update');
INSERT INTO permissions (code, name, description)
SELECT 'tool:delete', '删除工具', '删除工具' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:delete');
INSERT INTO permissions (code, name, description)
SELECT 'tool:enable', '启停工具', '启用 / 禁用工具' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:enable');
INSERT INTO permissions (code, name, description)
SELECT 'tool:test', '测试工具', '测试工具' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'tool:test');
INSERT INTO permissions (code, name, description)
SELECT 'agent:read', '查看 Agent', '查看 Agent 列表 / 详情 / 版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:read');
INSERT INTO permissions (code, name, description)
SELECT 'agent:create', '创建 Agent', '创建 Agent' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:create');
INSERT INTO permissions (code, name, description)
SELECT 'agent:update', '编辑 Agent', '编辑 Agent' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:update');
INSERT INTO permissions (code, name, description)
SELECT 'agent:delete', '删除 Agent', '删除 Agent' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:delete');
INSERT INTO permissions (code, name, description)
SELECT 'agent:operate', '启停 Agent', '启动 / 停止 Agent' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:operate');
INSERT INTO permissions (code, name, description)
SELECT 'agent:publish', '发布 Agent', '发布 Agent 版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:publish');
INSERT INTO permissions (code, name, description)
SELECT 'agent:rollback', '回滚 Agent', '回滚 Agent 版本' WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'agent:rollback');

-- 2. 预置角色
INSERT INTO roles (code, name, description)
SELECT 'admin', '超级管理员', '系统管理员,拥有全部权限' WHERE NOT EXISTS (SELECT 1 FROM roles WHERE code = 'admin');
INSERT INTO roles (code, name, description)
SELECT 'operator', '运营人员', '日常业务操作人员' WHERE NOT EXISTS (SELECT 1 FROM roles WHERE code = 'operator');

-- 3. admin 角色绑定全部 51 项权限
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:assign_role'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:assign_permission'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:publish'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:rollback'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:config'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_upload'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_retry'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:segment_manage'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:retrieval_test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:enable'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:operate'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:publish'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:rollback'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- 4. operator 角色绑定只读权限（9 项 *:read）
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

COMMIT;

-- 全新库执行后的预期数量：permissions=51, roles=2, role_permissions=60, users=0。
