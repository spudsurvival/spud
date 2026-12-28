#!/usr/bin/env bash
# spud-languages.sh - SPUD's language kit. Run while online:
#     bash spud-languages.sh              (asks which languages)
#     bash spud-languages.sh fr es el     (just those)
# For each language it fetches what already exists, free:
#   - the offline translator both ways (Argos Translate's models, run with CTranslate2: no internet needed after)
#   - a Piper voice, so SPUD can say words and sentences out loud in that language
#   - flashcard sentences with English (from Tatoeba, via manythings.org)
#   - optional: the FSI course (US Foreign Service Institute, public domain): textbooks for Books, audio for Media
# Once for all languages: the translator engine, and Wikivoyage with its phrasebooks (266 MB).
# Everything shows up at spudnet.net/languages. Safe to re-run: finished pieces are skipped.
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD language download" bash "$0" "$@"
HERE="$(cd "$(dirname "$0")" && pwd)"
export SPUD_KIWIX_GET="$HERE/spud-kiwix-get.sh"
PYCODE=$(cat <<'PY'
import html, io, json, os, platform, re, shutil, subprocess, sys, time, urllib.parse, urllib.request, zipfile

HOME = os.path.expanduser("~")
LANG = os.path.join(HOME, ".spud", "lang")
SB = os.path.join(HOME, "Documents", "Survival Books", "Languages")
MEDIA = os.path.join(HOME, "Media", "Languages")
ZIM = os.path.join(HOME, "zim")
FSI = "https://fsi-languages.yojik.eu/languages/FSI/"
VOICES = "https://huggingface.co/rhasspy/piper-voices/resolve/main/"
ARGOS_INDEX = "https://raw.githubusercontent.com/argosopentech/argospm-index/main/index.json"
WIKIVOYAGE = "wikivoyage_en_all_nopic_2026-12.zim"           # newest on 2026-12-26; the newest at run time is looked up

# code: (name, Piper voice or "", Tatoeba/manythings file or "", FSI course page or "")
LANGS = {
    "fr": ("French",    "fr/fr_FR/siwis/medium/fr_FR-siwis-medium.onnx",             "fra", "fsi-french-basic"),
    "es": ("Spanish",   "es/es_MX/ald/medium/es_MX-ald-medium.onnx",                 "spa", "fsi-spanish-basic"),
    "el": ("Greek",     "el/el_GR/rapunzelina/medium/el_GR-rapunzelina-medium.onnx", "ell", "fsi-greek"),
    "ru": ("Russian",   "ru/ru_RU/irina/medium/ru_RU-irina-medium.onnx",             "rus", "fsi-russian"),
    "zh": ("Mandarin",  "zh/zh_CN/huayan/medium/zh_CN-huayan-medium.onnx",           "cmn", "fsi-chinese-mandarin"),
    "ar": ("Arabic",    "ar/ar_JO/kareem/medium/ar_JO-kareem-medium.onnx",           "ara", "fsi-levantine-arabic"),
    "tl": ("Tagalog",   "",                                                          "tgl", "fsi-tagalog"),
    "uk": ("Ukrainian", "uk/uk_UA/ukrainian_tts/medium/uk_UA-ukrainian_tts-medium.onnx", "ukr", ""),
    "pa": ("Punjabi",   "",                                                          "",    ""),
}
# Argos's models as listed on 2026-12-26, used if the index can't be reached
ARGOS_KNOWN = {"en_fr": "1_9", "fr_en": "1_9", "en_es": "1_0", "es_en": "1_9", "en_el": "1_9", "el_en": "1_9",
               "en_ru": "1_9", "ru_en": "1_9", "en_zh": "1_9", "zh_en": "1_9", "en_ar": "1_0", "ar_en": "1_0",
               "en_tl": "1_9", "tl_en": "1_9", "en_uk": "1_4", "uk_en": "1_9"}
CARDS_MAX = 6000
UA = {"User-Agent": "SPUD language kit"}
failed = []

def say(m): print(m, flush=True)

def fetch(url, out, tries=5, label=""):
    """Download url to out, resuming, retrying, with a live progress bar. Skips a file that's already done."""
    if os.path.exists(out): return True
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if label: say(f"   {label}")
    for n in range(tries):
        r = subprocess.run(["curl", "-fL", "--progress-bar", "--retry", "3", "--connect-timeout", "30",
                            "--speed-limit", "1000", "--speed-time", "60",      # stuck under 1 kB/s for a minute: try again
                            "-C", "-", "-o", out + ".part", url])
        if r.returncode == 0:
            os.replace(out + ".part", out); return True
        if r.returncode == 22: break                 # the server says it isn't there: retrying won't help
        say(f"   ...that stopped (curl error {r.returncode}); trying again ({n + 1} of {tries - 1})"); time.sleep(4)
    try: os.remove(out + ".part")
    except OSError: pass
    say(f"   !! couldn't get {url}"); failed.append(url); return False

def free_gb(path):
    os.makedirs(path, exist_ok=True)
    return shutil.disk_usage(path).free / 1e9

def pick():
    want = [a for a in sys.argv[1:] if a in LANGS]
    if want: return want
    say("Languages SPUD can get:\n")
    codes = list(LANGS)
    for i, c in enumerate(codes, 1):
        name, voice, cards, fsi = LANGS[c]
        extra = [] if c != "pa" else ["phrasebook only: no free offline translator or voice yet"]
        if c != "pa" and not voice: extra.append("no Piper voice yet: phones use their own voice")
        if c != "pa" and not fsi: extra.append("no FSI course")
        say(f"  {i}. {name}" + (f"   ({'; '.join(extra)})" if extra else ""))
    say("\nAbout 250 MB per language. Type the numbers you want (like: 1 2 3), or press Enter for all of them.")
    try: ans = input("> ").strip()
    except EOFError: ans = ""
    if not ans: return codes
    got = []
    for w in re.split(r"[\s,]+", ans):
        if w.isdigit() and 1 <= int(w) <= len(codes): got.append(codes[int(w) - 1])
        elif w.lower() in LANGS: got.append(w.lower())
    return list(dict.fromkeys(got))

def ask(q, default):
    try: a = input(q).strip().lower()
    except EOFError: a = ""
    return default if not a else a.startswith("y")

def engine():
    """CTranslate2 and SentencePiece, unpacked into ~/.spud/lang/py so they travel with SPUD (no pip needed)."""
    py = os.path.join(LANG, "py")
    if os.path.isdir(os.path.join(py, "ctranslate2")) and os.path.isdir(os.path.join(py, "sentencepiece")):
        say("   have the translator engine"); return True
    tag, mach = f"cp{sys.version_info[0]}{sys.version_info[1]}", platform.machine()
    ok = True
    for pkg in ("ctranslate2", "sentencepiece"):
        try:
            info = json.load(urllib.request.urlopen(urllib.request.Request(f"https://pypi.org/pypi/{pkg}/json", headers=UA), timeout=60))
        except Exception as e:
            say(f"   !! couldn't reach PyPI for {pkg}: {e}"); ok = False; continue
        whl = [f for f in info["urls"] if f["filename"].endswith(".whl") and f"-{tag}-" in f["filename"]
               and "manylinux" in f["filename"] and mach in f["filename"]]
        if not whl:
            say(f"   !! no ready-made {pkg} for Python {sys.version.split()[0]} on {mach}. "
                "Translating works on a SPUD laptop; phones use it over SpudNet."); ok = False; continue
        f = whl[0]; tmp = os.path.join(LANG, "tmp", f["filename"])
        if fetch(f["url"], tmp, label=f"{pkg} ({f['size'] // 1000000} MB)"):
            zipfile.ZipFile(tmp).extractall(py); os.remove(tmp)
        else: ok = False
    return ok

def argos_links():
    try:
        idx = json.load(urllib.request.urlopen(urllib.request.Request(ARGOS_INDEX, headers=UA), timeout=60))
        return {f"{p['from_code']}_{p['to_code']}": p["links"][0] for p in idx if p.get("links")}
    except Exception:
        return {k: f"https://argos-net.com/v1/translate-{k}-{v}.argosmodel" for k, v in ARGOS_KNOWN.items()}

def translator(code, links):
    for pair in (f"en_{code}", f"{code}_en"):
        dst = os.path.join(LANG, code, pair)
        if os.path.exists(os.path.join(dst, "model", "model.bin")): say(f"   have translator {pair.replace('_', ' -> ')}"); continue
        url = links.get(pair)
        if not url: say(f"   no translator {pair.replace('_', ' -> ')} exists yet"); continue
        tmp = os.path.join(LANG, "tmp", pair + ".argosmodel")
        say(f"   translator {pair.replace('_', ' -> ')}")
        if not fetch(url, tmp): continue
        try:
            z = zipfile.ZipFile(tmp)
            top = z.namelist()[0].split("/")[0]            # the folder inside is named differently in different packages
            part = dst + ".part"; shutil.rmtree(part, ignore_errors=True); os.makedirs(part)
            for n in z.namelist():                          # only what's needed: the model and its word pieces
                rel = n[len(top) + 1:]
                if not rel or n.endswith("/") or not (rel.startswith("model/") or rel in ("sentencepiece.model", "metadata.json", "README.md")):
                    continue
                os.makedirs(os.path.dirname(os.path.join(part, rel)) or part, exist_ok=True)
                with z.open(n) as s, open(os.path.join(part, rel), "wb") as d: shutil.copyfileobj(s, d)
            shutil.rmtree(dst, ignore_errors=True); os.replace(part, dst); os.remove(tmp)
        except (zipfile.BadZipFile, OSError, IndexError) as e:
            say(f"   !! that download was damaged ({e}); run the kit again"); failed.append(url)
            try: os.remove(tmp)
            except OSError: pass

def voice(code, path):
    if not path: return
    dst = os.path.join(LANG, code, "voice.onnx")
    if os.path.exists(dst) and os.path.exists(dst + ".json"): say("   have the voice"); return
    say(f"   Piper voice ({os.path.basename(path)[:-5]})")
    if fetch(VOICES + path + ".json", dst + ".json"):
        try:   # newer voice files list two-letter sounds that the Piper SPUD carries can't read; it never needs them
            j = json.load(open(dst + ".json", encoding="utf-8"))
            j["phoneme_id_map"] = {k: v for k, v in j.get("phoneme_id_map", {}).items() if len(k) == 1}
            json.dump(j, open(dst + ".json", "w", encoding="utf-8"), ensure_ascii=False)
        except (OSError, ValueError): pass
        fetch(VOICES + path, dst)

def cards(code, mt):
    if not mt: return
    dst = os.path.join(LANG, code, "cards.tsv")
    if os.path.exists(dst): say("   have the flashcards"); return
    tmp = os.path.join(LANG, "tmp", f"{mt}-eng.zip")
    say("   flashcard sentences (Tatoeba)")
    if not fetch(f"https://www.manythings.org/anki/{mt}-eng.zip", tmp): return
    try:
        z = zipfile.ZipFile(tmp)
        txt = z.read(f"{mt}.txt").decode("utf-8", "replace")
    except (zipfile.BadZipFile, KeyError) as e:
        say(f"   !! the flashcard file was damaged ({e})"); os.remove(tmp); return
    seen, out = set(), []
    for line in txt.splitlines():                     # English, the language, the credit; shortest (simplest) first
        p = line.split("\t")
        if len(p) < 2 or p[1] in seen: continue
        seen.add(p[1]); out.append(f"{p[0].strip()}\t{p[1].strip()}")
        if len(out) >= CARDS_MAX: break
    with open(dst + ".part", "w") as f:
        f.write("\n".join(out) + "\n")
    os.replace(dst + ".part", dst)
    open(os.path.join(LANG, code, "cards-credit.txt"), "w").write(
        "Sentences from the Tatoeba Project (tatoeba.org), CC BY 2.0 FR, as paired by manythings.org/anki.\n")
    os.remove(tmp)

def fsi(code, name, page):
    if not page: return
    try:
        h = urllib.request.urlopen(urllib.request.Request(FSI + page + ".html", headers=UA), timeout=60).read().decode("utf-8", "replace")
    except Exception as e:
        say(f"   !! couldn't reach the FSI course page: {e}"); failed.append(page); return
    links = [urllib.parse.urljoin(FSI + page + ".html", html.unescape(x)) for x in re.findall(r'href="([^"]+\.(?:pdf|mp3))"', h, re.I)]
    links = list(dict.fromkeys(links))
    books = os.path.join(SB, f"{name} (FSI)"); audio = os.path.join(MEDIA, f"{name} (FSI)")
    pdfs = [u for u in links if u.lower().endswith(".pdf")]; mp3s = [u for u in links if u.lower().endswith(".mp3")]
    say(f"   FSI course: {len(pdfs)} book{'s' if len(pdfs) != 1 else ''}, {len(mp3s)} recordings")
    allf = pdfs + mp3s
    for i, u in enumerate(allf, 1):
        name_ = urllib.parse.unquote(u.rsplit("/", 1)[1])
        if free_gb(HOME) < 2: say("   !! less than 2 GB free: stopping the FSI download here"); return
        out = os.path.join(books if u.lower().endswith(".pdf") else audio, name_)
        if os.path.exists(out): continue
        fetch(urllib.parse.quote(u, safe=":/()"), out, label=f"FSI {name} {i} of {len(allf)}: {name_}")

def wikivoyage():
    if os.path.isdir(ZIM) and any(n.startswith("wikivoyage_en_all") and n.endswith(".zim") for n in os.listdir(ZIM)):
        say("   have Wikivoyage"); return
    name = WIKIVOYAGE
    try:
        h = urllib.request.urlopen(urllib.request.Request("https://download.kiwix.org/zim/wikivoyage/", headers=UA), timeout=60).read().decode()
        names = sorted(set(re.findall(r"wikivoyage_en_all_nopic_[0-9-]+\.zim", h)))
        if names: name = names[-1]
    except Exception: pass
    say(f"   {name} (about 270 MB)")
    getter = os.environ.get("SPUD_KIWIX_GET", "")
    url = "https://download.kiwix.org/zim/wikivoyage/" + name
    out = os.path.join(ZIM, name); os.makedirs(ZIM, exist_ok=True)
    if os.path.isfile(getter):
        if subprocess.run(["bash", getter, url, out]).returncode != 0: failed.append(url)
    else: fetch(url, out)

codes = pick()
if not codes: say("Nothing picked."); sys.exit(3)
names = ", ".join(LANGS[c][0] for c in codes)
say(f"\nGetting: {names}")
want_fsi = bool([c for c in codes if LANGS[c][3]]) and ask(
    "\nAlso the FSI courses (full textbooks with audio, about 0.5 to 3 GB per language)? [y/N] ", False)
want_wv = ask("Wikivoyage, with a phrasebook for every language (about 270 MB, once)? [Y/n] ", True)
if free_gb(HOME) < 1 + 0.3 * len(codes):
    say(f"!! Only {free_gb(HOME):.1f} GB free: pick fewer languages or free up some room."); sys.exit(1)

say("\n== Translator engine")
engine()
links = argos_links()
for c in codes:
    name, v, mt, page = LANGS[c]
    say(f"\n== {name}")
    os.makedirs(os.path.join(LANG, c), exist_ok=True)
    open(os.path.join(LANG, c, "name"), "w").write(name + "\n")
    translator(c, links); voice(c, v); cards(c, mt)
    if want_fsi: fsi(c, name, page)
if want_wv:
    say("\n== Phrasebooks")
    wikivoyage()
shutil.rmtree(os.path.join(LANG, "tmp"), ignore_errors=True)
if failed:
    say(f"\n{len(failed)} piece{'s' if len(failed) != 1 else ''} didn't download. Run the kit again to carry on.")
    sys.exit(1)
say(f"\nDone: {names}. Phones on SpudNet find them at spudnet.net/languages.")
PY
)
exec python3 -I -c "$PYCODE" "$@"
