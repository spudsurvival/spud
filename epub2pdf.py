#!/usr/bin/env python3
"""epub2pdf.py - turn EPUB e-books into searchable PDFs WITH their pictures, for SPUD's shelves. Standard library only.

    python3 epub2pdf.py book.epub                      -> book.pdf next to it, named after the book's title
    python3 epub2pdf.py book.epub "Field Dressing.pdf" -> that name
    python3 epub2pdf.py ~/Downloads                     -> every .epub in that folder
    python3 epub2pdf.py book.epub --text-only           -> leave the pictures out (smaller file)

Text keeps its order and stays searchable; JPEG and most PNG pictures are placed where they appear in the book.
SPUD's own reader shows the text (a [Picture] line marks each image); press O there, or open the book on a
phone over SpudNet, to see the pictures. Needs txt2pdf.py in the same folder.
"""
import os, posixpath, re, struct, sys, textwrap, urllib.parse, zipfile, zlib
from html.parser import HTMLParser

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import txt2pdf  # noqa: E402

BLOCK = {"p", "div", "br", "li", "tr", "h1", "h2", "h3", "h4", "h5", "h6", "section", "blockquote", "pre",
         "table", "ul", "ol", "dt", "dd", "hr", "figure", "figcaption"}
COLS, LH, TOP, BOTTOM, LEFT, WIDTH = 84, 12, 744, 54, 54, 504     # Courier 10 pt on letter paper


class Chapter(HTMLParser):
    """One chapter as a list of ("text", str) and ("img", path-in-zip, alt)."""
    def __init__(self, base):
        super().__init__(convert_charrefs=True); self.base = base; self.items = []; self.buf = []; self.skip = 0
    def flush(self):
        t = "".join(self.buf); self.buf = []
        t = re.sub(r"[ \t\r\f\v]+", " ", t); t = re.sub(r" *\n *", "\n", t); t = re.sub(r"\n{3,}", "\n\n", t)
        if t.strip(): self.items.append(("text", t))
    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag in ("script", "style", "head"): self.skip += 1; return
        if tag in ("img", "image"):
            src = a.get("src") or a.get("xlink:href") or a.get("href")
            if src and not src.startswith("data:"):
                self.flush()
                self.items.append(("img", posixpath.normpath(posixpath.join(self.base, urllib.parse.unquote(src.split("#")[0]))),
                                   (a.get("alt") or "").strip()))
            return
        if tag in BLOCK: self.buf.append("\n\n" if tag in ("p", "h1", "h2", "h3", "h4", "div", "section") else "\n")
        if tag in ("td", "th"): self.buf.append("  ")
    def handle_endtag(self, tag):
        if tag in ("script", "style", "head"): self.skip = max(0, self.skip - 1)
        elif tag in ("h1", "h2", "h3"): self.buf.append("\n")
    def handle_data(self, d):
        if not self.skip: self.buf.append(d)
    def close(self):
        super().close(); self.flush(); return self.items


def attr(tag, name):
    m = re.search(name + r'\s*=\s*["\']([^"\']*)["\']', tag)
    return m.group(1) if m else ""


def read_epub(z):
    """(title, [items]) in reading order."""
    container = z.read("META-INF/container.xml").decode("utf-8", "replace")
    opf_path = re.search(r'full-path\s*=\s*["\']([^"\']+)', container).group(1)
    opf = z.read(opf_path).decode("utf-8", "replace")
    base = posixpath.dirname(opf_path)
    manifest = {attr(t, "id"): attr(t, "href") for t in re.findall(r"<(?:\w+:)?item\b[^>]*>", opf)}
    spine = [attr(t, "idref") for t in re.findall(r"<(?:\w+:)?itemref\b[^>]*>", opf)]
    m = re.search(r"<dc:title[^>]*>(.*?)</dc:title>", opf, re.S)
    title = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", m.group(1))).strip() if m else ""
    items = []
    for idref in spine:
        href = manifest.get(idref)
        if not href: continue
        name = posixpath.normpath(posixpath.join(base, urllib.parse.unquote(href)))
        try: raw = z.read(name)
        except KeyError: continue
        p = Chapter(posixpath.dirname(name)); p.feed(raw.decode("utf-8", "replace")); items += p.close()
        items.append(("text", "\n\n"))
    return title, items


# ---- pictures: JPEG goes in as-is; PNG gray/RGB/palette go in as-is with PNG's own row filters
def jpeg_info(d):
    i = 2
    while i < len(d) - 9:
        if d[i] != 0xFF: i += 1; continue
        marker = d[i + 1]
        if marker in (0xC0, 0xC1, 0xC2):
            h, w = struct.unpack(">HH", d[i + 5:i + 9]); return w, h, d[i + 9]
        if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7: i += 2; continue
        i += 2 + struct.unpack(">H", d[i + 2:i + 4])[0]
    return None


def flatten_alpha(raw, w, h, bpp):
    """Undo PNG row filters and drop the alpha channel, blending onto white."""
    stride = w * bpp; prev = bytearray(stride); out = bytearray(); pos = 0
    for _ in range(h):
        ft = raw[pos]; row = bytearray(raw[pos + 1:pos + 1 + stride]); pos += 1 + stride
        for i in range(stride):
            a_ = row[i - bpp] if i >= bpp else 0; b_ = prev[i]; c_ = prev[i - bpp] if i >= bpp else 0
            if ft == 1: row[i] = (row[i] + a_) & 255
            elif ft == 2: row[i] = (row[i] + b_) & 255
            elif ft == 3: row[i] = (row[i] + ((a_ + b_) >> 1)) & 255
            elif ft == 4:
                p_ = a_ + b_ - c_; pa, pb, pc = abs(p_ - a_), abs(p_ - b_), abs(p_ - c_)
                row[i] = (row[i] + (a_ if pa <= pb and pa <= pc else b_ if pb <= pc else c_)) & 255
        prev = row
        for i in range(0, stride, bpp):
            al = row[i + bpp - 1]
            for k in range(bpp - 1): out.append((row[i + k] * al + 255 * (255 - al)) // 255)
    return bytes(out)


def image_object(d):
    """(width, height, PDF image dictionary bytes, stream bytes) or None if this picture can't go in."""
    if d[:3] == b"\xff\xd8\xff":
        info = jpeg_info(d)
        if not info: return None
        w, h, comps = info
        cs = {1: b"/DeviceGray", 3: b"/DeviceRGB", 4: b"/DeviceCMYK /Decode [1 0 1 0 1 0 1 0]"}.get(comps)
        if not cs: return None
        return w, h, b"/ColorSpace " + cs + b" /BitsPerComponent 8 /Filter /DCTDecode", d
    if d[:8] == b"\x89PNG\r\n\x1a\n":
        pos, chunks, idat = 8, {}, []
        while pos < len(d):
            n, typ = struct.unpack(">I4s", d[pos:pos + 8]); body = d[pos + 8:pos + 8 + n]; pos += 12 + n
            if typ == b"IDAT": idat.append(body)
            elif typ == b"IEND": break
            else: chunks.setdefault(typ, body)
        w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", chunks[b"IHDR"])
        if interlace or depth != 8 or ctype not in (0, 2, 3, 4, 6): return None
        if ctype in (4, 6):                       # see-through picture: lay it on white paper
            flat = flatten_alpha(zlib.decompress(b"".join(idat)), w, h, 2 if ctype == 4 else 4)
            cs = b"/DeviceGray" if ctype == 4 else b"/DeviceRGB"
            return w, h, b"/ColorSpace " + cs + b" /BitsPerComponent 8 /Filter /FlateDecode", zlib.compress(flat, 6)
        colors = {0: 1, 2: 3, 3: 1}[ctype]
        if ctype == 3:
            pal = chunks.get(b"PLTE", b"")
            cs = b"[/Indexed /DeviceRGB %d <%s>]" % (len(pal) // 3 - 1, pal.hex().encode())
        else:
            cs = b"/DeviceGray" if ctype == 0 else b"/DeviceRGB"
        parms = b"/DecodeParms << /Predictor 15 /Colors %d /BitsPerComponent 8 /Columns %d >>" % (colors, w)
        return w, h, b"/ColorSpace " + cs + b" /BitsPerComponent 8 /Filter /FlateDecode " + parms, b"".join(idat)
    return None


def build_pdf(path, title, items, z, pictures=True):
    pages, ops = [], []           # ops: content of the current page
    used = {}                     # image path -> (obj name, w, h, dict, data)
    page_imgs = [set()]
    y = TOP; skipped = 0
    def new_page():
        nonlocal y, ops
        pages.append(ops); page_imgs.append(set()); ops = []; y = TOP
    def text_line(s):
        nonlocal y
        if y < BOTTOM + LH: new_page()
        ops.append(b"BT /F1 10 Tf %d %d Td (" % (LEFT, y) + txt2pdf.esc(s) + b") Tj ET"); y -= LH
    for kind, *rest in items:
        if kind == "text":
            for para in txt2pdf.clean(rest[0]).split("\n"):
                para = para.rstrip()
                if not para: text_line(""); continue
                for line in textwrap.wrap(para, COLS, break_long_words=True) or [""]: text_line(line)
            continue
        src, alt = rest
        if not pictures: continue
        if src not in used:
            try: obj = image_object(z.read(src))
            except KeyError: obj = None
            if not obj:
                skipped += 1; text_line(f"[Picture not shown: {alt or posixpath.basename(src)}]"); continue
            used[src] = (b"/Im%d" % len(used),) + obj
        name, w, h, _, _ = used[src]
        s = min(WIDTH / w, (TOP - BOTTOM) / h, 1.0)          # never blown up past its own size
        ww, hh = w * s, h * s
        if y - hh < BOTTOM: new_page()
        ops.append(b"q %.2f 0 0 %.2f %d %.2f cm %s Do Q" % (ww, hh, LEFT, y - hh, name))
        page_imgs[-1].add(src); y -= hh + LH
        text_line(f"[Picture{': ' + alt if alt else ''}]")
    pages.append(ops)
    # objects: 1 catalog, 2 pages, 3 font, images, then per page a content stream and a page
    objs = {1: b"<< /Type /Catalog /Pages 2 0 R >>",
            3: b"<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>"}
    n = 4; imgref = {}
    for src, (name, w, h, dct, data) in used.items():
        objs[n] = (b"<< /Type /XObject /Subtype /Image /Width %d /Height %d " % (w, h) + dct +
                   b" /Length %d >>\nstream\n" % len(data) + data + b"\nendstream")
        imgref[src] = (name, n); n += 1
    kids = []
    for i, content in enumerate(pages):
        body = zlib.compress(b"\n".join(content) or b" ", 9)
        objs[n] = b"<< /Length %d /Filter /FlateDecode >>\nstream\n" % len(body) + body + b"\nendstream"
        xo = b"".join(b"%s %d 0 R " % imgref[s] for s in sorted(page_imgs[i]) if s in imgref)
        res = b"/Font << /F1 3 0 R >>" + (b" /XObject << " + xo + b">>" if xo else b"")
        objs[n + 1] = (b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << " + res +
                       b" >> /Contents %d 0 R >>" % n)
        kids.append(n + 1); n += 2
    objs[2] = b"<< /Type /Pages /Kids [" + b" ".join(b"%d 0 R" % k for k in kids) + b"] /Count %d >>" % len(kids)
    objs[n] = b"<< /Title (" + txt2pdf.esc(title) + b") /Producer (SPUD epub2pdf) >>"
    out, offs = bytearray(b"%PDF-1.4\n%\xe2\xe3\xcf\xd3\n"), {}
    for i in range(1, n + 1):
        offs[i] = len(out); out += b"%d 0 obj\n" % i + objs[i] + b"\nendobj\n"
    x = len(out)
    out += b"xref\n0 %d\n0000000000 65535 f \n" % (n + 1) + b"".join(b"%010d 00000 n \n" % offs[i] for i in range(1, n + 1))
    out += b"trailer\n<< /Size %d /Root 1 0 R /Info %d 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (n + 1, n, x)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "wb") as f: f.write(out)
    return len(kids), len(used), skipped


def safe(name):
    name = re.sub(r"[^\w .,'()-]+", " ", name, flags=re.UNICODE)
    return re.sub(r"\s+", " ", name).strip()[:120] or "book"


def convert(src, dst=None, pictures=True):
    with zipfile.ZipFile(src) as z:
        title, items = read_epub(z)
        if not any(k == "text" and v.strip() for k, v, *_ in items) and not any(k == "img" for k, *_ in items):
            print(f"!! {os.path.basename(src)}: nothing readable inside"); return None
        title = title or os.path.splitext(os.path.basename(src))[0]
        dst = dst or os.path.join(os.path.dirname(os.path.abspath(src)), safe(title) + ".pdf")
        pages, pics, skipped = build_pdf(dst, title, items, z, pictures)
    print(f"{pages} pages, {pics} pictures" + (f" ({skipped} couldn't be included)" if skipped else "") + f" -> {dst}")
    return dst


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    pictures = "--text-only" not in sys.argv
    if not args: sys.exit(__doc__)
    src = os.path.expanduser(args[0])
    if os.path.isdir(src):
        books = sorted(f for f in os.listdir(src) if f.lower().endswith(".epub"))
        if not books: sys.exit("No .epub files in " + src)
        for f in books:
            try: convert(os.path.join(src, f), None, pictures)
            except Exception as e: print(f"!! {f}: {e}")
    else:
        convert(src, args[1] if len(args) > 1 else None, pictures)
