# 辰光Agent平台 — 项目说明书 V3（全量版）

> 本文档是 V1（`docs/PROJECT_SPEC.md`，仅 RBAC 模块 + 前端架构详述）与
> V2（`docs/prd/PROJECT_SPEC_V2.md`，11 模块全量说明书 + RBAC 权限增量需求）的**整合全量版**。
> 面向接手本仓库的开发者，既是需求依据、也是代码索引。
>
> 整合原则：以 V2 正文为「当前状态」主干（11 模块、接口与数据模型以
> `src/modules/*/api.py`、`model.py` 实际代码为准），回填 V1 独有的前端架构细节、
> 前端类型定义、设计文档索引与前端变更记录，并完整并入 V2 第十一章 RBAC 权限增量需求
> 与智能助手预留。两版存在矛盾处以 V2 为准（默认 SQLite/fakeredis、业务模块已实现、
> MinIO 新增、前端已对接真实 API）。

- **文档版本**：V3.0
- **更新日期**：2026-12-18
- **整合来源**：`docs/PROJECT_SPEC.md`（V1）+ `docs/prd/PROJECT_SPEC_V2.md`（V2）
- **覆盖范围**：认证 / 验证码 / 用户 / 角色 / 权限 / 供应商 / 模型 / 提示词 / 知识库 / 工具 / 智能体（11 模块）+ RBAC 权限增量需求 + 智能助手预留
- **本文档不含**：对话（Conversations）、分析（Analytics）—— 前端已有原型页面，后端尚未实现，见「七、待规划功能」

---

## 一、项目概述

辰光Agent平台是一个**企业级 AI Agent 管理平台**，提供 Agent 全生命周期管理、知识库（RAG）管理、Prompt 工程、模型管理、工具编排等能力。

项目采用**前后端分离**架构：

- **后端**：Python 3.13 + FastAPI（异步），位于根目录 `src/`
- **前端**：React 19 + TypeScript + Vite，位于 `app/` 目录
- **数据库**：本地开发免 Docker，默认 `sqlite+aiosqlite:///./chenguang.db`；可选 MySQL（SQLAlchemy 异步 ORM）
- **缓存**：默认 fakeredis（内存实现，接口与 Redis 一致）；可选真实 Redis（验证码存储等）
- **对象存储**：MinIO（知识库文档）
- **数据库迁移**：Alembic

### 1.1 当前开发状态

| 层 | 状态 |
|---|---|
| 后端 — RBAC 模块（用户/角色/权限/认证/验证码） | ✅ 已实现 |
| 后端 — 业务模块（供应商/模型/提示词/知识库/工具/智能体） | ✅ 已实现 |
| 后端 — 对话（Conversations）/ 分析（Analytics） | ❌ 待实现 |
| 后端 — RBAC 权限增强（认证补全 + 授权） | ✅ 已实现（见十一） |
| 前端 — 全部页面 UI | ✅ 已实现（含对话/分析原型页） |
| 前端 — 对接真实后端 API | ✅ 已实现（`VITE_USE_MOCK=false`） |

---

## 二、目录结构

```
chenguang-agent-platform/
├── .env / .env.example          # 后端环境变量
├── alembic.ini                  # Alembic配置
├── alembic/                     # 数据库迁移脚本
├── requirements.txt             # Python依赖
├── start.bat                    # 一键启动（GBK 编码 + CRLF）
├── bootstrap_db.py              # 建库/迁移/损坏时备份重建
├── init_data.py                 # 演示数据（幂等）
├── wait_ready.py                # 服务就绪探测
├── src/                         # ===== 后端源码 =====
│   ├── main.py                  # FastAPI入口，注册路由/中间件/异常处理
│   ├── core/                    # 核心基础设施
│   │   ├── config.py            # 配置管理（pydantic-settings，DATABASE_URL 硬编码 SQLite）
│   │   ├── base_model.py        # ORM基类（id + created_at + updated_at）
│   │   ├── base_repository.py   # 通用Repository（CRUD + 分页搜索）
│   │   ├── base_schema.py       # 通用响应Schema（ResponseSchema + PageResult）
│   │   ├── deps.py              # 依赖注入（get_current_user, PageParams）
│   │   ├── exceptions.py        # 业务异常 + 全局异常处理器
│   │   ├── logger.py            # Loguru日志配置
│   │   ├── permissions.py       # RBAC 权限码定义 / require_permission 依赖（十一）
│   │   └── security.py          # 认证/授权安全封装（十一）
│   ├── infra/                   # 基础设施
│   │   ├── database.py          # SQLAlchemy异步引擎 + 会话工厂
│   │   ├── redis_cache.py       # 缓存客户端（fakeredis 兼容层）
│   │   └── minio_client.py      # MinIO 客户端（知识库文档存储）
│   ├── middlewares/logging.py   # 请求日志中间件
│   ├── modules/                 # ===== 业务模块（11个） =====
│   │   ├── auth/                # 认证
│   │   ├── captcha/             # 验证码
│   │   ├── user/                # 用户
│   │   ├── role/                # 角色
│   │   ├── permission/          # 权限
│   │   ├── provider/            # 模型供应商
│   │   ├── model/               # 模型
│   │   ├── prompt/              # 提示词
│   │   ├── knowledge/           # 知识库
│   │   ├── tool/                # 工具
│   │   └── agent/               # 智能体
│   └── utils/
│       ├── jwt_utils.py         # JWT编解码
│       └── password_utils.py    # bcrypt密码加密
├── app/                         # ===== 前端源码 =====
│   ├── docs/                    # 前端设计文档（00~10 模块详细设计）
│   └── src/
│       ├── main.tsx / App.tsx   # 入口 / 路由定义
│       ├── layouts/DashboardLayout.tsx
│       ├── components/          # AuthGuard、Pagination、ui/ 等
│       ├── pages/               # 页面组件（按模块分目录）
│       ├── components/ui/       # Shadcn/Radix UI组件
│       ├── services/            # 数据服务层（核心抽象，VITE_USE_MOCK 切换）
│       └── hooks/
├── docs/
│   ├── PROJECT_SPEC.md          # V1 说明书（RBAC + 前端架构详述）
│   ├── openapi.json             # 旧版 OpenAPI（仅 RBAC，已过时）
│   ├── 全模块更新后crud.json     # 全模块 OpenAPI（45 接口，模块接口依据）
│   ├── design/
│   │   ├── plans/               # 各模块计划书（架构/UI/数据库设计）
│   │   └── ui/                  # 前端原型设计（ChenguangAgentDesign.md）
│   ├── ui/                      # 前端原型页面（v1~v9）
│   └── prd/
│       ├── PROJECT_SPEC_V2.md   # V2 说明书
│       └── PROJECT_SPEC_V3.md   # 本文档（全量版）
└── README.md
```

---

## 三、公共约定

### 3.1 分层架构（每个模块统一五件套）

```
modules/<module_name>/
├── api.py          # 路由层：接收请求 → 调用 Service → 封装 ResponseSchema 返回
├── service.py      # 业务层：业务逻辑 + 校验 → 调用 Repository
├── repository.py   # 数据层：继承 BaseRepository，提供特定查询方法
├── model.py        # ORM模型：继承 BaseModel（自带 id/created_at/updated_at）
└── schema.py       # Pydantic：请求体(Create/Update) + 响应体(Read)
```

依赖注入链：`API ← Depends(get_xxx_service) → Service(db) → Repository(Model, db) → BaseRepository`。

### 3.2 核心基类

**BaseModel**（`src/core/base_model.py`）：所有 ORM 继承，自带 `id`（BigInteger，SQLite 下用 Integer 变体以支持自增）、`created_at`、`updated_at`（数据库自动维护）。

**BaseRepository[T]**：通用 CRUD（`get_by_id`/`get_all`/`create`/`update`/`delete`）+ `get_page(offset, limit, keyword, search_fields)` 分页模糊搜索。

**ResponseSchema[T]**：统一响应包装，见 3.4。

**PageResult[T]**：`items / total / page / page_size`。

### 3.3 认证机制

- 登录：`POST /api/v1/auth/login`，入参 `{username, password, captcha_key, captcha_code}`，校验验证码后返回 `{access_token, token_type:"bearer"}`。
- JWT 通过 `Authorization: Bearer <token>` 传递，在 `deps.py:get_current_user()` 校验。
- `get_current_user` 解析 `sub`（用户 id）→ 查库 → 校验 `is_active`，失败抛 `BizException(401)`。
- 密码使用 bcrypt 哈希（`utils/password_utils.py`）。
- 验证码：`GET /api/v1/captcha` 生成随机字符 + UUID key，存缓存（`captcha:{uuid}`），返回 base64 图片 + key，登录时以 `captcha_key` 回传校验。
- 会话有效期（JWT）由配置项 `ACCESS_TOKEN_EXPIRE_MINUTES` 控制，见「十一、RBAC 权限模块」11.4.1。
- 演示账号：`admin` / `123456`。

### 3.4 统一响应格式与错误码

成功：`HTTP 200`，body `{"code": 200, "message": "success", "data": ...}`。

业务异常 `BizException(code, message)` 由全局处理器捕获，**默认返回 HTTP 200**，body 携带业务错误码；认证/授权类异常经 `http_status` 返回 401/403（见 11.5.1）：

```json
{"code": 10001, "message": "...", "data": null}
```

未捕获异常：`HTTP 500`，`{"code": 500, "message": "服务器内部错误", "data": null}`。

> 注：RBAC 权限增量（十一）引入认证/授权 HTTP 状态码（401/403），见 11.5.1。

常用错误码（`src/core/exceptions.py`）：

| code | 含义 |
|---|---|
| 400 | 请求参数错误 |
| 401 | 未登录 / token 过期 / 账号禁用 |
| 404 | 资源不存在 |
| 500 | 服务器内部错误 |
| 40003 | 权限不存在 |

认证模块错误码（`auth/service.py`）：10002 用户不存在 / 10003 密码错误 / 10004 用户已被禁用。

模块级错误码（`4xxxx`，前两位为模块编号，定义在各模块 `service.py`）：

| 模块 | code | 含义 |
|---|---|---|
| 供应商 provider | 40001 / 40002 | 供应商已存在 / 供应商不存在 |
| 模型 model | 41001 / 41002 / 41003 | 模型已存在 / 供应商不存在 / 模型不存在 |
| 提示词 prompt | 42001 / 42002 | Prompt 不存在 / 版本不存在 |
| 知识库 knowledge | 43001 / 43002 / 43003 / 43011 | 知识库不存在 / 文档不存在或文件类型不支持 / 分段不存在 / 仅失败文档可重试 |
| 工具 tool | 44001 / 44002 | 工具已存在 / 工具不存在 |
| 智能体 agent | 45001 / 45002 / 45003 / 45004 | Agent 不存在 / 已在运行中 / 已停止 / 版本不存在 |

### 3.5 分页约定

- 查询参数：`page`（默认 1，≥1）、`page_size`（默认 10，1~100）、`keyword`（可选）。
- 分页接口返回 `PageResult`：`{items, total, page, page_size}`。
- 注意：部分旧版列表接口（如 `GET /users`）仍用 `offset/limit`，`/search` 系列用 `page/page_size`，前端对接时以各接口实际签名为准。

### 3.6 配置管理（`src/core/config.py`）

- `get_settings()` 为 `lru_cache` 单例；从 `.env` 加载。
- `DATABASE_URL` 属性**硬编码** `sqlite+aiosqlite:///./chenguang.db`（本地免 Docker）。
- Redis / MinIO 相关配置项已定义，默认走本地/内存实现；`docker/docker-compose.yaml` 提供可选 MySQL/Redis/MinIO。

### 3.7 数据库迁移（Alembic）

```bash
alembic revision --autogenerate -m "msg"   # 生成迁移
alembic upgrade head                        # 应用迁移
```

---

## 四、数据模型总览

实体关系（ER）：

```
users ──< user_roles >── roles ──< role_permissions >── permissions

model_providers 1 ──N models            (models.provider_id)
models          1 ──N agents            (agents.model_id，可空 SET NULL)

knowledge_bases 1 ──N documents ──N segments   (级联删除)
prompts         1 ──N prompt_versions           (级联删除，版本快照)
agents          1 ──N agent_versions            (级联删除，版本快照)
```

| 表名 | 模块 | 说明 |
|---|---|---|
| `users` | user | 用户（多对多 roles） |
| `roles` / `user_roles` / `role_permissions` | role | 角色及关联表 |
| `permissions` | permission | 权限 |
| `model_providers` | provider | 模型供应商 |
| `models` | model | 模型（外键 provider_id） |
| `prompts` / `prompt_versions` | prompt | 提示词及版本 |
| `knowledge_bases` / `documents` / `segments` | knowledge | 知识库/文档/分段 |
| `tools` | tool | 工具 |
| `agents` / `agent_versions` | agent | 智能体及版本 |

RBAC 关联：`User ──M:N──> Role ──M:N──> Permission(code)`（`user_roles` / `role_permissions` 复合主键防重复，`lazy="selectin"` 立即加载）。

---

## 五、模块需求说明

> 每节结构：功能概述 → 数据模型 → API 接口 → 业务规则。

### 5.1 认证与验证码（auth / captcha）

**功能概述**：登录认证 + 图形验证码。登录前须先获取验证码，登录时校验。

**数据模型**：无独立表。验证码存缓存，以随机 `key` 标识（GET 返回 `key`，登录时以 `captcha_key` 字段回传该 key）；Token 由 JWT 签发。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/api/v1/captcha` | 获取验证码（返回 `{key, image}`，image 为 base64 图片） |
| POST | `/api/v1/captcha` | 验证验证码 |
| POST | `/api/v1/auth/login` | 登录，返回 `access_token` |

**业务规则**：
- 登录必填 `captcha_key` + `captcha_code`，验证码校验失败则拒绝登录。
- 成功后返回 `{access_token, token_type}`，前端后续请求带 `Authorization: Bearer`。

### 5.2 用户管理（user）

**功能概述**：用户 CRUD + 角色分配 + 当前用户信息。

**数据模型** `users`：`username`(unique)、`email`(unique)、`hashed_password`、`is_active`、`is_superuser`、`last_login`；多对多 `roles`。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/users` | 创建用户 |
| GET | `/api/v1/users` | 用户列表（offset/limit） |
| GET | `/api/v1/users/search` | 分页搜索用户 |
| GET | `/api/v1/users/me` | 当前登录用户信息 |
| GET | `/api/v1/users/{user_id}` | 用户详情 |
| DELETE | `/api/v1/users/{user_id}` | 删除用户 |
| PUT | `/api/v1/users/{user_id}/roles` | 分配角色 |
| GET | `/api/v1/users/{user_id}/roles` | 用户角色列表 |

**业务规则**：用户名/邮箱唯一；密码 bcrypt 存储；`is_active=false` 的用户无法登录。

### 5.3 角色管理（role）

**功能概述**：角色 CRUD + 权限分配。

**数据模型** `roles`：`code`(unique)、`name`、`description`；多对多 `permissions`（`role_permissions` 复合主键防重复）。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/roles` | 创建角色 |
| GET | `/api/v1/roles/` | 角色列表 |
| GET | `/api/v1/roles/search` | 分页搜索角色 |
| GET | `/api/v1/roles/{role_id}` | 角色详情 |
| PUT | `/api/v1/roles/{role_id}` | 更新角色 |
| DELETE | `/api/v1/roles/{role_id}` | 删除角色 |
| PUT | `/api/v1/roles/{role_id}/permissions` | 更新角色权限 |

### 5.4 权限管理（permission）

**功能概述**：权限 CRUD。权限是 RBAC 的最小授权单元，通过角色间接授予用户。

**数据模型** `permissions`：`code`(unique)、`name`、`description`。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/permissions` | 创建权限 |
| GET | `/api/v1/permissions/` | 所有权限列表 |
| GET | `/api/v1/permissions/search` | 分页搜索权限 |
| GET | `/api/v1/permissions/{permission_id}` | 权限详情 |
| PUT | `/api/v1/permissions/{permission_id}` | 更新权限 |
| DELETE | `/api/v1/permissions/{permission_id}` | 删除权限 |

### 5.5 供应商（provider）

**功能概述**：管理大模型供应商（OpenAI/Anthropic/阿里云/Azure/本地/自定义）的连接配置与连接状态，是模型的前置依赖。

**数据模型** `model_providers`：

| 字段 | 类型 | 说明 |
|---|---|---|
| name | str(100) | 供应商名称 |
| type | str(50) | `openai/anthropic/aliyun/azure/local/custom` |
| status | str(50) | `connected/disconnected/error`（默认 disconnected） |
| endpoint | str(500) | API 端点地址 |
| api_key | text | API 密钥（加密存储，可空） |
| description | str(500) | 描述（可空） |

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/providers` | 创建供应商 |
| GET | `/api/v1/providers` | 供应商列表（含 `model_count`） |
| GET | `/api/v1/providers/{provider_id}` | 供应商详情 |
| PUT | `/api/v1/providers/{provider_id}` | 更新供应商 |
| DELETE | `/api/v1/providers/{provider_id}` | 删除供应商 |
| POST | `/api/v1/providers/{provider_id}/test` | 测试连接 |

**业务规则**：
- `name` 唯一（重复抛 40001）；`api_key` 加密存储。
- 删除供应商时其下模型级联删除（`ondelete="CASCADE"`）。
- 测试连接（`test_connection`）：当前为模拟实现，成功返回 `{success, message, latency_ms}` 并将 `status` 置为 `connected`，失败置为 `error`。

### 5.6 模型（model）

**功能概述**：管理具体模型实例（如 gpt-4），绑定到供应商，记录能力标签、上下文窗口与价格。

**数据模型** `models`：

| 字段 | 类型 | 说明 |
|---|---|---|
| name | str(100) | 模型显示名称 |
| model_id | str(100) | 模型标识符（如 gpt-4，unique） |
| provider_id | bigint | 所属供应商（FK，级联删除） |
| capabilities | str(500) | 能力标签，逗号分隔：`function_call,vision,streaming` |
| context_length | int | 上下文窗口（默认 4096） |
| status | str(50) | `available/unavailable/rate_limited`（默认 available） |
| input_price / output_price | numeric(10,6) | 输入/输出价格（每 1K tokens，默认 0） |
| currency | str(10) | 货币（默认 USD） |
| is_default | bool | 是否默认模型 |
| description | text | 描述 |

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/models` | 添加模型 |
| GET | `/api/v1/models` | 模型列表（含 `provider_name`） |
| GET | `/api/v1/models/{model_id}` | 模型详情 |
| PUT | `/api/v1/models/{model_id}` | 更新模型 |
| DELETE | `/api/v1/models/{model_id}` | 删除模型 |

**业务规则**：
- `model_id` 全局唯一（重复抛 41001）；创建/更新时须校验供应商存在（否则 41002）。
- `is_default` 唯一：将某模型设为默认时，自动取消其他模型的默认标记。
- 读取时通过 `provider` 关系（`lazy="selectin"`）附带 `provider_name`；`capabilities` 在存储为逗号分隔字符串，返回为数组。
- 列表接口 `GET /models` 支持 `provider_id` 查询参数按供应商筛选。

### 5.7 提示词（prompt）

**功能概述**：Prompt 模板管理，支持变量定义与版本发布/回滚。

**数据模型**：

`prompts`：`name`、`description`、`category`(默认 general)、`tags`(JSON)、`content`(正文)、`variables`(JSON 变量定义)、`version`(默认 v0.1)、`status`(`draft/published`，默认 draft)、`created_by`。

`prompt_versions`：`prompt_id`(FK)、`version`、`content`(内容快照)、`changelog`、`is_current`、`published_by`、`published_at`。

**变量定义**（`PromptVariableSchema`）：`name`(必填)、`type`(默认 string)、`description`、`default_value`、`required`(默认 true)。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/prompts` | 创建 Prompt |
| GET | `/api/v1/prompts` | Prompt 列表 |
| GET | `/api/v1/prompts/{prompt_id}` | Prompt 详情 |
| PUT | `/api/v1/prompts/{prompt_id}` | 更新 Prompt |
| DELETE | `/api/v1/prompts/{prompt_id}` | 删除 Prompt |
| POST | `/api/v1/prompts/{prompt_id}/publish` | 发布新版本 |
| GET | `/api/v1/prompts/{prompt_id}/versions` | 版本列表 |
| POST | `/api/v1/prompts/{prompt_id}/rollback` | 回滚到指定版本 |

**业务规则**：
- 发布：为当前内容生成新 `PromptVersion` 快照，标记 `is_current=true`，同时更新 `prompts.version` 与 `status=published`。
- 回滚：将指定版本内容写回 `prompts.content`，并更新当前版本标记。
- 版本号递增：minor 位 +1（`v0.1 → v0.2`、`v1.2 → v1.3`），解析失败回退 `v1.0`。

### 5.8 知识库（knowledge）

**功能概述**：RAG 知识库管理，含文档上传（MinIO 存储）→ 分段（chunking）→ 检索配置全链路。

**数据模型**：

`knowledge_bases`：`name`、`description`、`status`(`ready/indexing/error/empty`，默认 empty)、`document_count`、`segment_count`、`embedding_model`(默认 text-embedding-ada-002)、分段策略（`chunk_method`=`fixed/sentence/paragraph`、`chunk_size`=500、`chunk_overlap`=50）、检索策略（`retrieval_strategy`=`vector/fulltext/hybrid`、`top_k`=5、`similarity_threshold`=0.7）、`created_by`。

`documents`：`knowledge_base_id`(FK)、`file_name`、`file_type`(存文件扩展名，MIME 白名单见业务规则)、`file_size`、`minio_path`、`status`(`pending/processing/completed/failed`)、`segment_count`、`word_count`、`error_message`、`uploaded_by`、`processed_at`。

`segments`：`knowledge_base_id`(FK)、`document_id`(FK)、`position`、`content`、`word_count`、`token_count`、`hit_count`。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/knowledge-bases` | 创建知识库 |
| GET | `/api/v1/knowledge-bases` | 知识库列表 |
| GET | `/api/v1/knowledge-bases/{kb_id}` | 知识库详情 |
| PUT | `/api/v1/knowledge-bases/{kb_id}` | 更新知识库（名称/描述/向量模型） |
| PUT | `/api/v1/knowledge-bases/{kb_id}/config` | 更新分段/检索策略配置 |
| DELETE | `/api/v1/knowledge-bases/{kb_id}` | 删除知识库 |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents` | 上传文档（multipart） |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents` | 文档列表 |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | 删除文档（含 MinIO 文件） |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | 重试失败文档 |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | 文档分段列表 |
| GET | `/api/v1/knowledge-bases/{kb_id}/segments` | 分段列表 |
| PUT | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 编辑分段（content/keywords） |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 删除分段 |
| POST | `/api/v1/knowledge-bases/{kb_id}/retrieval-test` | 检索测试 |

**业务规则**：
- 文档/分段随知识库、文档级联删除（`cascade="all, delete-orphan"`）。
- 上传文档：校验 MIME 白名单（pdf/doc/docx/txt/markdown/html/csv/xls/xlsx，否则 43002）→ 以 `kb/{kb_id}/{uuid}.{ext}` 存入 MinIO → 写库 `status=pending`、`file_type` 存扩展名 → `document_count +1`。
- 文档状态机（设计态）：`pending → processing → completed`，失败为 `failed`（记录 `error_message`）。
- ⚠️ 分段生成的**后台处理尚未实现**（`service.py` 中为 TODO）：文档目前上传后停留在 `pending`，未按 `chunk_method/chunk_size/chunk_overlap` 实际切分 `segments`；`retrieval_test` 同样为 TODO（返回空）。
- 重试文档：仅 `failed` 状态可重试（否则 43011），清空旧分段、重置为 `pending`。
- `hit_count` 用于统计检索命中，供后续分析使用。

### 5.9 工具（tool）

**功能概述**：工具注册与管理，支持内置/HTTP API/自定义函数三类，含 Function Calling 定义与启停/测试。

**数据模型** `tools`：`name`(unique)、`description`、`type`(`builtin/http_api/custom_function`)、`status`(`enabled/disabled/error`，默认 disabled)、`config`(JSON，因类型而异)、`function_definition`(JSON，OpenAI 格式)、`call_count_7d`、`success_rate`、`avg_latency`、`created_by`。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/tools` | 注册工具 |
| GET | `/api/v1/tools` | 工具列表 |
| GET | `/api/v1/tools/{tool_id}` | 工具详情 |
| PUT | `/api/v1/tools/{tool_id}` | 更新工具 |
| DELETE | `/api/v1/tools/{tool_id}` | 删除工具 |
| POST | `/api/v1/tools/{tool_id}/enable` | 启用工具 |
| POST | `/api/v1/tools/{tool_id}/disable` | 禁用工具 |
| POST | `/api/v1/tools/{tool_id}/test` | 测试工具（返回 ToolTestResponse） |

**业务规则**：
- `name` 唯一（重复抛 44001）；默认 `disabled`，须显式启用后才可被 Agent 引用。
- `test` 返回 `ToolTestResponse`（`{success, output/error, latency_ms}`）；当前为模拟实现，按 `tool.type` 的执行逻辑为 TODO。

### 5.10 智能体（agent）

**功能概述**：核心编排单元。Agent 绑定模型 + 配置（模型/Prompt/RAG/工具/高级参数），支持启停与版本发布/回滚。

**数据模型**：

`agents`：`name`、`description`、`type`(`conversation/tool/analysis/creative/workflow`)、`status`(`active/inactive/error/draft`，默认 draft)、`model_id`(FK，可空 SET NULL)、`config`(JSON 完整配置)、`success_rate`、`call_count_7d`、`version`(默认 v0.1)、`created_by`。

`agent_versions`：`agent_id`(FK)、`version`、`config`(配置快照)、`changelog`、`is_current`、`published_by`、`published_at`。

**配置结构**（`AgentConfigSchema`）：`model` / `prompt` / `rag` / `tools` / `advanced` 五个自由对象，均为可空。

**API 接口**：

| 方法 | 路径 | 说明 |
|---|---|---|
| POST | `/api/v1/agents` | 创建 Agent |
| GET | `/api/v1/agents` | Agent 列表 |
| GET | `/api/v1/agents/{agent_id}` | Agent 详情 |
| PUT | `/api/v1/agents/{agent_id}` | 更新 Agent |
| DELETE | `/api/v1/agents/{agent_id}` | 删除 Agent |
| POST | `/api/v1/agents/{agent_id}/start` | 启动 Agent |
| POST | `/api/v1/agents/{agent_id}/stop` | 停止 Agent |
| POST | `/api/v1/agents/{agent_id}/publish` | 发布版本 |
| GET | `/api/v1/agents/{agent_id}/versions` | 版本列表 |
| POST | `/api/v1/agents/{agent_id}/rollback` | 回滚版本 |

**业务规则**：
- 状态机：`draft → active/inactive`，运行异常为 `error`。
- `start`：若已是 `active` 抛 45002；`stop`：若已是 `inactive` 抛 45003。当前启动/停止逻辑为占位实现（仅改状态，TODO 加载模型等）。
- 版本管理同 Prompt：发布生成 `agent_versions` 快照、`is_current` 标记当前版本，**发布后 `status` 置为 `inactive`（需手动启动）**；回滚恢复历史 `config` 与 `version`。
- 版本号递增：minor 位 +1（`v0.1 → v0.2`）。
- 删除 Agent 级联删除其版本（`cascade="all, delete-orphan"`）。

---

## 六、前端架构

### 6.1 技术栈与启动

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | React + TypeScript | React 19 |
| 构建 | Vite | — |
| 路由 | React Router | v7 |
| UI组件库 | Shadcn UI (Radix UI) | 最新 |
| 样式 | Tailwind CSS | v4 |
| 图标 | Lucide React | 最新 |
| 状态管理 | React useState（无全局状态库） | — |
| HTTP客户端 | fetch 封装（`services/api/client.ts`） | — |

- 路径别名 `@/*` → `./src/*`。
- 启动：`cd app && npm run dev`（本机策略禁 npm.ps1 时用 `npm.cmd run dev`）。
- 环境：`app/.env.local` 设 `VITE_API_BASE=http://localhost:8080/api/v1`、`VITE_USE_MOCK=false`。

### 6.2 路由与页面（`App.tsx`）

登录页独立于主布局；主布局由 `AuthGuard` 保护，内含各模块路由。页面目录 `app/src/pages/`：`agent / model / prompt / knowledge / tool / conversation / analytics / system` + `Dashboard / Login / Profile / Settings`。

主要路由：

```
/login                          → Login（独立页面，无侧边栏）
/                               → DashboardLayout 包裹（AuthGuard 保护）
  ├── /                         → Dashboard（工作台）
  ├── /profile                  → Profile（个人信息）
  ├── /settings                 → Settings（个人设置）
  ├── /agents[/create|:id|:id/edit|:id/test|:id/versions|:id/monitor]
  ├── /models  +  /models/providers
  ├── /prompts[/create|:id|:id/versions]
  ├── /knowledge[/create|:id|:id/documents|:id/segments|:id/test]
  ├── /tools[/create|:id]
  ├── /conversations[/:id]      → 原型页（无后端，见七）
  ├── /analytics[...]           → 原型页（无后端，见七）
  └── /system/users | roles | permissions | ...
```

### 6.3 页面 ↔ 后端模块映射

| 前端页面 | 后端模块 | 状态 |
|---|---|---|
| Dashboard | —（聚合） | 前端实现 |
| Agents（v2） | agent | ✅ 已对接 |
| Models + Providers（v3） | model + provider | ✅ 已对接 |
| Prompts（v4） | prompt | ✅ 已对接 |
| Knowledge（v5） | knowledge | ✅ 已对接 |
| Tools（v6） | tool | ✅ 已对接 |
| Conversations（v7） | （无后端） | ⛔ 待规划 |
| Analytics（v8） | （无后端） | ⛔ 待规划 |
| System（v9） | user/role/permission | ✅ 已对接 |

### 6.4 数据服务层（核心设计）

`app/src/services/` 下按模块导出 API 单例，`VITE_USE_MOCK` 切换 mock/真实接口；`services/api/client.ts` 统一封装请求与认证头；类型定义镜像后端 Pydantic Schema（`services/types`）。

```
app/src/services/
├── config.ts              # USE_MOCK 开关 + API_BASE
├── agent.ts / model.ts / prompt.ts / knowledge.ts / tool.ts
├── conversation.ts / analytics.ts / dashboard.ts / system.ts / auth.ts
├── types/                 # TypeScript 类型定义（镜像后端 Pydantic Schema）
│   ├── common.ts          # ApiResponse, PaginatedResponse, PaginationParams
│   ├── agent.ts / model.ts / prompt.ts / knowledge.ts / tool.ts
│   ├── conversation.ts / analytics.ts / dashboard.ts / system.ts
├── mock/                  # Mock 实现（带模拟延迟，内存数据操作）
│   └── data/              # Mock 静态数据（中文内容）
└── api/                   # 真实 API 实现（调用 apiClient）
    └── client.ts          # fetch 封装（GET/POST/PUT/DELETE，自动解析 data 字段）
```

**切换原理**：

```typescript
// services/config.ts
export const USE_MOCK = import.meta.env.VITE_USE_MOCK !== 'false'
export const API_BASE = import.meta.env.VITE_API_BASE || 'http://localhost:8080/api'

// services/agent.ts（每个模块都是这个模式）
export const agentService = USE_MOCK ? mockAgentService : apiAgentService
```

> 注意：`USE_MOCK` 仅在显式为 `'false'` 时关闭；`API_BASE` 代码默认值为 `http://localhost:8080/api`，实际经 `app/.env.local` 覆盖为 `http://localhost:8080/api/v1`。

### 6.5 API 客户端（`services/api/client.ts`）

基于 `fetch` 封装的 `ApiClient` 类：

- 支持 `get`、`post`、`put`、`delete` 方法；GET 自动拼接 query params
- 自动解析响应 `data` 字段，统一 `Content-Type: application/json`
- **自动注入 `Authorization: Bearer <token>`**（从 `localStorage` 读取）
- **HTTP 401 → 清除 token 并跳转 `/login`**（token 过期处理）
- **HTTP 403 → 提示「无权限操作」，不跳转**（RBAC 增量新增，见 11.5.2）
- 业务错误码（`code !== 200`）自动抛出 `Error`

Token 管理通过 `tokenStorage` 工具统一操作（`set/get/remove`）。

### 6.6 认证服务（`services/auth.ts`）

```typescript
import { authService } from '@/services/auth'
const captcha = await authService.getCaptcha()          // { key, image }
await authService.login({ username, password, captcha_key, captcha_code })
authService.logout()
authService.isLoggedIn()
```

Mock 模式下：验证码前端自生成，登录直接生成 mock token。

### 6.7 主布局（`layouts/DashboardLayout.tsx`）

- 左侧固定侧边栏：导航菜单 + 系统管理子菜单（RBAC 增量后按用户权限码过滤，见 11.4.5）
- 顶部面包屑导航（根据路由自动生成）
- 右上角用户头像下拉菜单（个人信息/设置/退出）
- 内容区通过 `<Outlet />` 渲染子路由

### 6.8 页面组件结构

每个模块页面位于 `app/src/pages/<module>/`，通过 `index.ts` 统一导出；页面通用模式：`useState` 管理本地状态 → `useEffect` 调用 service 加载数据 → Shadcn UI 组件（Card/Table/Badge/Button 等）构建 UI → 列表页支持搜索/筛选/分页 → 详情页支持编辑/删除确认。

### 6.9 前端类型定义（镜像后端模型 + 未来模型）

> 以下为各模块 `services/types/*.ts` 的代表性摘录，完整字段以 `app/src/services/types/` 为准。

**Dashboard**：`DashboardStats`（todayCalls/tokenUsage/cost/activeAgents 及趋势）、`TrendData`、`AgentRanking`、`Alert`、`ResourceUsage`。

**Agent**：`Agent`（id/name/description/type/status/modelId/config/successRate/callCount7d/version）、`AgentConfig`（model/prompt/rag/tools/advanced）、`AgentVersion`（含 changelog/isCurrent）。

**Model**：`Model`（id/name/modelId/providerId/capabilities[]/contextLength/status/inputPrice/outputPrice/callCount7d/isDefault）、`ModelCapability`、`ModelProvider`（id/name/type/status/endpoint/modelCount）。

**Prompt**：`Prompt`（id/name/description/category/tags[]/content/variables[]/version/status）、`PromptVariable`（name/type/description/defaultValue/required）。

**KnowledgeBase**：`KnowledgeBase`（id/name/description/status/documentCount/segmentCount/embeddingModel + 分段/检索策略）、`Document`（id/fileName/fileType/status/segmentCount/wordCount）、`Segment`（id/content/wordCount/tokenCount/keywords[]/hitCount）、`RetrievalResult`。

**Tool**：`Tool`（id/name/description/type/status/callCount7d/successRate/avgLatency）、`ToolDetail`（extends Tool + `HttpApiConfig`/`CustomFunctionConfig` + `FunctionDefinition`）。

**Conversation（无后端）**：`Conversation`（id/agentId/agentName/turnCount/totalTokens/totalCost/satisfaction）、`ConversationTurn`（role/content/trace）、`TurnTrace`（steps[]/inputTokens/outputTokens）。

**Analytics（无后端）**：`AnalyticsOverview`、`DailyStats`、`CostAnalysis`、`Evaluation`。

**System**：`User`（id/username/name/email/roleId/roleName/status）、`Role`（id/name/description/permissions[]/userCount/isSystem）、`Permission`、`ApiKey`、`AuditLog`、`AlertRule`、`SystemSettings`。

---

## 七、待规划功能

以下功能前端已有原型页面（`v7_conversations.html`、`v8_analytics.html` 及 `pages/conversation`、`pages/analytics`），但**后端尚无对应模块**，不在本文档接口范围内：

- **对话（Conversations）**：会话与消息管理、多轮对话、与 Agent/模型联动。
- **分析（Analytics）**：用量统计、成本分析、评测（evaluation）。

落地时建议按既有五件套模式新增 `conversation`、`analytics` 两个模块，并补充对应 OpenAPI 定义。

> V1 中另有 API Key 管理、审计日志、告警规则、系统配置等前端原型（`/system/api-keys`、`/system/audit`、`/system/alerts`、`/system/settings`），同样无后端，可一并列入后续 backlog。

---

## 八、开发约定与规范

### 8.1 后端（Python）

- PEP 8 / PEP 257；全量类型提示（Pydantic v2、SQLAlchemy 2.0 类型化）。
- 通过 `Depends` 依赖注入；业务错误抛 `BizException(code, message)`。
- 模块五件套，路由统一挂 `/api/v1` 前缀（见 `main.py`）。
- **新增业务模块标准步骤**：建模块目录 → `model.py`（继承 BaseModel）→ `schema.py` → `repository.py`（继承 BaseRepository，定义 SEARCH_FIELDS）→ `service.py` → `api.py` → `main.py` 注册路由 → `alembic/env.py` 导入模型 → 生成并应用迁移。

### 8.2 前端（TypeScript/React）

- ESLint 扁平配置 + TypeScript 严格模式（`noUnusedLocals`/`noUnusedParameters`）。
- 组件 PascalCase、单文件一组件；服务文件/类型文件 camelCase；服务层导出单例。
- **新增页面**：`pages/<module>/` 建组件 → `index.ts` 导出 → `App.tsx` 加路由 → 需要时 `DashboardLayout.tsx` 加菜单。
- **新增服务**：`services/types/` 定义类型 → `services/mock/` + `services/api/` 分别实现 → `services/<module>.ts` 做 Mock/API 切换导出。

---

## 九、环境搭建与依赖

### 后端

```bash
# 1. 创建 Python 3.13 环境并安装依赖
pip install -r requirements.txt
# 2. 复制环境变量（可选，本地默认 SQLite/fakeredis 免配置）
cp .env.example .env
# 3. 建库/迁移/演示数据（幂等）
python bootstrap_db.py
python init_data.py
# 4. 启动
uvicorn src.main:app --port 8080 --reload
```

健康检查：`GET /health`。

### 前端

```bash
cd app
npm install
npm run dev
```

### 可选基础设施

```bash
docker compose -f docker/docker-compose.yaml up -d   # MySQL/Redis/MinIO
```

### 关键依赖

- 后端：fastapi、sqlalchemy（async）、pydantic-settings、aiosqlite、fakeredis、minio、alembic、loguru、bcrypt、PyJWT 等。
- 前端：react、react-router-dom、vite、typescript、radix-ui/shadcn 组件、原生 fetch 封装（`services/api/client.ts`）等。

---

## 十、设计文档索引

### 前端详细设计（`app/docs/`）

| 文件 | 内容 |
|------|------|
| `00-架构总览.md` | 系统架构、路由、技术栈、数据服务层设计、开发约定 |
| `01-工作台.md` ~ `08-数据统计.md` | 各模块前端设计（工作台/Agent/模型/Prompt/知识库/工具/对话/统计） |
| `09-系统管理.md` | 用户、角色、安全、审计设计 |
| `10-API接口规范.md` | 完整接口定义、Mock 层设计、切换方案 |

### 模块计划书（`docs/design/plans/`）

| 文件 | 内容 |
|------|------|
| `*-plan.md` | 各模块架构/UI/数据库设计（agent/auth/captcha/knowledge/model/permission/prompt/provider/role/tool/user） |

### 前端原型（`docs/design/ui/`、`docs/ui/`）

- `docs/design/ui/ChenguangAgentDesign.md` — 前端原型设计总览
- `docs/ui/v1_dashboard.html` ~ `v9_system.html` — 各模块原型页面

---

## 十一、RBAC 权限模块（增量需求）

> 本章为 V2 增量需求：在正文已实现的 11 个模块基础上，新增 RBAC（认证补全 + 授权）。
> 截至 V3 整合（2026-12-18），本章所述认证补全 + 授权已在工作区代码落地实现
> （`src/core/permissions.py`、`security.py`、`deps.py` 的 `require_permission`、各模块 `api.py`
> 统一挂载鉴权、`init_data.py` 幂等种子、前端 `client.ts` 403 处理与 `DashboardLayout` 动态菜单）。
> 本章因此既作为需求说明、也作为实现索引；其中 11.3 现状盘点为 2026-12-17 实现前的代码盘点快照。
> 现状缺口、需求、权限码清单、接口映射与验收标准见下。

### 11.1 背景与目标

#### 11.1.1 背景与现状缺口

经代码盘点（2026-12-17 实测），平台存在系统性的安全控制缺口：

1. **认证未全覆盖**：登录链路（验证码 + 密码 + JWT）已实现，`get_current_user` 依赖也已存在，但**仅挂在 `/users/me` 与知识库文档上传两个接口**上。用户/角色/权限的 CRUD，以及 provider/model/prompt/tool/agent/knowledge 的绝大多数接口**没有任何认证**，未登录请求可直接调用。
2. **授权完全空白**：全 `src/` 无任何权限校验逻辑；`is_superuser` 字段存在但从未被使用。`users → roles → permissions` 仅有数据模型与 CRUD，没有"拦截"这一环。
3. **认证/授权错误码未对齐**：后端 `BizException` 统一返回 HTTP 200（错误码放 body），而前端仅对 **HTTP 401** 做跳登录处理，二者未对齐，导致 token 过期无法正确触发跳转。

#### 11.1.2 目标

1. **认证**：登录能力沿用，接口鉴权覆盖到所有需要保护的接口。
2. **授权**：实现权限码级 RBAC，采用**默认拒绝**策略，落地"判断某用户是否有操作某资源的权限"。
3. **前端**：登录后按用户权限渲染侧边栏菜单（轻量级动态权限）。
4. **预留**：智能助手章节（本期不设计、不实现）。

#### 11.1.3 非目标（本期不做）

- 智能助手功能本身（仅预留定位与 backlog）
- 按钮级前端权限
- 行级/数据级权限（data-level / row-level security）
- 多租户、组织架构级权限
- OAuth / SSO / 第三方登录 / MFA
- 细粒度操作审计（本期仅保证权限拦截，审计日志对接留待后续）

#### 11.1.4 反目标（避免）

- 不做"登录即放行"的宽松策略（会使权限码形同虚设）
- 不破坏现有业务模型与前端页面结构（RBAC 以**叠加**方式落地，不改接口路径与响应结构）

---

### 11.2 术语与模型

| 术语 | 定义 |
|---|---|
| RBAC | 基于角色的访问控制（Role-Based Access Control） |
| 认证（Authentication） | 验证"你是谁"：登录 + 签发/校验 JWT |
| 授权（Authorization） | 判断"你能做什么"：校验用户是否拥有某权限码 |
| 权限码（Permission Code） | 最小授权单元，格式 `模块:动作`，如 `agent:create` |
| 角色（Role） | 权限码的集合，如 `admin`、`editor` |
| 用户（User） | 拥有若干角色；有效权限 = 其所有角色权限码的**并集** |

模型关系（沿用现有，无需改表）：

```
User ──M:N──> Role ──M:N──> Permission(code)
     (user_roles)     (role_permissions)
```

---

### 11.3 现状盘点（代码实测）

| 模块 | 路由前缀 | 当前认证 | 当前授权 |
|---|---|---|---|
| auth | `/auth` | 公开（登录本身） | 无 |
| captcha | `/captcha` | 公开 | 无 |
| user | `/users` | 仅 `/users/me` | 无 |
| role | `/roles` | 无 | 无 |
| permission | `/permissions` | 无 | 无 |
| provider | `/providers` | 无 | 无 |
| model | `/models` | 无 | 无 |
| prompt | `/prompts` | 无 | 无 |
| knowledge | `/knowledge-bases` | 仅文档上传 | 无 |
| tool | `/tools` | 无 | 无 |
| agent | `/agents` | 无 | 无 |

> 结论：**认证需补全，授权从零建设**。

---

### 11.4 需求详述

#### 11.4.1 认证（复用 + 补全）

1. **登录流程沿用**：验证码 + 用户名密码 → 签发 JWT（HS256）。
2. **会话有效期**：本期采用**硬过期**方案——到期强制重新登录；过期时长抽到配置项（`ACCESS_TOKEN_EXPIRE_MINUTES`，默认可调，如 8 小时）。refresh token / 滑动续期列为遗留。
3. **接口鉴权补全**：除公开白名单外，所有 `/api/v1/*` 接口要求登录。
4. **公开白名单**：
   - `POST /api/v1/auth/login`
   - `GET /api/v1/captcha`、`POST /api/v1/captcha`（验证）
   - `GET /health`
5. **鉴权依赖**：复用 `get_current_user`；受保护 router 统一挂载 `dependencies=[Depends(get_current_user)]`。
6. **三层接口模型**（核心约定）：

| 层级 | 定义 | 示例 |
|---|---|---|
| 公开接口 | 无需登录 | `/auth/login`、`/captcha/*`、`/health` |
| 仅需登录（auth-only） | 任何登录用户可访问，无需权限码 | `/users/me`、`/users/me/permissions` |
| 需权限码（permission-required） | 声明所需权限码，校验通过方可访问 | 其余全部接口 |

#### 11.4.2 授权（权限码级 + 默认拒绝）

1. 新增依赖 `require_permission(code: str)`。
2. **校验流程**：
   1. 先经 `get_current_user`（未登录 → 401）；
   2. `is_superuser == True` → 直接放行（绕过权限码校验）；
   3. 否则取用户权限码集合（`roles → permissions` 的 `code` 并集），包含 `code` → 放行，否则 → 403。
3. **默认拒绝**：属于受保护命名空间、但既未声明 `auth-only` 也未声明 `require_permission` 的接口，视为漏标注，必须被拦截。落地为**三层机制**：
   - **认证层（运行时）**：受保护 router 统一挂 `get_current_user`，未登录 → 401。
   - **授权层（运行时）**：各接口显式声明 `require_permission(code)`，无权限 → 403。
   - **默认拒绝兜底（启动时）**：启动时路由自检（枚举全部 `/api/v1/*` 路由，校验每个受保护路由均声明了权限码或处于 auth-only / 公开白名单）；凡漏标注 → **启动失败（fail-fast）并明确报错**，杜绝"漏标注即放开"。
4. **权限码来源与性能**：`User.roles → Role.permissions` 已 `lazy="selectin"` 立即加载，校验为内存操作，无额外 DB 查询。用户权限码的 Redis 缓存列为**可选优化**（本期不做）。

#### 11.4.3 权限码体系

1. **命名约定**：`模块:动作`，全小写；模块取现有模块名，动作取标准动作集。
2. **标准动作**：`read`（列表 + 详情 + 搜索）、`create`、`update`、`delete`，及模块特有动作。
3. **完整清单**见 **附录 A**（51 项）。

#### 11.4.4 预置数据（种子）

1. **权限码种子**：附录 A 全部 51 项写入 `permissions` 表（幂等）。
2. **角色种子**：
   - `admin` 角色（`code=admin`，名称"超级管理员"）：绑定全部 51 项权限码；
   - `operator` 角色（`code=operator`，名称"运营人员"）：绑定全部 `*:read` 只读权限码。
3. **用户**：现有演示账号 `admin` 设为 `is_superuser=True` 并绑定 `admin` 角色；如需非超管管理员，可另行创建绑定 `admin` 角色的账号。
4. **普通用户默认无权限**，由管理员分配角色。
5. **对现有 `init_data.py` 的改造（已完成）**：
   - 原 `PERM_DEFS` 使用另一套 13 项旧编码（`user:list`、`role:list`、`agent:*`、`role:assign` 等），与附录 A 冲突。**已以附录 A 的 51 项方案整体替换旧编码**（`PERM_DEFS = PERMISSION_DEFS`，直接引用 `src/core/permissions.py` 单一数据源），并重写角色-权限绑定（`admin`→全部、`operator`→只读）。
   - 原 `seed_auth` 在「存在任意用户即 return」的幂等判断下，无法在已有库上补齐新权限码。**已重构为按实体分别幂等**（权限码/角色"不存在才插入、存在则补绑定"），确保已初始化库也能正确落库。
   - 旧→新映射（供迁移参考）：`user:list→user:read`、`role:list→role:read`、`permission:list→permission:read`、`role:assign→user:assign_role` + `role:assign_permission`、`agent:*→agent 7 项`、`model:*→4 项`、`prompt:*→6 项`、`knowledge:*→10 项`、`tool:*→6 项`；`user:update` 因无对应接口而**废弃**。

#### 11.4.5 前端动态权限（轻量版）

1. 登录后拉取当前用户权限码集合（新增接口，见 11.5.3）。
2. **侧边栏菜单**按权限码过滤：菜单项声明所需权限码，无权限则不渲染。
   - 工作台 / 个人信息 / 设置等公共页为 auth-only，登录即可见；
   - 各业务模块菜单映射到对应 `*:read` 权限码；
   - 系统管理子菜单映射到 `user:read` / `role:read` / `permission:read`。
3. 路由守卫沿用（未登录跳 `/login`）。
4. **按钮级权限本期不做**。

#### 11.4.6 智能助手（预留）

- **定位**：平台内嵌 AI 助手，支持对话式完成 Agent 配置、知识库问答、平台操作引导等。
- **本期**：仅记录定位 + 未来 backlog + 非目标，不设计 API/UI，不实现。
- **未来 backlog（占位）**：自然语言交互、工具调用、上下文记忆、与平台各模块联动等（后续单独立项细化）。

---

### 11.5 接口契约

#### 11.5.1 鉴权约定

- 请求头：`Authorization: Bearer <token>`。
- **错误码（本版统一后）**：

| 场景 | HTTP 状态 | body | 前端行为 |
|---|---|---|---|
| 未登录 / token 失效 | 401 | `{"code": 401, "message": "...", "data": null}` | 清除 token，跳 `/login` |
| 无权限 | 403 | `{"code": 403, "message": "无权限操作", "data": null}` | 提示"无权限"，不跳转 |
| 其余业务错误 | 200 | `{"code": <业务码>, ...}` | 沿用现有逻辑 |

#### 11.5.2 需要调整的错误处理

- 现状（改造前）：`BizException` 全局处理器统一返回 HTTP 200。
- 本版（已实现）：为认证/授权引入 HTTP 状态码。`BizException` 已增加可选 `http_status` 字段（默认 200），认证用 401、授权用 403（`get_current_user` 未登录/失效抛 401，`require_permission` 无权限抛 403）。
- 前端（已实现）：`services/api/client.ts` 已增加对 **HTTP 403** 的处理（提示"无权限操作"，不跳登录）。

#### 11.5.3 新增接口

| 接口 | 说明 | 权限 |
|---|---|---|
| `GET /api/v1/users/me/permissions` | 返回 `{ is_superuser: bool, permissions: string[] }`；`is_superuser=True` 时 `permissions` 返回全部权限码。供前端菜单渲染 | auth-only |

> 说明：除上述接口外，**不新增其他业务接口**——RBAC 以在现有接口上叠加鉴权为主。

---

### 11.6 权限码 ↔ 接口映射

完整映射见 **附录 B**。约定：

- 每个"需权限码"接口声明**恰好一个**权限码；
- `/users/me`、`/users/me/permissions` 为 auth-only；
- 白名单接口无需声明。

---

### 11.7 数据模型变更

| 项 | 变更 |
|---|---|
| 数据表 | **无新增**。现有 `users`/`roles`/`permissions`/`user_roles`/`role_permissions` 已满足 |
| 数据 | 种子权限码（51 项）+ `admin`/`operator` 角色 |
| JWT payload | 保持现状（`sub`/`username`/`email`）；授权每次从已加载的 `roles→permissions` 读取，不扩充 payload |

---

### 11.8 实施范围与阶段

| 阶段 | 内容 |
|---|---|
| 阶段一：认证补全 | 受保护 router 统一挂 `get_current_user`；定义公开白名单；对齐 401 错误码 |
| 阶段二：授权建设 | 新增 `require_permission` 依赖；逐接口声明权限码；启动时路由自检（默认拒绝兜底） |
| 阶段三：种子数据 | 权限码种子 + `admin` 角色 + 幂等脚本 |
| 阶段四：前端对接 | 动态菜单过滤；`/users/me/permissions` 接口；HTTP 403 处理 |
| 阶段五：测试与验收 | 单元测试 + 接口鉴权测试 + 前端联调 + 验收 |

---

### 11.9 验收标准

1. 未登录访问任一受保护接口 → 返回 401。
2. 登录但无对应权限码访问"需权限码"接口 → 返回 403。
3. `is_superuser=True` 账号可访问全部接口。
4. 普通用户按"角色→权限"并集获得权限，越权访问被拦截。
5. 前端菜单按用户权限正确渲染/隐藏。
6. 公开接口（登录、验证码、健康检查）无需 token 可访问。
7. 现有业务接口路径与响应结构不被破坏。
8. 权限码种子与 `admin` 角色可重复执行（幂等）。

---

### 11.10 非功能需求

- **安全**：JWT 密钥当前硬编码于 `jwt_utils.py`，建议迁至配置项（`SECRET_KEY`）——顺带项，非阻塞；密码 bcrypt、验证码防爆破沿用现有。
- **性能**：权限校验为内存操作，无额外 DB 查询；不引入明显延迟。
- **兼容**：不改变既有接口路径、请求/响应结构。

---

### 11.11 待定 / 遗留

- 智能助手详细需求（后续单独立项）
- 按钮级前端权限
- 审计日志与 RBAC 打通
- 用户权限码 Redis 缓存（性能优化项）
- 用户编辑接口（重置密码 / 启停用，对应 `user:update` 权限码，需新增 `PUT /users/{id}`）
- 超管提权（`is_superuser` 目前仅种子/DB 管理，无 API/UI）
- 登录刷新机制（refresh token / 滑动续期，本期不做，列为后续）

---

### 附录 A：完整权限码清单（51 项）

#### user（4）
| 权限码 | 说明 |
|---|---|
| `user:read` | 查看用户列表 / 详情 / 搜索 |
| `user:create` | 创建用户 |
| `user:delete` | 删除用户 |
| `user:assign_role` | 分配 / 撤销用户角色 |

#### role（5）
| 权限码 | 说明 |
|---|---|
| `role:read` | 查看角色 |
| `role:create` | 创建角色 |
| `role:update` | 编辑角色 |
| `role:delete` | 删除角色 |
| `role:assign_permission` | 分配 / 撤销角色权限 |

#### permission（4）
| 权限码 | 说明 |
|---|---|
| `permission:read` | 查看权限 |
| `permission:create` | 创建权限 |
| `permission:update` | 编辑权限 |
| `permission:delete` | 删除权限 |

#### provider（5）
| 权限码 | 说明 |
|---|---|
| `provider:read` | 查看供应商列表 / 详情 |
| `provider:create` | 创建供应商 |
| `provider:update` | 编辑供应商 |
| `provider:delete` | 删除供应商 |
| `provider:test` | 测试供应商连接 |

#### model（4）
| 权限码 | 说明 |
|---|---|
| `model:read` | 查看模型列表 / 详情 |
| `model:create` | 添加模型 |
| `model:update` | 编辑模型 |
| `model:delete` | 删除模型 |

#### prompt（6）
| 权限码 | 说明 |
|---|---|
| `prompt:read` | 查看 Prompt 列表 / 详情 / 版本 |
| `prompt:create` | 创建 Prompt |
| `prompt:update` | 编辑 Prompt |
| `prompt:delete` | 删除 Prompt |
| `prompt:publish` | 发布 Prompt 新版本 |
| `prompt:rollback` | 回滚 Prompt 版本 |

#### knowledge（10）
| 权限码 | 说明 |
|---|---|
| `knowledge:read` | 查看知识库 / 文档 / 分段 |
| `knowledge:create` | 创建知识库 |
| `knowledge:update` | 编辑知识库 |
| `knowledge:delete` | 删除知识库 |
| `knowledge:config` | 更新分段 / 检索配置 |
| `knowledge:document_upload` | 上传文档 |
| `knowledge:document_delete` | 删除文档 |
| `knowledge:document_retry` | 重试失败文档 |
| `knowledge:segment_manage` | 编辑 / 删除分段 |
| `knowledge:retrieval_test` | 检索测试 |

#### tool（6）
| 权限码 | 说明 |
|---|---|
| `tool:read` | 查看工具列表 / 详情 |
| `tool:create` | 注册工具 |
| `tool:update` | 编辑工具 |
| `tool:delete` | 删除工具 |
| `tool:enable` | 启用 / 禁用工具 |
| `tool:test` | 测试工具 |

#### agent（7）
| 权限码 | 说明 |
|---|---|
| `agent:read` | 查看 Agent 列表 / 详情 / 版本 |
| `agent:create` | 创建 Agent |
| `agent:update` | 编辑 Agent |
| `agent:delete` | 删除 Agent |
| `agent:operate` | 启动 / 停止 Agent |
| `agent:publish` | 发布 Agent 版本 |
| `agent:rollback` | 回滚 Agent 版本 |

---

### 附录 B：接口 × 权限码映射总表

> 前缀统一为 `/api/v1`。`—` 表示公开或 auth-only，无权限码。

#### 公开 / auth-only
| 方法 | 路径 | 层级 |
|---|---|---|
| POST | `/auth/login` | 公开 |
| GET | `/captcha` | 公开 |
| POST | `/captcha` | 公开 |
| GET | `/health`（非 `/api/v1`） | 公开 |
| GET | `/users/me` | auth-only |
| GET | `/users/me/permissions` | auth-only（新增） |

#### user
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/users` | `user:create` |
| GET | `/users/search` | `user:read` |
| GET | `/users` | `user:read` |
| GET | `/users/{id}` | `user:read` |
| GET | `/users/{id}/roles` | `user:read` |
| PUT | `/users/{id}/roles` | `user:assign_role` |
| DELETE | `/users/{id}` | `user:delete` |

#### role
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/roles` | `role:create` |
| GET | `/roles/search` | `role:read` |
| GET | `/roles/` | `role:read` |
| GET | `/roles/{id}` | `role:read` |
| PUT | `/roles/{id}` | `role:update` |
| DELETE | `/roles/{id}` | `role:delete` |
| PUT | `/roles/{id}/permissions` | `role:assign_permission` |

#### permission
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/permissions` | `permission:create` |
| GET | `/permissions/search` | `permission:read` |
| GET | `/permissions/` | `permission:read` |
| GET | `/permissions/{id}` | `permission:read` |
| PUT | `/permissions/{id}` | `permission:update` |
| DELETE | `/permissions/{id}` | `permission:delete` |

#### provider
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/providers` | `provider:create` |
| GET | `/providers` | `provider:read` |
| GET | `/providers/{id}` | `provider:read` |
| PUT | `/providers/{id}` | `provider:update` |
| DELETE | `/providers/{id}` | `provider:delete` |
| POST | `/providers/{id}/test` | `provider:test` |

#### model
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/models` | `model:create` |
| GET | `/models` | `model:read` |
| GET | `/models/{id}` | `model:read` |
| PUT | `/models/{id}` | `model:update` |
| DELETE | `/models/{id}` | `model:delete` |

#### prompt
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/prompts` | `prompt:create` |
| GET | `/prompts` | `prompt:read` |
| GET | `/prompts/{id}` | `prompt:read` |
| GET | `/prompts/{id}/versions` | `prompt:read` |
| PUT | `/prompts/{id}` | `prompt:update` |
| DELETE | `/prompts/{id}` | `prompt:delete` |
| POST | `/prompts/{id}/publish` | `prompt:publish` |
| POST | `/prompts/{id}/rollback` | `prompt:rollback` |

#### knowledge
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/knowledge-bases` | `knowledge:create` |
| GET | `/knowledge-bases` | `knowledge:read` |
| GET | `/knowledge-bases/{id}` | `knowledge:read` |
| PUT | `/knowledge-bases/{id}` | `knowledge:update` |
| PUT | `/knowledge-bases/{id}/config` | `knowledge:config` |
| DELETE | `/knowledge-bases/{id}` | `knowledge:delete` |
| POST | `/knowledge-bases/{id}/documents` | `knowledge:document_upload` |
| GET | `/knowledge-bases/{id}/documents` | `knowledge:read` |
| DELETE | `/knowledge-bases/{id}/documents/{doc_id}` | `knowledge:document_delete` |
| POST | `/knowledge-bases/{id}/documents/{doc_id}/retry` | `knowledge:document_retry` |
| GET | `/knowledge-bases/{id}/documents/{doc_id}/segments` | `knowledge:read` |
| GET | `/knowledge-bases/{id}/segments` | `knowledge:read` |
| PUT | `/knowledge-bases/{id}/segments/{seg_id}` | `knowledge:segment_manage` |
| DELETE | `/knowledge-bases/{id}/segments/{seg_id}` | `knowledge:segment_manage` |
| POST | `/knowledge-bases/{id}/retrieval-test` | `knowledge:retrieval_test` |

#### tool
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/tools` | `tool:create` |
| GET | `/tools` | `tool:read` |
| GET | `/tools/{id}` | `tool:read` |
| PUT | `/tools/{id}` | `tool:update` |
| DELETE | `/tools/{id}` | `tool:delete` |
| POST | `/tools/{id}/enable` | `tool:enable` |
| POST | `/tools/{id}/disable` | `tool:enable` |
| POST | `/tools/{id}/test` | `tool:test` |

#### agent
| 方法 | 路径 | 权限码 |
|---|---|---|
| POST | `/agents` | `agent:create` |
| GET | `/agents` | `agent:read` |
| GET | `/agents/{id}` | `agent:read` |
| GET | `/agents/{id}/versions` | `agent:read` |
| PUT | `/agents/{id}` | `agent:update` |
| DELETE | `/agents/{id}` | `agent:delete` |
| POST | `/agents/{id}/start` | `agent:operate` |
| POST | `/agents/{id}/stop` | `agent:operate` |
| POST | `/agents/{id}/publish` | `agent:publish` |
| POST | `/agents/{id}/rollback` | `agent:rollback` |

---

## 变更记录

### 2026-12-18 — V3：整合 V1 + V2 为全量版

- 以 V2 正文（11 模块全量说明书）为当前状态主干，回填 V1 前端架构细节（技术栈/路由/数据服务层/API 客户端/认证服务/前端类型定义）。
- 统一矛盾事实：数据库默认 SQLite（V2，替代 V1 的 MySQL）、缓存默认 fakeredis、对象存储 MinIO、业务模块「已实现」（替代 V1 的「待实现」）、前端「已对接真实 API」。
- 完整并入 V2 第十一章 RBAC 权限增量需求（认证补全 + 授权 + 51 项权限码 + 接口映射 + 智能助手预留）。
- 校正 RBAC 实现状态：经代码核对，认证补全 + 授权已在工作区落地（`permissions.py` 权限码单一数据源、`security.py` 启动自检、`deps.py` 的 `require_permission`、各模块 `api.py` 统一挂鉴权、`init_data.py` 幂等种子、`exceptions.py` 的 `http_status`、前端 403 处理），据此将 1.1 状态表与第十一章由「需求已定/需重构」更正为「已实现」。
- 补充目录结构（`bootstrap_db.py`/`init_data.py`/`wait_ready.py`、`src/core/permissions.py`/`security.py`、`docs/design/plans/`）与设计文档索引。

### 2026-12-17 — PRD V2：新增 RBAC 权限模块 + 智能助手预留

- 经代码盘点，明确现状缺口（认证未全覆盖、授权空白、错误码未对齐）。
- 确定 RBAC 方案：权限码级 + 默认拒绝；超管绕过；认证补全 + 授权建设。
- 定义权限码命名约定与完整清单（51 项）、接口映射总表。
- 定义预置数据（权限码种子 + `admin`/`operator` 角色）与三层接口模型。
- 预留智能助手章节（定位 + backlog，不设计不实现）。
- （构建者审查后澄清）权限码以 51 项方案替换旧 `init_data.py` 的 13 项编码并重构幂等种子；`user:update` 因无接口而废弃；`/users/me/permissions` 明确超管返回全量权限码；默认拒绝落地为"运行时鉴权 + 启动 fail-fast 自检"；会话有效期定为硬过期 + 时长可配置，刷新机制留后续。

### 2026-03-20（二）— 知识库管理完整功能（MinIO + 配置 + 分段预览）

新增 `PUT /knowledge-bases/{id}/config`、文档重试、按文档查分段、检索测试等接口，前端知识库创建/详情/文档/分段/测试页面对接真实 API。

### 2026-03-20 — 业务模块页面全面对接新 API 类型

Agent/Prompt/Knowledge/Tool 的创建、详情、版本管理页面改用 snake_case 字段与各模块 API 服务导出的类型，版本页支持真实回滚，Tool 支持 JSON 参数测试。

### 2026-03-19（二）— 用户/角色/权限分页 + 权限管理完整页面

新增通用分页组件，用户/角色/权限页支持分页搜索，权限页完整 CRUD + 模块分类。

### 2026-03-19 — 前端对接真实后端（认证 + 系统管理）

重写 `apiClient`（JWT 注入、401 跳登录、错误码处理），新增认证服务，登录页对接真实验证码 + 登录接口，用户/角色页对接真实后端 CRUD 与角色/权限分配。

---
