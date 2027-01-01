#!/usr/bin/env bash
# spud-mapdata.sh - Land and access layers for SPUD's map, for an area you pick: springs, water, huts, shelters,
# camps and help (everywhere), cell towers and terrain contours (Canada), and BC's rec sites, forest roads, parks,
# community wells, hospitals, RCMP, fire halls, ambulance, airports and a dated wildfire snapshot. A few MB
# (cell towers fetch a 75 MB national file once, kept for next time). Run while online (or from SPUD's Get more screen). Safe to re-run: it refreshes the same area.
# The work is done by spud-mapdata.py next to this script.
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock
HERE="$(cd "$(dirname "$0")" && pwd)"
PY="$HERE/spud-mapdata.py"; [ -f "$PY" ] || PY="$HOME/spud-mapdata.py"
[ -f "$PY" ] || { echo "!! spud-mapdata.py is missing: put it next to spud.py and run this again."; exit 1; }
command -v python3 >/dev/null || { echo "!! This needs python3."; exit 1; }
exec python3 "$PY" "$@"      # asks for the area when run where you can answer; otherwise uses the last one
