#!/usr/bin/env bash
# spud-rv.sh - RV and camper repair: the makers' own service manuals. About 75 MB.
# Run on the stick while online (or from SPUD's Get more screen). Safe to re-run.
#
# Shelves it fills (in SPUD's Library and on SpudNet's Books page):
#   RV and camper / Water heaters      Suburban and Atwood (Dometic) service and training manuals, DSI troubleshooting
#   RV and camper / Fridges            Dometic diagnostic service manual, Norcold owner's manual
#   RV and camper / Furnaces           Suburban service manuals, Atwood Hydro Flame, a no-heat flowchart
#   RV and camper / Air conditioners   Dometic Penguin, Brisk, Blizzard rooftop units
#   RV and camper / Slide-outs, jacks  Lippert In-Wall (Schwintek) and through-frame troubleshooting, manual override
#   RV and camper / 12-volt power      WFCO converters and power centers
#   RV and camper / Generators         Onan QG 4000 operator manual, Onan diesel service manual
# The symptom guide (rv-repair) is in spud-knowledge and comes with SPUD itself.
set -u
command -v termux-wake-lock >/dev/null && termux-wake-lock   # Android: keep the Wi-Fi awake (no systemd there)
[ "${SPUD_INHIBITED:-}" ] || ! command -v systemd-inhibit >/dev/null || exec env SPUD_INHIBITED=1 systemd-inhibit --what=sleep:idle --why="SPUD RV manuals download" bash "$0" "$@"

SB="$HOME/Documents/Survival Books"
WORK="$HOME/.spud/rv"
UA="SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)"
R="RV and camper"
W="$R/Water heaters"; F="$R/Fridges"; H="$R/Furnaces"; A="$R/Air conditioners"
S="$R/Slide-outs, jacks and frames"; E="$R/12-volt power and converters"; G="$R/Generators"
for d in "$W" "$F" "$H" "$A" "$S" "$E" "$G"; do mkdir -p "$SB/$d"; done; mkdir -p "$WORK"

get() {  # get URL FILE  - resumes, retries, skips if done
  local url="$1" out="$2" n
  [ -f "$out" ] && return 0
  for n in 1 2 3 4; do
    echo "   $(basename "$out")"
    curl -fL -A "$UA" --progress-bar --retry 5 --retry-delay 5 -C - -o "$out.part" "$url" && { mv "$out.part" "$out"; return 0; }
    sleep 5
  done
  rm -f "$out.part"; echo "   !! couldn't get $url - run the script again later"; FAILED=1; return 1
}

pdf() {  # pdf URL "Title" SHELF   (keep only if it really is a PDF)
  local url="$1" name="$2" dir="$SB/$3"
  [ -f "$dir/$name.pdf" ] && { echo "   have: $name"; return; }
  get "$url" "$WORK/$name.pdf" || return
  if [ "$(head -c 4 "$WORK/$name.pdf")" = "%PDF" ]; then mv "$WORK/$name.pdf" "$dir/$name.pdf" && echo "   $name"
  else rm -f "$WORK/$name.pdf"; echo "   !! $name: the site sent a web page instead of the PDF. Try later, or open"
       echo "      $url  in a browser and save it into  $dir"; fi
}

echo "== Water heaters"
pdf "https://manuals.adventurerv.net/manuals/service-manual.pdf" \
    "Suburban Water Heaters Service Manual - DSI and Gas-Electric (1996)" "$W"
pdf "https://manuals.heartlandowners.org/manuals/Plumbing/Wtr_Heater/Suburban/Suburban%20Water-Heater%20Service%2012-Ga.-DSI-GasElcetric-WRelay-Kit-SW12DEL.pdf" \
    "Suburban Water Heater Service and Training Manual" "$W"
pdf "https://InspectAPedia.com/plumbing/Atwood-Water-Heater-Manual.pdf" \
    "Atwood Water Heaters Service Manual" "$W"
pdf "https://archive.org/download/manualsonline-id-3f2cace3-81e7-4fb0-8be7-b51f580cf60a/3f2cace3-81e7-4fb0-8be7-b51f580cf60a.pdf" \
    "Atwood Water Heater Service Manual 2004" "$W"
pdf "https://forestriverinc.com/files/Component-Manuals/Appliance/Suburban%20-%20Water%20Heaters%20ALL%20MODELS%20Operation%20Manual.pdf" \
    "Suburban Water Heaters - All Models Operation Manual" "$W"
pdf "https://forestriverinc.com/files/Component-Manuals/Appliance/Dometic%20(Atwood)%20-%20Water%20Heater%20Model%204,%206,%2010%20Operation%20Manual.pdf" \
    "Dometic Atwood Water Heater 4-6-10 Gallon Operation Manual" "$W"

echo "== Fridges"
pdf "https://archive.org/download/manualsonline-id-e9238772-bdde-4f58-aa35-381d57cc175c/e9238772-bdde-4f58-aa35-381d57cc175c.pdf" \
    "Dometic RM7030 RM7732 Refrigerator Diagnostic Service Manual" "$F"
pdf "https://www.forestriverinc.com/brochures/0000/0000RefrigeratorNORCOLDN611VN811VManual.pdf" \
    "Norcold N611v N811v Refrigerator Installation and Owners Manual" "$F"

echo "== Furnaces"
pdf "https://manuals.heartlandowners.org/manuals/Heating-Cooling/Furnace/Suburban/Suburban%20FURNACE_Service-and-Training-Manual-11-05-2015.pdf" \
    "Suburban RV Furnaces Service and Training Manual (2015)" "$H"
pdf "https://atctrailers.com/wp-content/uploads/2025/04/Suburban_Service_Manual.pdf" \
    "Suburban RV Furnaces Service Manual - NT SF DD series" "$H"
pdf "https://www.BuildItSolar.com/Projects/Vehicles/PMRV/Furnace/Manual%20-%20Atwood%20Furnace%207900-II%208012-II%208500-IV%208900-III.pdf" \
    "Atwood Hydro Flame Furnace 7900 8012 8500 8900 Users Manual" "$H"
pdf "https://blog.campingworld.com/wp-content/uploads/2023/02/Furnace.pdf" \
    "Furnace Not Working - Troubleshooting Flowchart (Dometic and Suburban)" "$H"

echo "== Air conditioners"
pdf "https://www.dometic.com/externalassets/dometic-penguin-ii-13-5k_107760.pdf" \
    "Dometic Rooftop Air Conditioner Penguin Brisk Blizzard - Installation and Operation" "$A"
pdf "https://www.dometic.com/externalassets/15k-btu_9105306031_81277.pdf" \
    "Dometic Brisk Air 15K Air Distribution Box - Installation and Operation" "$A"

echo "== Slide-outs, jacks and frames"
pdf "https://forestriverinc.com/files/Component-Manuals/Slide%20Room/Lippert%20-%20Slide%20Out%20Model%20In-Wall%20(Schwintek)%20Troubleshooting%20Manual.pdf" \
    "Lippert In-Wall Schwintek Slide-Out Troubleshooting Manual" "$S"
pdf "https://forestriverinc.com/files/Component-Manuals/Slide%20Room/Lippert%20-%20Slide%20Out%20Model%20In-Wall%20(Schwintek)%20Manual%20Override.pdf" \
    "Lippert In-Wall Schwintek Slide-Out Troubleshooting and Manual Override" "$S"
pdf "https://forestriverinc.com/files/Component-Manuals/Slide%20Room/Lippert%20-%20Slide%20Out%20Model%20Through%20Frame%20Electric%20Troubleshooting.pdf" \
    "Lippert Through Frame Electric Slide-Out Troubleshooting" "$S"
pdf "https://www.forestriverinc.com/brochures/0000/0000ChassisLippertManual.pdf" \
    "Lippert Towable RV Component Manual - frames jacks slides" "$S"

echo "== 12-volt power and converters"
pdf "https://forestriverinc.com/files/Component-Manuals/Electrical/WFCO%20-%20Power%20Converter%20Model%20WF-8900%20Series%20Operator%20Manual.pdf" \
    "WFCO WF-8900 Converter Power Center Operator Manual" "$E"
pdf "https://forestriverinc.com/files/Component-Manuals/Electrical/WFCO%20-%20Power%20Converter%20Model%20WF-9800%20Series%20Operator%27s%20Manual.pdf" \
    "WFCO WF-9800 Converter Operator Manual" "$E"

echo "== Generators"
pdf "https://www.cummins.com/sites/default/files/rv-manuals/0981-0159.pdf" \
    "Onan QG 4000 KY RV Generator Operator Manual" "$G"
pdf "https://www.cummins.com/sites/default/files/2024-10/0981-0522-i32-hdkax-service-manual.pdf" \
    "Onan QD Diesel HDKAx RV Generator Service Manual" "$G"

if [ "${FAILED:-0}" != 0 ]; then
  echo; echo "!! Some downloads didn't finish (see the !! lines above). Run this again later: it carries on where it stopped."
else
  echo; echo "Done. In SPUD: Library > RV and camper. Start with the symptom guide: SpudNet > Repair, or search 'rv repair'."
fi
