# 工具模块计划书（tool）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.9、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

工具模块负责**工具注册与管理**，支持内置 / HTTP API / 自定义函数三类，含 Function Calling 定义与启停/测试。

- **职责**：工具 CRUD、启用/禁用、工具测试。
- **依赖**：无外部模块依赖。
- **被依赖**：`agent`（通过 `config.tools` JSON 引用，非外键）。

## 2. 架构设计

- **分层**：五件套齐备。`config` / `function_definition` 以 JSON 存储（因 `type` 而异）。
- **授权**：全部接口挂 `require_permission(code)`：`tool:read` / `tool:create` / `tool:update` / `tool:delete` / `tool:enable` / `tool:test`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/tools` | 注册工具 | `tool:create` |
| GET | `/api/v1/tools` | 工具列表 | `tool:read` |
| GET | `/api/v1/tools/{tool_id}` | 工具详情 | `tool:read` |
| PUT | `/api/v1/tools/{tool_id}` | 更新工具 | `tool:update` |
| DELETE | `/api/v1/tools/{tool_id}` | 删除工具 | `tool:delete` |
| POST | `/api/v1/tools/{tool_id}/enable` | 启用工具 | `tool:enable` |
| POST | `/api/v1/tools/{tool_id}/disable` | 禁用工具 | `tool:enable` |
| POST | `/api/v1/tools/{tool_id}/test` | 测试工具（返回 `ToolTestResponse`） | `tool:test` |

**错误码**：`44001` 工具已存在 / `44002` 工具不存在。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/tool/List.tsx`、`tool/Create.tsx`、`tool/Detail.tsx`。

**List.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：工具管理                [＋ 注册工具]     │
├──────────────────────────────────────────────┤
│ [关键字搜索________]  [类型筛选▾] [状态筛选▾]   │
├──────────────────────────────────────────────┤
│ 表格：名称 | 类型 | 状态 | 7天调用 | 成功率 | 延迟 | 操作 │
│  （状态：启用绿点 / 禁用灰点 / 错误红点）        │
│  （hover 显示 启用/禁用/测试/编辑/删除）         │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

**Create.tsx**：名称、描述、类型（`builtin/http_api/custom_function`）、`config`（按类型动态表单）、`function_definition`（OpenAI Function Calling 格式编辑器）。

- **交互要点**：
  - 类型切换时 `config` 表单字段联动变化。
  - 「测试」展示 `{success, output/error, latency_ms}`。
  - 「启用/禁用」即时更新状态；默认 `disabled`，须显式启用后方可被 Agent 引用。
  - 侧边栏「工具」按 `tool:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Tool {
        +int id
        +str name
        +str description
        +str type
        +str status
        +dict config
        +dict function_definition
        +int call_count_7d
        +float success_rate
        +int avg_latency
        +str created_by
    }
    note for Tool "继承 BaseModel：id/created_at/updated_at"
    note for Tool "无外键；Agent 通过 config.tools(JSON) 引用"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    TOOLS {
        bigint id PK
        varchar_200 name UK
        text description "可空"
        varchar_50 type
        varchar_50 status "默认 disabled"
        json config "可空，因类型而异"
        json function_definition "可空，OpenAI 格式"
        integer call_count_7d "默认 0"
        numeric_5_2 success_rate "默认 0，%"
        integer avg_latency "默认 0，ms"
        varchar_100 created_by "可空"
        datetime created_at
        datetime updated_at
    }
```

### 4.3 字段说明

- `name`：唯一（重复抛 44001）。
- `type`：`builtin/http_api/custom_function`。
- `status`：`enabled/disabled/error`，默认 `disabled`。
- `config`：工具配置，因 `type` 而异（JSON）。
- `function_definition`：Function Calling 定义，OpenAI 格式（JSON）。
- `call_count_7d` / `success_rate` / `avg_latency`：运行统计。

## 5. 业务规则

1. `name` 唯一（重复抛 44001）；默认 `disabled`，须显式启用后才可被 Agent 引用。
2. `test` 返回 `ToolTestResponse`（`{success, output/error, latency_ms}`）；当前为**模拟实现**，按 `tool.type` 的执行逻辑为 TODO。

## 6. 验收标准

1. 未登录访问 `/tools/*` → 401；无 `tool:read` → 403。
2. 创建重复 `name` → 44001。
3. 启用/禁用正确更新 `status`。
4. 测试返回 `ToolTestResponse` 结构。
5. 前端注册/启停/测试流程与接口一致。
