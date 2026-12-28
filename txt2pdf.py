#!/usr/bin/env python3
"""txt2pdf.py — turn a Project Gutenberg .txt into a plain, searchable PDF. Standard library only.

    python3 txt2pdf.py book.txt "Book Title.pdf" "Book Title"

Strips the Gutenberg licence header/footer, wraps to 84 columns, Courier 10 pt on letter paper.
The text stays real text, so pdftotext (SPUD's index) and any PDF reader can search it.
"""
import re, sys, textwrap, unicodedata, zlib

COLS, LINES = 84, 60
FIX = {"‘": "'", "’": "'", "“": '"', "”": '"', "—": "--", "–": "-",
       "…": "...", " ": " ", "⁄": "/", "﻿": ""}


def clean(text):
    text = text.replace("\r\n", "\n")
    a = re.search(r"\*\*\* ?START OF (THE|THIS) PROJECT GUTENBERG.*?\*\*\*", text)
    b = re.search(r"\*\*\* ?END OF (THE|THIS) PROJECT GUTENBERG", text)
    if a: text = text[a.end():b.start() if b and b.start() > a.end() else None]
    out = []
    for ch in text:
        ch = FIX.get(ch, ch)
        try: ch.encode("cp1252"); out.append(ch)          # ½ ¼ ¾ ° é stay as they are
        except UnicodeEncodeError:
            base = unicodedata.normalize("NFKD", ch).encode("ascii", "ignore").decode()
            out.append(base or "?")
    return "".join(out).strip()


def pages(text):
    lines = []
    for para in text.split("\n"):
        para = para.rstrip().expandtabs(4)
        if not para: lines.append(""); continue
        lead = len(para) - len(para.lstrip())
        lines += textwrap.wrap(para, COLS, subsequent_indent=" " * min(lead, 8),
                               break_long_words=True, replace_whitespace=False) or [""]
    return [lines[i:i + LINES] for i in range(0, len(lines), LINES)] or [[""]]


def esc(s):
    return s.encode("cp1252", "replace").replace(b"\\", b"\\\\").replace(b"(", b"\\(").replace(b")", b"\\)")


def write_pdf(path, title, pgs):
    objs = {1: b"<< /Type /Catalog /Pages 2 0 R >>",
            3: b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>"}
    kids, n = [], 4
    for lines in pgs:
        body = b"BT /F1 10 Tf 12 TL 54 744 Td " + b" ".join(b"(" + esc(l) + b") Tj T*" for l in lines) + b" ET"
        data = zlib.compress(body, 9)
        objs[n] = b"<< /Length %d /Filter /FlateDecode >>\nstream\n" % len(data) + data + b"\nendstream"
        objs[n + 1] = (b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
                       b"/Resources << /Font << /F1 3 0 R >> >> /Contents %d 0 R >>" % n)
        kids.append(n + 1); n += 2
    objs[2] = b"<< /Type /Pages /Kids [" + b" ".join(b"%d 0 R" % k for k in kids) + b"] /Count %d >>" % len(kids)
    objs[n] = b"<< /Title (" + esc(title) + b") /Producer (SPUD txt2pdf) >>"
    out, offs = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n"), {}
    for i in range(1, n + 1):
        offs[i] = len(out); out += b"%d 0 obj\n" % i + objs[i] + b"\nendobj\n"
    x = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (n + 1)
    out += b"".join(b"%010d 00000 n \n" % offs[i] for i in range(1, n + 1))
    out += b"trailer\n<< /Size %d /Root 1 0 R /Info %d 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (n + 1, n, x)
    open(path, "wb").write(out)
    return len(kids)


if __name__ == "__main__":
    if len(sys.argv) < 3: sys.exit(__doc__)
    src, dst = sys.argv[1], sys.argv[2]
    title = sys.argv[3] if len(sys.argv) > 3 else dst.rsplit("/", 1)[-1][:-4]
    n = write_pdf(dst, title, pages(clean(open(src, encoding="utf-8", errors="replace").read())))
    print(f"{n} pages -> {dst}")
