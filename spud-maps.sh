#!/usr/bin/env bash
# spud-maps.sh - offline maps for SPUD. Needs internet once; afterwards the map works with none.
#
#   bash spud-maps.sh                  Alberta and BC, street level (about 2-4 GB)
#   bash spud-maps.sh alberta          just Alberta        (also: bc, prairies, yukon, canada-west)
#   bash spud-maps.sh alberta 13       less detail, much smaller (zoom 13 shows towns and main roads; 15 shows every street)
#   bash spud-maps.sh --kit            only the map viewer (if the maps came from another SPUD)
#
# The map is cut from Protomaps' daily OpenStreetMap build, so it's current to this week. Phones and laptops
# open it at spudnet.net/map (SPUD's Share Wi-Fi, W), and Plant / Sync carry it to other SPUDs.
set -u
MAPS="$HOME/maps"; KIT="$HOME/spud-map"; BIN="$HOME/.spud/bin"
REGION="${1:-alberta-bc}"; MAXZ="${2:-15}"
mkdir -p "$MAPS" "$KIT/lib" "$KIT/sprites" "$BIN"
say() { printf '\n== %s\n' "$*"; }
get() { curl -fL --retry 4 --retry-delay 3 -C - -o "$2.part" "$1" && mv "$2.part" "$2"; }

# ---- 1. the viewer (about 15 MB): MapLibre, PMTiles, the Protomaps style, label fonts, map icons
say "Map viewer"
CDN="https://cdn.jsdelivr.net"
[ -s "$KIT/lib/maplibre-gl.js" ] || get "$CDN/npm/maplibre-gl@5/dist/maplibre-gl.js" "$KIT/lib/maplibre-gl.js"
[ -s "$KIT/lib/maplibre-gl.css" ] || get "$CDN/npm/maplibre-gl@5/dist/maplibre-gl.css" "$KIT/lib/maplibre-gl.css"
[ -s "$KIT/lib/pmtiles.js" ] || get "$CDN/npm/pmtiles@4/dist/pmtiles.js" "$KIT/lib/pmtiles.js"
[ -s "$KIT/lib/basemaps.js" ] || get "$CDN/npm/@protomaps/basemaps@5/dist/basemaps.js" "$KIT/lib/basemaps.js"
ASSETS="$CDN/gh/protomaps/basemaps-assets@main"
for f in light.json light.png light@2x.json light@2x.png; do
  [ -s "$KIT/sprites/$f" ] || get "$ASSETS/sprites/v4/$f" "$KIT/sprites/$f"
done
CFG=$(mktemp)
for font in "Noto Sans Regular" "Noto Sans Medium" "Noto Sans Italic"; do
  mkdir -p "$KIT/fonts/$font"; enc=${font// /%20}
  for ((a = 0; a < 65536; a += 256)); do
    r="$a-$((a + 255))"
    [ -s "$KIT/fonts/$font/$r.pbf" ] || printf 'url = "%s"\noutput = "%s"\n' "$ASSETS/fonts/$enc/$r.pbf" "$KIT/fonts/$font/$r.pbf" >> "$CFG"
  done
done
if [ -s "$CFG" ]; then
  echo "Label fonts: $(grep -c '^url' "$CFG") small files..."
  curl -fsSL --retry 3 -Z --parallel-max 12 -K "$CFG" || curl -fsSL --retry 3 -K "$CFG"   # older curl: one at a time
fi
rm -f "$CFG"
ok=yes
for f in maplibre-gl.js maplibre-gl.css pmtiles.js basemaps.js; do [ -s "$KIT/lib/$f" ] || ok=no; done
[ -s "$KIT/fonts/Noto Sans Regular/0-255.pbf" ] || ok=no
[ $ok = yes ] && echo "Map viewer: OK" || { echo "!! Map viewer incomplete. Run this again to finish it."; exit 1; }
[ "$REGION" = "--kit" ] && exit 0

# ---- 2. the tool that cuts an area out of the world map
say "Map cutter (pmtiles)"
PMT="$BIN/pmtiles"
if ! "$PMT" version >/dev/null 2>&1; then
  V=$(curl -fsSL https://api.github.com/repos/protomaps/go-pmtiles/releases/latest | grep -o '"tag_name": *"v[^"]*' | grep -o 'v[0-9.]*$')
  V=${V:-v1.31.2}
  T=$(mktemp -d)
  get "https://github.com/protomaps/go-pmtiles/releases/download/$V/go-pmtiles_${V#v}_Linux_x86_64.tar.gz" "$T/pmt.tgz" \
    && tar -xzf "$T/pmt.tgz" -C "$T" && install -m 755 "$T/pmtiles" "$PMT"
  rm -rf "$T"
fi
"$PMT" version >/dev/null 2>&1 || { echo "!! Couldn't get the pmtiles tool. Check the internet and run this again."; exit 1; }
echo "pmtiles: OK"

# ---- 3. the map
case "$REGION" in
  alberta-bc)  BBOX="-139.06,48.30,-110.00,60.00" ;;
  alberta)     BBOX="-120.00,48.99,-110.00,60.00" ;;
  bc)          BBOX="-139.06,48.30,-114.05,60.00" ;;
  prairies)    BBOX="-120.00,48.99,-89.00,60.00" ;;
  yukon)       BBOX="-141.00,60.00,-123.80,69.65" ;;
  canada-west) BBOX="-141.00,48.30,-101.36,69.65" ;;
  *,*,*,*)     BBOX="$REGION"; REGION="my-area" ;;          # your own box: west,south,east,north
  *) echo "Unknown area '$REGION'. Use alberta-bc, alberta, bc, prairies, yukon, canada-west, or west,south,east,north"; exit 1 ;;
esac
BUILD=$(curl -fsSL https://build-metadata.protomaps.dev/builds.json | grep -o '"key":"[0-9]*\.pmtiles"' | tail -1 | grep -o '[0-9]*\.pmtiles')
[ -n "$BUILD" ] || { echo "!! Couldn't find the latest world map build. Check the internet and run this again."; exit 1; }
SRC="https://build.protomaps.com/$BUILD"
OUT="$MAPS/$REGION.pmtiles"
say "Map: $REGION, zoom 0-$MAXZ, from world build ${BUILD%.pmtiles}"
echo "Working out the size..."
"$PMT" extract "$SRC" "$OUT.part" --bbox="$BBOX" --maxzoom="$MAXZ" --dry-run 2>&1 | grep -iE "total|size|bytes" | tail -3
FREE=$(df -B1 --output=avail "$MAPS" | tail -1)
echo "Free here: $((FREE / 1024 / 1024 / 1024)) GB"
if [ -t 0 ]; then read -r -p "Download it? [Y/n] " a; case "$a" in n*|N*) exit 0 ;; esac; fi
echo "Downloading (this can take a while; if it stops, run it again)..."
rm -f "$OUT.part"
if "$PMT" extract "$SRC" "$OUT.part" --bbox="$BBOX" --maxzoom="$MAXZ" --download-threads=4; then
  mv "$OUT.part" "$OUT"
  say "Done: $OUT ($(du -h "$OUT" | cut -f1))"
  echo "Open it from any phone or laptop on SPUD's Wi-Fi: spudnet.net/map  (SPUD: W, Share Wi-Fi)"
else
  echo "!! The download didn't finish. Run this again to start it over."; exit 1
fi
