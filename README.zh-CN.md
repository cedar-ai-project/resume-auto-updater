# Resume Auto Updater

[English](README.md) | 简体中文

一个 **AI 驱动、Agent 原生** 的简历自动更新工具，面向计算机行业从业者，尤其是围绕开源社区开展工作的程序员。
让编程 Agent（Claude Code、Codex、Cursor 等）把你已合入的 PR、代码 Review、工作汇报和旧简历整理成一份
带量化数据的最新简历，并渲染成精美的 PDF，篇幅始终保持在 **2 页以内**。

## 功能

- **GitHub 同步**：通过 GitHub CLI 拉取你所有已合入的 PR、PR Review 和 RFC Issue，从 PR 描述中提取
  Benchmark 数据，总结为可量化的工作成果。
- **汇报 → 简历**：把周报、月报或年度自评发给 AI，自动改写为面向招聘方、带量化影响的简历条目。
- **导入旧简历**：支持 LaTeX / PDF / Word / Markdown，转换为结构化 YAML，之后可直接基于本项目模板持续迭代。
- **自动控制在 2 页内**：构建时先尝试更紧凑的排版；仍超长时，Agent 会精简较早的经历，并在隐藏低价值条目前
  先征求你的确认（内容不会被删除）。
- **默认生成中文版**，明确要求时生成英文版。
- **基于 [Typst](https://typst.app/) 生成 PDF**：毫秒级编译、中文排版效果好、单个二进制即可运行。
  版式风格（衬线字体、深蓝配色、带横线的章节标题）参考了 Weitian LI 的 LaTeX
  [`resume`](https://github.com/liweitianux/resume) 模板。

## 简历样例

下面是本项目根据维护者的真实数据（GitHub PR 与 Review、年度工作自评、旧版 LaTeX 简历）生成的 2 页中文简历。
默认主题：衬线字体、深蓝配色、量化成果高亮。

<!-- 占位：把截图放到 docs/images/resume-sample-1.png 和 docs/images/resume-sample-2.png -->
<table>
  <tr>
    <td width="50%"><img src="docs/images/resume-sample-1.png" alt="简历样例第 1 页"></td>
    <td width="50%"><img src="docs/images/resume-sample-2.png" alt="简历样例第 2 页"></td>
  </tr>
  <tr>
    <td align="center">第 1 页</td>
    <td align="center">第 2 页</td>
  </tr>
</table>

## 快速开始

```bash
# 1. 安装 PyYAML、Typst 和字体（IBM Plex Serif/Mono、Noto Serif SC、Font Awesome）到 ./fonts
bash scripts/setup.sh            # `bash scripts/setup.sh --check` 只检查缺什么，不安装

# 2. 安装并登录 GitHub CLI（GitHub 同步需要）
#    https://cli.github.com/
gh auth login

# 3. 由 data/resume.zh.yaml 生成简历 -> output/resume_zh_<日期>.pdf
python3 scripts/build.py --preview
```

依赖：Python 3.9+ 及 PyYAML、`curl`、`unzip`；GitHub 同步需要 `gh`。

**Fork 了本仓库？** `data/` 里是原作者的简历。让 Agent“把作者的数据换成我自己的”（skill
`resume-fork-init`），或自己运行 `python3 scripts/reset_data.py --dry-run` / `--yes`，从空白骨架开始。

## 配合 Agent 使用

在编程 Agent 中打开本项目，直接用自然语言提需求即可。Agent 会遵循 [`AGENTS.md`](AGENTS.md) 和
[`skills/`](skills/) 中的操作手册：

| 你可以这样说 | 会发生什么 |
|---|---|
| “拉取我 GitHub 上的 PR 和 Review，更新我的简历” | `scripts/fetch_github.py` → 分析 → 更新 YAML → 生成 PDF |
| “这是我的月报，帮我整理到简历里” | 汇报保存到 `data/inputs/` → 合并为简历条目 → 生成 PDF |
| “根据我的旧简历 `old.pdf` 生成一份新简历” | 旧简历解析为 `data/resume.zh.yaml` → 生成 PDF |
| “生成英文版简历” | 翻译出 `data/resume.en.yaml` → `build.py --lang en` |

## 安装 Skills

[`skills/`](skills/) 中的操作手册是标准的 Agent Skills（`SKILL.md`），可以通过
[`skills`](https://github.com/vercel-labs/skills) CLI 安装到 Claude Code、Codex、Cursor 等 Agent 中：

```bash
# 安装本项目的全部 skill（交互式选择 Agent 和安装范围）
npx skills add cedar-ai-project/resume-auto-updater

# 为 Claude Code 全局安装，跳过确认
npx skills add cedar-ai-project/resume-auto-updater -a claude-code -g -y

# 只安装某一个 skill
npx skills add cedar-ai-project/resume-auto-updater --skill resume-github-sync
```

| Skill | 作用 |
|---|---|
| `resume-fork-init` | Fork 之后：清除原作者的数据，并根据你的旧简历、GitHub 数据或工作汇报生成你自己的第一份简历 |
| `resume-env-setup` | 新机器环境准备：检查并安装 Python 依赖、Typst、字体和 GitHub CLI。其他 skill 会先运行它的检查，缺东西时自动调用它 |
| `resume-github-sync` | 从 GitHub 拉取已合入的 PR / Review / RFC，总结为可量化的工作成果 |
| `resume-from-report` | 把周报、月报和年度自评整理为简历条目 |
| `resume-import` | 把旧简历（LaTeX / PDF / Word / Markdown）转换为本项目的 YAML |
| `resume-build` | 渲染 PDF、控制在 2 页内、按需生成英文版 |

这些 skill 依赖本仓库中的脚本，因此需要本地有一份仓库：在仓库外调用时，Agent 会询问仓库位置或自动克隆。
在本仓库内使用 Claude Code 时无需安装，skill 会被自动识别（`.claude/skills` 链接到 `skills/`）。

## 脚本

| 命令 | 作用 |
|---|---|
| `bash scripts/setup.sh [--check]` | 安装 PyYAML、Typst 和字体（可重复执行）；`--check` 只报告状态，缺少必需项时退出码为 1 |
| `python3 scripts/fetch_github.py [--since YYYY-MM-DD] [--user LOGIN]` | 拉取贡献数据到 `data/github/`（`digest.md` + `contributions.json`） |
| `python3 scripts/build.py [--lang en] [--preview] [--max-pages N] [--density 0-6]` | 渲染 PDF 并自动适配页数；内容仍需精简时退出码为 2 |
| `python3 scripts/reset_data.py [--dry-run \| --yes] [--keep-samples]` | 仅用于 fork：删除原作者的数据，从 `template/resume.example.zh.yaml` 骨架开始 |

## 项目结构

```
data/resume.zh.yaml     你的简历（主数据源）；英文版为 resume.en.yaml
data/photo.jpg          个人照片
data/inputs/            汇报、旧简历、备注等素材
data/github/            拉取的 GitHub 数据
template/resume.typ     Typst 模板（resume.example.zh.yaml：供 fork 使用的空白骨架）
scripts/                安装、GitHub 拉取、构建脚本
output/                 生成的 PDF（output/preview/ 下为 PNG 预览）
skills/                 Agent Skills（.claude/skills -> skills）
docs/images/            README 用图（简历样例截图）
```

## 简历数据格式

简历是一个 YAML 文件（参考 [`data/resume.zh.yaml`](data/resume.zh.yaml)）。文本字段支持 Typst 标记：
`*加粗*`、`#n[+14.4%]` 高亮量化数字、`#gh("owner/repo#123")` 链接 PR/Issue、`#link("url")[文字]`，
以及 `#stat("reviews_window.prs")` 引用 GitHub 统计数字（来自 `data/github/stats.json`，由
`meta.github_stats` 配置），每次拉取后自动更新。
给任意条目加上 `hidden: true` 即可保留数据但不渲染。转义规则见 [`AGENTS.md`](AGENTS.md)。

## 路线图

见 [`TODO.md`](TODO.md)。下一步：多主题切换（配色、样式等）。

## 许可证

代码和文档采用 [Apache-2.0](LICENSE) 授权。你用本工具生成的简历归你所有。

**例外：个人数据。** `data/`、`output/` 中仓库所有者的个人数据（简历内容、照片、联系方式、
生成的 PDF 等）**不适用** Apache-2.0，保留所有权利，详见 [`PERSONAL_DATA_NOTICE.md`](PERSONAL_DATA_NOTICE.md)。

## Star 历史

[![Star History Chart](https://api.star-history.com/svg?repos=cedar-ai-project/resume-auto-updater&type=Timeline)](https://www.star-history.com/#cedar-ai-project/resume-auto-updater&Timeline)
