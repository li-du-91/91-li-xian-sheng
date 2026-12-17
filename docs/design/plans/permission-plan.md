# 权限模块计划书（permission）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.4、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

权限模块负责**权限 CRUD**。权限是 RBAC 的最小授权单元（`模块:动作` 权限码），通过角色间接授予用户。

- **职责**：创建/查询/更新/删除权限。
- **依赖**：`core/permissions.py`（51 项权限码单一数据源）。
- **被依赖**：`role`（权限分配）、授权校验（`require_permission(code)`）。

## 2. 架构设计

- **分层**：五件套齐备。
- **授权**：全部接口挂 `require_permission(code)`：`permission:read` / `permission:create` / `permission:update` / `permission:delete`。
- **权限码单一数据源**：`core/permissions.py:PERMISSION_DEFS`（51 项）供种子数据、启动路由自检、测试共用，避免漂移。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/permissions` | 创建权限 | `permission:create` |
| GET | `/api/v1/permissions` | 所有权限列表 | `permission:read` |
| GET | `/api/v1/permissions/search` | 分页搜索权限 | `permission:read` |
| GET | `/api/v1/permissions/{permission_id}` | 权限详情 | `permission:read` |
| PUT | `/api/v1/permissions/{permission_id}` | 更新权限 | `permission:update` |
| DELETE | `/api/v1/permissions/{permission_id}` | 删除权限 | `permission:delete` |

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/system/Permissions.tsx`（权限管理）。

**Permissions.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：系统管理 > 权限管理         [＋ 新建权限] │
├──────────────────────────────────────────────┤
│ [关键字搜索________]  [模块筛选▾]              │
├──────────────────────────────────────────────┤
│ 表格：权限码 | 名称 | 描述 | 模块 | 操作        │
│  （权限码以 tag 展示，如 agent:create）        │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

- **交互要点**：
  - 新建/编辑权限弹窗：权限码（`code`，格式 `模块:动作`）、名称、描述。
  - 权限码以彩色 tag 展示，按模块分组筛选。
  - 删除权限前确认；权限删除后相关 `role_permissions` 级联清理。
  - 侧边栏「系统管理 > 权限管理」按 `permission:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Permission {
        +int id
        +str code
        +str name
        +str description
    }
    class Role {
        +int id
        +str code
        +str name
    }
    Permission "M" --> "N" Role : role_permissions
    note for Permission "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : has
    ROLES ||--o{ ROLE_PERMISSIONS : has

    PERMISSIONS {
        bigint id PK
        varchar_100 code UK
        varchar_100 name
        varchar_200 description "可空"
        datetime created_at
        datetime updated_at
    }
    ROLES {
        bigint id PK
        varchar_100 code UK
        varchar_100 name
    }
    ROLE_PERMISSIONS {
        bigint role_id PK "FK → roles.id CASCADE"
        bigint permission_id PK "FK → permissions.id CASCADE"
    }
```

### 4.3 字段说明

- `code`：唯一，权限码，格式 `模块:动作`（如 `agent:create`）。
- `role_permissions`：复合主键 `(role_id, permission_id)`，`ondelete=CASCADE`。

## 5. 业务规则

1. `code` 唯一（重复创建失败）。
2. 权限码命名约定 `模块:动作`（全小写），标准动作 `read/create/update/delete` + 模块特有动作。
3. 51 项权限码由 `init_data.py` 幂等写入（不存在才插入）；新增权限码需同步 `core/permissions.py:PERMISSION_DEFS`。
4. 删除权限自动级联清理 `role_permissions` 关联。

## 6. 验收标准

1. 未登录访问 `/permissions/*` → 401；无 `permission:read` → 403。
2. 创建权限 `code` 重复被拦截。
3. 51 项权限码种子可重复执行（幂等），不产生重复数据。
4. 删除权限后 `role_permissions` 无残留。
5. 前端权限页按 `permission:read` 渲染。
