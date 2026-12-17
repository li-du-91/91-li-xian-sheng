# 智能体模块计划书（agent）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.10、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

智能体是平台的**核心编排单元**。Agent 绑定模型 + 完整配置（模型/Prompt/RAG/工具/高级参数），支持启停与版本发布/回滚。

- **职责**：Agent CRUD、启动/停止、版本发布/回滚。
- **依赖**：`model`（`model_id` 外键，可空 SET NULL）。
- **被依赖**：无（对话/分析模块待规划）。

## 2. 架构设计

- **分层**：五件套齐备。`agents` 与 `agent_versions` 一对多（`cascade="all, delete-orphan"`）。
- **配置结构**（`AgentConfigSchema`）：`model` / `prompt` / `rag` / `tools` / `advanced` 五个自由对象（JSON），均可空；`prompt`/`rag`/`tools` 为**逻辑引用**（JSON），仅 `model_id` 为数据库外键。
- **授权**：全部接口挂 `require_permission(code)`：`agent:read` / `agent:create` / `agent:update` / `agent:delete` / `agent:operate` / `agent:publish` / `agent:rollback`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/agents` | 创建 Agent | `agent:create` |
| GET | `/api/v1/agents` | Agent 列表 | `agent:read` |
| GET | `/api/v1/agents/{agent_id}` | Agent 详情 | `agent:read` |
| PUT | `/api/v1/agents/{agent_id}` | 更新 Agent | `agent:update` |
| DELETE | `/api/v1/agents/{agent_id}` | 删除 Agent | `agent:delete` |
| POST | `/api/v1/agents/{agent_id}/start` | 启动 Agent | `agent:operate` |
| POST | `/api/v1/agents/{agent_id}/stop` | 停止 Agent | `agent:operate` |
| POST | `/api/v1/agents/{agent_id}/publish` | 发布版本 | `agent:publish` |
| GET | `/api/v1/agents/{agent_id}/versions` | 版本列表 | `agent:read` |
| POST | `/api/v1/agents/{agent_id}/rollback` | 回滚版本 | `agent:rollback` |

**错误码**：`45001` Agent 不存在 / `45002` 已在运行中 / `45003` 已停止 / `45004` 版本不存在。

## 3. UI 设计（页面设计）

- **前端页面**：`agent/List.tsx`、`Create.tsx`、`Detail.tsx`、`Monitor.tsx`、`Test.tsx`、`Versions.tsx`。

**List.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：智能体                 [＋ 创建智能体]   │
├──────────────────────────────────────────────┤
│ [关键字搜索________]  [类型筛选▾] [状态筛选▾]   │
├──────────────────────────────────────────────┤
│ 卡片：名称 | 类型 | 状态(active/inactive/error/draft)│
│       模型 | 版本 | 成功率 | 7天调用 | 启动/停止/发布 │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

**Create.tsx**（配置编排，五段式）：模型（下拉，绑定 `model_id`）→ Prompt（引用 prompt）→ RAG（引用知识库）→ 工具（勾选）→ 高级参数。

**Monitor.tsx**：运行监控（成功率、调用次数、延迟）。
**Test.tsx**：Agent 对话测试。
**Versions.tsx**：版本时间线 + 回滚。

- **交互要点**：
  - 「启动/停止」调用 start/stop，状态在 `active`/`inactive` 间切换；已运行再启动 → 45002。
  - 「发布」生成版本快照，**发布后 `status` 置为 `inactive`（需手动启动）**。
  - 「回滚」恢复历史 `config` 与 `version`。
  - 侧边栏「智能体」按 `agent:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Agent {
        +int id
        +str name
        +str description
        +str type
        +str status
        +int model_id
        +dict config
        +float success_rate
        +int call_count_7d
        +str version
        +str created_by
        +list versions
    }
    class AgentVersion {
        +int id
        +int agent_id
        +str version
        +dict config
        +str changelog
        +bool is_current
        +str published_by
        +datetime published_at
    }
    Agent "1" --> "N" AgentVersion : 版本快照
    Agent "N" --> "1" LLMModel : 绑定(可空)
    note for Agent "继承 BaseModel：id/created_at/updated_at"
    note for Agent "config.prompt/rag/tools 为 JSON 逻辑引用，非外键"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    AGENTS }o--o| MODELS : "N:1 绑定(可空)"
    AGENTS ||--o{ AGENT_VERSIONS : "1:N 级联删除"

    AGENTS {
        bigint id PK
        varchar_200 name
        text description "可空"
        varchar_50 type
        varchar_50 status "默认 draft"
        bigint model_id FK "→ models.id SET NULL，可空"
        json config "可空，完整配置"
        numeric_5_2 success_rate "默认 0，%"
        integer call_count_7d "默认 0"
        varchar_50 version "默认 v0.1"
        varchar_100 created_by "可空"
        datetime created_at
        datetime updated_at
    }
    MODELS {
        bigint id PK
        varchar_100 model_id UK
    }
    AGENT_VERSIONS {
        bigint id PK
        bigint agent_id FK "→ agents.id CASCADE"
        varchar_50 version
        json config "可空，配置快照"
        varchar_500 changelog "可空"
        boolean is_current "默认 false"
        varchar_100 published_by "可空"
        datetime published_at "可空"
        datetime created_at
        datetime updated_at
    }
```

### 4.3 字段说明

- `type`：`conversation/tool/analysis/creative/workflow`。
- `status`：`active/inactive/error/draft`，默认 `draft`。
- `model_id`：FK → `models.id`，`ondelete=SET NULL`，可空。
- `config`：JSON，含 `model/prompt/rag/tools/advanced` 五个自由对象。
- `agent_versions.config`：发布时对 `agents.config` 的**快照**。

## 5. 业务规则

1. 状态机：`draft → active/inactive`，运行异常为 `error`。
2. `start`：若已是 `active` 抛 45002；`stop`：若已是 `inactive` 抛 45003。当前启动/停止为**占位实现**（仅改状态，TODO 加载模型等）。
3. 版本管理同 Prompt：发布生成 `agent_versions` 快照、`is_current` 标记当前版本，**发布后 `status` 置为 `inactive`**；回滚恢复历史 `config` 与 `version`。
4. 版本号递增：minor 位 +1（`v0.1→v0.2`）。
5. 删除 Agent 级联删除其版本（`cascade="all, delete-orphan"`）。

## 6. 验收标准

1. 未登录访问 `/agents/*` → 401；无 `agent:read` → 403。
2. `start` 已在运行 → 45002；`stop` 已停止 → 45003。
3. 发布后生成版本快照、`status` 置为 `inactive`。
4. 回滚后 `config`/`version` 恢复为历史版本。
5. 删除 Agent 后 `agent_versions` 无残留；解绑模型时 `model_id` 置空。
6. 前端创建（五段式配置）、启停、发布、回滚、监控、测试与接口一致。
