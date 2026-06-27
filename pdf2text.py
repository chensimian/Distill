#!/usr/bin/env python3
"""Extract selectable text from a PDF for Distill.

Usage:
  pdf2text.py book.pdf
  pdf2text.py book.pdf --pages 1-20,45

This script reads PDFs that already contain a text layer. Scanned/image-only
PDFs need OCR before Distill can use them reliably.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

try:
    from pypdf import PdfReader
except ImportError:
    sys.exit("pypdf is not installed. Run setup.sh, or install with: python3 -m pip install pypdf")


def parse_pages(spec: str | None, total: int) -> list[int]:
    if not spec:
        return list(range(total))

    pages: set[int] = set()
    for part in spec.split(","):
        part = part.strip()
        if not part:
            continue
        if re.fullmatch(r"\d+", part):
            page = int(part)
            if 1 <= page <= total:
                pages.add(page - 1)
            continue
        match = re.fullmatch(r"(\d+)-(\d+)", part)
        if not match:
            raise ValueError(f"invalid page range: {part}")
        start, end = int(match.group(1)), int(match.group(2))
        if start > end:
            start, end = end, start
        for page in range(max(1, start), min(total, end) + 1):
            pages.add(page - 1)

    return sorted(pages)


def main() -> int:
    parser = argparse.ArgumentParser(description="Extract selectable PDF text for Distill.")
    parser.add_argument("pdf", help="Path to the PDF file")
    parser.add_argument("--pages", help="1-based page list/ranges, for example: 1-20,45")
    parser.add_argument(
        "--min-chars",
        type=int,
        default=500,
        help="Warn and exit with code 2 when extracted text is shorter than this value",
    )
    args = parser.parse_args()

    pdf_path = Path(args.pdf).expanduser()
    if not pdf_path.exists():
        sys.exit(f"PDF not found: {pdf_path}")
    if not pdf_path.is_file():
        sys.exit(f"Not a file: {pdf_path}")

    reader = PdfReader(str(pdf_path))
    page_indexes = parse_pages(args.pages, len(reader.pages))

    chunks: list[str] = []
    for page_index in page_indexes:
        text = reader.pages[page_index].extract_text() or ""
        text = text.strip()
        if text:
            chunks.append(f"[page {page_index + 1}]\n{text}")

    output = "\n\n".join(chunks).strip()
    if output:
        print(output)

    char_count = len(output)
    print(
        f"[distill-pdf pages={len(page_indexes)}/{len(reader.pages)} chars={char_count}]",
        file=sys.stderr,
    )
    if char_count < args.min_chars:
        print(
            "Extracted very little text. This PDF may be scanned/image-only; run OCR first.",
            file=sys.stderr,
        )
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
