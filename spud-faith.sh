#!/usr/bin/env bash
# spud-faith.sh - scripture, daily readings, prayer and sermons for SPUD. Public domain, about 25 MB.
# Run on the stick while online (or from SPUD's Get more screen). Safe to re-run.
#     bash spud-faith.sh
#     bash spud-faith.sh --net /path/to/NET-bible.txt    also turn your own NET Bible text into a PDF
#
# Shelves it fills (in SPUD's Library and on SpudNet's Books page):
#   Faith / Bible                     World English Bible, King James, Douay-Rheims, Deuterocanon
#   Faith / Daily readings and prayer Spurgeon's Morning and Evening and Faith's Checkbook (a reading for
#                                     every day of the year), Book of Common Prayer, Murray, Bounds, a Kempis,
#                                     Brother Lawrence, Pilgrim's Progress, Augustine, Moody, Spurgeon
#   Faith / Quran                     Yusuf Ali, Pickthall and Shakir English translations side by side
#   Faith / Buddhism                  Dhammapada (Max Muller, 1881)
#   Faith / Hinduism                  Bhagavad Gita: The Song Celestial (Edwin Arnold, 1885)
#   Faith / Taoism                    Tao Te Ching (James Legge, 1891)
#   (each tradition's own scripture in an old public-domain translation: no modern or "new age" mixes)
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD faith download" bash "$0" "$@"

SB="$HOME/Documents/Survival Books/Faith"
WORK="$HOME/.spud/faith"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONV="$HERE/txt2pdf.py"; [ -f "$CONV" ] || CONV="$HOME/txt2pdf.py"
[ -f "$CONV" ] || { echo "txt2pdf.py not found - put it next to this script."; exit 1; }
mkdir -p "$SB/Bible" "$SB/Daily readings and prayer" "$SB/Quran" "$SB/Buddhism" "$SB/Hinduism" "$SB/Taoism" "$WORK"

get() {  # get URL FILE  - resumes, retries, skips if done
  local url="$1" out="$2" n
  [ -f "$out" ] && return 0
  for n in 1 2 3 4; do
    echo "   $(basename "$out")"
    curl -fL --progress-bar --retry 5 --retry-delay 5 -C - -o "$out.part" "$url" && { mv "$out.part" "$out"; return 0; }
    sleep 5
  done
  rm -f "$out.part"; echo "   !! couldn't get $url - run the script again later"; FAILED=1; return 1
}

book() {  # book URL "Title" SHELF
  local url="$1" name="$2" dir="$SB/$3" raw
  [ -f "$dir/$name.pdf" ] && { echo "   have: $name"; return; }
  raw="$WORK/$(echo "$url" | md5sum | cut -c1-12).txt"
  get "$url" "$raw" || return
  python3 -I "$CONV" "$raw" "$dir/$name.pdf" "$name" >/dev/null && echo "   $name"
  sleep 2   # be polite to the libraries
}

G=https://www.gutenberg.org/cache/epub
C=https://www.ccel.org/ccel

echo "== Bible"
book $G/8294/pg8294.txt   "World English Bible (modern, public domain)"   Bible
book $G/10/pg10.txt       "King James Bible"                              Bible
book $G/1581/pg1581.txt   "Douay-Rheims Bible (Catholic)"                 Bible
book $G/124/pg124.txt     "Deuterocanonical Books"                        Bible

echo "== Daily readings and prayer"
D="Daily readings and prayer"
book $C/s/spurgeon/morneve/cache/morneve.txt    "Morning and Evening - Spurgeon (a reading for every day)" "$D"
book $C/s/spurgeon/checkbook/cache/checkbook.txt "Faiths Checkbook - Spurgeon (a promise for every day)"   "$D"
book $G/29622/pg29622.txt "Book of Common Prayer"                         "$D"
book $C/m/murray/prayer/cache/prayer.txt "With Christ in the School of Prayer - Murray" "$D"
book $G/65115/pg65115.txt "Power Through Prayer - Bounds"                 "$D"
book $G/1653/pg1653.txt   "The Imitation of Christ - a Kempis"            "$D"
book $G/5657/pg5657.txt   "The Practice of the Presence of God - Brother Lawrence" "$D"
book $G/131/pg131.txt     "The Pilgrims Progress - Bunyan"                "$D"
book $G/3296/pg3296.txt   "Confessions - Augustine"                       "$D"
book $G/30449/pg30449.txt "The Way to God - Moody"                        "$D"
book $G/33015/pg33015.txt "The Overcoming Life and Other Sermons - Moody" "$D"
book $G/42518/pg42518.txt "Talks to Farmers - Spurgeon (sermons)"         "$D"

echo "== Quran"
book $G/16955/pg16955.txt "Quran - Yusuf Ali, Pickthall and Shakir translations side by side" Quran

echo "== Other traditions (old public-domain translations)"
book $G/2017/pg2017.txt   "Dhammapada - Max Muller translation (1881)"    Buddhism
book $G/2388/pg2388.txt   "Bhagavad Gita - The Song Celestial, Edwin Arnold (1885)" Hinduism
book $G/216/pg216.txt     "Tao Te Ching - James Legge translation (1891)" Taoism

if [ "${1:-}" = "--net" ] && [ -n "${2:-}" ]; then
  echo "== Your NET Bible"
  if [ -f "$2" ]; then
    python3 -I "$CONV" "$2" "$SB/Bible/NET Bible.pdf" "NET Bible" && echo "   NET Bible"
    echo "   (Hebrew and Greek letters in notes can't go in this simple PDF; the English is all there.)"
  else echo "   !! $2 not found"; fi
fi

if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
  exit 1
fi
echo
echo "Done. Back in SPUD it offers to add the new books to the search. The Faith shelves are in the Library and on SpudNet."
echo "Downloads are cached in $WORK - delete that folder afterwards to get the space back."
