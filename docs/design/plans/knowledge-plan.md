# 知识库模块计划书（knowledge）

> 依据：[docs/prd/PROJECT_SPEC_V2.md](../prd/PROJECT_SPEC_V2.md) §5.8、§11。
> 全局架构与约定见 [README.md](README.md)。本文档仅设计，不含代码。

## 1. 模块概述

知识库模块实现 **RAG 全链路**：文档上传（MinIO 存储）→ 分段（chunking）→ 检索配置。

- **职责**：知识库 CRUD、分段/检索策略配置、文档上传/删除/重试、分段管理、检索测试。
- **依赖**：`infra/minio_client.py`（对象存储）。
- **被依赖**：`agent`（通过 `config.rag` JSON 引用，非外键）。

## 2. 架构设计

- **分层**：五件套齐备。三张表 `knowledge_bases → documents → segments` 级联（`cascade="all, delete-orphan"`）。
- **授权**：15 个接口挂 10 项权限码（见下表；`read`、`segment_manage` 被多个接口复用）。

**API 契约**：

| 方法 | 路径 | 说明 | 权限码 |
|---|---|---|---|
| POST | `/api/v1/knowledge-bases` | 创建知识库 | `knowledge:create` |
| GET | `/api/v1/knowledge-bases` | 知识库列表 | `knowledge:read` |
| GET | `/api/v1/knowledge-bases/{kb_id}` | 知识库详情 | `knowledge:read` |
| PUT | `/api/v1/knowledge-bases/{kb_id}` | 更新（名称/描述/向量模型） | `knowledge:update` |
| PUT | `/api/v1/knowledge-bases/{kb_id}/config` | 更新分段/检索策略配置 | `knowledge:config` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}` | 删除知识库 | `knowledge:delete` |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents` | 上传文档（multipart） | `knowledge:document_upload` |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents` | 文档列表 | `knowledge:read` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}` | 删除文档（含 MinIO 文件） | `knowledge:document_delete` |
| POST | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/retry` | 重试失败文档 | `knowledge:document_retry` |
| GET | `/api/v1/knowledge-bases/{kb_id}/documents/{doc_id}/segments` | 文档分段列表 | `knowledge:read` |
| GET | `/api/v1/knowledge-bases/{kb_id}/segments` | 分段列表 | `knowledge:read` |
| PUT | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 编辑分段 | `knowledge:segment_manage` |
| DELETE | `/api/v1/knowledge-bases/{kb_id}/segments/{seg_id}` | 删除分段 | `knowledge:segment_manage` |
| POST | `/api/v1/knowledge-bases/{kb_id}/retrieval-test` | 检索测试 | `knowledge:retrieval_test` |

**错误码**：`43001` 知识库不存在 / `43002` 文档不存在或文件类型不支持 / `43003` 分段不存在 / `43011` 仅失败文档可重试。

## 3. UI 设计（页面设计）

- **前端页面**：`knowledge/List.tsx`、`Create.tsx`、`Detail.tsx`、`Documents.tsx`、`Segments.tsx`、`Test.tsx`。

**List.tsx 页面布局**：

```
┌──────────────────────────────────────────────┐
│ 面包屑：知识库               [＋ 新建知识库]     │
├──────────────────────────────────────────────┤
│ [关键字搜索________]                          │
├──────────────────────────────────────────────┤
│ 卡片：名称 | 状态(ready/indexing/error/empty) │
│       文档数 | 分段数 | 向量模型 | 操作        │
├──────────────────────────────────────────────┤
│ 分页                                        │
└──────────────────────────────────────────────┘
```

**Detail.tsx / Documents.tsx**：文档表格（文件名、类型、大小、状态、分段数、上传者、处理时间），支持上传（拖拽 + multipart）、删除、失败重试。

**Segments.tsx**：分段列表（位置、内容摘要、字数、token 数、命中次数），支持编辑/删除。

**Test.tsx**：检索测试（输入 query → 展示 top_k 结果与相似度）。

- **交互要点**：
  - 上传文档校验 MIME 白名单（pdf/doc/docx/txt/markdown/html/csv/xls/xlsx），不支持时提示 43002。
  - 失败文档显示 `error_message` 与「重试」按钮（仅 `failed` 可重试，否则 43011）。
  - 配置页：分段策略（`chunk_method/chunk_size/chunk_overlap`）、检索策略（`retrieval_strategy/top_k/similarity_threshold`）。
  - 侧边栏「知识库」按 `knowledge:read` 渲染。

## 4. 数据库设计

### 4.1 概念模型（类图）

```mermaid
classDiagram
    class KnowledgeBase {
        +int id
        +str name
        +str status
        +int document_count
        +int segment_count
        +str embedding_model
        +str chunk_method
        +int chunk_size
        +int chunk_overlap
        +str retrieval_strategy
        +int top_k
        +float similarity_threshold
        +list documents
    }
    class Document {
        +int id
        +int knowledge_base_id
        +str file_name
        +str file_type
        +str file_size
        +str minio_path
        +str status
        +int segment_count
        +int word_count
        +str error_message
        +list segments
    }
    class Segment {
        +int id
        +int knowledge_base_id
        +int document_id
        +int position
        +str content
        +int word_count
        +int token_count
        +int hit_count
    }
    KnowledgeBase "1" --> "N" Document : 包含(级联)
    Document "1" --> "N" Segment : 切分(级联)
    note for KnowledgeBase "继承 BaseModel：id/created_at/updated_at"
```

### 4.2 物理模型（ER 图）

```mermaid
erDiagram
    KNOWLEDGE_BASES ||--o{ DOCUMENTS : "1:N 级联删除"
    DOCUMENTS ||--o{ SEGMENTS : "1:N 级联删除"
    KNOWLEDGE_BASES ||--o{ SEGMENTS : "1:N 冗余外键"

    KNOWLEDGE_BASES {
        bigint id PK
        varchar_200 name
        varchar_500 description "可空"
        varchar_50 status "默认 empty"
        integer document_count "默认 0"
        integer segment_count "默认 0"
        varchar_100 embedding_model "默认 text-embedding-ada-002"
        varchar_20 chunk_method "默认 fixed"
        integer chunk_size "默认 500"
        integer chunk_overlap "默认 50"
        varchar_20 retrieval_strategy "默认 hybrid"
        integer top_k "默认 5"
        float similarity_threshold "默认 0.7"
        varchar_100 created_by "可空"
        datetime created_at
        datetime updated_at
    }
    DOCUMENTS {
        bigint id PK
        bigint knowledge_base_id FK "→ knowledge_bases.id CASCADE"
        varchar_500 file_name
        varchar_50 file_type "存扩展名"
        varchar_50 file_size "可空"
        varchar_1000 minio_path "可空"
        varchar_50 status "默认 pending"
        integer segment_count "默认 0"
        integer word_count "默认 0"
        text error_message "可空"
        varchar_100 uploaded_by "可空"
        datetime processed_at "可空"
        datetime created_at
        datetime updated_at
    }
    SEGMENTS {
        bigint id PK
        bigint knowledge_base_id FK "→ knowledge_bases.id CASCADE"
        bigint document_id FK "→ documents.id CASCADE"
        integer position
        text content
        integer word_count "默认 0"
        integer token_count "默认 0"
        integer hit_count "默认 0"
        datetime created_at
        datetime updated_at
    }
```

### 4.3 字段说明

- `knowledge_bases.status`：`ready/indexing/error/empty`。
- `documents.file_type`：存文件扩展名；`file_size` 为字符串；`minio_path` 形如 `kb/{kb_id}/{uuid}.{ext}`。
- `documents.status`：`pending/processing/completed/failed`（状态机）。
- `segments.hit_count`：检索命中次数统计，供分析使用。

## 5. 业务规则

1. 文档/分段随知识库、文档级联删除。
2. 上传：校验 MIME 白名单（否则 43002）→ 存 MinIO → 写库 `status=pending`、`file_type` 存扩展名 → `document_count +1`。
3. 文档状态机（设计态）：`pending → processing → completed`，失败为 `failed`（记录 `error_message`）。
4. ⚠️ **分段生成的后台处理尚未实现**（`service.py` 为 TODO）：文档上传后停留在 `pending`，未实际切分 `segments`；`retrieval_test` 亦为 TODO（返回空）。
5. 重试：仅 `failed` 状态可重试（否则 43011），清空旧分段、重置为 `pending`。

## 6. 验收标准

1. 未登录访问 `/knowledge-bases/*` → 401；无对应权限码 → 403（10 项权限码逐接口校验）。
2. 上传非白名单文件类型 → 43002；上传成功 `document_count` 递增。
3. 删除知识库后 `documents`/`segments` 级联删除，MinIO 文件同步清理。
4. 仅 `failed` 文档可重试（否则 43011）。
5. 前端文档上传/删除/重试/分段管理/检索测试页与接口一致。
6. 分段生成与检索测试的 TODO 在计划书中显式标注，不视为已完成（诚实标注）。
