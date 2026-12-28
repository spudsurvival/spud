#!/usr/bin/env python3
"""spud-zim-skim.py - pull just the useful PDFs out of a big Kiwix archive (like the 7.7 GB Army publications one).

Run it on a computer with room for the big archive (your main install, not the stick):

    python3 spud-zim-skim.py armypubs_en_all_2024-12.zim                 # list what would be taken (nothing written)
    python3 spud-zim-skim.py armypubs_en_all_2024-12.zim --list all.txt  # every PDF in the archive, with titles
    python3 spud-zim-skim.py armypubs_en_all_2024-12.zim --go "/media/$USER/ARK/Military"   # extract the matches

--keys "word, word, ..." replaces the built-in topic list.  --all takes every PDF (for small archives). Titles come from the pages that link to each PDF.
Then copy the folder into the stick's Survival Books and delete the big archive.
"""
import html, os, re, sys

try:
    from libzim.reader import Archive
except ImportError:
    sys.exit("Needs libzim:  pip install --user libzim   (SPUD already has it)")

# What a survival library wants from a military archive: staying alive, staying healthy, finding your way.
KEYS = ["survival", "first aid", "combat lifesaver", "casualty care", "tactical combat casualty", "field hygiene",
        "sanitation", "preventive medicine", "water supply", "water purification", "field water",
        "land navigation", "map reading", "cold weather", "cold-weather", "cold region", "arctic", "winter",
        "mountaineering", "mountain operations", "heat injur", "environmental injur", "heat illness",
        "ranger handbook", "common tasks", "field expedient", "emergency war surgery", "medic", "medical",
        "trauma", "nuclear", "radiolog", "decontamination", "chemical biological", "cbrn", "evasion",
        "knot", "ropes", "shelter", "field feeding", "food service sanitation", "veterinary", "dental"]
# Out of scope for a survival library, whatever else the title says.
SKIP = ["explosive", "demolition", "munition", "ordnance disposal", "mine warfare", "anti-armor", "sniper",
        "regulation", "pamphlet 600", "personnel", "finance", "accounting", "procurement", "contracting",
        "promotion", "awards", "uniform", "chaplain", "legal", "court-martial", "budget"]

LINK = re.compile(r"""<a\b[^>]*href=["']([^"']+?\.pdf)[^"']*["'][^>]*>(.*?)</a>""", re.I | re.S)
NOISE = re.compile(r"\b(download|view|open)?\s*(pdf|file)\b|\bclick here\b", re.I)
ROW = re.compile(r"<tr\b.*?</tr>", re.I | re.S)
TITLE = re.compile(r"<title>(.*?)</title>", re.I | re.S)


def text(h):
    return " ".join(NOISE.sub(" ", html.unescape(re.sub(r"<[^>]+>", " ", h))).split())


def entries(a):
    get = getattr(a, "get_entry_by_id", None) or getattr(a, "_get_entry_by_id")
    n = getattr(a, "all_entry_count", None) or a.entry_count
    for i in range(n):
        try:
            e = get(i)
            if not e.is_redirect: yield e
        except Exception:
            continue


def scan(path):
    """Every PDF in the archive: {entry path: (size, label)}. Labels come from the pages that link to the PDF."""
    a = Archive(path)
    pdfs, labels, pages = {}, {}, 0
    total = getattr(a, "all_entry_count", None) or a.entry_count
    for i, e in enumerate(entries(a)):
        if i % 5000 == 0: print(f"  scanning {i:,} / {total:,} ...", file=sys.stderr)
        try: it = e.get_item()
        except Exception: continue
        mt = it.mimetype
        if mt == "application/pdf" or e.path.lower().endswith(".pdf"):
            pdfs[e.path] = it.size
        elif "html" in mt:
            pages += 1
            h = bytes(it.content).decode("utf-8", "replace")
            if ".pdf" not in h.lower(): continue
            page = text(TITLE.search(h).group(1)) if TITLE.search(h) else ""
            rows = {}
            for r in ROW.findall(h):                     # a table row: number, title, date
                for href, _ in LINK.findall(r): rows[os.path.basename(href).lower()] = text(r)
            for href, inner in LINK.findall(h):
                b = os.path.basename(href).lower()
                lab = rows.get(b) or " ".join(x for x in (page, text(inner)) if x)
                if lab and len(lab) > len(labels.get(b, "")): labels[b] = lab[:300]
    out = {p: (s, labels.get(os.path.basename(p).lower(), "")) for p, s in pdfs.items()}
    print(f"  {len(out):,} PDFs found ({pages:,} pages read)", file=sys.stderr)
    return a, out


def wanted(path, label, keys):
    if keys is None: return True
    t = (label + " " + os.path.basename(path).replace("_", " ").replace("-", " ")).lower()
    return any(k in t for k in keys) and not any(k in t for k in SKIP)


def safe_name(path, label):
    base = os.path.basename(path)[:-4]
    name = re.sub(r"[^A-Za-z0-9 ._-]+", " ", (label or base))[:120].strip() or base
    if base.lower() not in name.lower(): name += f" - {base}"
    return " ".join(name.split()) + ".pdf"


def main():
    args = sys.argv[1:]
    if not args or args[0] in ("-h", "--help"): sys.exit(__doc__)
    src = args[0]; keys = KEYS
    if "--all" in args: keys = None
    elif "--keys" in args: keys = [k.strip().lower() for k in args[args.index("--keys") + 1].split(",") if k.strip()]
    a, pdfs = scan(src)
    if "--list" in args:
        f = args[args.index("--list") + 1]
        with open(f, "w") as o:
            for p, (s, lab) in sorted(pdfs.items(), key=lambda kv: kv[1][1] or kv[0]):
                o.write(f"{s / 1e6:7.1f} MB  {lab or '(no title)'}  [{p}]\n")
        print(f"Wrote {len(pdfs):,} lines to {f}"); return
    pick = {p: v for p, v in pdfs.items() if wanted(p, v[1], keys)}
    mb = sum(s for s, _ in pick.values()) / 1e6
    for p, (s, lab) in sorted(pick.items(), key=lambda kv: kv[1][1] or kv[0]):
        print(f"{s / 1e6:6.1f} MB  {safe_name(p, lab)}")
    print(f"\n{len(pick)} PDFs, {mb:,.0f} MB total, out of {len(pdfs):,} in the archive.")
    if "--go" not in args:
        print("Nothing written. Add  --go FOLDER  to extract them."); return
    out = args[args.index("--go") + 1]; os.makedirs(out, exist_ok=True)
    for n, p in enumerate(pick, 1):
        dst = os.path.join(out, safe_name(p, pick[p][1]))
        if os.path.exists(dst): continue
        with open(dst, "wb") as f: f.write(bytes(a.get_entry_by_path(p).get_item().content))
        if n % 20 == 0: print(f"  {n} / {len(pick)}", file=sys.stderr)
    print(f"Done: {len(pick)} PDFs in {out}")


if __name__ == "__main__":
    main()
