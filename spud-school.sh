#!/usr/bin/env bash
# spud-school.sh - SPUD's school and kids' library. Run on the stick while it's online:
#     bash spud-school.sh            (about 10 GB)
#     bash spud-school.sh --big      (also the full English Wiktionary dictionary, +14 GB)
# Safe to re-run: finished files are skipped and partial downloads resume.
#
# Kiwix archives (use Search/Ask, or browse them over SpudNet):
#   Vikidia (kids' encyclopedia), PhET (science and math simulations - they run in a phone browser),
#   Simple English Wikipedia, Simple English Wiktionary (dictionary),
#   LibreTexts textbooks: K-12, Math, Physics, Chemistry, Biology, Medicine.
# Books (public domain, Project Gutenberg):
#   "Kids" shelf - classics, as searchable PDFs for the SPUD reader.
#   "Kids / Make and Do" shelf - scouting, shelters, building things.
#   Same kids' books WITH their pictures as .epub on the SpudNet take-away shelf, for phones and tablets.
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD school download" bash "$0" "$@"

SB="$HOME/Documents/Survival Books"
ZIM="$HOME/zim"
SHELF="$HOME/spudnet-shelf"
WORK="$HOME/.spud/school"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONV="$HERE/txt2pdf.py"; [ -f "$CONV" ] || CONV="$HOME/txt2pdf.py"
[ -f "$CONV" ] || { echo "txt2pdf.py not found - put it next to this script."; exit 1; }
mkdir -p "$SB/Kids/Make and Do" "$ZIM" "$SHELF" "$WORK"

get() {  # get URL FILE  - resumes, retries, skips if done
  local url="$1" out="$2" n
  [ -f "$out" ] && return 0
  case "$url" in                     # Kiwix archives: BitTorrent + all mirrors at once, much faster
    https://download.kiwix.org/zim/*.zim)
      [ -f "$(dirname "$0")/spud-kiwix-get.sh" ] && { bash "$(dirname "$0")/spud-kiwix-get.sh" "$url" "$out" || { FAILED=1; return 1; }; return 0; } ;;
  esac
  for n in 1 2 3 4 5 6; do
    curl -fL --retry 5 --retry-delay 5 -C - -o "$out.part" "$url" && { mv "$out.part" "$out"; return 0; }
    echo "   ...retrying ($n)"; sleep 5
  done
  rm -f "$out.part"; echo "   !! couldn't get $url"; FAILED=1; return 1
}

zim() {  # zim FOLDER PREFIX FALLBACK GB  - newest archive matching PREFIX from download.kiwix.org
  local dir="$1" pre="$2" fallback="$3" gb="$4" name free
  if ls "$ZIM/$pre"_*.zim >/dev/null 2>&1; then echo "   have $(basename "$(ls "$ZIM/$pre"_*.zim | tail -1)")"; return; fi
  name=$(curl -sL "https://download.kiwix.org/zim/$dir/" | grep -o "${pre//./\\.}_[0-9a-z-]*\.zim" | sort -u | tail -1)
  [ -z "$name" ] && name="$fallback"   # newest known on 2026-12-15
  free=$(df --output=avail -BG "$ZIM" | tail -1 | tr -dc 0-9)
  if [ "${free:-0}" -le $((gb + 1)) ]; then echo "   skipping $name - needs ${gb}G, only ${free}G free"; return; fi
  echo "   $name (~${gb} GB)"
  get "https://download.kiwix.org/zim/$dir/$name" "$ZIM/$name"
}

echo "== 1. Kiwix archives (smallest first)"
zim vikidia    vikidia_en_all_maxi              vikidia_en_all_maxi_2026-09.zim               1
zim phet       phet_en_all                      phet_en_all_2026-11.zim                       1
zim wiktionary wiktionary_en-simple_all_nopic   wiktionary_en-simple_all_nopic_2026-10.zim    1
zim libretexts libretexts.org_en_k12            libretexts.org_en_k12_2026-01.zim             1
zim libretexts libretexts.org_en_phys           libretexts.org_en_phys_2026-01.zim            1
zim libretexts libretexts.org_en_math           libretexts.org_en_math_2026-01.zim            1
zim libretexts libretexts.org_en_med            libretexts.org_en_med_2025-01.zim             2
zim libretexts libretexts.org_en_chem           libretexts.org_en_chem_2025-01.zim            2
zim libretexts libretexts.org_en_bio            libretexts.org_en_bio_2025-01.zim             3
zim wikipedia  wikipedia_en-simple_all_maxi     wikipedia_en-simple_all_maxi_2026-09.zim      3
[ "${1:-}" = "--big" ] && zim wiktionary wiktionary_en_all_nopic wiktionary_en_all_nopic_2026-11.zim 14

echo "== 2. Kids' books (Gutenberg, public domain)"
book() {  # book ID "Title" SHELF
  local id="$1" name="$2" dir="$3"
  if [ ! -f "$dir/$name.pdf" ]; then
    get "https://www.gutenberg.org/cache/epub/$id/pg$id.txt" "$WORK/pg$id.txt" &&
      python3 -I "$CONV" "$WORK/pg$id.txt" "$dir/$name.pdf" "$name" >/dev/null && echo "   pdf  $name"
    sleep 2
  fi
  if [ ! -f "$SHELF/$name.epub" ]; then
    get "https://www.gutenberg.org/ebooks/$id.epub3.images" "$SHELF/$name.epub" && echo "   epub $name"
    sleep 2
  fi
}
while IFS='|' read -r id name; do
  [ -n "$id" ] && book "$id" "$name" "$SB/Kids"
done <<'LIST'
2781|Just So Stories - Kipling
778|Five Children and It - Nesbit
55|The Wonderful Wizard of Oz - Baum
11|Alices Adventures in Wonderland - Carroll
16|Peter Pan - Barrie
289|The Wind in the Willows - Grahame
236|The Jungle Book - Kipling
1937|The Second Jungle Book - Kipling
503|The Blue Fairy Book - Lang
2591|Grimms Fairy Tales
4018|Japanese Fairy Tales - Ozaki
74|The Adventures of Tom Sawyer - Twain
120|Treasure Island - Stevenson
421|Kidnapped - Stevenson
3836|The Swiss Family Robinson - Wyss
521|Robinson Crusoe - Defoe
1268|The Mysterious Island - Verne
164|Twenty Thousand Leagues Under the Sea - Verne
18857|A Journey to the Centre of the Earth - Verne
215|The Call of the Wild - London
271|Black Beauty - Sewell
LIST
while IFS='|' read -r id name; do
  [ -n "$id" ] && book "$id" "$name" "$SB/Kids/Make and Do"
done <<'LIST'
29558|Boy Scouts Handbook 1911
28255|Shelters Shacks and Shanties - Beard
49936|The Jack of All Trades - Beard
46232|The Boys Book of New Inventions
LIST

if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
  exit 1
fi
echo
echo "Done. Back in SPUD it offers to add the new books to the search. Restart SPUD so it opens the new Kiwix archives."
echo "On SpudNet, the picture versions of the kids' books are on the take-away shelf."
echo "Downloads are cached in $WORK - delete that folder afterwards to get the space back."
