# 角色模块计划书（role）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.3、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

角色模块负责**角色 CRUD + 权限分配**，是 RBAC 的「桥梁」一端（`Role ──M:N──> Permission`）。

- **职责**：创建/查询/更新/删除角色、分配/撤销角色权限。
- **依赖**：`permission`（权限多对多）、`core/permissions.py`（权限码清单）。
- **被依赖**：`user`（用户分配角色）、授权校验（`require_permission` 经角色取权限码）。

## 2. 架构设计

- **分层**：五件套齐备。`role_permissions` 关联表定义于 `model.py`，`Role.permissions` 用 `lazy="selectin"` 立即加载。
- **授权**：全部接口挂 `require_permission(code)`：`role:read` / `role:create` / `role:update` / `role:delete` / `role:assign_permission`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/roles` | 创建角色 | `role:create` |
| GET | `/api/v1/roles` | 角色列表 | `role:read` |
| GET | `/api/v1/roles/search` | 分页搜索角色 | `role:read` |
| GET | `/api/v1/roles/{role_id}` | 角色详情 | `role:read` |
| PUT | `/api/v1/roles/{role_id}` | 更新角色 | `role:update` |
| DELETE | `/api/v1/roles/{role_id}` | 删除角色 | `role:delete` |
| PUT | `/api/v1/roles/{role_id}/permissions` | 更新角色权限 | `role:assign_permission` |

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/system/Roles.tsx`（角色管理）。

**Roles.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：系统管理 > 角色管理          [＋ 新建角色] │
├──────────────────────────────────────────────┤
│ [关键字搜索________]                          │
├──────────────────────────────────────────────┤
│ 表格：编码 | 名称 | 描述 | 权限数 | 操作          │
│  （hover 显示 编辑/删除/分配权限）               │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

- **交互要点**：
  - 新建/编辑角色弹窗：编码（`code`，唯一）、名称、描述。
  - 「分配权限」打开权限勾选面板（按模块分组，全选/反选），提交 `PUT /roles/{id}/permissions`。
  - 删除角色前确认弹窗；`admin` 等预置角色建议前端提示谨慎操作。
  - 侧边栏「系统管理 > 角色管理」按 `role:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Role {
        +int id
        +str code
        +str name
        +str description
        +list permissions
    }
    class Permission {
        +int id
        +str code
        +str name
        +str description
    }
    Role "M" --> "N" Permission : role_permissions
    note for Role "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    ROLES ||--o{ ROLE_PERMISSIONS : has
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : has

    ROLES {
        bigint id PK
        varchar_100 code UK
        varchar_100 name
        varchar_200 description "可空"
        datetime created_at
        datetime updated_at
    }
    PERMISSIONS {
        bigint id PK
        varchar_100 code UK
        varchar_100 name
        varchar_200 description "可空"
    }
    ROLE_PERMISSIONS {
        bigint role_id PK "FK → roles.id CASCADE"
        bigint permission_id PK "FK → permissions.id CASCADE"
    }
```

### 4.3 字段说明

- `code`：唯一，角色编码（如 `admin`、`operator`）。
- `role_permissions`：复合主键 `(role_id, permission_id)` 天然防重复，`ondelete=CASCADE`。

## 5. 业务规则

1. `code` 唯一（重复创建失败）。
2. 角色权限通过 `role_permissions` 多对多维护；更新权限 = 整体替换该角色的权限集合。
3. 预置角色：`admin`（绑定全部 51 项权限码）、`operator`（绑定全部 `*:read`），由 `init_data.py` 幂等写入。
4. 删除角色自动级联清理 `role_permissions` 与 `user_roles` 关联（`ondelete=CASCADE`）。

## 6. 验收标准

1. 未登录访问 `/roles/*` → 401；无 `role:read` → 403。
2. 创建角色 `code` 重复被拦截。
3. 分配/撤销角色权限后，拥有该角色的用户权限码并集正确变化。
4. 删除角色后关联表无残留。
5. 前端角色页按 `role:read` 渲染，分配权限按 `role:assign_permission` 显示。
