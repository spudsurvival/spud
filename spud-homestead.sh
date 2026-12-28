#!/usr/bin/env bash
# spud-homestead.sh - growing, storing, hunting, trapping, hides, soap, and coping. About 60 MB.
# Run on the stick while online (or from SPUD's Get more screen). Safe to re-run.
#
# Shelves it fills (in SPUD's Library and on SpudNet's Books page):
#   Homestead / Garden and soil      Bailey's Manual of Gardening, Home Vegetable Gardening, War Gardens,
#                                    Burr's Field and Garden Vegetables (seed and propagation), composting,
#                                    soil improvement, manures, mushrooms, beekeeping
#   Homestead / Food storage         Home storage of fruits and vegetables: root cellars, pits, trenches
#   Homestead / Hunting and trapping Harding's trapping manuals, Deadfalls and Snares, Science of Trapping,
#                                    Home Taxidermy (skinning and tanning hides), bow hunting, leather
#   Homestead / Soap                 Soap-making manual
#   Mind and heart                   WHO's illustrated stress guide, Psychological First Aid field guide,
#                                    and three old comfort-and-coping classics
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD homestead download" bash "$0" "$@"

SB="$HOME/Documents/Survival Books"
WORK="$HOME/.spud/homestead"
HERE="$(cd "$(dirname "$0")" && pwd)"
CONV="$HERE/txt2pdf.py"; [ -f "$CONV" ] || CONV="$HOME/txt2pdf.py"
[ -f "$CONV" ] || { echo "txt2pdf.py not found - put it next to this script."; exit 1; }
G="Homestead/Garden and soil"; S="Homestead/Food storage"; T="Homestead/Hunting and trapping"
O="Homestead/Soap"; M="Mind and heart"; K="Mind and heart/Kids"; E="Homestead/Power and electricity"
for d in "$G" "$S" "$T" "$O" "$M" "$K" "$E"; do mkdir -p "$SB/$d"; done; mkdir -p "$WORK"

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

book() {  # book GUTENBERG-ID "Title" SHELF   (plain text made into a searchable PDF)
  local id="$1" name="$2" dir="$SB/$3"
  [ -f "$dir/$name.pdf" ] && { echo "   have: $name"; return; }
  get "https://www.gutenberg.org/cache/epub/$id/pg$id.txt" "$WORK/pg$id.txt" || return
  python3 -I "$CONV" "$WORK/pg$id.txt" "$dir/$name.pdf" "$name" >/dev/null && echo "   $name"
  sleep 2   # be polite to Gutenberg
}

pdf() {  # pdf URL "Title" SHELF   (already a PDF: keep only if it really is one)
  local url="$1" name="$2" dir="$SB/$3"
  [ -f "$dir/$name.pdf" ] && { echo "   have: $name"; return; }
  get "$url" "$WORK/$name.pdf" || return
  if [ "$(head -c 4 "$WORK/$name.pdf")" = "%PDF" ]; then cp "$WORK/$name.pdf" "$dir/$name.pdf" && echo "   $name"
  else rm -f "$WORK/$name.pdf"; echo "   !! $name: the site sent a web page instead of the PDF. Try later, or open"
       echo "      $url  in a browser and save it into  $dir"; fi
}

echo "== Garden and soil"
book 9550  "Manual of Gardening - L H Bailey"                              "$G"
book 7123  "Home Vegetable Gardening - Rockwell"                           "$G"
book 63013 "War Gardens - a pocket guide for home vegetable growers"       "$G"
book 21682 "Field and Garden Vegetables of America - Burr (seed, propagation)" "$G"
book 4342  "Organic Gardeners Composting - Solomon"                        "$G"
book 23682 "Crops and Methods for Soil Improvement - Agee"                 "$G"
book 27274 "Manures and the Principles of Manuring - Aikman"               "$G"
book 19448 "Talks on Manures - Harris"                                     "$G"
book 24944 "Mushrooms - how to grow them - Falconer"                       "$G"
book 51813 "The Bee-keepers Manual - Taylor"                               "$G"

echo "== Food storage and root cellars"
pdf "https://archive.lib.msu.edu/DMC/extension_publications/e1696/e1696-1982.pdf" \
    "Home Storage of Fruits and Vegetables - root cellars, pits, trenches (MSU)" "$S"
pdf "https://class.ucanr.edu/sites/default/files/2020-11/338856.pdf" \
    "Storing Vegetables and Fruits at Home (WSU)" "$S"

echo "== Hunting, trapping, skinning, hides"
book 34229 "Steel Traps - Harding"                                         "$T"
book 34110 "Deadfalls and Snares - Harding"                                "$T"
book 34098 "Science of Trapping - Kreps"                                   "$T"
book 34093 "Mink Trapping - Harding"                                       "$T"
book 34501 "Wolf and Coyote Trapping - Harding"                            "$T"
book 23259 "Home Taxidermy - skinning and tanning hides - Farnham"         "$T"
book 8084  "Hunting with the Bow and Arrow - Pope (making bows too)"       "$T"
book 57548 "The Principles of Leather Manufacture - Procter"               "$T"

echo "== Power and electricity (solar, batteries, wiring)"
pdf "https://digital.library.unt.edu/ark:/67531/metadc738778/m2/1/high_res_d/808812.pdf" \
    "Photovoltaic Power Systems and the Electrical Code - Suggested Practices (Sandia)" "$E"
pdf "https://www.osti.gov/servlets/purl/6055164" \
    "Photovoltaic Stand-Alone Systems - Engineering Design Handbook (DOE-NASA)" "$E"
book 27257 "Electricity for the Farm - dynamos, water wheels, batteries, wiring - Anderson" "$E"
book 63207 "The Boy Electrician - Morgan"                                     "$E"
book 38384 "Hawkins Electrical Guide 1 - batteries, dynamos, wiring"          "$E"

echo "== Soap"
book 34114 "Soap-making Manual - Thomssen"                                 "$O"

echo "== Mind and heart"
pdf "https://digitallibrary.un.org/record/3861161/files/whodoingwhatmattersntimesstress.pdf" \
    "Doing What Matters in Times of Stress - WHO illustrated guide" "$M"
pdf "https://www.ptsd.va.gov/disaster_events/for_providers/PFA/PFA_2ndEditionwithappendices.pdf" \
    "Psychological First Aid - Field Operations Guide (National Center for PTSD)" "$M"
book 2680  "Meditations - Marcus Aurelius"                                 "$M"
book 45109 "The Enchiridion - Epictetus"                                   "$M"
book 4507  "As a Man Thinketh - James Allen"                               "$M"

echo "== Mind and heart: kids (worries, anxiety, tics, after a scare)"
pdf "https://www.nimh.nih.gov/sites/default/files/documents/health/publications/children-and-mental-health/children-and-mental-health.pdf" \
    "Children and Mental Health - Is This Just a Stage (NIMH)" "$K"
pdf "https://hazards.colorado.edu/uploads/freeform/sma12-4732.pdf" \
    "Tips for Talking With and Helping Children Cope After a Disaster (SAMHSA)" "$K"
pdf "https://www.ninds.nih.gov/sites/default/files/2025-05/tourette-syndrome.pdf" \
    "Tourette Syndrome and Tics - Fact Sheet (NINDS)" "$K"
pdf "https://stacks.cdc.gov/view/cdc/55585/cdc_55585_DS1.pdf" \
    "Tics and Tourette Syndrome - What Parents Should Know (CDC)" "$K"

if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
  exit 1
fi
echo
echo "Done. Back in SPUD it offers to add the new books to the search. New shelves: Homestead (with Power and electricity), and Mind and heart (with Kids inside it)."
echo "Downloads are cached in $WORK - delete that folder afterwards to get the space back."
