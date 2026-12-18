-- =============================================================================
-- 辰光 Agent 平台 · 幂等初始化数据（MySQL 8.4 / SQLite 3）
-- 新库顺序：先执行 script.sql 或 script_sqlite.sql，再执行本文件。
-- 演示管理员：admin / 123456；仅用于本地演示，上线前必须更换密码。
-- 脚本只补充缺失数据，不清空业务表、不重置已有用户密码、不删除自定义权限。
-- 本脚本定位为「本地/演示」初始化（含固定演示管理员与演示业务数据），不要在生产执行。
-- 生产只执行 init_rbac.sql（权限/角色）＋安全流程创建初始管理员，详见 DATABASE_DESIGN.md。
-- 对已含自定义默认模型或当前版本的部分库，本脚本不会覆盖既有“唯一默认/唯一当前版本”不变量。
-- 知识库文档仅初始化元数据，不会在 MinIO 创建真实文件。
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

-- 3. 演示管理员；已有账号仅确保超管标记，不覆盖密码
INSERT INTO users (username, email, hashed_password, is_active, is_superuser, last_login)
SELECT 'admin', 'admin@example.com', '$2b$12$sjLDp.psBRKdYC2v/e71ZunGgwQBoHwRgfY4F2izTFzDJZZUX8Bs6', 1, 1, NULL WHERE NOT EXISTS (SELECT 1 FROM users WHERE username = 'admin' OR email = 'admin@example.com');
UPDATE users SET is_superuser = 1, updated_at = CURRENT_TIMESTAMP WHERE username = 'admin';

-- 4. 用户-角色绑定
INSERT INTO user_roles (user_id, role_id)
SELECT u.id, r.id FROM users u JOIN roles r ON r.code = 'admin'
WHERE u.username = 'admin' AND NOT EXISTS (
  SELECT 1 FROM user_roles ur WHERE ur.user_id = u.id AND ur.role_id = r.id
);

-- 5a. admin 角色权限绑定（补齐缺失项，共 51 项）
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:assign_role'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:assign_permission'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:publish'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:rollback'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:config'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_upload'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:document_retry'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:segment_manage'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:retrieval_test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:enable'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:test'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:read'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:create'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:update'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:delete'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:operate'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:publish'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:rollback'
WHERE r.code = 'admin' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- 5b. operator 角色权限绑定（补齐缺失项，共 9 项）
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'agent:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'knowledge:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'model:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'permission:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'prompt:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'provider:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'role:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'tool:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);
INSERT INTO role_permissions (role_id, permission_id)
SELECT r.id, p.id FROM roles r JOIN permissions p ON p.code = 'user:read'
WHERE r.code = 'operator' AND NOT EXISTS (
  SELECT 1 FROM role_permissions rp
  WHERE rp.role_id = r.id AND rp.permission_id = p.id
);

-- 6. 模型供应商（api_key 留空；生产禁止写入真实明文密钥，密钥加密当前未实现，见报告）
INSERT INTO model_providers (name, type, status, endpoint, api_key, description)
SELECT 'OpenAI', 'openai', 'connected', 'https://api.openai.com/v1', NULL, 'OpenAI 官方 API，支持 GPT-4o 等模型' WHERE NOT EXISTS (SELECT 1 FROM model_providers WHERE name = 'OpenAI');
INSERT INTO model_providers (name, type, status, endpoint, api_key, description)
SELECT 'Anthropic', 'anthropic', 'connected', 'https://api.anthropic.com', NULL, 'Anthropic Claude 系列模型' WHERE NOT EXISTS (SELECT 1 FROM model_providers WHERE name = 'Anthropic');
INSERT INTO model_providers (name, type, status, endpoint, api_key, description)
SELECT '阿里云通义千问', 'aliyun', 'connected', 'https://dashscope.aliyuncs.com/compatible-mode/v1', NULL, '阿里云通义千问大模型服务' WHERE NOT EXISTS (SELECT 1 FROM model_providers WHERE name = '阿里云通义千问');
INSERT INTO model_providers (name, type, status, endpoint, api_key, description)
SELECT '智谱AI', 'custom', 'connected', 'https://open.bigmodel.cn/api/paas/v4', NULL, '智谱 AI GLM 系列模型' WHERE NOT EXISTS (SELECT 1 FROM model_providers WHERE name = '智谱AI');
INSERT INTO model_providers (name, type, status, endpoint, api_key, description)
SELECT 'DeepSeek', 'custom', 'connected', 'https://api.deepseek.com', NULL, '深度求索 DeepSeek 大模型' WHERE NOT EXISTS (SELECT 1 FROM model_providers WHERE name = 'DeepSeek');

-- 7. 模型
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'GPT-4o', 'gpt-4o', 'function_call,vision,streaming', 128000, 'available',
       5.0, 15.0, 'USD', 0, 'OpenAI 旗舰多模态模型，支持视觉与工具调用'
FROM model_providers p WHERE p.name = 'OpenAI'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'gpt-4o');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'GPT-4o Mini', 'gpt-4o-mini', 'function_call,streaming', 128000, 'available',
       0.15, 0.6, 'USD', 0, '轻量高效，适合日常对话与简单任务'
FROM model_providers p WHERE p.name = 'OpenAI'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'gpt-4o-mini');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'Claude 3.5 Sonnet', 'claude-3-5-sonnet-20241022', 'function_call,streaming', 200000, 'available',
       3.0, 15.0, 'USD', 0, 'Anthropic 新一代主力模型，长上下文表现优秀'
FROM model_providers p WHERE p.name = 'Anthropic'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'claude-3-5-sonnet-20241022');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'Claude 3.5 Haiku', 'claude-3-5-haiku-20241022', 'streaming', 200000, 'available',
       0.8, 4.0, 'USD', 0, 'Anthropic 轻量快速模型'
FROM model_providers p WHERE p.name = 'Anthropic'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'claude-3-5-haiku-20241022');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, '通义千问 Qwen-Max', 'qwen-max', 'function_call,streaming', 32000, 'available',
       0.8, 2.0, 'USD', 0, '阿里云旗舰推理模型'
FROM model_providers p WHERE p.name = '阿里云通义千问'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'qwen-max');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, '通义千问 Qwen-Plus', 'qwen-plus', 'function_call,streaming', 128000, 'available',
       0.28, 0.92, 'USD', 0, '通义千问高性价比模型'
FROM model_providers p WHERE p.name = '阿里云通义千问'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'qwen-plus');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, '智谱 GLM-4', 'glm-4', 'function_call,streaming', 128000, 'available',
       1.0, 1.0, 'USD', 0, '智谱 AI 通用大模型'
FROM model_providers p WHERE p.name = '智谱AI'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'glm-4');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, '智谱 GLM-4-Flash', 'glm-4-flash', 'streaming', 128000, 'available',
       0.05, 0.05, 'USD', 0, '智谱免费轻量模型'
FROM model_providers p WHERE p.name = '智谱AI'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'glm-4-flash');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'DeepSeek Chat', 'deepseek-chat', 'function_call,streaming', 64000, 'available',
       0.05, 0.28, 'USD', 0, 'DeepSeek 通用对话模型'
FROM model_providers p WHERE p.name = 'DeepSeek'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'deepseek-chat');
INSERT INTO models (provider_id, name, model_id, capabilities, context_length, status,
                    input_price, output_price, currency, is_default, description)
SELECT p.id, 'DeepSeek Coder', 'deepseek-coder', 'function_call,streaming', 128000, 'available',
       0.14, 0.28, 'USD', 0, 'DeepSeek 代码生成专用模型'
FROM model_providers p WHERE p.name = 'DeepSeek'
AND NOT EXISTS (SELECT 1 FROM models m WHERE m.model_id = 'deepseek-coder');

-- 7a. 仅在库中尚无默认模型时，将 gpt-4o 设为默认，保持“全局唯一默认模型”不变量。
UPDATE models SET is_default = CASE WHEN model_id = 'gpt-4o' THEN 1 ELSE 0 END
WHERE (SELECT COUNT(*) FROM (SELECT id FROM models WHERE is_default = 1) t) = 0;

-- 8. Prompt 与初始版本
INSERT INTO prompts (name, description, category, tags, content, variables, version, status, created_by)
SELECT '智能客服助手', '通用智能客服系统提示词', 'customer_service', '["客服","问答","通用"]', '你是一位专业、耐心的智能客服助手。
请遵循以下原则：
1. 始终使用礼貌、友好的语气回复用户。
2. 当不确定答案时，诚实告知并建议联系人工客服。
3. 优先使用知识库中的信息回答，不要编造事实。
4. 回复简洁明了，避免长篇大论。

用户问题：{{question}}', '[{"name":"question","description":"用户提出的问题","type":"string"}]', 'v1.0', 'published', 'admin' WHERE NOT EXISTS (SELECT 1 FROM prompts WHERE name = '智能客服助手');
INSERT INTO prompt_versions (prompt_id, version, content, changelog, is_current, published_by, published_at)
SELECT p.id, 'v1.0', '你是一位专业、耐心的智能客服助手。
请遵循以下原则：
1. 始终使用礼貌、友好的语气回复用户。
2. 当不确定答案时，诚实告知并建议联系人工客服。
3. 优先使用知识库中的信息回答，不要编造事实。
4. 回复简洁明了，避免长篇大论。

用户问题：{{question}}', '初始版本', CASE WHEN p.version = 'v1.0' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM prompts p WHERE p.name = '智能客服助手'
AND NOT EXISTS (
  SELECT 1 FROM prompt_versions pv WHERE pv.prompt_id = p.id AND pv.version = 'v1.0'
);
INSERT INTO prompts (name, description, category, tags, content, variables, version, status, created_by)
SELECT '代码审查专家', '对代码进行专业审查并给出改进建议', 'development', '["代码","审查","开发"]', '你是一位资深代码审查专家。请对以下代码进行审查：

代码：
```{{language}}
{{code}}
```

请从以下维度分析：
1. 正确性：是否存在逻辑错误或边界问题
2. 性能：是否有可优化的空间
3. 安全性：是否存在潜在安全隐患
4. 可读性：命名、结构是否清晰
5. 给出具体改进建议', '[{"name":"language","description":"编程语言","type":"string"},{"name":"code","description":"待审查的代码","type":"text"}]', 'v1.0', 'published', 'admin' WHERE NOT EXISTS (SELECT 1 FROM prompts WHERE name = '代码审查专家');
INSERT INTO prompt_versions (prompt_id, version, content, changelog, is_current, published_by, published_at)
SELECT p.id, 'v1.0', '你是一位资深代码审查专家。请对以下代码进行审查：

代码：
```{{language}}
{{code}}
```

请从以下维度分析：
1. 正确性：是否存在逻辑错误或边界问题
2. 性能：是否有可优化的空间
3. 安全性：是否存在潜在安全隐患
4. 可读性：命名、结构是否清晰
5. 给出具体改进建议', '初始版本', CASE WHEN p.version = 'v1.0' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM prompts p WHERE p.name = '代码审查专家'
AND NOT EXISTS (
  SELECT 1 FROM prompt_versions pv WHERE pv.prompt_id = p.id AND pv.version = 'v1.0'
);
INSERT INTO prompts (name, description, category, tags, content, variables, version, status, created_by)
SELECT '文案润色助手', '润色和优化中文文案', 'writing', '["文案","润色","中文"]', '你是一位资深中文文案编辑。请对以下文案进行润色优化：

原文：
{{text}}

要求：
- 保持原意不变
- 语言更流畅、专业
- 突出核心卖点
- 控制在 {{max_length}} 字以内', '[{"name":"text","description":"原始文案","type":"text"},{"name":"max_length","description":"最大字数","type":"number"}]', 'v1.0', 'published', 'admin' WHERE NOT EXISTS (SELECT 1 FROM prompts WHERE name = '文案润色助手');
INSERT INTO prompt_versions (prompt_id, version, content, changelog, is_current, published_by, published_at)
SELECT p.id, 'v1.0', '你是一位资深中文文案编辑。请对以下文案进行润色优化：

原文：
{{text}}

要求：
- 保持原意不变
- 语言更流畅、专业
- 突出核心卖点
- 控制在 {{max_length}} 字以内', '初始版本', CASE WHEN p.version = 'v1.0' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM prompts p WHERE p.name = '文案润色助手'
AND NOT EXISTS (
  SELECT 1 FROM prompt_versions pv WHERE pv.prompt_id = p.id AND pv.version = 'v1.0'
);
INSERT INTO prompts (name, description, category, tags, content, variables, version, status, created_by)
SELECT '多语言翻译', '将文本翻译为指定语言', 'translation', '["翻译","多语言"]', '你是一位专业翻译。请将以下文本翻译为 {{target_language}}。
要求：
- 准确传达原意
- 符合目标语言表达习惯
- 保留专业术语

原文：
{{text}}', '[{"name":"target_language","description":"目标语言","type":"string"},{"name":"text","description":"待翻译文本","type":"text"}]', 'v1.0', 'draft', 'admin' WHERE NOT EXISTS (SELECT 1 FROM prompts WHERE name = '多语言翻译');
INSERT INTO prompt_versions (prompt_id, version, content, changelog, is_current, published_by, published_at)
SELECT p.id, 'v1.0', '你是一位专业翻译。请将以下文本翻译为 {{target_language}}。
要求：
- 准确传达原意
- 符合目标语言表达习惯
- 保留专业术语

原文：
{{text}}', '初始版本', CASE WHEN p.version = 'v1.0' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM prompts p WHERE p.name = '多语言翻译'
AND NOT EXISTS (
  SELECT 1 FROM prompt_versions pv WHERE pv.prompt_id = p.id AND pv.version = 'v1.0'
);

-- 9. 知识库、文档与分段（演示元数据）
INSERT INTO knowledge_bases (name, description, status, document_count, segment_count, embedding_model, chunk_method, chunk_size, chunk_overlap, retrieval_strategy, top_k, similarity_threshold, created_by)
SELECT '产品帮助中心', '产品使用文档、常见问题与操作指南', 'ready', 2, 4, 'text-embedding-ada-002', 'paragraph', 500, 50, 'hybrid', 5, 0.7, 'admin' WHERE NOT EXISTS (SELECT 1 FROM knowledge_bases WHERE name = '产品帮助中心');
INSERT INTO documents (knowledge_base_id, file_name, file_type, file_size, minio_path, status,
                       segment_count, word_count, error_message, uploaded_by, processed_at)
SELECT kb.id, '快速入门指南.md', 'md', '4.2 KB',
       'demo/快速入门指南.md', 'completed', 2,
       320, NULL, 'admin', CURRENT_TIMESTAMP
FROM knowledge_bases kb WHERE kb.name = '产品帮助中心'
AND NOT EXISTS (
  SELECT 1 FROM documents d
  WHERE d.knowledge_base_id = kb.id AND d.file_name = '快速入门指南.md'
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 1, '辰光Agent平台是一个一站式 AI Agent 管理平台，支持模型管理、Prompt 编排、知识库 RAG、工具调用和 Agent 版本发布。登录后，管理员可在左侧导航栏进入各模块。', 92, 46, 7
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '产品帮助中心' AND d.file_name = '快速入门指南.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 1
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 2, '快速创建第一个 Agent：进入「Agent 管理」点击「新建」，填写名称、选择绑定模型和知识库，配置系统提示词后保存即可。发布版本后可在对话测试中体验效果。', 79, 39, 4
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '产品帮助中心' AND d.file_name = '快速入门指南.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 2
);
INSERT INTO documents (knowledge_base_id, file_name, file_type, file_size, minio_path, status,
                       segment_count, word_count, error_message, uploaded_by, processed_at)
SELECT kb.id, '常见问题FAQ.md', 'md', '2.8 KB',
       'demo/常见问题FAQ.md', 'completed', 2,
       280, NULL, 'admin', CURRENT_TIMESTAMP
FROM knowledge_bases kb WHERE kb.name = '产品帮助中心'
AND NOT EXISTS (
  SELECT 1 FROM documents d
  WHERE d.knowledge_base_id = kb.id AND d.file_name = '常见问题FAQ.md'
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 1, '如何重置密码？管理员可在「用户管理」中对指定用户执行重置密码操作，重置后密码为 123456，建议用户首次登录后修改。', 59, 29, 7
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '产品帮助中心' AND d.file_name = '常见问题FAQ.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 1
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 2, '知识库支持哪些文件格式？目前支持 TXT、Markdown、PDF、DOCX、HTML、CSV 六种格式，单个文件建议不超过 10MB。', 68, 34, 4
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '产品帮助中心' AND d.file_name = '常见问题FAQ.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 2
);
INSERT INTO knowledge_bases (name, description, status, document_count, segment_count, embedding_model, chunk_method, chunk_size, chunk_overlap, retrieval_strategy, top_k, similarity_threshold, created_by)
SELECT '公司规章制度', '公司内部制度、考勤、报销等规范文档', 'ready', 1, 2, 'text-embedding-ada-002', 'fixed', 500, 50, 'vector', 3, 0.75, 'admin' WHERE NOT EXISTS (SELECT 1 FROM knowledge_bases WHERE name = '公司规章制度');
INSERT INTO documents (knowledge_base_id, file_name, file_type, file_size, minio_path, status,
                       segment_count, word_count, error_message, uploaded_by, processed_at)
SELECT kb.id, '员工考勤制度.pdf', 'pdf', '156 KB',
       'demo/员工考勤制度.pdf', 'completed', 2,
       410, NULL, 'admin', CURRENT_TIMESTAMP
FROM knowledge_bases kb WHERE kb.name = '公司规章制度'
AND NOT EXISTS (
  SELECT 1 FROM documents d
  WHERE d.knowledge_base_id = kb.id AND d.file_name = '员工考勤制度.pdf'
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 1, '公司实行标准工时制，工作日为周一至周五，上午 9:00 至下午 18:00，午休 12:00-13:30。迟到 30 分钟以内扣半天年假，超过 30 分钟计旷工半天。', 83, 41, 7
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '公司规章制度' AND d.file_name = '员工考勤制度.pdf'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 1
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 2, '报销流程：员工在 OA 系统提交报销单，附发票原件照片，经部门主管审批后转交财务复核，一般 5 个工作日内到账。单次报销超过 5000 元需总监加签。', 75, 37, 4
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '公司规章制度' AND d.file_name = '员工考勤制度.pdf'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 2
);
INSERT INTO knowledge_bases (name, description, status, document_count, segment_count, embedding_model, chunk_method, chunk_size, chunk_overlap, retrieval_strategy, top_k, similarity_threshold, created_by)
SELECT '技术知识库', '研发团队技术文档、架构设计与最佳实践', 'indexing', 1, 2, 'text-embedding-ada-002', 'sentence', 300, 30, 'hybrid', 5, 0.7, 'admin' WHERE NOT EXISTS (SELECT 1 FROM knowledge_bases WHERE name = '技术知识库');
INSERT INTO documents (knowledge_base_id, file_name, file_type, file_size, minio_path, status,
                       segment_count, word_count, error_message, uploaded_by, processed_at)
SELECT kb.id, '后端架构设计.md', 'md', '6.5 KB',
       'demo/后端架构设计.md', 'completed', 2,
       580, NULL, 'admin', CURRENT_TIMESTAMP
FROM knowledge_bases kb WHERE kb.name = '技术知识库'
AND NOT EXISTS (
  SELECT 1 FROM documents d
  WHERE d.knowledge_base_id = kb.id AND d.file_name = '后端架构设计.md'
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 1, '后端采用 FastAPI + SQLAlchemy 2.0 异步架构，按模块划分 model/schema/repository/service/api 五层结构。数据库支持 MySQL 8.4，缓存使用 Redis，对象存储使用 MinIO。', 122, 61, 7
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '技术知识库' AND d.file_name = '后端架构设计.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 1
);
INSERT INTO segments (knowledge_base_id, document_id, position, content,
                      word_count, token_count, hit_count)
SELECT kb.id, d.id, 2, '认证采用 JWT Bearer Token，登录态与验证码存储于 Redis。接口统一返回 ResponseSchema 结构 {code, message, data}，业务异常通过 BizException 抛出。', 109, 54, 4
FROM knowledge_bases kb
JOIN documents d ON d.knowledge_base_id = kb.id
WHERE kb.name = '技术知识库' AND d.file_name = '后端架构设计.md'
AND NOT EXISTS (
  SELECT 1 FROM segments s WHERE s.document_id = d.id AND s.position = 2
);

-- 10. 工具
INSERT INTO tools (name, description, type, status, config, function_definition, call_count_7d, success_rate, avg_latency, created_by)
SELECT '天气查询', '查询指定城市的实时天气信息', 'http_api', 'enabled', '{"method":"GET","url":"https://api.weather.example.com/current","headers":{"X-API-Key":"demo-key"}}', '{"name":"get_weather","description":"查询指定城市的天气","parameters":{"type":"object","properties":{"city":{"type":"string","description":"城市名称，如 北京"}},"required":["city"]}}', 128, 98.5, 230, 'admin' WHERE NOT EXISTS (SELECT 1 FROM tools WHERE name = '天气查询');
INSERT INTO tools (name, description, type, status, config, function_definition, call_count_7d, success_rate, avg_latency, created_by)
SELECT '网络搜索', '调用搜索引擎获取最新信息', 'http_api', 'enabled', '{"method":"POST","url":"https://api.search.example.com/v1/search"}', '{"name":"web_search","description":"搜索互联网信息","parameters":{"type":"object","properties":{"query":{"type":"string","description":"搜索关键词"},"num":{"type":"integer","description":"返回结果数","default":5}},"required":["query"]}}', 356, 95.2, 480, 'admin' WHERE NOT EXISTS (SELECT 1 FROM tools WHERE name = '网络搜索');
INSERT INTO tools (name, description, type, status, config, function_definition, call_count_7d, success_rate, avg_latency, created_by)
SELECT '计算器', '执行数学表达式计算', 'builtin', 'enabled', '{"precision":10}', '{"name":"calculator","description":"计算数学表达式","parameters":{"type":"object","properties":{"expression":{"type":"string","description":"数学表达式，如 2+3*4"}},"required":["expression"]}}', 89, 99.8, 12, 'admin' WHERE NOT EXISTS (SELECT 1 FROM tools WHERE name = '计算器');
INSERT INTO tools (name, description, type, status, config, function_definition, call_count_7d, success_rate, avg_latency, created_by)
SELECT '代码执行器', '在沙箱环境中执行 Python 代码并返回结果', 'builtin', 'disabled', '{"timeout":30,"memory_limit":"512M"}', '{"name":"run_code","description":"执行 Python 代码","parameters":{"type":"object","properties":{"code":{"type":"string","description":"Python 代码"}},"required":["code"]}}', 0, 0.0, 0, 'admin' WHERE NOT EXISTS (SELECT 1 FROM tools WHERE name = '代码执行器');

-- 11. Agent 与初始版本
INSERT INTO agents (name, description, type, status, model_id, config,
                    success_rate, call_count_7d, version, created_by)
SELECT '智能客服助手', '基于知识库的智能客服，回答产品使用问题', 'conversation', 'active',
       m.id, '{"system_prompt":"你是辰光Agent平台的智能客服助手，请基于知识库回答用户问题。","temperature":0.7,"max_tokens":2048,"knowledge_base":"产品帮助中心"}', 96.8, 1240,
       'v1.2', 'admin'
FROM models m WHERE m.model_id = 'gpt-4o'
AND NOT EXISTS (SELECT 1 FROM agents a WHERE a.name = '智能客服助手');
INSERT INTO agent_versions (agent_id, version, config, changelog, is_current, published_by, published_at)
SELECT a.id, 'v1.2', '{"system_prompt":"你是辰光Agent平台的智能客服助手，请基于知识库回答用户问题。","temperature":0.7,"max_tokens":2048,"knowledge_base":"产品帮助中心"}',
       '初始发布版本', CASE WHEN a.version = 'v1.2' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM agents a WHERE a.name = '智能客服助手'
AND NOT EXISTS (
  SELECT 1 FROM agent_versions av WHERE av.agent_id = a.id AND av.version = 'v1.2'
);
INSERT INTO agents (name, description, type, status, model_id, config,
                    success_rate, call_count_7d, version, created_by)
SELECT '代码审查助手', '自动审查代码质量并给出改进建议', 'analysis', 'active',
       m.id, '{"system_prompt":"你是资深代码审查专家，从正确性、性能、安全、可读性维度审查代码。","temperature":0.3,"max_tokens":4096}', 92.3, 568,
       'v1.0', 'admin'
FROM models m WHERE m.model_id = 'deepseek-chat'
AND NOT EXISTS (SELECT 1 FROM agents a WHERE a.name = '代码审查助手');
INSERT INTO agent_versions (agent_id, version, config, changelog, is_current, published_by, published_at)
SELECT a.id, 'v1.0', '{"system_prompt":"你是资深代码审查专家，从正确性、性能、安全、可读性维度审查代码。","temperature":0.3,"max_tokens":4096}',
       '初始发布版本', CASE WHEN a.version = 'v1.0' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM agents a WHERE a.name = '代码审查助手'
AND NOT EXISTS (
  SELECT 1 FROM agent_versions av WHERE av.agent_id = a.id AND av.version = 'v1.0'
);
INSERT INTO agents (name, description, type, status, model_id, config,
                    success_rate, call_count_7d, version, created_by)
SELECT '营销文案生成器', '根据产品信息生成营销推广文案', 'creative', 'active',
       m.id, '{"system_prompt":"你是资深营销文案编辑，擅长撰写吸引人的产品推广文案。","temperature":0.9,"max_tokens":1500}', 88.5, 320,
       'v1.1', 'admin'
FROM models m WHERE m.model_id = 'qwen-plus'
AND NOT EXISTS (SELECT 1 FROM agents a WHERE a.name = '营销文案生成器');
INSERT INTO agent_versions (agent_id, version, config, changelog, is_current, published_by, published_at)
SELECT a.id, 'v1.1', '{"system_prompt":"你是资深营销文案编辑，擅长撰写吸引人的产品推广文案。","temperature":0.9,"max_tokens":1500}',
       '初始发布版本', CASE WHEN a.version = 'v1.1' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM agents a WHERE a.name = '营销文案生成器'
AND NOT EXISTS (
  SELECT 1 FROM agent_versions av WHERE av.agent_id = a.id AND av.version = 'v1.1'
);
INSERT INTO agents (name, description, type, status, model_id, config,
                    success_rate, call_count_7d, version, created_by)
SELECT '数据分析助手', '帮助分析数据并生成可视化报告建议', 'analysis', 'draft',
       m.id, '{"system_prompt":"你是数据分析专家，能够解读数据并给出业务洞察。","temperature":0.5,"max_tokens":3000}', 0.0, 0,
       'v0.1', 'admin'
FROM models m WHERE m.model_id = 'claude-3-5-sonnet-20241022'
AND NOT EXISTS (SELECT 1 FROM agents a WHERE a.name = '数据分析助手');
INSERT INTO agent_versions (agent_id, version, config, changelog, is_current, published_by, published_at)
SELECT a.id, 'v0.1', '{"system_prompt":"你是数据分析专家，能够解读数据并给出业务洞察。","temperature":0.5,"max_tokens":3000}',
       '初始发布版本', CASE WHEN a.version = 'v0.1' THEN 1 ELSE 0 END, 'admin', CURRENT_TIMESTAMP
FROM agents a WHERE a.name = '数据分析助手'
AND NOT EXISTS (
  SELECT 1 FROM agent_versions av WHERE av.agent_id = a.id AND av.version = 'v0.1'
);

COMMIT;

-- 全新库执行后的预期数量：
-- permissions=51, roles=2, users=1, role_permissions=60, user_roles=1
-- model_providers=5, models=10, prompts=4, prompt_versions=4
-- knowledge_bases=3, documents=4, segments=8, tools=4, agents=4, agent_versions=4
