#!/usr/bin/env python3
"""Kindle books (.mobi, .azw, .azw3, .prc) -> a searchable PDF, with standard Python only.

    mobi2pdf.py BOOK.mobi OUT.pdf [TITLE]     make the PDF (through txt2pdf.py, next to this file)
    mobi2pdf.py --title BOOK.mobi             print the book's own title
    mobi2pdf.py --check BOOK.mobi             say whether it can be read

Exit codes: 0 done, 3 locked by its seller (DRM: never unlocked here), 4 a kind of Kindle file this can't read
yet, 1 anything else. SPUD keeps a locked book exactly as it is, on the owner's Private shelf.

How a Kindle file is built: a Palm database (a list of records). Record 0 holds the headers (PalmDOC, MOBI,
EXTH: title and author); the next records hold the book's text, compressed. Newer .azw3 files (KF8) hold the
same kind of records, as HTML.
"""
import html, os, re, struct, subprocess, sys, tempfile

LOCKED, UNSUPPORTED = 3, 4


class NotReadable(Exception):
    def __init__(self, code, msg): super().__init__(msg); self.code = code


def records(data):
    if data[60:68] not in (b"BOOKMOBI", b"TEXtREAd"):
        raise NotReadable(1, "This isn't a Kindle book (no BOOKMOBI or TEXtREAd mark inside).")
    n = struct.unpack(">H", data[76:78])[0]
    offs = [struct.unpack(">I", data[78 + 8 * i:82 + 8 * i])[0] for i in range(n)] + [len(data)]
    return [data[offs[i]:offs[i + 1]] for i in range(n)]


def headers(rec0):
    """What the headers say: compression, encryption, text record count, encoding, title, author, extra-data flags."""
    h = {"compression": struct.unpack(">H", rec0[0:2])[0], "text_records": struct.unpack(">H", rec0[8:10])[0],
         "encryption": struct.unpack(">H", rec0[12:14])[0], "encoding": 1252, "title": "", "author": "",
         "extra_flags": 0, "first_text": 1}
    if rec0[16:20] == b"MOBI":
        mlen = struct.unpack(">I", rec0[20:24])[0]
        h["encoding"] = struct.unpack(">I", rec0[28:32])[0]
        no, nl = struct.unpack(">II", rec0[84:92])
        enc = "utf-8" if h["encoding"] == 65001 else "cp1252"
        h["title"] = rec0[no:no + nl].decode(enc, "replace")
        if mlen >= 0xE4 and len(rec0) >= 16 + 0xE4:
            h["extra_flags"] = struct.unpack(">H", rec0[0xF2:0xF4])[0]
        exth = struct.unpack(">I", rec0[0x80:0x84])[0] if len(rec0) >= 0x84 else 0
        if exth & 0x40:                                    # EXTH: author (100), updated title (503)
            p = 16 + mlen
            if rec0[p:p + 4] == b"EXTH":
                count = struct.unpack(">I", rec0[p + 8:p + 12])[0]; q = p + 12
                for _ in range(count):
                    t, l = struct.unpack(">II", rec0[q:q + 8]); v = rec0[q + 8:q + l]
                    if t == 100 and not h["author"]: h["author"] = v.decode(enc, "replace")
                    if t == 503: h["title"] = v.decode(enc, "replace")
                    q += l
    return h


def trailing_size(rec, flags):
    """Text records can carry extra bytes at their end (index data); they aren't text and must be cut off."""
    def entry(d):
        num = 0
        for b in d[-4:]:
            if b & 0x80: num = 0
            num = (num << 7) | (b & 0x7F)
        return num
    n = 0; f = flags >> 1
    while f:
        if f & 1: n += entry(rec[:len(rec) - n])
        f >>= 1
    if flags & 1: n += (rec[len(rec) - n - 1] & 0x3) + 1
    return n


def palmdoc(data):
    """PalmDOC compression (a small LZ77), the kind most free Kindle books use."""
    out = bytearray(); i = 0; n = len(data)
    while i < n:
        c = data[i]; i += 1
        if 1 <= c <= 8: out += data[i:i + c]; i += c
        elif c < 0x80: out.append(c)
        elif c >= 0xC0: out += b" "; out.append(c ^ 0x80)
        else:
            if i >= n: break
            c = (c << 8) | data[i]; i += 1
            back, length = (c >> 3) & 0x7FF, (c & 7) + 3
            if back == 0 or back > len(out): continue
            for _ in range(length): out.append(out[-back])
    return bytes(out)


def read_book(path):
    data = open(path, "rb").read()
    recs = records(data)
    h = headers(recs[0])
    if h["encryption"]:
        raise NotReadable(LOCKED, "This book is locked by its seller (DRM), so it can't be opened here.")
    comp = h["compression"]
    if comp == 17480:
        raise NotReadable(UNSUPPORTED, "This Kindle book uses a compression SPUD can't read yet (Huffman). "
                                       "Calibre on another computer can turn it into an EPUB, if the book isn't locked.")
    if comp not in (1, 2):
        raise NotReadable(UNSUPPORTED, f"This Kindle book uses a compression SPUD doesn't know (type {comp}).")
    raw = bytearray()
    for r in recs[h["first_text"]:h["first_text"] + h["text_records"]]:
        cut = trailing_size(r, h["extra_flags"]) if h["extra_flags"] else 0
        if cut: r = r[:-cut]
        raw += palmdoc(r) if comp == 2 else r
    enc = "utf-8" if h["encoding"] == 65001 else "cp1252"
    return h, bytes(raw).decode(enc, "replace")


def to_text(markup):
    """The book's HTML -> plain paragraphs (txt2pdf makes the pages; search needs the words)."""
    t = re.sub(r"(?is)<(script|style|head)\b.*?</\1>", " ", markup)
    t = re.sub(r"(?i)<mbp:pagebreak\s*/?>", "\n\n\n", t)
    t = re.sub(r"(?i)<br\s*/?>", "\n", t)
    t = re.sub(r"(?i)</?(p|div|h[1-6]|li|tr|blockquote|section|table|ul|ol)\b[^>]*>", "\n\n", t)
    t = re.sub(r"<[^>]+>", "", t)
    t = html.unescape(t).replace("\xa0", " ")
    t = re.sub(r"[ \t]+", " ", t)
    t = re.sub(r" *\n *", "\n", t)
    t = re.sub(r"\n{3,}", "\n\n", t)
    return t.strip() + "\n"


def main(a):
    if len(a) >= 2 and a[0] in ("--title", "--check"):
        try:
            h, text = read_book(a[1])
        except NotReadable as e:
            if a[0] == "--title":
                try: print(headers(records(open(a[1], "rb").read())[0])["title"])
                except Exception: pass
            else: print(e)
            return e.code
        print(h["title"] if a[0] == "--title" else f"readable: {len(text)} characters of text")
        return 0
    if len(a) < 2:
        print(__doc__); return 1
    src, dst = a[0], a[1]
    try:
        h, markup = read_book(src)
    except NotReadable as e:
        print(e); return e.code
    except Exception as e:
        print(f"Couldn't read it: {type(e).__name__}: {e}"); return 1
    title = a[2] if len(a) > 2 else (h["title"] or os.path.splitext(os.path.basename(src))[0])
    text = to_text(markup)
    if len(text.split()) < 20:
        print("There's almost no text in this book (it may be all pictures)."); return 1
    head = title + (f"\nby {h['author']}" if h["author"] else "") + "\n\n"
    tp = os.path.join(os.path.dirname(os.path.abspath(__file__)), "txt2pdf.py")
    if not os.path.exists(tp):
        print("txt2pdf.py isn't next to mobi2pdf.py. Tools > Install an update puts it there."); return 1
    with tempfile.NamedTemporaryFile("w", suffix=".txt", delete=False, encoding="utf-8") as f:
        f.write(head + text); tmp = f.name
    try:
        r = subprocess.run([sys.executable, tp, tmp, dst, title], capture_output=True, text=True)
    finally:
        os.remove(tmp)
    if r.returncode != 0 or not os.path.exists(dst):
        print("Couldn't make the PDF: " + (r.stdout + r.stderr).strip()[-300:]); return 1
    print(f"Made a PDF from the Kindle book: {len(text.split())} words.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
