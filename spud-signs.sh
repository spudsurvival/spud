#!/usr/bin/env bash
# SPUD: pictures for the Sign language guide (ASL alphabet and numbers).
# Drawings: "Deaf Alphabet" set on freesvg.org, CC0 / public domain (from Wikimedia Commons' Gallaudet chart).
set -u
K="$HOME/spud-knowledge"; [ -d "$K" ] || K="$HOME/Documents/Survival Books/spud-knowledge"
D="$K/signs"; mkdir -p "$D"
echo "==== Sign language pictures ===="
echo "(Ctrl+C stops it; running it again later carries on where it stopped)"
echo
command -v curl >/dev/null || { echo "!! curl is missing (sudo apt install curl)"; exit 1; }
fails=0; got=0
for ch in a b c d e f g h i j k l m n o p q r s t u v w x y z 1 2 3 4 5 6 7 8 9; do
  { [ -s "$D/$ch.svg" ] || [ -s "$D/$ch.png" ]; } && { got=$((got+1)); continue; }
  page=$(curl -fsSL --max-time 30 "https://freesvg.org/deaf-alphabet-$ch") || { echo "!! $ch: page didn't load"; fails=$((fails+1)); continue; }
  id=$(printf '%s' "$page" | grep -o '/download/[0-9]\+' | head -1 | grep -o '[0-9]\+$')
  [ -n "$id" ] || { echo "!! $ch: no download link on the page"; fails=$((fails+1)); continue; }
  UA="SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)"
  ok=""
  # 1) the SVG itself (may arrive gzipped: --compressed unpacks it)
  if curl -fsSL --compressed -A "$UA" -e "https://freesvg.org/deaf-alphabet-$ch" --max-time 60 \
       "https://freesvg.org/download/$id" -o "$D/.$ch.part" 2>/dev/null; then
    if grep -qi "<svg" "$D/.$ch.part"; then mv "$D/.$ch.part" "$D/$ch.svg"; ok=svg
    elif [ "$(head -c 4 "$D/.$ch.part" | od -An -tx1 | tr -d ' \n')" = "89504e47" ]; then mv "$D/.$ch.part" "$D/$ch.png"; ok=png; fi
  fi
  # 2) the site's own PNG version
  if [ -z "$ok" ] && curl -fsSL -A "$UA" -e "https://freesvg.org/deaf-alphabet-$ch" --max-time 60 \
       "https://freesvg.org/converts/$id/300" -o "$D/.$ch.part" 2>/dev/null \
     && [ "$(head -c 4 "$D/.$ch.part" | od -An -tx1 | tr -d ' \n')" = "89504e47" ]; then
    mv "$D/.$ch.part" "$D/$ch.png"; ok=png
  fi
  if [ -n "$ok" ]; then got=$((got+1)); echo "   $ch ($ok)"
  else
    what=$(head -c 120 "$D/.$ch.part" 2>/dev/null | tr -c '[:print:]' ' ')
    rm -f "$D/.$ch.part"; echo "!! $ch: download failed${what:+ (the site sent: $what)}"; fails=$((fails+1))
    [ $fails -ge 3 ] && [ $got -eq 0 ] && { echo "!! Stopping: the site isn't giving out the pictures right now. Try again later."; break; }
  fi
  sleep 1                                   # be gentle with a free site
done
cat > "$D/LICENSE.txt" <<'TXT'
ASL fingerspelling drawings: "Deaf Alphabet" set from freesvg.org, released CC0 (public domain),
originally from Wikimedia Commons (Asl_alphabet_gallaudet_ann.svg). Free to copy and share.
TXT
echo
echo "$got of 35 pictures here (A to Z, 1 to 9)."
[ $fails -eq 0 ] || { echo "!! $fails didn't download. Run it again later; it only fetches what's missing."; exit 1; }
echo "Done. They show in T > Field tools > Sign language (P) and at spudnet.net/signs."
exit 0
