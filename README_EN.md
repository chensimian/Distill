[中文](./README.md)

# Distill

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Shell](https://img.shields.io/badge/shell-bash-green.svg)
![Python](https://img.shields.io/badge/python-3.10%2B-blue.svg)
![Agent Workflow](https://img.shields.io/badge/agent-workflow-8A63D2.svg)

**To distill wisdom from extensive reading.**

Distill is a runtime-agnostic agent workflow for turning videos, podcasts, PDF books, PDF documents, other text-extractable documents, transcripts, or articles into **readable Chinese essays written into an Obsidian vault**. It does not produce loose bullet summaries; it distills useful ideas from broad reading while keeping source, stance, facts, and speculation explicit.

It is not tied to Claude Code, Codex, or any single agent runtime. If your agent can read `SKILL.md` and run the shell / Python scripts in this repository, it can use this workflow.

## What It Solves

When you find a video, book, PDF, document, or long article worth saving, tell your agent:

```text
Use distill on this link: https://www.bilibili.com/video/BVxxxx
```

You can also say:

```text
Use distill to process this PDF book.
Use distill on this document: /path/to/document.docx
Turn this text into an essay with distill: <pasted text>
```

Distill chooses the right path for the source: captions, audio transcription, PDF extraction, or document text extraction, then writes a coherent essay into an Obsidian vault.

## Features

- **Readable essays, not bullet dumps**: output reads like an edited article, not `1. The author thinks...`.
- **Multiple input sources**: video / podcast links, captions, transcripts, articles, PDF books, PDF documents, and other text-extractable documents.
- **PDF book support**: includes `pdf2text.py` for extracting text from PDFs that contain a selectable text layer. Scanned PDFs need OCR first.
- **Document support**: supports extraction paths for TXT, Markdown, HTML, Word, EPUB, and similar formats; if extraction is incomplete, get the full text before writing.
- **Three-tier video retrieval**:
  1. Downloadable captions are fetched directly with `yt-dlp`.
  2. If captions are unavailable but audio is available, local transcription uses `faster-whisper`.
  3. For locked YouTube audio, a `bgutil` PO-token provider is started when needed.
- **Platform-aware audio fallback**: YouTube gets YouTube-specific extractor options; Bilibili and other platforms use the generic `yt-dlp` audio path.
- **Recoverable runs**: when captions are unavailable, fall back to audio transcription; if a larger transcription model download stalls, use the small transcript and disclose the limitation.
- **Write to Obsidian**: every final essay must be written into an Obsidian vault with frontmatter and a stable folder convention; do not use the repository, a temporary folder, a random local directory, or `distill-output/` as a fallback.

## Install

### Generic Install

```bash
git clone <your-distill-repo-url> ~/.local/share/distill
bash ~/.local/share/distill/setup.sh
```

Then point your agent at:

```text
~/.local/share/distill/SKILL.md
```

### Optional: Claude Code Skills Directory

```bash
mkdir -p ~/.claude/skills
git clone <your-distill-repo-url> ~/.claude/skills/distill
bash ~/.claude/skills/distill/setup.sh
```

### Optional: Codex Skills Directory

```bash
mkdir -p ~/.codex/skills
git clone <your-distill-repo-url> ~/.codex/skills/distill
bash ~/.codex/skills/distill/setup.sh
```

Requirements: Python 3.10+, Node.js, and deno. `setup.sh` creates an isolated venv and installs `yt-dlp`, `faster-whisper`, `pypdf`, and the components needed for locked YouTube audio. Caption and audio downloads can use your browser session, so it helps to be logged into YouTube / Bilibili in Chrome.

## Usage

### Video or Podcast

```text
Use distill on this video: https://www.youtube.com/watch?v=xxxx
```

### PDF Book / PDF Document

```text
Use distill on this PDF: /path/to/book.pdf
```

If the PDF is scanned or image-only, run OCR first and give the OCR text to Distill.

### Other Documents

```text
Use distill on this document: /path/to/document.docx
Use distill on this Markdown note: /path/to/note.md
```

TXT and Markdown can be read directly; HTML should be reduced to body text; Word, EPUB, and similar formats should be extracted with reliable parsers in reading order. If only a table of contents, headings, or a few fragments can be extracted, ask for copyable text, OCR output, or an alternate file instead of writing from the filename.

## Output

Default output folder inside an Obsidian vault:

```text
<your-vault>/20-knowledge/distill/
```

If Distill cannot infer the Obsidian vault or output folder, it should ask the user first. It must not fall back to the current repository, a temporary folder, a random local directory, or `distill-output/`, unless that directory is the user's specified Obsidian vault folder.

Captions, audio, and transcripts may live in temporary folders as intermediate processing files. The final essay must be written into an Obsidian vault, then read back to confirm frontmatter and body completeness.

Filename convention:

- Known individual author: `Author——Concise Chinese title.md`
- Institution or channel only: `Institution——Concise Chinese title.md`
- Unknown author: `Concise Chinese title.md`

The article template is defined in `SKILL.md` and includes source, author, URL, captured date, input type, body, and a final reliability note.

## Layout

| File | Purpose |
|------|---------|
| `SKILL.md` | Main agent instruction file: source handling, workflow, and essay template |
| `fetch-transcript.sh` | Fetch video captions and metadata with `yt-dlp` |
| `vtt2text.py` | Clean `.vtt` captions into plain text |
| `fetch-audio.sh` | Platform-aware audio download |
| `transcribe.py` | Transcribe audio with `faster-whisper` |
| `pdf2text.py` | Extract selectable PDF text into plain text |
| `resolve-output-dir.sh` | Locate and validate the final output folder inside an Obsidian vault |
| `setup.sh` | One-shot dependency installer |

## Limits

- Every final essay must be written into an Obsidian vault.
- Scanned PDFs need OCR first; `pdf2text.py` only handles selectable text layers.
- If document text extraction is incomplete, get better source text before writing.
- Do not mix multiple sources into one essay; one source produces one output file.
- Uncertain information must be labeled as author judgment, reader inference, or fact to verify.

## Credits

- [yt-dlp](https://github.com/yt-dlp/yt-dlp)
- [faster-whisper](https://github.com/SYSTRAN/faster-whisper)
- [bgutil-ytdlp-pot-provider](https://github.com/Brainicism/bgutil-ytdlp-pot-provider)
- [pypdf](https://github.com/py-pdf/pypdf)

## License

MIT
