---
name: distill
description: Use when 用户给出 YouTube/B站/播客链接、视频文字稿、文章、PDF 书籍、PDF 文档、Word/Markdown/TXT/HTML 等文档，并要求整理成中文文章；目标是把长内容蒸馏成输出到 Obsidian vault 的可读文章。触发词：用 distill、蒸馏这本书、整理这个视频、整理这个 PDF、整理这个文档、把这段内容沉淀成文章。
---

# Distill

## Overview

Distill means: **To distill wisdom from extensive reading.**

把视频、播客、PDF 书籍、PDF 文档、其他文档、文字稿或长文章，整理成一篇**可以直接阅读、输出到 Obsidian vault 的中文文章**。输出不是 bullet 摘要，也不是逐条「作者认为……」的清单，而是一篇经过编辑的文章。

默认输出目录必须位于 Obsidian vault 中：

```text
<your-vault>/20-knowledge/distill
```

输出目录选择规则：

1. 用户明确指定的 Obsidian 目录。
2. 当前环境变量 `DISTILL_OUTPUT_DIR`，但只在它指向 Obsidian vault 内目录时使用。
3. 用户已有 Obsidian vault 中的 `20-knowledge/distill`。
4. 若无法推断 Obsidian vault 或输出目录，先询问用户；不要写到当前仓库、临时目录、普通本地文件夹或 `distill-output/` 作为兜底，除非该目录就是用户指定的 Obsidian vault 目录。

先定位 Obsidian vault，再写最终文章。判断一个目录是否是 vault：它本身或上级目录中应有 `.obsidian`。用户未指定时，先检查 `DISTILL_OUTPUT_DIR`，再在常见位置查找 `.obsidian`，例如：

```bash
for base in "$HOME/Desktop" "$HOME/Documents" "$HOME/Library/Mobile Documents" "$HOME/Library/CloudStorage"; do
  [ -d "$base" ] && find "$base" -maxdepth 6 -type d -name .obsidian 2>/dev/null
done
```

若找到多个 vault，先询问用户选择；若只找到一个，默认写到该 vault 的 `20-knowledge/distill`。最终文章只能写入 Obsidian vault；字幕、音频和转写稿可以作为处理中间文件放在临时目录，但不能把临时目录当作最终输出位置。

也可以直接用脚本解析输出目录：

```bash
SKILL_DIR="<包含 SKILL.md 的 distill 目录>"
OUTPUT_DIR="$(bash "$SKILL_DIR/resolve-output-dir.sh")"
OUTPUT_DIR="$(bash "$SKILL_DIR/resolve-output-dir.sh" "<用户指定的 Obsidian 输出目录>")"
```

脚本若提示未找到 vault 或找到多个 vault，停止写作并请用户指定 vault 内目录。

核心原则：

- 输出永远使用中文。
- 输出永远写入 Obsidian vault，而不是写到当前项目目录、临时目录或随意的本地文件夹。
- 产出给读者看的文章，不是摘要清单。
- 忠实于来源，不替作者补论据，不把推测写成事实。
- 标注来源立场、商业动机、带货成分、数据口径和明显缺口。
- 不套用户个人文风，不把文章伪装成用户原创观点。
- 不大段复刻书籍、文档或文章原文；短引可以有，但必须克制。

## 何时用 / 不用

用：

- 用户给 YouTube、B 站、播客或其他音视频链接，希望整理成文章。
- 用户粘贴字幕、文字稿、文章或阅读笔记，希望蒸馏。
- 用户给 PDF 书籍或 PDF 文档，希望整理成文章。
- 用户给 Word、Markdown、TXT、HTML 或其他可提取文本的文档，希望整理成文章。

不用：

- 用户要写自己署名的推文、演讲稿、商业文案或观点文章。
- 用户要多来源综合研究报告。Distill 默认「一个来源一篇文章」；多来源任务应先拆分，再另行综合。

## 输入来源

1. **视频 / 播客链接**：用 `yt-dlp` 抓元数据和字幕；没有字幕时下载音频并本地转写。
2. **PDF 书籍 / PDF 文档**：用 `pdf2text.py` 提取可复制文本层；扫描版 PDF 需要先 OCR。
3. **其他文档**：优先使用格式对应的可靠文本提取方式；提取失败时请用户提供可复制文本、OCR 结果或换成 PDF/TXT/Markdown。
4. **粘贴文本 / 字幕 / 文章**：直接进入蒸馏写作流程。

## 流程

### 1. 判断来源并拿到原文

#### 视频 / 播客

运行本目录脚本：

```bash
SKILL_DIR="<包含 SKILL.md 的 distill 目录>"
bash "$SKILL_DIR/fetch-transcript.sh" "<链接>"          # 默认读 Chrome 登录态
bash "$SKILL_DIR/fetch-transcript.sh" "<链接>" safari   # 可换浏览器：safari/brave/edge/firefox
```

`fetch-transcript.sh` 会优先使用 `~/.local/share/distill/venv/bin/yt-dlp` 或该 venv 的 Python 模块；不需要手动把 venv 加进 `PATH`。如果网络、浏览器 cookies 或平台访问因沙盒失败，应按当前环境规则请求必要权限后重试。

成功后会打印一个临时目录，里面有：

```text
meta.txt       # 标题 ||| 作者 ||| 上传日期 ||| 链接 ||| 时长
sub.*.vtt      # 字幕文件，优先中文，其次英文
```

把字幕清洗成纯文本：

```bash
python3 "$SKILL_DIR/vtt2text.py" "<那个目录>"/sub.*.vtt > /tmp/distill-transcript.txt
```

然后读取 `meta.txt` 和 `/tmp/distill-transcript.txt`。

如果抓不到字幕，走音频兜底；不要直接要求用户粘贴文字稿，只有音频下载或转写也失败时才请用户补充文字稿：

```bash
SKILL_DIR="<包含 SKILL.md 的 distill 目录>"
AUDIO=$(bash "$SKILL_DIR/fetch-audio.sh" "<链接>" chrome)
~/.local/share/distill/venv/bin/python \
  "$SKILL_DIR/transcribe.py" "$AUDIO" small zh > /tmp/distill-transcript.txt
```

转写模型策略：

- 默认先用 `small`，速度快，足够处理多数短视频。
- 涉及投资、医疗、法律、技术细节或大量专有名词时，必须人工校正明显错词和数字；不确定的价格、百分比、日期和仓位细节在文章里标注需要回看原视频核对。
- 只有在材料重要、small 质量明显不足，且模型已缓存或用户接受额外下载时间时，才升级 `medium` / `large-v3`。如果高阶模型下载或初始化长时间无进展，不要卡住任务；回退 small 转写稿并在「可信与存疑」说明限制。

注意：视频结尾常有重复的「精彩片段」或推广口播，写作时应识别并处理，不能机械收录。

#### PDF 书籍 / PDF 文档

用户给 PDF 文件路径时，先提取文本：

```bash
SKILL_DIR="<包含 SKILL.md 的 distill 目录>"
~/.local/share/distill/venv/bin/python "$SKILL_DIR/pdf2text.py" "<PDF路径>" > /tmp/distill-document.txt
```

然后读取 `/tmp/distill-document.txt`。

如果脚本提示文本过少，通常是扫描版或图片型 PDF。此时要求用户先 OCR，或提供可复制文本版，不要凭文件名写作。

#### 其他文档

按文件类型提取文本，优先选择结构化解析或成熟工具，而不是凭文件名猜内容：

- `.txt` / `.md`：直接读取文本。
- `.html` / `.htm`：提取正文文本，去掉导航、脚注、广告和重复元素。
- `.docx`：优先用 Word 文档解析工具提取正文；没有工具时可读取 OOXML 中的正文文本，但要注意脚注、表格、批注和标题层级。
- `.epub`：按目录顺序提取章节正文；不要把目录、版权页或广告页当作主体内容。

如果文档无法可靠提取正文，停止写作并请用户提供可复制文本、OCR 结果或替代文件。不要根据文件名、目录或少量片段写成完整文章。

#### 粘贴文本 / 字幕 / 文章

直接使用用户提供的文本。若文本很长，先按章节或自然段落分块阅读，再写作。不要因为篇幅长就只读开头和结尾。

### 2. 蒸馏成文章

写作要求：

- 清理自动字幕、OCR 或粘贴文本中的明显错误：逐字空格、断句错位、重复段、错别字、专有名词误识别。
- 保持来源观点的边界：作者观点归作者，事实归事实，推测要标出来。
- 用自然小标题组织文章；小标题服务阅读，不要写成「第一点/第二点」。
- attribution 自然融入正文，例如「作者把问题拆成两层」「她的观察是」「这份文档真正有价值的地方在于」。
- 可以摘 1 到 5 句短原话，但不要让全文变成摘抄。
- 对书籍/PDF/文档，只写提炼和评论，不输出可替代原文的大段内容。
- 结尾必须有「可信与存疑」，说明哪些可核实、哪些是作者判断、哪些受材料限制。

### 3. 写文件

写到 Obsidian 输出目录：

```text
<output-dir>/<作者名——简洁中文标题>.md
```

优先使用 `resolve-output-dir.sh` 得到 `<output-dir>`，不要手写到当前仓库或临时目录。

文件名规则：

- 如果已经确定来源是具体个人（作者、主讲人、频道主），文件名用：`作者名——简洁中文标题.md`。
- 如果只确定机构、出版社、节目或频道，用：`机构或频道名——简洁中文标题.md`。
- 如果作者未知，用：`简洁中文标题.md`。
- 文件名不能包含斜杠、冒号等不适合文件系统的字符。
- `captured` 用当天日期，格式 `YYYY-MM-DD`。

写完后必须读回文件确认 frontmatter、标题、正文和「可信与存疑」都存在；如果写入被中断、文件为空或目标不在 Obsidian vault，修正后重新写入。

## 文档结构

```markdown
---
tags: [distill, <领域标签>]
source: <平台或来源类型> · <作者/频道/书名/文档名>
author: <作者，未知写"未注明">
url: <原始链接；没有则留空或写本地文件名>
captured: <YYYY-MM-DD>
input_type: <video|podcast|pdf|document|article|transcript>
type: distill
---

# <文章式标题>

> 来源与立场：一句话说明材料来自哪里、作者是谁、是否存在商业立场/平台限制/材料缺口。

<开头一两段，把读者带进问题。>

## <小标题>

<流畅文章正文，自然融入来源 attribution，事实与推测分清。>

## <小标题>

...

---
**可信与存疑**：说明哪些内容可回到原始来源核对，哪些是作者判断，哪些受字幕/OCR/PDF 或文档文本提取质量限制。
```

## 写完后报告

用一两句话报告：

- 文件写到了哪个 Obsidian vault 路径。
- 输入来源是什么：视频字幕、音频转写、PDF、文档或粘贴文本。
- 是否存在材料限制：没抓到字幕、PDF 扫描件、OCR 质量差、文档正文提取不完整等。

不要同步到社交平台或个人网站，除非用户明确要求。

## 常见错误

| 错误 | 纠正 |
|------|------|
| 写成 bullet 摘要 | 写成可直接阅读的文章 |
| 用「作者认为」机械开头 | 把 attribution 自然融入叙述 |
| 把推测当事实 | 明确写成作者判断或待核实 |
| 输出到当前项目目录、临时目录或普通本地文件夹 | 写入 Obsidian vault；找不到 vault 就先询问用户 |
| PDF 扫描版提不出文本还继续写 | 要求 OCR 或可复制文本 |
| 文档只能提取目录或少量片段还继续写 | 要求完整文本或替代文件 |
| 大段复制书籍或文档原文 | 只短引关键句，重点写提炼 |
| 一篇混多个来源 | 一个来源一篇，必要时拆分 |

## 音频兜底说明

`fetch-transcript.sh` 抓不到字幕时，才走 `fetch-audio.sh`。B 站无字幕视频通常直接下载音频转写；YouTube 锁死音频时会按需启动 `bgutil` PO-token provider。

small 模型对中英混杂专有名词可能出错；如果材料重要或识别质量差，且高阶模型已缓存或用户接受额外下载时间，再换 `medium` 或 `large-v3` 重转。
