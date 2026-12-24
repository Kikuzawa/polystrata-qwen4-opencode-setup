---
name: doc-workflow
description: Use for reading, converting, or generating documents — docx, pdf, xlsx, markdown reports. PDF text extraction, docx read/edit, report generation, docx↔pdf↔md conversion.
---

# Doc Workflow

Toolchain on this machine (all verified):
- pandoc 3.15 — `%LOCALAPPDATA%\Pandoc\pandoc.exe` (may not be in PATH in the current session; use full path)
- Python 3.14 with: PyMuPDF, pdfplumber, python-docx, openpyxl, reportlab, pypdfium2
- Hex CLI for transcripts/dictations

## PDF → text/markdown

Fast bulk extraction (PyMuPDF):
```python
python -c "import fitz; d=fitz.open(r'FILE.pdf'); print('\n'.join(p.get_text() for p in d))"
```
Tables / complex layout (pdfplumber):
```python
python -c "import pdfplumber; [print('\n'.join(t.extract() for t in p.extract_tables())) for p in pdfplumber.open(r'FILE.pdf').pages]"
```
Markdown output: `pymupdf4llm` (`import pymupdf4llm; md = pymupdf4llm.to_markdown(r'FILE.pdf')`).

## DOCX → text/markdown

pandoc first: `& "$env:LOCALAPPDATA\Pandoc\pandoc.exe" FILE.docx -t markdown -o out.md`
Structured edit (keep styles): use `python-docx` (paragraphs, tables, runs).

## Generate reports

- Markdown/HTML: write `.md`, convert with pandoc → `pandoc in.md -o out.docx` or `-t pdf` (pdf needs LaTeX; prefer docx or HTML).
- DOCX generation with styling: python-docx; or write markdown + pandoc.
- XLSX: openpyxl.
- PDF from scratch: reportlab (or docx→pdf via LibreOffice if installed).

## Conventions

- Output deliverables to the session temp dir unless the user names a path.
- For long PDFs, extract text first and summarize before full read; never dump >2000 lines at once.
- CRLF/encoding: always write UTF-8.
