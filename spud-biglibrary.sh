#!/usr/bin/env bash
# spud-biglibrary.sh - the big archives, for a big SPUD (an SSD). About 195 GB with everything.
#
#   bash spud-biglibrary.sh                     Wikipedia with pictures + Gutenberg's useful sections + all LibreTexts
#   bash spud-biglibrary.sh wikipedia           just one part   (wikipedia, wikipedia-top, gutenberg, literature, libretexts)
#   bash spud-biglibrary.sh wikipedia-top       the most-read articles with pictures: 6.5 GB instead of 119 (slow internet)
#   bash spud-biglibrary.sh gutenberg literature
#   bash spud-biglibrary.sh --list              what each part is and how big, without downloading
#
# Downloads by BitTorrent (other sharers + all of Kiwix's mirrors at once), checks every file against Kiwix's checksum,
# and carries on where it stopped if it's cut off: just run it again. Keeps the laptop awake while it runs.
set -u
Z="$HOME/zim"; BASE="https://download.kiwix.org/zim"
mkdir -p "$Z"

# Keep the laptop from sleeping mid-download (a sleeping laptop can drop the USB drive).
if [ -z "${SPUD_AWAKE:-}" ] && command -v systemd-inhibit >/dev/null; then
  SPUD_AWAKE=1 exec systemd-inhibit --what=sleep:idle:handle-lid-switch --who=SPUD --why="Downloading the big library" \
    bash "$0" "$@"
fi

GUT=(s t r q u v g pz)              # Agriculture, Technology, Medicine, Science, Military, Naval, Geography/outdoors, Children's
LIT=(pr ps)                         # English and American literature
LIBRE=(bio chem eng geo human socialsci workforce stats biz)
declare -A NAME=([s]="agriculture, livestock, forestry, hunting" [t]="technology, building, engines, home skills, cooking"
  [r]="medicine and nursing" [q]="science: botany, zoology, chemistry, physics" [u]="military science, field craft"
  [v]="seamanship and navigation" [g]="geography, outdoors, peoples" [pz]="children's books"
  [pr]="English literature" [ps]="American literature")

latest() {   # folder prefix -> the newest file of that name
  curl -fsSL --retry 3 "$BASE/$1/" | grep -oE "$2_[0-9]{4}-[0-9]{2}\.zim" | sort -u | tail -1
}
size_of() { curl -fsSIL --retry 3 "$BASE/$1/$2" | grep -i '^content-length' | tail -1 | tr -dc '0-9'; }
gb() { awk -v b="${1:-0}" 'BEGIN{printf "%.1f GB", b/1e9}'; }

jobs_for() {  # part name -> lines "folder prefix label"
  case "$1" in
    wikipedia)  echo "wikipedia wikipedia_en_all_maxi Wikipedia, every article with pictures" ;;
    wikipedia-top) echo "wikipedia wikipedia_en_top_maxi Wikipedia, the most-read articles with pictures (small)" ;;
    gutenberg)  for c in "${GUT[@]}"; do echo "gutenberg gutenberg_en_lcc-$c Gutenberg: ${NAME[$c]}"; done ;;
    literature) for c in "${LIT[@]}"; do echo "gutenberg gutenberg_en_lcc-$c Gutenberg: ${NAME[$c]}"; done ;;
    libretexts) for c in "${LIBRE[@]}"; do echo "libretexts libretexts.org_en_$c LibreTexts $c"; done ;;
    *) echo "!! unknown part: $1 (use wikipedia, wikipedia-top, gutenberg, literature, libretexts)" >&2 ;;
  esac
}

LIST=0; PARTS=()
for a in "$@"; do case "$a" in --list) LIST=1 ;; *) PARTS+=("$a") ;; esac; done
[ ${#PARTS[@]} -eq 0 ] && PARTS=(wikipedia gutenberg libretexts)

if [ $LIST = 0 ] && ! command -v aria2c >/dev/null; then
  echo "Getting aria2 (downloads from several mirrors at once; asks for the password: spud)..."
  sudo apt-get install -y aria2 >/dev/null 2>&1 || echo "  (no aria2: using plain downloads instead, slower)"
fi

total=0; fails=0
for part in "${PARTS[@]}"; do
  while read -r dir prefix label; do
    [ -n "${dir:-}" ] || continue
    f=$(latest "$dir" "$prefix")
    if [ -z "$f" ]; then echo "!! Couldn't find $label on Kiwix (no internet?)"; fails=1; continue; fi
    sz=$(size_of "$dir" "$f"); total=$((total + ${sz:-0}))
    if [ $LIST = 1 ]; then printf '  %-10s %-45s %s\n' "$(gb "$sz")" "$f" "$label"; continue; fi
    if [ -s "$Z/$f" ] && [ ! -e "$Z/$f.aria2" ] && [ ! -e "$Z/$f.part" ]; then echo "== Have it: $f"; continue; fi
    free=$(df -B1 --output=avail "$Z/" | tail -1)
    have=$(du -B1 "$Z/.downloading/$f" "$Z/$f" 2>/dev/null | awk '{s+=$1} END{print s+0}')
    if [ $(( ${sz:-0} - have )) -gt "$free" ]; then
      echo "!! Not enough room for $f ($(gb "$sz"); $(gb "$free") free). Skipping it."; fails=1; continue
    fi
    echo; echo "== $label: $f ($(gb "$sz"))"
    bash "$(dirname "$0")/spud-kiwix-get.sh" "$BASE/$dir/$f" "$Z/$f" || { fails=1; continue; }
    # an older copy of the same archive is now just taking space
    for old in "$Z/${prefix}"_*.zim; do [ -e "$old" ] && [ "$old" != "$Z/$f" ] && { rm -f "$old"; echo "   (removed the older $(basename "$old"))"; }; done
  done < <(jobs_for "$part")
done

if [ $LIST = 1 ]; then echo; echo "  Total: $(gb $total)    Free here: $(gb "$(df -B1 --output=avail "$Z/" | tail -1)")"; exit 0; fi
echo
[ $fails = 0 ] && echo "BIG LIBRARY DONE. In SPUD the new archives show up straight away (Search, and the Library's archives)." \
               || echo "Some parts didn't finish. Run this again: it carries on where it stopped."
exit $fails
