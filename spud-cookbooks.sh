#!/usr/bin/env bash
# spud-cookbooks.sh — stock SPUD's kitchen shelf. Run on the stick while it's online:
#     bash spud-cookbooks.sh              (everything, about 5 GB)
#     bash spud-cookbooks.sh --no-wikibooks   (skip the 4.4 GB Wikibooks archive)
# Safe to re-run: finished files are skipped and partial downloads resume.
#
# 1. USDA Complete Guide to Home Canning (2015) - the modern, tested canning times. Merged into one PDF.
# 2. ~20 public-domain cookbooks and food-keeping books from Project Gutenberg, made into searchable PDFs.
# 3. English Wikibooks for Kiwix - includes the Wikibooks Cookbook (thousands of recipes and techniques).
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD cookbook download" bash "$0" "$@"

BOOKS="$HOME/Documents/Survival Books/Cooking"   # a shelf in SPUD's Library
OLD="$HOME/Documents/Survival Books"
ZIM="$HOME/zim"
WORK="$HOME/.spud/cookbooks"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONV="$HERE/txt2pdf.py"; [ -f "$CONV" ] || CONV="$HOME/txt2pdf.py"
mkdir -p "$BOOKS" "$ZIM" "$WORK"
# Books from an earlier run sat loose in Survival Books - move them onto the Cooking shelf.
for f in "$OLD/USDA Complete Guide to Home Canning 2015.pdf" "$OLD"/USDA\ Home\ Canning\ part\ *.pdf; do
  [ -f "$f" ] && mv -n "$f" "$BOOKS/"
done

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
  echo "   !! couldn't get $url"; FAILED=1; return 1
}

echo "== 1. USDA Complete Guide to Home Canning (2015)"
USDA="$BOOKS/USDA Complete Guide to Home Canning 2015.pdf"
if [ -f "$USDA" ]; then echo "   already have it"
else
  parts=()
  for f in INTRO_HomeCanrev0715 GUIDE01_HomeCan_rev0715 GUIDE02_HomeCan_rev0715 GUIDE03_HomeCan_rev0715 \
           GUIDE04_HomeCan_rev0715 GUIDE05_HomeCan_rev0715 GUIDE06_HomeCan_rev0715 GUIDE07_HomeCan_rev0715; do
    echo "   $f"; get "https://nchfp.uga.edu/papers/guide/$f.pdf" "$WORK/$f.pdf" && parts+=("$WORK/$f.pdf")
  done
  if [ ${#parts[@]} -eq 8 ] && command -v pdfunite >/dev/null; then
    pdfunite "${parts[@]}" "$USDA" && echo "   -> $USDA"
  else
    echo "   pdfunite missing or a part failed - copying the parts separately"
    i=0; for p in "${parts[@]}"; do cp -n "$p" "$BOOKS/USDA Home Canning part $i.pdf"; i=$((i+1)); done
  fi
fi

echo "== 2. Project Gutenberg cookbooks (public domain)"
# id | file name.  "(old canning)" marks books whose canning methods are outdated - the USDA guide wins.
while IFS='|' read -r id name; do
  [ -z "$id" ] && continue
  pdf="$BOOKS/$name.pdf"
  [ -f "$OLD/$name.pdf" ] && mv -n "$OLD/$name.pdf" "$pdf"
  [ -f "$pdf" ] && { echo "   have: $name"; continue; }
  echo "   $name"
  get "https://www.gutenberg.org/cache/epub/$id/pg$id.txt" "$WORK/pg$id.txt" || continue
  python3 -I "$CONV" "$WORK/pg$id.txt" "$pdf" "$name" >/dev/null && echo "      ok"
  sleep 2   # be polite to Gutenberg
done <<'LIST'
65061|Boston Cooking-School Cook Book - Fannie Farmer
10136|Book of Household Management - Mrs Beeton
13493|American Frugal Housewife - Lydia Child
40943|Miss Leslies New Cookery Book
37680|Myrtle Reed Cook Book
61185|Common-Sense Papers on Cookery - Payne
54138|Camp Cookery - Maria Parloa
55705|Canoe and Camp Cookery - Seneca
34607|Woodcraft and Camping - Nessmuk
44215|Book of Camp-Lore and Woodcraft - Dan Beard
60598|Fireless Cook Book - Mitchell
49797|Book of American Baking
58621|War-Time Breads and Cakes - Handy
14066|Everyday Foods in War Time - Rose
9937|Womans Institute Cookery 3 - Soup Meat Poultry Game Fish
9939|Womans Institute Cookery 5 - Fruit Canning Drying Preserving (old canning)
13775|Every Step in Canning - Cold-Pack Method (old canning)
59977|Canning Freezing Storing Garden Produce - USDA (old canning)
48722|Making Fermented Pickles - LeFevre
32414|Home Pork Making - Fulton
43323|Hints on Cheese-Making - Curtis
LIST

if [ "${1:-}" != "--no-wikibooks" ]; then
  echo "== 3. Wikibooks (English, with pictures) for Kiwix"
  have=$(ls "$ZIM"/wikibooks_en_all_*.zim 2>/dev/null | head -1)
  if [ -n "$have" ]; then echo "   already have $(basename "$have")"
  else
    name=$(curl -sL https://download.kiwix.org/zim/wikibooks/ | grep -o 'wikibooks_en_all_maxi_[0-9-]*\.zim' | sort -u | tail -1)
    [ -z "$name" ] && name=wikibooks_en_all_maxi_2026-10.zim   # newest known on 2026-12-15
    free=$(df --output=avail -BG "$ZIM" | tail -1 | tr -dc 0-9)
    if [ "${free:-0}" -lt 6 ]; then echo "   only ${free}G free - skipping (needs about 5G)"
    else
      echo "   $name (about 4.4 GB - this stick writes slowly, give it a while)"
      get "https://download.kiwix.org/zim/wikibooks/$name" "$ZIM/$name"
    fi
  fi
fi

if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
  exit 1
fi
echo
echo "Done. Back in SPUD it offers to add the new books to the search. Restart SPUD so it opens the new Kiwix archive."
echo "Downloads are cached in $WORK - delete that folder afterwards to get the space back."
