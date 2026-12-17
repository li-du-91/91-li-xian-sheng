# 提示词模块计划书（prompt）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.7、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

提示词模块管理 **Prompt 模板**，支持变量定义与**版本发布/回滚**。

- **职责**：Prompt CRUD、变量定义、版本发布（快照）、版本回滚。
- **依赖**：无外部模块依赖（`created_by` 记录创建者）。
- **被依赖**：`agent`（通过 `config.prompt` JSON 引用，非外键）。

## 2. 架构设计

- **分层**：五件套齐备。`prompts` 与 `prompt_versions` 为一对多；删除经 `prompt_versions.prompt_id` 外键 `ondelete=CASCADE` 级联（ORM `versions` 关系未设 cascade 属性）。
- **授权**：全部接口挂 `require_permission(code)`：`prompt:read` / `prompt:create` / `prompt:update` / `prompt:delete` / `prompt:publish` / `prompt:rollback`。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/prompts` | 创建 Prompt | `prompt:create` |
| GET | `/api/v1/prompts` | Prompt 列表 | `prompt:read` |
| GET | `/api/v1/prompts/{prompt_id}` | Prompt 详情 | `prompt:read` |
| PUT | `/api/v1/prompts/{prompt_id}` | 更新 Prompt | `prompt:update` |
| DELETE | `/api/v1/prompts/{prompt_id}` | 删除 Prompt | `prompt:delete` |
| POST | `/api/v1/prompts/{prompt_id}/publish` | 发布新版本 | `prompt:publish` |
| GET | `/api/v1/prompts/{prompt_id}/versions` | 版本列表 | `prompt:read` |
| POST | `/api/v1/prompts/{prompt_id}/rollback` | 回滚到指定版本 | `prompt:rollback` |

**错误码**：`42001` Prompt 不存在 / `42002` 版本不存在。

**变量定义**（`PromptVariableSchema`）：`name`（必填）、`type`（默认 string）、`description`、`default_value`、`required`（默认 true）。

## 3. UI 设计（页面设计）

- **前端页面**：`app/src/pages/prompt/List.tsx`、`prompt/Create.tsx`、`prompt/Versions.tsx`。

**List.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：Prompt 管理              [＋ 新建 Prompt] │
├──────────────────────────────────────────────┤
│ [关键字搜索________]  [分类筛选▾] [状态筛选▾]   │
├──────────────────────────────────────────────┤
│ 表格：名称 | 分类 | 版本 | 状态(draft/published) | 更新时间 | 操作 │
│  （hover 显示 编辑/发布/版本/删除）             │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

**Create.tsx 布局**（编辑器式）：

```
┌──────────────────────────────────────────────┐
│ 名称 [____]  分类 [general ▾]  tags [____]     │
│ 描述 [________________________]               │
│ 变量定义（动态列表）：变量名 | 类型 | 默认值 | 必填 │
│  [＋ 添加变量]                                 │
│ 正文（textarea，支持 {{variable}} 占位符）      │
│  [保存草稿]  [发布]                            │
└──────────────────────────────────────────────┘
```

**Versions.tsx**：版本时间线（版本号、变更说明、发布者、发布时间、`is_current` 标记、回滚按钮）。

- **交互要点**：
  - 变量定义动态增删；正文用 `{{变量名}}` 占位符。
  - 「发布」调用 publish，生成新版本并置 `status=published`。
  - 「回滚」选择历史版本恢复内容与版本标记。
  - 侧边栏「Prompt 管理」按 `prompt:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class Prompt {
        +int id
        +str name
        +str description
        +str category
        +dict tags
        +str content
        +dict variables
        +str version
        +str status
        +str created_by
        +list versions
    }
    class PromptVersion {
        +int id
        +int prompt_id
        +str version
        +str content
        +str changelog
        +bool is_current
        +str published_by
        +datetime published_at
    }
    Prompt "1" --> "N" PromptVersion : 版本快照
    note for Prompt "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    PROMPTS ||--o{ PROMPT_VERSIONS : "1:N 级联删除"

    PROMPTS {
        bigint id PK
        varchar_200 name
        varchar_500 description "可空"
        varchar_50 category "默认 general"
        json tags "可空"
        text content
        json variables "可空"
        varchar_50 version "默认 v0.1"
        varchar_50 status "默认 draft"
        varchar_100 created_by "可空"
        datetime created_at
        datetime updated_at
    }
    PROMPT_VERSIONS {
        bigint id PK
        bigint prompt_id FK "→ prompts.id CASCADE"
        varchar_50 version
        text content
        varchar_500 changelog "可空"
        boolean is_current "默认 false"
        varchar_100 published_by "可空"
        datetime published_at "可空"
        datetime created_at
        datetime updated_at
    }
```

### 4.3 字段说明

- `tags` / `variables`：JSON 存储（`variables` 为变量定义数组；`tags` 为标签集合，ORM 类型注解为 `dict`）。
- `version`：语义化版本字符串，默认 `v0.1`；发布时 minor 位 +1（`v0.1→v0.2`、`v1.2→v1.3`），解析失败回退 `v1.0`。
- `status`：`draft/published`。
- `prompt_versions.content`：发布时对 `prompts.content` 的**快照**。

## 5. 业务规则

1. 发布：为当前内容生成新 `PromptVersion` 快照，标记 `is_current=true`，更新 `prompts.version` 与 `status=published`。
2. 回滚：将指定版本内容写回 `prompts.content`，更新当前版本标记（`42002` 版本不存在）。
3. 删除 Prompt 经外键 `ondelete=CASCADE` 级联删除其全部版本。

## 6. 验收标准

1. 未登录访问 `/prompts/*` → 401；无 `prompt:read` → 403。
2. 发布后生成版本快照、`is_current` 正确、`status=published`。
3. 版本号按 minor 位递增（`v0.1→v0.2`）。
4. 回滚后 `prompts.content` 恢复为历史版本内容。
5. 删除 Prompt 后 `prompt_versions` 无残留。
6. 前端变量定义、发布、回滚流程与接口一致。
