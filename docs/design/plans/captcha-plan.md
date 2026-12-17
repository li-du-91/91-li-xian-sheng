# 验证码模块计划书（captcha）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.1。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

验证码模块提供**图形验证码**，是登录的前置防线（防爆破）。验证码不在数据库持久化，存于**缓存**（fakeredis / Redis），以随机 `key` 标识。

- **职责**：生成图形验证码、校验验证码。
- **依赖**：缓存客户端（`infra/redis_cache.py`）。
- **被依赖**：`auth`（登录时校验）。

## 2. 架构设计

- **分层**：`api.py`（路由）→ `service.py`（生成/校验逻辑）。无 `repository.py`/`model.py`（无表）。
- **存储**：缓存，键为随机 `key`，值为验证码答案（含过期时间）；GET 返回 `{key, image}`，登录以 `captcha_key` 回传。
- **接口层级**：两个接口均为**公开接口**（`PUBLIC_ENDPOINTS` 白名单内）。

**API 契约**：

| 方法 | 路径 | 说明 | 层级 |
|---|---|---|---|
| GET | `/api/v1/captcha` | 获取验证码，返回 `{key, image}`（image 为 base64 图片） | 公开 |
| POST | `/api/v1/captcha` | 验证验证码 | 公开 |

**错误码**（`captcha/service.py`）：`10001` 验证码不存在或已过期 / `10002` 验证码错误。⚠️ `10002` 与 auth「用户不存在」语义撞车（见 [auth-plan.md](auth-plan.md)）。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/Login.tsx` 内的验证码控件（与 auth 共用登录页）。
- **组件**：图片验证码（base64）+ 输入框 + 「换一张」。
- **交互要点**：
  - 页面加载 / 登录失败后自动刷新验证码；
  - 点击验证码图片或「换一张」重新 `GET /captcha`；
  - 验证码输入框通常为 4~6 位字符，blur 校验非空。
- **设计系统**：验证码图与输入框等高、居中对齐，遵循 `ChenguangAgentDesign.md` 表单规范。

## 4. 数据库设计

**无持久化数据表**。缓存结构（概念模型，替代类图/ER 图）：

```mermaid
classDiagram
    class CaptchaCacheEntry {
        +key: string   // 随机标识，返回给前端
        +code: string  // 验证码答案
        +ttl: number   // 过期时间（秒）
    }
```

- 键值对：`{key} → {code}`，带 TTL；验证成功即删除（一次性）。
- fakeredis 为内存实现，接口与 Redis 一致，可无缝切换真实 Redis。

## 5. 业务规则

1. 每次 `GET /captcha` 生成新的随机 `key` 与图形，覆盖/新写缓存。
2. `POST /captcha` 校验：`key` 不存在或已过期、`code` 不匹配均判定失败。
3. 验证码一次性使用，校验成功即失效。

## 6. 验收标准

1. `GET /captcha` 返回合法 base64 图片与唯一 `key`。
2. 正确 `key+code` 校验通过，错误或过期校验失败。
3. 两个接口无需 token 可访问。
4. 验证码校验失败时登录被拒绝（与 auth 联调）。
