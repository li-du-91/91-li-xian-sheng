# 模型供应商模块计划书（provider）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.5、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

供应商模块管理**大模型供应商**（OpenAI / Anthropic / 阿里云 / Azure / 本地 / 自定义）的连接配置与连接状态，是「模型」的前置依赖。

- **职责**：供应商 CRUD + 连接测试。
- **依赖**：`model`（其下模型级联删除、计数）。
- **被依赖**：`model`（模型必须绑定供应商）。

## 2. 架构设计

- **分层**：五件套齐备。`api_key` 加密存储。
- **授权**：全部接口挂 `require_permission(code)`：`provider:read` / `provider:create` / `provider:update` / `provider:delete` / `provider:test`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/providers` | 创建供应商 | `provider:create` |
| GET | `/api/v1/providers` | 供应商列表（含 `model_count`） | `provider:read` |
| GET | `/api/v1/providers/{provider_id}` | 供应商详情 | `provider:read` |
| PUT | `/api/v1/providers/{provider_id}` | 更新供应商 | `provider:update` |
| DELETE | `/api/v1/providers/{provider_id}` | 删除供应商 | `provider:delete` |
| POST | `/api/v1/providers/{provider_id}/test` | 测试连接 | `provider:test` |

**错误码**：`40001` 供应商已存在 / `40002` 供应商不存在。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/model/Providers.tsx`（供应商管理，与模型页同级）。

**Providers.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：模型管理 > 供应商           [＋ 添加供应商] │
├──────────────────────────────────────────────┤
│ 卡片列表（每张卡片一个供应商）                 │
│ ┌───────────────────────────────┐           │
│ │ 名称       OpenAI             │ [测试连接] │
│ │ 类型       openai  模型数 3   │ [编辑][删除]│
│ │ 状态 ●connected（绿点）        │           │
│ └───────────────────────────────┘           │
└──────────────────────────────────────────────┘
```

- **交互要点**：
  - 新建/编辑供应商弹窗：名称、类型（下拉）、endpoint、api_key、描述。
  - 「测试连接」调用 `POST /providers/{id}/test`，展示 `{success, latency_ms}`，成功状态绿点 `connected`、失败红点 `error`。
  - 列表卡片显示 `model_count`（当前恒 0，见 §5）；删除供应商提示「将级联删除其下模型」，确认按钮亮红。
  - 侧边栏「模型管理」按 `provider:read`（或 `model:read`）渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class ModelProvider {
        +int id
        +str name
        +str type
        +str status
        +str endpoint
        +str api_key
        +str description
    }
    class LLMModel {
        +int id
        +str model_id
        +int provider_id
    }
    ModelProvider "1" --> "N" LLMModel : 提供
    note for ModelProvider "继承 BaseModel：id/created_at/updated_at"
    note for ModelProvider "name 唯一性由 service 层校验(40001)，ORM 无 unique 约束"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    MODEL_PROVIDERS ||--o{ MODELS : "1:N 级联删除"

    MODEL_PROVIDERS {
        bigint id PK
        varchar_100 name
        varchar_50 type
        varchar_50 status "默认 disconnected"
        varchar_500 endpoint
        text api_key "可空，加密"
        varchar_500 description "可空"
        datetime created_at
        datetime updated_at
    }
    MODELS {
        bigint id PK
        varchar_100 model_id UK
        bigint provider_id FK "→ model_providers.id CASCADE"
    }
```

### 4.3 字段说明

- `type`：`openai/anthropic/aliyun/azure/local/custom`。
- `status`：`connected/disconnected/error`，默认 `disconnected`。
- `api_key`：Text，可空，加密存储。
- `name` 唯一性由 `service.py` 校验（40001），ORM 未加 `unique` 约束（以代码为准）。

## 5. 业务规则

1. `name` 唯一（重复抛 40001，**当前仅在 create 时校验，update 改名未去重**）；`api_key` 加密存储。
2. 删除供应商时其下模型级联删除（`ondelete="CASCADE"`）。
3. 测试连接（`test_connection`）当前为**模拟实现**：成功返回 `{success, message, latency_ms}` 并置 `status=connected`，失败置 `error`。
4. `model_count` 字段存在但当前未统计（`list_providers` 仅 `model_validate`，恒为 0，与 `ProviderRead.model_count` 默认 0 一致）。

## 6. 验收标准

1. 未登录访问 `/providers/*` → 401；无 `provider:read` → 403。
2. 创建重复 `name` → 40001。
3. 删除供应商后其下 `models` 记录级联删除。
4. 测试连接成功/失败分别更新 `status` 为 `connected`/`error`。
5. 列表接口返回 `model_count` 字段（当前未统计，恒为 0）。
