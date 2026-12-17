# 用户模块计划书（user）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.2、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

用户模块负责**用户 CRUD + 角色分配 + 当前用户信息**，是 RBAC 的「主体」一端（`User ──M:N──> Role`）。

- **职责**：创建/查询/删除用户、分配/撤销角色、查询当前登录用户及其权限。
- **依赖**：`role`（角色分配、多对多查询）、`core/deps.py`（`get_current_user`）。
- **被依赖**：`auth`（登录查用户）、全平台鉴权（`get_current_user`）。

## 2. 架构设计

- **分层**：五件套齐备。`repository.py` 继承 `BaseRepository`，提供按 username/email 查询。
- **认证/授权**：
  - `GET /users/me`、`GET /users/me/permissions` 为 **auth-only**（仅登录，无权限码）。
  - 其余接口挂 `require_permission(code)`：创建 `user:create`、读 `user:read`、删 `user:delete`、分配角色 `user:assign_role`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/users` | 创建用户 | `user:create` |
| GET | `/api/v1/users` | 用户列表（offset/limit） | `user:read` |
| GET | `/api/v1/users/search` | 分页搜索用户（page/page_size） | `user:read` |
| GET | `/api/v1/users/me` | 当前登录用户信息 | auth-only |
| GET | `/api/v1/users/me/permissions` | 当前用户权限码（`{is_superuser, permissions[]}`） | auth-only |
| GET | `/api/v1/users/{user_id}` | 用户详情 | `user:read` |
| DELETE | `/api/v1/users/{user_id}` | 删除用户 | `user:delete` |
| PUT | `/api/v1/users/{user_id}/roles` | 分配角色 | `user:assign_role` |
| GET | `/api/v1/users/{user_id}/roles` | 用户角色列表 | `user:read` |

> `GET /users` 用 `offset/limit`，`GET /users/search` 用 `page/page_size`，前端按各接口实际签名对接（PRD §3.5）。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/system/Users.tsx`（用户管理）、`app/src/pages/Profile.tsx`（个人信息，auth-only）。

**Users.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：系统管理 > 用户管理          [＋ 新建用户] │
├──────────────────────────────────────────────┤
│ [关键字搜索________]  [角色筛选▾]               │
├──────────────────────────────────────────────┤
│ 表格：用户名 | 邮箱 | 角色 | 状态 | 最后登录 | 操作 │
│  （行交替背景 #F9F9F9；hover 显示 删除/分配角色）  │
├──────────────────────────────────────────────┤
│ 分页：< 1 2 3 ... >   共 N 条                  │
└──────────────────────────────────────────────┘
```

- **交互要点**：
  - 新建用户弹窗：用户名/邮箱/密码/角色多选；blur 校验用户名、邮箱唯一。
  - 行 hover 显示「分配角色」「删除」；删除需确认弹窗（确认按钮亮红）。
  - `Profile.tsx` 展示当前用户信息（用户名/邮箱/角色/权限），auth-only。
  - 侧边栏「系统管理 > 用户管理」按 `user:read` 权限渲染（无权限隐藏）。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class User {
        +int id
        +str username
        +str email
        +str hashed_password
        +bool is_active
        +bool is_superuser
        +datetime last_login
        +list roles
    }
    class Role {
        +int id
        +str code
        +str name
        +str description
        +list permissions
    }
    User "M" --> "N" Role : user_roles
    note for User "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    USERS ||--o{ USER_ROLES : has
    ROLES ||--o{ USER_ROLES : has

    USERS {
        bigint id PK
        varchar_50 username UK "索引"
        varchar_100 email UK "索引"
        varchar_255 hashed_password
        boolean is_active "默认 true"
        boolean is_superuser "默认 false"
        datetime last_login "可空"
        datetime created_at
        datetime updated_at
    }
    ROLES {
        bigint id PK
        varchar_100 code UK
        varchar_100 name
        varchar_200 description "可空"
    }
    USER_ROLES {
        bigint user_id PK "FK → users.id CASCADE"
        bigint role_id PK "FK → roles.id CASCADE"
    }
```

### 4.3 字段说明

- `username` / `email`：唯一 + 索引。
- `hashed_password`：bcrypt 哈希（255）。
- `is_active`：默认 true，false 时无法登录（`get_current_user` 校验）。
- `is_superuser`：默认 false；true 时 RBAC 直接放行（绕过权限码）。
- `last_login`：可空，登录成功时更新。
- `user_roles`：复合主键 `(user_id, role_id)`，`ondelete=CASCADE` 防重复。

## 5. 业务规则

1. 用户名/邮箱唯一（重复创建失败）；密码 bcrypt 存储。
2. `is_active=false` 的用户无法登录（`get_current_user` 抛 401）。
3. 用户有效权限 = 其所有角色权限码的**并集**（`get_user_permission_codes`，内存操作，无额外 DB 查询）。
4. `/users/me/permissions` 返回 `{is_superuser, permissions[]}`；超管返回全部权限码。

## 6. 验收标准

1. 未登录访问 `/users/*` → 401；登录但无 `user:read` → 403。
2. 创建用户用户名/邮箱重复被拦截。
3. 分配/撤销角色后，用户权限码并集正确变化。
4. `/users/me/permissions` 对普通用户返回其角色权限码并集，对超管返回全量。
5. 前端用户管理页按 `user:read` 渲染，删除/分配角色按对应权限码显示。
