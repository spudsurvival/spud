#!/usr/bin/env bash
# spud-military.sh - military medicine and manuals for SPUD. Safe to re-run: resumes, skips what's done.
#
# On the SPUD stick, while online:
#     bash spud-military.sh            military medicine archive (~62 MB): ST 31-91B Special Forces Medical
#                                      Handbook, FM 4-25.11 First Aid, Hospital Corpsman course, Emergency
#                                      Childbirth, field sanitation, radiation health and more
#     bash spud-military.sh --borden   the whole Borden Institute textbook archive on the stick (~5.7 GB) - or
#                                      better, skim it (below) and keep only the survival-relevant books
#     bash spud-military.sh --signals  TC 3-21.60 Visual Signals (the Army's illustrated hand-and-arm signals) and
#                                      the older FM 21-60, on the "Military" shelf (a few MB)
#     bash spud-military.sh --army     the Army survival / land navigation / cold weather manuals, as PDFs on a
#                                      "Military" shelf (~150 MB) - the useful part of the 8 GB archive
#
# On your MAIN install (needs ~7 GB free there), to skim the Borden textbooks down to what matters:
#     bash spud-military.sh --borden-skim ~/Downloads
#   keeps Emergency War Surgery, harsh environments (cold, heat, altitude), preventive medicine, burns, wounds,
#   nuclear / chemical / biological casualties and the like; leaves out ethics, history, rehabilitation...
#
# On your MAIN install (needs ~8 GB free there, not on the stick), to skim the Army publications archive:
#     bash spud-military.sh --armypubs ~/Downloads
#   downloads armypubs (~7.7 GB), lists the survival / first aid / field manuals it would keep, and tells you
#   the one command to extract them. Copy that folder to the stick's Survival Books, then delete the big file.
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD military download" bash "$0" "$@"
HERE="$(cd "$(dirname "$0")" && pwd)"
SKIM="$HERE/spud-zim-skim.py"; [ -f "$SKIM" ] || SKIM="$HOME/spud-zim-skim.py"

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
  echo "   !! couldn't get $url - run the script again to resume"; FAILED=1; return 1
}

zim() {  # zim DEST PREFIX FALLBACK GB  - newest matching archive from download.kiwix.org/zim/zimit/
  local dest="$1" pre="$2" fallback="$3" gb="$4" name free
  mkdir -p "$dest"
  if ls "$dest/$pre"_*.zim >/dev/null 2>&1; then echo "   have $(basename "$(ls "$dest/$pre"_*.zim | tail -1)")"; return 0; fi
  name=$(curl -sL "https://download.kiwix.org/zim/zimit/" | grep -o "${pre//./\\.}_[0-9a-z-]*\.zim" | sort -u | tail -1)
  [ -z "$name" ] && name="$fallback"   # newest known on 2026-12-16
  free=$(df --output=avail -BG "$dest" | tail -1 | tr -dc 0-9)
  if [ "${free:-0}" -le $((gb + 1)) ]; then echo "   skipping $name - needs ${gb}G, only ${free}G free"; return 1; fi
  echo "   $name (~${gb} GB)"
  get "https://download.kiwix.org/zim/zimit/$name" "$dest/$name"
}

if [ "${1:-}" = "--signals" ]; then
  shelf="$HOME/Documents/Survival Books/Military"; mkdir -p "$shelf"; fails=0
  echo "== Army hand-and-arm signals -> Military shelf"
  while IFS='|' read -r urls name; do              # several addresses each: the first one that gives a PDF wins
    [ -z "$urls" ] && continue
    dst="$shelf/$name.pdf"
    [ -f "$dst" ] && { echo "   have: $name"; continue; }
    echo "   $name"; ok=""
    for url in $urls; do
      curl -fL --progress-bar --retry 2 -A "SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)" -o "$dst.part" "$url"
      if [ "$(head -c 4 "$dst.part" 2>/dev/null)" = "%PDF" ]; then mv "$dst.part" "$dst"; ok=1; echo "      got it"; break; fi
      rm -f "$dst.part"; echo "      not from $(echo "$url" | cut -d/ -f3)"
    done
    if [ -z "$ok" ]; then
      fails=1
      echo "   !! Couldn't download it. Open this in a web browser and save the PDF into the Military shelf"
      echo "      ($shelf):"
      echo "      ${urls%% *}"
    fi
  done <<'LIST'
https://irp.fas.org/doddir/army/tc3-21-60.pdf https://web.archive.org/web/20170510051806id_/https://fas.org/irp/doddir/army/tc3-21-60.pdf|TC 3-21.60 Visual Signals 2017 (hand and arm signals)
https://archive.org/download/fm21_60/fm21_60_text.pdf|FM 21-60 Visual Signals 1987
LIST
  echo; echo "Back in SPUD it offers to add the new books to the search."
  exit $fails
fi

if [ "${1:-}" = "--army" ]; then
  shelf="$HOME/Documents/Survival Books/Military"; mkdir -p "$shelf"; blocked=()
  echo "== Army survival manuals -> Military shelf"
  while IFS='|' read -r url name; do
    [ -z "$url" ] && continue
    dst="$shelf/$name.pdf"
    [ -f "$dst" ] && { echo "   have: $name"; continue; }
    echo "   $name"
    curl -fL --progress-bar --retry 3 -o "$dst.part" "$url"
    if [ "$(head -c 4 "$dst.part" 2>/dev/null)" = "%PDF" ]; then mv "$dst.part" "$dst"
    else rm -f "$dst.part"; blocked+=("$name|$url"); fi
    sleep 2
  done <<'LIST'
https://irp.fas.org/doddir/army/atp3-50-21.pdf|ATP 3-50.21 Survival 2018
https://irp.fas.org/doddir/army/fm3-05-70.pdf|FM 3-05.70 Survival 2002
https://irp.fas.org/doddir/army/fm3-25-26.pdf|FM 3-25.26 Map Reading and Land Navigation 2005
https://irp.fas.org/doddir/army/tc3-21-76.pdf|TC 3-21.76 Ranger Handbook 2017
https://irp.fas.org/doddir/army/tc3-21-60.pdf|TC 3-21.60 Visual Signals 2017 (hand and arm signals)
https://irp.fas.org/doddir/army/atp3-90-97.pdf|ATP 3-90.97 Mountain Warfare and Cold Weather Operations 2016
https://irp.fas.org/doddir/army/attp3-97-11.pdf|ATTP 3-97.11 Cold Region Operations 2011
https://irp.fas.org/doddir/army/tc3-97-61.pdf|TC 3-97.61 Military Mountaineering 2012
https://irp.fas.org/doddir/army/atp3-21-18.pdf|ATP 3-21.18 Foot Marches 2022
https://irp.fas.org/doddir/army/atp4-02-83.pdf|ATP 4-02.83 Treatment of Nuclear and Radiological Casualties
https://irp.fas.org/doddir/army/fm3-11-5.pdf|FM 3-11.5 CBRN Decontamination
https://apps.dtic.mil/sti/pdfs/ADA433435.pdf|TB MED 508 Prevention and Management of Cold-Weather Injuries 2005
LIST
  if [ ${#blocked[@]} -gt 0 ]; then
    echo; echo "These sites sent a 'check you're a person' page instead of the PDF. Open each link in a browser,"
    echo "save the PDF into:  $shelf   (any file name is fine):"
    for b in "${blocked[@]}"; do echo "   ${b%%|*}"; echo "      ${b#*|}"; done
  fi
  echo; echo "Back in SPUD it offers to add the new books to the search."
  exit 0
fi

if [ "${1:-}" = "--borden-skim" ]; then
  dest="${2:-$HOME/Downloads}"
  echo "== Borden Institute textbooks -> $dest"
  zim "$dest" medcoe.army.mil_en_borden medcoe.army.mil_en_borden_2026-12c.zim 6 || exit 1
  f=$(ls "$dest"/medcoe.army.mil_en_borden_*.zim | tail -1)
  [ -f "$SKIM" ] || { echo "spud-zim-skim.py not found next to this script."; exit 1; }
  python3 -c "import libzim" 2>/dev/null || pip install --user --break-system-packages libzim
  KEYS="emergency war surgery, harsh environment, cold, frostbite, hypotherm, heat illness, heat stress, heat injur, hot environment, altitude, mountain, \
preventive medicine, field sanitation, water, infectious, fundamentals of military medicine, combat casualty, \
casualty care, trauma, wound, burn, fracture, hemorrhage, triage, first aid, nuclear, radiation, radiolog, \
chemical warfare, chemical, biological warfare, biological, toxin, venom, snake, dermatolog, ophthalm, eye injur, ocular, \
dental, anesthesia, pain management, combat stress, nutrition, environmental"
  if [ "${3:-}" = "--auto" ]; then       # from SPUD's Get more screen: extract onto the shelf, drop the archive
    shelf="$HOME/Documents/Survival Books/Military Medicine"
    python3 "$SKIM" "$f" --keys "$KEYS" --go "$shelf" && rm -f "$f"
    echo; echo "Done: the books are on the Military Medicine shelf. Back in SPUD it offers to add them to the search."; exit 0
  fi
  echo; echo "== What SPUD would keep"
  python3 "$SKIM" "$f" --keys "$KEYS"
  echo
  echo "Happy with that list? Extract them with:"
  echo "   python3 \"$SKIM\" \"$f\" --keys \"$KEYS\" --go \"$dest/Military Medicine\""
  echo "Every PDF with its title, to pick by hand:   python3 \"$SKIM\" \"$f\" --list \"$dest/borden-all.txt\""
  echo "Then copy the PDFs into the stick's 'Documents/Survival Books/Military Medicine' and delete $f"
  exit 0
fi

if [ "${1:-}" = "--armypubs" ]; then
  dest="${2:-$HOME/Downloads}"
  echo "== Army publications archive -> $dest"
  zim "$dest" armypubs_en_all armypubs_en_all_2024-12.zim 8 || exit 1
  f=$(ls "$dest"/armypubs_en_all_*.zim | tail -1)
  [ -f "$SKIM" ] || { echo "spud-zim-skim.py not found next to this script."; exit 1; }
  python3 -c "import libzim" 2>/dev/null || pip install --user --break-system-packages libzim
  if [ "${3:-}" = "--auto" ]; then
    shelf="$HOME/Documents/Survival Books/Military"
    python3 "$SKIM" "$f" --go "$shelf" && rm -f "$f" && mkdir -p "$HOME/.spud" && date > "$HOME/.spud/armypubs-done"   # Get more's "have it" mark
    echo; echo "Done: the manuals are on the Military shelf. Back in SPUD it offers to add them to the search."; exit 0
  fi
  echo; echo "== What SPUD would keep (reading the whole archive takes a while)"
  python3 "$SKIM" "$f"
  echo
  echo "Happy with that list? Extract them with:"
  echo "   python3 \"$SKIM\" \"$f\" --go \"$dest/Military\""
  echo "Every PDF with its title, to pick by hand:   python3 \"$SKIM\" \"$f\" --list \"$dest/armypubs-all.txt\""
  echo "Then copy $dest/Military into the stick's 'Documents/Survival Books' and delete $f"
  exit 0
fi

echo "== Military medicine (irp.fas.org)"
zim "$HOME/zim" irp.fas.org_en_military-medicine irp.fas.org_en_military-medicine_2026-10.zim 1
# Its manuals are PDFs packed inside the archive, which SPUD's Search and Ask can't read in there.
# Unpack them onto a shelf so they get indexed and open in the reader like any other book.
f=$(ls "$HOME"/zim/irp.fas.org_en_military-medicine_*.zim 2>/dev/null | tail -1)
shelf="$HOME/Documents/Survival Books/Military Medicine"
if [ -n "$f" ] && ! ls "$shelf"/*.pdf >/dev/null 2>&1; then
  echo "   unpacking its PDFs onto the Military Medicine shelf"
  if [ ! -f "$SKIM" ]; then echo "   !! spud-zim-skim.py isn't next to this script: Install update again"; FAILED=1
  else
    # the unpacker reads the archive with libzim; get it if this SPUD hasn't got it yet
    python3 -c "import libzim" 2>/dev/null || pip install --user --break-system-packages libzim 2>&1 | tail -1
    python3 "$SKIM" "$f" --all --go "$shelf" 2>&1 | tail -3
    if ls "$shelf"/*.pdf >/dev/null 2>&1; then echo "   on the shelf: $(ls "$shelf"/*.pdf | wc -l) manuals"
    else echo "   !! Couldn't unpack the manuals (see above). The archive is kept: run this again later."; FAILED=1; fi
  fi
fi
if [ "${1:-}" = "--borden" ]; then
  echo "== Borden Institute military medicine textbooks"
  zim "$HOME/zim" medcoe.army.mil_en_borden medcoe.army.mil_en_borden_2026-12c.zim 6
fi
if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
  exit 1
fi
echo
echo "Done. Back in SPUD it offers to add the new books to the search."
[ "${1:-}" = "--borden" ] && echo "The Borden textbooks are browsable in SpudNet's Library; Ask only sees their web pages, not PDFs inside."
exit 0
