# 模型模块计划书（model）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.6、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

模型模块管理**具体模型实例**（如 gpt-4），绑定到供应商，记录能力标签、上下文窗口与价格。

- **职责**：模型 CRUD、默认模型唯一性维护、按供应商筛选。
- **依赖**：`provider`（供应商校验、`provider_name` 联查）。
- **被依赖**：`agent`（绑定模型，可空 SET NULL）。

## 2. 架构设计

- **分层**：五件套齐备。`LLMModel` ORM 通过 `provider` 关系（`lazy="selectin"`）附带供应商名。
- **授权**：全部接口挂 `require_permission(code)`：`model:read` / `model:create` / `model:update` / `model:delete`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/models` | 添加模型 | `model:create` |
| GET | `/api/v1/models` | 模型列表（含 `provider_name`，支持 `provider_id` 筛选） | `model:read` |
| GET | `/api/v1/models/{id}` | 模型详情 | `model:read` |
| PUT | `/api/v1/models/{id}` | 更新模型 | `model:update` |
| DELETE | `/api/v1/models/{id}` | 删除模型 | `model:delete` |

> 路径参数 `{id}` 为**数字主键**（代码中路由变量名写作 `model_id: int`，实为主键 id）；`model_id`（字符串）是唯一业务标识字段，二者同名、语义不同，易混淆。

**错误码**：`41001` 模型已存在 / `41002` 供应商不存在 / `41003` 模型不存在。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/model/List.tsx`（模型列表）、`model/Create.tsx`（添加）、`model/Test.tsx`（测试）。

**List.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：模型管理 > 模型列表   [供应商筛选▾][＋ 添加模型]│
├──────────────────────────────────────────────┤
│ 表格：名称 | 模型ID | 供应商 | 能力 | 上下文 | 状态 | 价格 | 默认 | 操作 │
│  （能力标签以 tag 展示；默认模型带 ★）          │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

- **交互要点**：
  - 添加模型弹窗：名称、`model_id`、供应商（下拉）、能力标签（多选 `function_call/vision/streaming`）、上下文窗口、输入/输出价格、货币、`is_default`、描述。
  - 列表按 `provider_id` 筛选；能力标签逗号分隔存储、前端数组渲染。
  - 设为默认模型时其它模型自动取消默认。
  - `model/Test.tsx` 提供模型调用测试入口（演示/占位）。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class LLMModel {
        +int id
        +str name
        +str model_id
        +int provider_id
        +str capabilities
        +int context_length
        +str status
        +float input_price
        +float output_price
        +str currency
        +bool is_default
        +str description
    }
    class ModelProvider {
        +int id
        +str name
    }
    LLMModel "N" --> "1" ModelProvider : provider
    note for LLMModel "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    MODELS }o--|| MODEL_PROVIDERS : "N:1"
    MODELS |o--o{ AGENTS : "1:N 绑定(可空)"

    MODELS {
        bigint id PK
        varchar_100 name
        varchar_100 model_id UK
        bigint provider_id FK "→ model_providers.id CASCADE"
        varchar_500 capabilities "可空，逗号分隔"
        integer context_length "默认 4096"
        varchar_50 status "默认 available"
        numeric_10_6 input_price "默认 0"
        numeric_10_6 output_price "默认 0"
        varchar_10 currency "默认 USD"
        boolean is_default "默认 false"
        text description "可空"
        datetime created_at
        datetime updated_at
    }
    MODEL_PROVIDERS {
        bigint id PK
        varchar_100 name
    }
    AGENTS {
        bigint id PK
        bigint model_id FK "→ models.id SET NULL"
    }
```

### 4.3 字段说明

- `model_id`：模型标识符（字符串，如 gpt-4），**唯一**；与接口路径参数（数字主键 id）同名，勿混淆。
- `provider_id`：FK → `model_providers.id`，`ondelete=CASCADE`。
- `capabilities`：存储为逗号分隔字符串（`function_call,vision,streaming`），返回为数组。
- `context_length` 默认 4096；`input_price`/`output_price` 为 `numeric(10,6)`（每 1K tokens）。
- `is_default`：默认模型标记，业务层保证唯一。

## 5. 业务规则

1. `model_id` 全局唯一（重复抛 41001）；创建/更新时校验供应商存在（否则 41002）。
2. `is_default` 唯一：设为默认时自动取消其它模型的默认标记。
3. 读取时经 `provider` 关系（`lazy="selectin"`）附带 `provider_name`。
4. 删除模型不影响已绑定 Agent（`agents.model_id` 为 `ondelete=SET NULL`）。

## 6. 验收标准

1. 未登录访问 `/models/*` → 401；无 `model:read` → 403。
2. 创建重复 `model_id` → 41001；供应商不存在 → 41002。
3. 设默认模型后，其它模型 `is_default` 自动置 false。
4. 列表返回 `provider_name`，`capabilities` 以数组返回。
5. 删除模型后，绑定该模型的 Agent 的 `model_id` 置空（SET NULL）。
