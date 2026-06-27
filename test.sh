#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "== old-name scan =="
old_terms=(
  "ta""shan""zhi""shi"
  "ta""shan"
  "flori""legium"
  "Flori""legium"
  "他山""之石"
  "anne""heartrecord"
  "Anne""heartrecord"
  "$HOME/.local/share/""ta""shan""zhi""shi"
  ".claude/skills/""ta""shan""zhi""shi"
  ".codex/skills/""ta""shan""zhi""shi"
  "sto""nes from other ""hills"
  "other people's ""insights"
)
for term in "${old_terms[@]}"; do
  if rg -n -F "$term" -S -g '!test.sh' .; then
    echo "Legacy naming still exists: $term" >&2
    exit 1
  fi
done

echo "== skill contract =="
python3 - <<'PY'
from pathlib import Path

skill = Path("SKILL.md").read_text(encoding="utf-8")
readme = Path("README.md").read_text(encoding="utf-8")
readme_en = Path("README_EN.md").read_text(encoding="utf-8")
fetch_transcript = Path("fetch-transcript.sh").read_text(encoding="utf-8")

assert "name: distill" in skill
assert "# Distill" in skill
assert "To distill wisdom from extensive reading." in skill
assert "To distill wisdom from extensive reading." in readme
assert "To distill wisdom from extensive reading." in readme_en
assert "<your-vault>/20-knowledge/distill" in skill
assert "输出永远写入 Obsidian vault" in skill
assert "输出目录选择规则" in skill
assert "先定位 Obsidian vault" in skill
assert "resolve-output-dir.sh" in skill
assert "不要写到当前仓库、临时目录、普通本地文件夹或 `distill-output/` 作为兜底" in skill
assert "不要直接要求用户粘贴文字稿" in skill
assert "读回文件确认 frontmatter" in skill
assert "tags: [distill, <领域标签>]" in skill
assert "type: distill" in skill

assert "输出到 Obsidian" in readme
assert "所有最终文章都必须写入 Obsidian vault" in readme
assert "无字幕时自动转音频兜底" in readme
assert "resolve-output-dir.sh" in readme

assert "pdf2text.py" in skill
assert "扫描版 PDF 需要先 OCR" in skill
assert "整理这个文档" in skill
assert "Word、Markdown、TXT、HTML" in skill
assert "input_type: <video|podcast|pdf|document|article|transcript>" in skill
assert "Write to Obsidian" in readme_en
assert "Every final essay must be written into an Obsidian vault." in readme_en
assert "Recoverable runs" in readme_en

assert "VENV_YTDLP" in fetch_transcript
assert "继续使用 fetch-audio.sh + transcribe.py" in fetch_transcript

for removed in [Path("we" + "read.py"), Path("verify-" + "we" + "read.sh")]:
    assert not removed.exists(), f"removed file still exists: {removed}"

for path in Path(".").rglob("*"):
    if path.is_dir():
        continue
    if path.name == "test.sh" or "__pycache__" in path.parts:
        continue
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        continue
    removed_terms = [
        "微信" + "读书",
        "We" + "Chat Reading",
        "we" + "read",
        "WERE" + "AD",
        "wrk" + "-",
        "Agent " + "Gateway",
        "i." + "we" + "read" + ".qq.com",
        "we" + "read" + ".qq.com",
    ]
    for term in removed_terms:
        assert term not in text, f"{term!r} still appears in {path}"
PY

echo "== shell syntax =="
bash -n fetch-transcript.sh fetch-audio.sh resolve-output-dir.sh setup.sh

echo "== output dir resolver =="
resolver_tmp="$(mktemp -d -t distill-resolver-XXXXXX)"
mkdir -p "$resolver_tmp/Vault/.obsidian"
expected="$(cd "$resolver_tmp/Vault" && pwd -P)/20-knowledge/distill"
actual="$(DISTILL_OUTPUT_DIR="$resolver_tmp/Vault/20-knowledge/distill" bash resolve-output-dir.sh)"
if [ "$actual" != "$expected" ]; then
  echo "unexpected resolved output dir: $actual" >&2
  exit 1
fi
explicit="$(bash resolve-output-dir.sh "$resolver_tmp/Vault/custom/distill")"
expected_explicit="$(cd "$resolver_tmp/Vault" && pwd -P)/custom/distill"
if [ "$explicit" != "$expected_explicit" ]; then
  echo "unexpected explicit output dir: $explicit" >&2
  exit 1
fi
if DISTILL_OUTPUT_DIR="$resolver_tmp/not-a-vault/out" bash resolve-output-dir.sh >/dev/null 2>&1; then
  echo "resolver accepted a non-vault output dir" >&2
  exit 1
fi
mkdir -p "$resolver_tmp/home/Desktop/VaultA/.obsidian" "$resolver_tmp/home/Documents/VaultB/.obsidian"
if HOME="$resolver_tmp/home" bash resolve-output-dir.sh >/dev/null 2>"$resolver_tmp/multi.err"; then
  echo "resolver should ask when multiple vaults exist" >&2
  exit 1
fi
if ! rg -q "找到多个 Obsidian vault" "$resolver_tmp/multi.err"; then
  echo "resolver did not report multiple vaults" >&2
  exit 1
fi
rm -rf "$resolver_tmp"

echo "== python syntax =="
python3 - <<'PY'
import ast
from pathlib import Path

for filename in ["transcribe.py", "vtt2text.py", "pdf2text.py"]:
    ast.parse(Path(filename).read_text(encoding="utf-8"), filename=filename)
PY

echo "== vtt cleaning =="
tmpdir="$(mktemp -d -t distill-test-XXXXXX)"
trap 'rm -rf "$tmpdir"' EXIT
cat > "$tmpdir/sample.vtt" <<'VTT'
WEBVTT

00:00:00.000 --> 00:00:01.000
这 是 一 段

00:00:01.000 --> 00:00:02.000
这 是 一 段文字

00:00:02.000 --> 00:00:03.000
<c>第二句 &amp; 重点</c>
VTT

python3 vtt2text.py "$tmpdir/sample.vtt" > "$tmpdir/out.txt"
python3 - "$tmpdir/out.txt" <<'PY'
from pathlib import Path
import sys

actual = Path(sys.argv[1]).read_text(encoding="utf-8")
expected = "这 是 一 段文字\n第二句 & 重点\n"
if actual != expected:
    raise SystemExit(f"unexpected vtt output:\n{actual!r}")
PY

echo "== pdf helper logic =="
python3 - <<'PY'
import importlib.util
import sys
import types

sys.modules["pypdf"] = types.SimpleNamespace(PdfReader=object)
spec = importlib.util.spec_from_file_location("pdf2text_test", "pdf2text.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)

assert mod.parse_pages(None, 3) == [0, 1, 2]
assert mod.parse_pages("1,3", 5) == [0, 2]
assert mod.parse_pages("2-4,4", 5) == [1, 2, 3]
assert mod.parse_pages("4-2", 5) == [1, 2, 3]
try:
    mod.parse_pages("abc", 5)
except ValueError:
    pass
else:
    raise AssertionError("invalid range should raise ValueError")
PY

echo "All tests passed."
