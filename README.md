[English](./README_EN.md)

# Distill

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Shell](https://img.shields.io/badge/shell-bash-green.svg)
![Python](https://img.shields.io/badge/python-3.10%2B-blue.svg)
![Agent Workflow](https://img.shields.io/badge/agent-workflow-8A63D2.svg)

**To distill wisdom from extensive reading.**

Distill 是一个运行时无关的 agent workflow，用来把视频、播客、PDF 书籍、PDF 文档、其他可提取文本的文档、文字稿或文章，整理成一篇**可直接阅读、输出到 Obsidian vault 的中文文章**。它的目标不是生成零散摘要，而是从广博的阅读中提炼智慧，并把来源、立场、事实与推测交代清楚。

它不绑定 Claude Code、Codex 或任何单一 agent。只要你的 agent 能读取 `SKILL.md`，并能调用本仓库的 shell / Python 脚本，就可以使用这套流程。

## 它解决什么

你看到一个值得保存的视频、书籍、PDF 或长文，只需要对 agent 说：

```text
用 distill 处理这个链接：https://www.bilibili.com/video/BVxxxx
```

也可以说：

```text
用 distill 整理这本 PDF。
用 distill 整理这个文档：/path/to/document.docx
把这段内容沉淀成文章：<粘贴文本>
```

Distill 会根据来源选择合适路径：抓字幕、转写音频、抽取 PDF 或文档文本，最后写成一篇结构完整、来源清楚、写入 Obsidian vault 的文章。

## 特点

- **可读文章，不是清单摘要**：产出像一篇编辑过的短文，不是 `1. 作者认为...` 的条目堆叠。
- **多来源输入**：支持视频/播客链接、字幕、文字稿、文章、PDF 书籍、PDF 文档和其他可提取文本的文档。
- **PDF 书籍处理**：内置 `pdf2text.py`，可把可复制文本的 PDF 提取为纯文本；扫描版或图片型 PDF 需要先 OCR。
- **文档处理**：支持 TXT、Markdown、HTML、Word、EPUB 等文档的文本提取路径；提取不完整时应先补齐正文再写。
- **视频三级取文**：
  1. 有可下载字幕时，用 `yt-dlp` 直接抓取。
  2. 没字幕但能拿到音频时，用本地 `faster-whisper` 转写。
  3. YouTube 反爬锁死时，按需启动 `bgutil` PO-token provider 后再下载音频。
- **平台感知音频兜底**：YouTube 才启用 YouTube 专用参数；B 站等其他平台走通用 `yt-dlp` 音频下载。
- **运行过程可恢复**：无字幕时自动转音频兜底；高阶转写模型下载过慢时，回退 small 转写稿并在文末标注限制。
- **输出到 Obsidian**：所有最终文章都必须写入 Obsidian vault，并带 frontmatter，方便检索和归档；不得写到当前仓库、临时目录、普通本地文件夹或 `distill-output/` 作为兜底。

## 安装

### 通用安装

```bash
git clone <your-distill-repo-url> ~/.local/share/distill
bash ~/.local/share/distill/setup.sh
```

然后让 agent 读取：

```text
~/.local/share/distill/SKILL.md
```

### 可选：放入 Claude Code skills 目录

```bash
mkdir -p ~/.claude/skills
git clone <your-distill-repo-url> ~/.claude/skills/distill
bash ~/.claude/skills/distill/setup.sh
```

### 可选：放入 Codex skills 目录

```bash
mkdir -p ~/.codex/skills
git clone <your-distill-repo-url> ~/.codex/skills/distill
bash ~/.codex/skills/distill/setup.sh
```

依赖：Python 3.10+、Node.js、deno。`setup.sh` 会创建独立 venv，并安装 `yt-dlp`、`faster-whisper`、`pypdf` 和 YouTube 解锁所需组件。视频字幕和音频下载可以读取浏览器登录态，建议在 Chrome 里登录过 YouTube / B 站。

## 用法

### 视频或播客

```text
用 distill 处理这个视频：https://www.youtube.com/watch?v=xxxx
```

### PDF 书籍 / PDF 文档

```text
用 distill 整理这个 PDF：/path/to/book.pdf
```

如果 PDF 是扫描版或图片版，先进行 OCR，再把 OCR 文本交给 Distill。

### 其他文档

```text
用 distill 整理这个文档：/path/to/document.docx
用 distill 整理这个 Markdown：/path/to/note.md
```

TXT 和 Markdown 可以直接读取；HTML 应提取正文；Word、EPUB 等格式应使用可靠解析工具按正文顺序提取。若只能拿到目录、标题或少量片段，应要求提供可复制文本、OCR 结果或替代文件，不要凭文件名写作。

## 输出

默认输出目录必须位于 Obsidian vault 中：

```text
<your-vault>/20-knowledge/distill/
```

如果无法推断 Obsidian vault 或输出目录，Distill 应先询问用户；不要把文章写到当前仓库、临时目录、普通本地文件夹或 `distill-output/` 作为兜底，除非该目录就是用户指定的 Obsidian vault 目录。

字幕、音频和转写稿可以放在临时目录作为处理中间文件；最终文章必须写入 Obsidian vault，并在写完后读回确认 frontmatter 和正文完整。

文件名规则：

- 已知具体作者时：`作者名——简洁中文标题.md`
- 只知道机构或频道时：`机构或频道名——简洁中文标题.md`
- 作者未知时：`简洁中文标题.md`

文章结构由 `SKILL.md` 定义，包含来源、作者、链接、捕获日期、输入类型、正文和「可信与存疑」。

## 目录结构

| 文件 | 作用 |
|------|------|
| `SKILL.md` | agent 指令主文件，定义输入来源、处理流程和文章模板 |
| `fetch-transcript.sh` | 用 `yt-dlp` 抓视频字幕和元数据 |
| `vtt2text.py` | 把 `.vtt` 字幕清洗成纯文本 |
| `fetch-audio.sh` | 平台感知音频下载 |
| `transcribe.py` | 用 `faster-whisper` 把音频转成文字 |
| `pdf2text.py` | 把可复制文本的 PDF 提取成纯文本 |
| `resolve-output-dir.sh` | 定位并验证 Obsidian vault 内的最终输出目录 |
| `setup.sh` | 一次性安装依赖 |

## 限制

- 所有最终文章都必须写入 Obsidian vault。
- PDF 扫描件需要先 OCR；`pdf2text.py` 只处理可复制文本层。
- 文档正文提取不完整时，应先补齐材料再写。
- 不要把多个来源混成一篇文章；一个来源对应一篇输出。
- 不确定的信息必须标注为作者判断、读者推测或待核实事实。

## 致谢

- [yt-dlp](https://github.com/yt-dlp/yt-dlp)
- [faster-whisper](https://github.com/SYSTRAN/faster-whisper)
- [bgutil-ytdlp-pot-provider](https://github.com/Brainicism/bgutil-ytdlp-pot-provider)
- [pypdf](https://github.com/py-pdf/pypdf)

## License

MIT
