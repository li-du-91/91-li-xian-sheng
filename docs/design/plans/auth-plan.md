# 认证模块计划书（auth）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.1、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

认证模块负责**登录认证**：校验验证码 + 用户名密码 → 签发 JWT。它是全平台访问控制的入口，与 `captcha`（验证码）模块紧密协作。

- **职责**：登录（`POST /auth/login`）、签发 `access_token`。
- **依赖**：`captcha`（登录前先校验验证码）、`user`（校验用户/密码/状态）。
- **被依赖**：全平台所有受保护接口（JWT 由 `core/deps.py:get_current_user` 统一校验）。

## 2. 架构设计

- **分层**：`api.py`（路由）→ `service.py`（登录逻辑：验验证码 → 查用户 → 验密码 → 签 JWT）→ `user` 模块 Repository（读用户）。无独立 `repository.py`/`model.py`（无持久化表）。
- **认证机制**：JWT（HS256），payload 含 `sub`（用户 id）/`username`/`email`；密码 bcrypt 哈希校验；成功后返回 `{access_token, token_type:"bearer"}`。
- **会话有效期**：硬过期，到期强制重登录；时长抽为配置项 `ACCESS_TOKEN_EXPIRE_MINUTES`（默认可调，如 8 小时）。refresh token / 滑动续期列为遗留。
- **接口层级**：登录为**公开接口**（在 `PUBLIC_ENDPOINTS` 白名单内），无需权限码。

**API 契约**：

| 方法 | 路径 | 说明 | 层级 |
|---|---|---|---|
| POST | `/api/v1/auth/login` | 登录，返回 `access_token` | 公开 |

**错误码**（`auth/service.py`）：`10002` 用户不存在 / `10003` 密码错误 / `10004` 用户已被禁用。验证码由 captcha 模块校验，其错误码 `10001`（验证码不存在或已过期）/`10002`（验证码错误）为普通业务异常（HTTP 200）。⚠️ `10002` 在 auth（用户不存在）与 captcha（验证码错误）两处**语义撞车**，为既有隐患，落地时需规避。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/Login.tsx`（登录页独立于主布局，未登录时唯一可达页）。
- **页面布局**（居中卡片式授权表单）：

```
┌──────────────────────────────────┐
│        辰光 Agent 平台（Logo）     │
│  ┌────────────────────────────┐  │
│  │  用户名  [____________]     │  │
│  │  密码    [____________]     │  │
│  │  验证码  [____]  [图片验证码] │  │
│  │  [       登 录       ]      │  │
│  │  （错误提示：居中）          │  │
│  └────────────────────────────┘  │
└──────────────────────────────────┘
```

- **交互要点**：
  - 进入页面即请求 `GET /captcha`，渲染 base64 图片；点击图片/「换一张」刷新验证码。
  - 提交 `{username, password, captcha_key, captcha_code}`；表单 blur 校验必填。
  - 登录成功：保存 `access_token` 到前端存储 → 拉取 `/users/me/permissions` → 跳转 `/dashboard`。
  - 登录失败：按 body.code 提示（验证码错误 / 密码错误 / 账号禁用）。
- **设计系统**：沿用 `ChenguangAgentDesign.md`（原色 `#2C3E50` 标题、暖金 `#EFA47F` CTA 按钮、错误提示居中）。

## 4. 数据库设计

**无持久化数据表**。认证状态完全由客户端持有 JWT，服务端无会话表：

- JWT 自包含（`sub`/`username`/`email` + 过期时间），校验为无状态操作。
- 用户密码哈希存于 `users.hashed_password`（属 `user` 模块，见 [user-plan.md](user-plan.md)）。

**登录时序（概念模型，替代类图）**：

```mermaid
sequenceDiagram
    participant C as 前端 Login.tsx
    participant A as auth/api
    participant CAP as captcha 模块
    participant U as user 模块
    C->>CAP: GET /captcha
    CAP-->>C: {key, image(base64)}
    C->>A: POST /auth/login {username,password,captcha_key,captcha_code}
    A->>CAP: 校验验证码(captcha_key, captcha_code)
    alt 验证码错误
        CAP-->>A: 拒绝
        A-->>C: {code, message}
    end
    A->>U: 查用户(username) + 校验 is_active
    A->>A: bcrypt 校验密码
    A->>A: 签发 JWT(HS256)
    A-->>C: {access_token, token_type}
```

## 5. 业务规则

1. 登录必填 `captcha_key` + `captcha_code`，验证码校验失败则拒绝登录。
2. 用户不存在（10002）/ 密码错误（10003）/ 账号禁用（10004）分别返回对应业务错误码。
3. `is_active=False` 的用户无法登录。
4. 登录成功后签发 JWT；后续请求带 `Authorization: Bearer <token>`。

## 6. 验收标准

1. 正确账号 + 正确验证码登录成功，返回 `access_token`。
2. 验证码错误（captcha `10002`）/ 用户不存在（auth `10002`）/ 密码错误（`10003`）/ 账号禁用（`10004`）分别返回对应错误码，均不签发 token。
3. 未携带 token 访问任一受保护接口 → HTTP 401。
4. token 过期后访问受保护接口 → HTTP 401。
5. 登录接口无需 token 即可访问（公开白名单生效）。
6. 登录响应结构 `{code, message, data:{access_token, token_type}}` 与 PRD 一致。
