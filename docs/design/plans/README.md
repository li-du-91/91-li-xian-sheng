# 辰光 Agent 平台 — 模块计划书索引

> 本目录存放平台各模块的**独立计划书**（plan），依据 [docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) 编写。
> 全部为**设计文档，不含代码**。命名规范：`<模块名>-plan.md`。
>
> 每份计划书按统一模板组织，覆盖三项核心设计：**架构设计**、**UI 设计（页面设计）**、**数据库设计（概念模型类图 + 物理模型 ER 图）**，
> 并以「业务规则 + 验收标准」收尾。公共约定集中在本文件，各计划书不再重复，仅引用。

## 一、计划书清单

| 计划书 | 模块 | PRD 章节 | 前端页面（`app/src/pages/`） |
|---|---|---|---|
| [auth-plan.md](auth-plan.md) | 认证 auth | 5.1、11 | `Login.tsx` |
| [captcha-plan.md](captcha-plan.md) | 验证码 captcha | 5.1 | `Login.tsx` |
| [user-plan.md](user-plan.md) | 用户 user | 5.2、11 | `system/Users.tsx`、`Profile.tsx` |
| [role-plan.md](role-plan.md) | 角色 role | 5.3、11 | `system/Roles.tsx` |
| [permission-plan.md](permission-plan.md) | 权限 permission | 5.4、11 | `system/Permissions.tsx` |
| [provider-plan.md](provider-plan.md) | 模型供应商 provider | 5.5、11 | `model/Providers.tsx` |
| [model-plan.md](model-plan.md) | 模型 model | 5.6、11 | `model/List.tsx`、`model/Create.tsx`、`model/Test.tsx` |
| [prompt-plan.md](prompt-plan.md) | 提示词 prompt | 5.7、11 | `prompt/List.tsx`、`prompt/Create.tsx`、`prompt/Versions.tsx` |
| [knowledge-plan.md](knowledge-plan.md) | 知识库 knowledge | 5.8、11 | `knowledge/`（List/Create/Detail/Documents/Segments/Test） |
| [tool-plan.md](tool-plan.md) | 工具 tool | 5.9、11 | `tool/List.tsx`、`tool/Create.tsx`、`tool/Detail.tsx` |
| [agent-plan.md](agent-plan.md) | 智能体 agent | 5.10、11 | `agent/`（List/Create/Detail/Monitor/Test/Versions） |

> 待规划模块 **conversation（对话）**、**analytics（分析）** 前端已有原型页（`conversation/`、`analytics/`），但后端未实现，
> 不在本次计划书范围内，见 [§四](#四待规划模块)。

## 二、全局架构（已确定）

### 2.1 总体架构 — 前后端分离

平台采用**前后端分离**架构（非单体）：

```
┌─────────────────────────┐          HTTP / JSON           ┌──────────────────────────┐
│  前端 (PC)  React 19 + TS │  ───────────────────────────▶  │  后端  Python 3.13 + FastAPI │
│  构建：Vite               │   Authorization: Bearer <JWT> │  SQLAlchemy 2.0 async + Pydantic │
│  UI：shadcn/Radix 组件     │  ◀───────────────────────────  │  分层：api/service/repository/model │
└─────────────────────────┘                                └────────────┬─────────────┘
                                                                        │ SQLAlchemy async
                                                          ┌─────────────┼─────────────┐
                                                          ▼             ▼             ▼
                                                    SQLite(本地)   MySQL(可选)    MinIO(知识库文档)
                                                     fakeredis(缓存)  Redis(可选)
```

- **前端**：仅 **PC（桌面浏览器）**，React 生态。**无移动端**（鸿蒙 / Android / iOS）、**无微信小程序**。
- **后端**：Python + FastAPI + SQLAlchemy（异步）+ Pydantic v2。
- **通信**：REST，统一前缀 `/api/v1`；认证头 `Authorization: Bearer <token>`。

### 2.2 技术栈

| 层 | 技术 | 说明 |
|---|---|---|
| 后端框架 | FastAPI | 异步，`src/main.py` 应用工厂 |
| ORM | SQLAlchemy 2.0（async） | `DeclarativeBase` + `Mapped`/`mapped_column` 类型化 |
| 校验/序列化 | Pydantic v2 | `schema.py`：Create/Update/Read |
| 数据库 | SQLite（默认）/ MySQL（可选） | `DATABASE_URL` 硬编码 `sqlite+aiosqlite:///./chenguang.db` |
| 缓存 | fakeredis（默认）/ Redis（可选） | 接口与 Redis 一致 |
| 对象存储 | MinIO | 知识库文档 |
| 迁移 | Alembic | `alembic/` |
| 认证 | JWT（HS256）+ bcrypt | `utils/jwt_utils.py`、`utils/password_utils.py` |
| 前端 | React 19 + TypeScript + Vite | `app/`，路径别名 `@/*` → `./src/*`；服务层 `services/` 经 `VITE_USE_MOCK` 切换 mock/真实接口（本设计按 `=false` 对接真实后端） |
| UI 组件 | shadcn/Radix | `components/ui/` |

### 2.3 目录与模块五件套

每个业务模块统一五件套，位于 `src/modules/<module>/`：

```
<module>/
├── api.py          # 路由层：接收请求 → 调 Service → 封装 ResponseSchema
├── service.py      # 业务层：业务逻辑 + 校验 → 调 Repository
├── repository.py   # 数据层：继承 BaseRepository，特定查询
├── model.py        # ORM：继承 BaseModel（自带 id/created_at/updated_at）
└── schema.py       # Pydantic：请求体(Create/Update) + 响应体(Read)
```

依赖注入链：`API ← Depends(get_xxx_service) → Service(db) → Repository(Model, db) → BaseRepository`。

核心基类（`src/core/`）：

- **BaseModel**：所有 ORM 继承，自带 `id`（BigInteger，SQLite 下用 Integer 变体以支持自增）、`created_at`、`updated_at`（`server_default=func.now()`，`updated_at` 附 `onupdate`）。
- **BaseRepository[T]**：通用 CRUD + `get_page(offset, limit, keyword, search_fields)`。
- **ResponseSchema[T]**：统一响应包装。
- **PageResult[T]**：`items / total / page / page_size`。

### 2.4 统一响应与错误码

- 成功：HTTP 200，`{"code": 200, "message": "success", "data": ...}`。
- 业务异常 `BizException(code, message, http_status=200)`：默认 HTTP 200，body 带业务错误码。
- 认证/授权：`http_status=401`（未登录/token 失效）、`http_status=403`（无权限），**HTTP 状态码与 body.code 一致**。

常用错误码：`400` 参数错误、`401` 未登录、`403` 无权限、`404` 不存在、`500` 服务器内部错误。
模块级错误码（前两位为模块编号，定义在各模块 `service.py`）：见各计划书。

### 2.5 认证与授权 — 三层接口模型 + 51 权限码

**三层接口模型**（PRD 第 11 章）：

| 层级 | 定义 | 示例 |
|---|---|---|
| 公开接口 | 无需登录 | `/auth/login`、`/captcha/*`、`/health` |
| 仅需登录 auth-only | 任何登录用户可访问 | `/users/me`、`/users/me/permissions` |
| 需权限码 permission-required | 声明权限码，校验通过才可访问 | 其余全部接口 |

**三层机制**（默认拒绝）：

1. **认证层（运行时）**：受保护 router 统一挂 `Depends(get_current_user)`，未登录 → 401。
2. **授权层（运行时）**：接口显式声明 `Depends(require_permission(code))`，无权限 → 403；`is_superuser=True` 直接放行。
3. **默认拒绝兜底（启动时）**：`core/security.py` 枚举全部 `/api/v1/*` 路由，凡受保护但漏标注 → **启动失败 fail-fast**。

**权限码命名**：`模块:动作`，全小写。标准动作 `read/create/update/delete` + 模块特有动作。共 **51 项**（完整清单见 PRD 附录 A，单一数据源 `core/permissions.py:PERMISSION_DEFS`）。

**权限码清单（51 项）**：

| 模块 | 权限码 |
|---|---|
| user（4） | `user:read`、`user:create`、`user:delete`、`user:assign_role` |
| role（5） | `role:read`、`role:create`、`role:update`、`role:delete`、`role:assign_permission` |
| permission（4） | `permission:read`、`permission:create`、`permission:update`、`permission:delete` |
| provider（5） | `provider:read`、`provider:create`、`provider:update`、`provider:delete`、`provider:test` |
| model（4） | `model:read`、`model:create`、`model:update`、`model:delete` |
| prompt（6） | `prompt:read`、`prompt:create`、`prompt:update`、`prompt:delete`、`prompt:publish`、`prompt:rollback` |
| knowledge（10） | `knowledge:read`、`knowledge:create`、`knowledge:update`、`knowledge:delete`、`knowledge:config`、`knowledge:document_upload`、`knowledge:document_delete`、`knowledge:document_retry`、`knowledge:segment_manage`、`knowledge:retrieval_test` |
| tool（6） | `tool:read`、`tool:create`、`tool:update`、`tool:delete`、`tool:enable`、`tool:test` |
| agent（7） | `agent:read`、`agent:create`、`agent:update`、`agent:delete`、`agent:operate`、`agent:publish`、`agent:rollback` |

预置角色：`admin`（绑定全部 51 项）、`operator`（绑定全部 `*:read` 只读）；演示账号 `admin`（`is_superuser=True`，绑定 `admin` 角色）。

### 2.6 UI 设计系统

视觉规范见 [docs/design/ui/ChenguangAgentDesign.md](../ui/ChenguangAgentDesign.md)；原型页 `docs/ui/v1~v9.html`。

- 配色：原色 `#2C3E50`（深蓝灰）、强调 `#EFA47F`（暖金）、辅助 `#1ABC9C`（薄荷绿）、中性 `#F5F5F5`、余烬红 `#D7393B`。
- 字体：正文 Inter（sans-serif），标题 Playfair Display（serif）；16px 基础字号、1.5 行高。
- 版式：左侧导航 240px + 主内容自适应；卡片圆角 4px、内边距 16px；表格固定表头、行交替背景 `#F9F9F9`。
- 交互：搜索 500ms 防抖、行点击进入详情、删除需确认弹窗、表单 blur 校验。

## 三、全局数据模型（跨模块 ER 图）

所有表继承 `BaseModel`，均含 `id`（PK）、`created_at`、`updated_at`（ER 图省略时间戳以聚焦业务字段）。

```mermaid
erDiagram
    USERS ||--o{ USER_ROLES : "多对多"
    ROLES ||--o{ USER_ROLES : "多对多"
    ROLES ||--o{ ROLE_PERMISSIONS : "多对多"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "多对多"

    MODEL_PROVIDERS ||--o{ MODELS : "1:N 提供"
    MODELS |o--o{ AGENTS : "1:N 绑定(可空)"

    PROMPTS ||--o{ PROMPT_VERSIONS : "1:N 版本快照"
    KNOWLEDGE_BASES ||--o{ DOCUMENTS : "1:N 级联"
    DOCUMENTS ||--o{ SEGMENTS : "1:N 级联"
    KNOWLEDGE_BASES ||--o{ SEGMENTS : "1:N 冗余外键"
    AGENTS ||--o{ AGENT_VERSIONS : "1:N 版本快照"

    USERS {
        bigint id PK
        string username UK
        string email UK
        string hashed_password
        boolean is_active
        boolean is_superuser
        datetime last_login
    }
    ROLES {
        bigint id PK
        string code UK
        string name
        string description
    }
    PERMISSIONS {
        bigint id PK
        string code UK
        string name
        string description
    }
    MODEL_PROVIDERS {
        bigint id PK
        string name
        string type
        string status
        string endpoint
        text api_key
    }
    MODELS {
        bigint id PK
        string model_id UK
        bigint provider_id FK
        string capabilities
        integer context_length
    }
    PROMPTS {
        bigint id PK
        string name
        string version
        string status
    }
    PROMPT_VERSIONS {
        bigint id PK
        bigint prompt_id FK
        string version
        boolean is_current
    }
    KNOWLEDGE_BASES {
        bigint id PK
        string name
        string status
        string embedding_model
    }
    DOCUMENTS {
        bigint id PK
        bigint knowledge_base_id FK
        string file_name
        string status
    }
    SEGMENTS {
        bigint id PK
        bigint knowledge_base_id FK
        bigint document_id FK
        integer position
        text content
    }
    AGENTS {
        bigint id PK
        string name
        string type
        string status
        bigint model_id FK
        string version
    }
    AGENT_VERSIONS {
        bigint id PK
        bigint agent_id FK
        string version
        boolean is_current
    }
    TOOLS {
        bigint id PK
        string name UK
        string type
        string status
    }
```

> 关系说明（与 PRD §四一致）：
> - `users ──< user_roles >── roles ──< role_permissions >── permissions`（RBAC，复合主键防重复）。
> - `model_providers 1 ──N models`（`models.provider_id`，`ondelete=CASCADE`）。
> - `models 1 ──N agents`（`agents.model_id`，可空，`ondelete=SET NULL`）。
> - `prompts 1 ──N prompt_versions`（外键 `ondelete=CASCADE` 级联，ORM `versions` 关系未设 cascade）；`agents 1 ──N agent_versions`（`cascade="all, delete-orphan"`）。
> - `knowledge_bases 1 ──N documents 1 ──N segments`（级联删除）。
> - **`tools` 为独立表，无外键**：Agent 通过 `config`（JSON）引用工具/提示词/知识库，非数据库外键。
> - ⚠️ **落地注意**：本地默认 SQLite 引擎未启用 `PRAGMA foreign_keys=ON`，SQLite 默认不强制外键，`ondelete=CASCADE` 的 DB 级级联在本机可能不生效；涉及「删除后无残留」类验收（role/prompt/agent/knowledge）需在源码层启用外键强制或补充删除逻辑。

## 四、待规划模块

| 模块 | 前端页面 | 状态 |
|---|---|---|
| conversation（对话） | `conversation/List.tsx`、`conversation/Detail.tsx` | 后端未实现，见 PRD §七 |
| analytics（分析） | `analytics/Usage.tsx`、`analytics/Costs.tsx`、`analytics/Evaluation.tsx` | 后端未实现，见 PRD §七 |

落地时建议按五件套新增 `conversation`、`analytics` 模块，另行单独立项编写计划书。
