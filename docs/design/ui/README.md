# 辰光 Agent 平台 · UI 原型

> 基于 `docs/prd/PROJECT_SPEC_V3.md` 与 `app/docs/*` 前端设计文档生成的静态 UI 原型。
> 主题：商用 / 科技 · 淡蓝（azure），无红 / 粉等另类颜色。

## 产物结构

```
docs/design/ui/
├── assets/
│   ├── chenguang.css     # 共享设计系统（颜色 / 排版 / 组件）
│   └── chenguang.js      # 交互脚本（导航高亮、折叠、下拉、Tabs、Toast）
├── login.html            # 登录
├── dashboard.html        # 工作台
├── agents.html           # Agent 列表
├── agent-create.html     # 创建 Agent（表单）
├── models.html           # 模型列表
├── providers.html        # 供应商管理
├── prompts.html          # Prompt 列表
├── prompt-editor.html    # 创建 Prompt（编辑 / 预览）
├── knowledge.html        # 知识库列表
├── knowledge-documents.html  # 知识库文档管理
├── tools.html            # 工具列表
├── tool-create.html      # 注册工具（表单）
├── conversations.html    # 对话日志
├── conversation-detail.html  # 对话详情 + 链路追踪
├── analytics.html        # 数据统计（折线 / 环形 / 柱状图）
├── system-users.html     # 用户管理
├── system-roles.html     # 角色权限（权限矩阵）
├── system-permissions.html   # 权限管理
└── screenshots/          # 每页对应高清 PNG（1440×1080 @2x）
```

## 使用方式

- 直接用浏览器打开任一 `*.html`（推荐 Chrome / Edge）。
- 所有页面通过左侧侧边栏、顶部面包屑与按钮互相跳转。
- 数据均为内置模拟数据，操作按钮点击会弹出 Toast 提示（原型演示）。

## 重新生成截图

每个页面均有对应的高清 PNG 位于 `screenshots/`。使用 Edge（Chromium）无头模式生成：

```bash
msedge --headless=new --disable-gpu --hide-scrollbars \
  --force-device-scale-factor=2 --window-size=1440,1080 \
  --virtual-time-budget=4000 --screenshot=out.png "file:///<页面路径>"
```

## 设计要点

- **配色**：品牌 azure 蓝 `#2E77F0`，深海军蓝侧边栏 `#0C1E38`，冷蓝灰中性色；状态色用绿 / 琥珀 / 焦橙（无红）。
- **版式**：左侧固定导航 + 顶部栏 + 内容区；统计卡片、数据表格、徽章、进度条、表单、图表等统一组件语义。
- **图表**：原生 SVG（折线、环形、柱状），分类色固定顺序，状态色仅用于语义。
