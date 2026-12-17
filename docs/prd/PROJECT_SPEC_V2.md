# 辰光Agent平台 — 项目说明书 V2（PROJECT_SPEC_V2）

> 本文档是 V1（`docs/PROJECT_SPEC.md`，仅覆盖 RBAC 模块）的升级版，覆盖全平台 11 个已实现模块。
> 面向接手本仓库的开发者，既是需求依据、也是代码索引。文中接口与数据模型以
> `src/modules/*/api.py`、`model.py` 实际代码为准（`docs/全模块更新后crud.json` 相对代码
> 少了 4 个知识库接口，本文档已按代码补全，见 5.8）。

- **文档版本**：V2.0
- **更新日期**：2026-12-17
- **覆盖范围**：认证 / 验证码 / 用户 / 角色 / 权限 / 供应商 / 模型 / 提示词 / 知识库 / 工具 / 智能体（共 11 模块）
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
| 后端 — 业务模块（供应商/模型/提示词/知识库/工具/智能体） | ✅ 已实现（V2 新增） |
| 后端 — 对话（Conversations）/ 分析（Analytics） | ❌ 待实现 |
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
├── src/                         # ===== 后端源码 =====
│   ├── main.py                  # FastAPI入口，注册路由/中间件/异常处理
│   ├── core/                    # 核心基础设施
│   │   ├── config.py            # 配置管理（pydantic-settings，DATABASE_URL 硬编码 SQLite）
│   │   ├── base_model.py        # ORM基类（id + created_at + updated_at）
│   │   ├── base_repository.py   # 通用Repository（CRUD + 分页搜索）
│   │   ├── base_schema.py       # 通用响应Schema（ResponseSchema + PageResult）
│   │   ├── deps.py              # 依赖注入（get_current_user, PageParams）
│   │   ├── exceptions.py        # 业务异常 + 全局异常处理器
│   │   └── logger.py            # Loguru日志配置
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
│   └── src/
│       ├── main.tsx / App.tsx   # 入口 / 路由定义
│       ├── layouts/DashboardLayout.tsx
│       ├── pages/               # 页面组件（按模块分目录）
│       ├── components/ui/       # Shadcn/Radix UI组件
│       ├── services/            # 数据服务层（核心抽象，VITE_USE_MOCK 切换）
│       └── hooks/
├── docs/
│   ├── PROJECT_SPEC.md          # V1 说明书（RBAC）
│   ├── openapi.json             # 旧版 OpenAPI（仅 RBAC，已过时）
│   ├── 全模块更新后crud.json     # 全模块 OpenAPI（45 接口，本文档依据）
│   ├── prd/PROJECT_SPEC_V2.md   # 本文档
│   └── ui/                      # 前端原型页面（v1~v9）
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

**BaseRepository[T]**：通用 CRUD + `get_page(offset, limit, keyword, search_fields)`。

**ResponseSchema[T]**：统一响应包装，见 3.4。

**PageResult[T]**：`items / total / page / page_size`。

### 3.3 认证机制

- 登录：`POST /api/v1/auth/login`，入参 `{username, password, captcha_key, captcha_code}`，校验验证码后返回 `{access_token, token_type:"bearer"}`。
- JWT 通过 `Authorization: Bearer <token>` 传递，在 `deps.py:get_current_user()` 校验。
- `get_current_user` 解析 `sub`（用户 id）→ 查库 → 校验 `is_active`，失败抛 `BizException(401)`。
- 密码使用 bcrypt 哈希（`utils/password_utils.py`）。
- 演示账号：`admin` / `123456`。

### 3.4 统一响应格式与错误码

成功：`HTTP 200`，body `{"code": 200, "message": "success", "data": ...}`。

业务异常 `BizException(code, message)` 由全局处理器捕获，**仍返回 HTTP 200**，body 携带业务错误码：

```json
{"code": 10001, "message": "...", "data": null}
```

未捕获异常：`HTTP 500`，`{"code": 500, "message": "服务器内部错误", "data": null}`。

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
| GET | `/api/v1/roles` | 角色列表 |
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
| GET | `/api/v1/permissions` | 所有权限列表 |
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

- React 19 + TypeScript（严格模式）+ Vite；路径别名 `@/*` → `./src/*`。
- 启动：`cd app && npm run dev`（本机策略禁 npm.ps1 时用 `npm.cmd run dev`）。
- 环境：`app/.env.local` 设 `VITE_API_BASE=http://localhost:8080/api/v1`、`VITE_USE_MOCK=false`。

### 6.2 路由与页面（`App.tsx`）

登录页独立于主布局；主布局由 `AuthGuard` 保护，内含各模块路由。页面目录 `app/src/pages/`：`agent / model / prompt / knowledge / tool / conversation / analytics / system` + `Dashboard / Login / Profile / Settings`。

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

### 6.4 数据服务层

`app/src/services/` 下按模块导出 API 单例，`VITE_USE_MOCK` 切换 mock/真实接口；`services/api/client.ts` 统一封装请求与认证头；类型定义镜像后端 Pydantic Schema（`services/types`）。

---

## 七、待规划功能

以下功能前端已有原型页面（`v7_conversations.html`、`v8_analytics.html` 及 `pages/conversation`、`pages/analytics`），但**后端尚无对应模块**，不在本文档接口范围内：

- **对话（Conversations）**：会话与消息管理、多轮对话、与 Agent/模型联动。
- **分析（Analytics）**：用量统计、成本分析、评测（evaluation）。

落地时建议按既有五件套模式新增 `conversation`、`analytics` 两个模块，并补充对应 OpenAPI 定义。

---

## 八、开发约定与规范

### 8.1 后端（Python）

- PEP 8 / PEP 257；全量类型提示（Pydantic v2、SQLAlchemy 2.0 类型化）。
- 通过 `Depends` 依赖注入；业务错误抛 `BizException(code, message)`。
- 模块五件套，路由统一挂 `/api/v1` 前缀（见 `main.py`）。

### 8.2 前端（TypeScript/React）

- ESLint 扁平配置 + TypeScript 严格模式（`noUnusedLocals`/`noUnusedParameters`）。
- 组件 PascalCase、单文件一组件；服务层导出单例。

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
- 前端：react、react-router-dom、vite、typescript、radix-ui/shadcn 组件、axios（或等价 HTTP 客户端）等。

---

## 十、变更记录（V2 相对 V1）

| 项 | V1 | V2 |
|---|---|---|
| 覆盖模块 | 仅 RBAC（用户/角色/权限/认证/验证码） | 11 模块（RBAC + 供应商/模型/提示词/知识库/工具/智能体） |
| API 依据 | `docs/openapi.json`（17 接口，已过时） | `docs/全模块更新后crud.json`（45 接口）+ 实际代码 |
| 业务模块状态 | 待实现 | 已实现并注册 |
| 数据库 | 描述为 MySQL | 默认 SQLite（`DATABASE_URL` 硬编码），可选 MySQL |
| 对象存储 | 未涉及 | 新增 MinIO（知识库文档） |
| 前端对接 | 待对接 | 已对接（`VITE_USE_MOCK=false`） |
| 待规划 | — | 明确标注 Conversations / Analytics |
