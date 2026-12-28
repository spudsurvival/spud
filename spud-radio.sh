#!/usr/bin/env bash
# spud-radio.sh - radio data kit for SPUD. Safe to re-run: skips what it already has.
#   1. Android apps on the take-away shelf (phones install them from SpudNet, no internet needed):
#        AndFlmsg  - Fldigi's text modes and message forms on Android (sourceforge.net/projects/fldigi)
#        Robot36   - receives and sends SSTV pictures (github.com/xdsopl/robot36)
#   2. The laptop programs as install files, so a SPUD with no internet can install them:
#        fldigi, flmsg, flamp, qsstv, direwolf  ->  ~/spud-debs/radio  (and installs them here too)
#   2b. Piper, a natural offline voice for the mayday beacon (MIT) -> ~/.spud/piper (Plant carries it)
#   3. CHIRP, the free radio programmer (GPL): newest build from archive.chirpmyradio.com
#        Linux AppImage -> runs here as  chirp  (and kept for other SPUDs: Plant and Get more carry it)
#        Windows and Mac installers, the Linux AppImage and the road channel list -> take-away shelf, so any
#        laptop on SpudNet can take CHIRP home
set -u
SHELF="$HOME/spudnet-shelf"; DEBS="$HOME/spud-debs/radio"
mkdir -p "$SHELF" "$DEBS"
fails=0
echo "==== Radio kit: CHIRP and more ===="
echo

fetch() {  # fetch URL FILE  - only keeps it if it arrived whole
  [ -s "$2" ] && { echo "   have: $(basename "$2")"; return 0; }
  echo "   $(basename "$2")"
  if curl -fL --retry 3 -A "${FETCH_UA:-SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)}" -o "$2.part" "$1"; then mv "$2.part" "$2"
  else rm -f "$2.part"; echo "   !! didn't download: $1"; fails=1; return 1; fi
}

echo "== Android apps for the take-away shelf"
# AndFlmsg: the author's builds live in fldigi's SourceForge files. SourceForge's ".../download" pages hand curl a
# waiting page, not the file, so go straight to its mirror system (two ways in), and check what arrived.
real() {  # real FILE MAGIC  - remove FILE if it doesn't start with MAGIC (a web page saved under the app's name)
  [ -f "$1" ] && [ "$(head -c ${#2} "$1")" != "$2" ] && { rm -f "$1"; return 1; }; return 0
}
sf() {  # sf PATH FILE MAGIC
  real "$2" "$3" || echo "   (removing an old copy of $(basename "$2") that was really a web page)"
  [ -s "$2" ] && { echo "   have: $(basename "$2")"; return 0; }
  local before=$fails
  # SourceForge hands browsers its "download starts shortly" page; a plain
  # download tool (curl, as itself) gets sent to the file. Named mirrors if the main way in is busy.
  local u m
  for u in "https://downloads.sourceforge.net/project/fldigi/$1" "https://master.dl.sourceforge.net/project/fldigi/$1?viasf=1" \
           $(for m in netcologne phoenixnap cfhcable versaweb freefr kumisystems; do echo "https://$m.dl.sourceforge.net/project/fldigi/$1?viasf=1"; done); do
    rm -f "$2.part"
    curl -fL --progress-bar --retry 2 --connect-timeout 15 -o "$2.part" "$u" && mv "$2.part" "$2" \
      && real "$2" "$3" && { fails=$before; echo "   got: $(basename "$2")"; return 0; }
    rm -f "$2" "$2.part"
  done
  echo "   !! $(basename "$2") didn't come down as the real file (SourceForge busy?): run it again later"; fails=1
}
sf "AndFlmsg/AndFlmsg_V1.5.0-20210812.apk" "$SHELF/AndFlmsg-1.5.0.apk" "PK"
sf "AndFlmsg/AndFlmsg_Quick_Start_Guide_V-1.5.0.pdf" "$SHELF/AndFlmsg-Quick-Start-Guide.pdf" "%PDF"
# USB radio sticks (RTL-SDR) on Android: RF Analyzer listens to FM, weather radio and more; the driver lets it
# use the stick. Both free (GPL) from F-Droid, which says which build is current.
fdroid() {  # fdroid PACKAGE NAME
  ls "$SHELF/$2"-*.apk >/dev/null 2>&1 && { echo "   have: $2"; return 0; }
  vc=$(curl -fsL --retry 2 "https://f-droid.org/api/v1/packages/$1" 2>/dev/null | grep -o '"suggestedVersionCode":[0-9]*' | grep -o '[0-9]*$')
  [ -n "$vc" ] || { echo "   !! couldn't ask F-Droid about $2: run this again later"; fails=1; return 1; }
  fetch "https://f-droid.org/repo/${1}_${vc}.apk" "$SHELF/$2-$vc.apk" && real "$SHELF/$2-$vc.apk" "PK"
}
fdroid com.mantz_it.rfanalyzer RF-Analyzer
fdroid marto.rtl_tcp_andro Rtl-sdr-driver

# Robot36: newest release on GitHub
if ! ls "$SHELF"/Robot36-*.apk >/dev/null 2>&1; then
  url=$(curl -fsSL https://api.github.com/repos/xdsopl/robot36/releases/latest | grep -o '"browser_download_url": *"[^"]*\.apk"' | head -1 | grep -o 'https://[^"]*')
  if [ -n "$url" ]; then fetch "$url" "$SHELF/Robot36-$(basename "$url")"
  else echo "   !! couldn't find the Robot36 app on GitHub"; fails=1; fi
else echo "   have: Robot36"; fi

echo
echo "== Laptop programs (and their install files, for SPUDs with no internet)"
PKGS="fldigi flmsg flamp qsstv direwolf espeak-ng rtl-sdr gqrx-sdr python3-serial"   # espeak-ng: the beacon's voice; rtl-sdr, gqrx: USB radio sticks
on_phone=0
[ -n "${TERMUX_VERSION:-}" ] && on_phone=1
case "${PREFIX:-}" in *com.termux*) on_phone=1 ;; esac
if [ $on_phone = 1 ]; then
  echo "   (skipped: this is a phone or tablet. These are laptop programs; install AndFlmsg and Robot36 from the shelf.)"
elif command -v apt-get >/dev/null && command -v sudo >/dev/null; then
  sudo apt-get install -y $PKGS >/dev/null && echo "   installed here: $PKGS" || { echo "   !! couldn't install $PKGS here"; fails=1; }
  # every package they need, so another SPUD of the same Pop!_OS can install them with no internet
  deps=$(apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances $PKGS \
         | grep '^[a-zA-Z0-9]' | sort -u)
  # all at once is quick, but one package apt can't fetch spoils the lot: then one at a time
  (cd "$DEBS" && { apt-get download $deps >/dev/null 2>&1 || for d in $deps; do apt-get download "$d" >/dev/null 2>&1; done; })
  n=$(ls "$DEBS"/*.deb 2>/dev/null | wc -l)
  [ "$n" -gt 0 ] && echo "   install files kept: $n in ~/spud-debs/radio ($(du -sh "$DEBS" | cut -f1))" || { echo "   !! couldn't keep the install files"; fails=1; }
fi

echo "== Natural voice for the mayday beacon (Piper, free, open source)"
# espeak-ng sounds like a robot, and a mayday has to be understood through a cheap radio speaker. Piper sounds
# like a person and runs fast even on old laptops, with no internet. SPUD uses Pied's Piper if it finds one, and
# keeps its own copy in ~/.spud/piper so Plant carries it to other SPUDs.
PD="$HOME/.spud/piper"
SP="$(dirname "$0")/spud.py"; [ -f "$SP" ] || SP="$HOME/spud.py"
if [ $on_phone = 0 ] && [ ! -x "$PD/bin/piper" ] && [ -f "$SP" ] && got=$(python3 "$SP" --adopt-voice 2>/dev/null); then
  echo "   took the voice this laptop already has: $got (nothing to download)"
fi
if [ $on_phone = 1 ]; then
  echo "   (skipped: phones and tablets use their own voice)"
elif [ -x "$PD/bin/piper" ] && ls "$PD"/voices/*.onnx >/dev/null 2>&1; then
  echo "   have: Piper and $(basename "$(ls "$PD"/voices/*.onnx | head -1)" .onnx)"
else
  case "$(uname -m)" in x86_64) PA=x86_64 ;; aarch64|arm64) PA=aarch64 ;; armv7l) PA=armv7l ;; *) PA="" ;; esac
  if [ -z "$PA" ]; then echo "   (no Piper build for this kind of computer: SPUD keeps using espeak-ng)"
  else
    mkdir -p "$PD/voices" "$DEBS"
    if [ ! -x "$PD/bin/piper" ] && fetch "https://github.com/rhasspy/piper/releases/download/2023.11.14-2/piper_linux_$PA.tar.gz" "$DEBS/piper_linux_$PA.tar.gz"; then
      tmp=$(mktemp -d) && tar xzf "$DEBS/piper_linux_$PA.tar.gz" -C "$tmp" && rm -rf "$PD/bin" && mv "$tmp/piper" "$PD/bin" && rm -rf "$tmp" \
        && echo "   Piper ready" || { echo "   !! couldn't unpack Piper"; fails=1; }
    fi
    V=https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/lessac/medium/en_US-lessac-medium.onnx
    ls "$PD"/voices/*.onnx >/dev/null 2>&1 || { fetch "$V.json" "$PD/voices/en_US-lessac-medium.onnx.json" && fetch "$V" "$PD/voices/en_US-lessac-medium.onnx"; }
    if [ -x "$PD/bin/piper" ] && [ -s "$PD/voices/en_US-lessac-medium.onnx" ]; then
      echo "Piper is working." | LD_LIBRARY_PATH="$PD/bin" "$PD/bin/piper" --model "$PD/voices/en_US-lessac-medium.onnx" \
        --espeak_data "$PD/bin/espeak-ng-data" --output_file "$PD/test.wav" >/dev/null 2>&1 && [ -s "$PD/test.wav" ] \
        && echo "   the beacon now speaks with a natural voice (test: Health check)" || { echo "   !! Piper didn't speak on this computer: SPUD keeps using espeak-ng"; fails=1; }
      rm -f "$PD/test.wav"
    fi
  fi
fi

echo "== CHIRP radio programmer (free, open source)"
CH="$DEBS/chirp"; mkdir -p "$CH"
CA=https://archive.chirpmyradio.com/chirp_next
# the newest build: a folder per build date (next-YYYYMMDD); look inside it for each computer's file
# CHIRP's site checks for a person (Cloudflare) before it hands anything out, so a browser download works where
# a script can't: take any CHIRP files already in Downloads first.
DL="$HOME/Downloads"; [ $on_phone = 1 ] && DL="$HOME/storage/downloads"
for f in "$DL"/[Cc]hirp-*.AppImage; do
  [ -f "$f" ] || continue; rm -f "$CH"/*.AppImage; mv "$f" "$CH/" && chmod +x "$CH/$(basename "$f")" && echo "   took $(basename "$f") from Downloads"
done
for f in "$DL"/[Cc]hirp-*.whl; do                # CHIRP's Python version: what SpudNet's Program a radio page drives
  [ -f "$f" ] || continue; rm -f "$CH"/*.whl; mv "$f" "$CH/" && echo "   took $(basename "$f") from Downloads"
done
w=$(ls -t "$CH"/*.whl 2>/dev/null | head -1)
if [ -n "$w" ] && [ $on_phone = 0 ]; then
  if [ ! -f "$HOME/.spud/chirp-lib/.from" ] || [ "$(cat "$HOME/.spud/chirp-lib/.from")" != "$(basename "$w")" ]; then
    rm -rf "$HOME/.spud/chirp-lib"; mkdir -p "$HOME/.spud/chirp-lib"
    python3 -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$w" "$HOME/.spud/chirp-lib" \
      && basename "$w" > "$HOME/.spud/chirp-lib/.from" && echo "   CHIRP for phones: ready (SpudNet > Program a radio)" \
      || { echo "   !! couldn't unpack $(basename "$w")"; fails=1; }
  fi
fi
# The radio drivers the Program a radio page uses (laptops and tablets): CHIRP's own code from GitHub, which needs no
# browser check. A .whl from CHIRP's site (above) takes over if someone drops one in Downloads.
if [ ! -d "$HOME/.spud/chirp-lib/chirp" ]; then
  echo "   CHIRP's radio drivers (for Program a radio): from CHIRP's own code on GitHub"
  src="$CH/chirp-source.zip"
  if curl -fL --progress-bar --speed-limit 1000 --speed-time 60 --retry 2 -o "$src.part" \
       https://github.com/kk7ds/chirp/archive/refs/heads/master.zip && mv "$src.part" "$src"; then
    rm -rf "$HOME/.spud/chirp-lib.new"
    if python3 - "$src" "$HOME/.spud/chirp-lib.new" <<'PY'
import os, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); out = sys.argv[2]
for n in z.namelist():
    top, _, rest = n.partition("/")
    if rest.startswith("chirp/") and not n.endswith("/"):
        p = os.path.join(out, rest); os.makedirs(os.path.dirname(p), exist_ok=True)
        open(p, "wb").write(z.read(n))
sys.exit(0 if os.path.isfile(os.path.join(out, "chirp", "drivers", "uv5r.py")) else 1)
PY
    then rm -rf "$HOME/.spud/chirp-lib"; mv "$HOME/.spud/chirp-lib.new" "$HOME/.spud/chirp-lib"
         echo "github chirp master" > "$HOME/.spud/chirp-lib/.from"
         echo "   CHIRP's radio drivers: ready (R > Program a radio)"
    else echo "   !! CHIRP's code came down damaged: run this again later"; fails=1; fi
  else rm -f "$src.part"; echo "   !! couldn't reach GitHub for CHIRP's radio drivers: run this again later"; fails=1; fi
else
  echo "   CHIRP's radio drivers: already here"
fi
if [ $on_phone = 1 ]; then
  echo "   (CHIRP's desktop program is for laptops: on a tablet, Program a radio does the job with the cable)"
else
for f in "$DL"/[Cc]hirp-*installer.exe "$DL"/[Cc]hirp-*.app.zip; do
  [ -f "$f" ] || continue; mv "$f" "$SHELF/" && echo "   took $(basename "$f") from Downloads, onto the take-away shelf"
done
UA="curl/$(curl -V 2>/dev/null | head -1 | awk '{print $2}')"      # curl, saying it's curl
newest=$(curl -fsL --retry 2 --connect-timeout 20 "$CA/" 2>/dev/null | grep -o 'next-[0-9]\{8\}' | sort -u | tail -1)
if [ -z "$newest" ]; then
  if ls "$CH"/*.AppImage >/dev/null 2>&1; then echo "   (couldn't reach the CHIRP site: keeping the copy already here)"
  elif [ $on_phone = 0 ] && apt-cache policy chirp 2>/dev/null | grep -q 'Candidate: [0-9]'; then
    echo "   couldn't reach archive.chirpmyradio.com: taking CHIRP from Ubuntu's own packages instead (an older build)"
    sudo apt-get install -y chirp >/dev/null 2>&1 && echo "   CHIRP installed: type  chirp" || { echo "   !! that didn't work either: run this again later"; fails=1; }
    ( cd "$DEBS" && apt-get download chirp >/dev/null 2>&1 ) || true
    echo "   (the newest CHIRP knows more radios: run this again later to try the CHIRP site)"
  elif [ -d "$HOME/.spud/chirp-lib/chirp" ]; then
    echo "   CHIRP's desktop program: its site wants a person, not a script (Program a radio works without it)"
  else echo "   !! couldn't reach archive.chirpmyradio.com: run this again later"; fails=1; fi
  ls "$CH"/*.AppImage >/dev/null 2>&1 || cat <<'CHIRPHOW'
   For CHIRP's own desktop program too (optional), get it in a web browser once:
     1. Open  https://chirpmyradio.com/projects/chirp/wiki/Download  (it links the newest build)
     2. Download the Linux AppImage (and, for other laptops, the Windows installer and the Mac .app.zip)
     3. Leave them in Downloads and run this kit again: it puts them in place.
CHIRPHOW
else
  list=$(curl -fsL --retry 2 -A "$UA" "$CA/$newest/" 2>/dev/null); FETCH_UA="$UA"
  pick() { echo "$list" | grep -o "href=\"[^\"]*$1\"" | head -1 | sed 's/^href="//; s/"$//; s#.*/##'; }
  app=$(pick '\.AppImage'); win=$(pick 'installer\.exe'); mac=$(pick '\.app\.zip')
  if [ -n "$app" ]; then
    if [ ! -s "$CH/$app" ]; then rm -f "$CH"/*.AppImage; fi            # one copy: the newest
    fetch "$CA/$newest/$app" "$CH/$app" && chmod +x "$CH/$app"
  else echo "   !! no Linux AppImage in $newest"; fails=1; fi
  for f in "$win" "$mac"; do
    [ -n "$f" ] || continue
    case "$f" in *installer.exe) old=("$SHELF"/[Cc]hirp-*installer.exe) ;; *) old=("$SHELF"/[Cc]hirp-*.app.zip) ;; esac
    for o in "${old[@]}"; do [ -e "$o" ] && [ "$(basename "$o")" != "$f" ] && rm -f "$o"; done
    fetch "$CA/$newest/$f" "$SHELF/$f"
  done
fi
fi    # (laptops only, from the drivers note above)
a=$(ls -t "$CH"/*.AppImage 2>/dev/null | head -1)
if [ -n "$a" ]; then
  for o in "$SHELF"/[Cc]hirp-*.AppImage; do [ -e "$o" ] && [ "$(basename "$o")" != "$(basename "$a")" ] && rm -f "$o"; done
  [ -e "$SHELF/$(basename "$a")" ] || cp "$a" "$SHELF/" 2>/dev/null
  if [ $on_phone = 0 ]; then
    # chirp: the AppImage, or unpacked on the fly where the system lacks FUSE (a common gap on new Ubuntu/Pop)
    mkdir -p "$HOME/.local/bin"
    cat > "$HOME/.local/bin/chirp" <<'CHIRPRUN'
#!/bin/sh
a=$(ls -t "$HOME"/spud-debs/radio/chirp/*.AppImage 2>/dev/null | head -1)
[ -n "$a" ] || { echo "CHIRP isn't on this SPUD yet: the Radio kit: CHIRP and more (G, Get more) fetches it."; exit 1; }
R="Before you change anything on a radio:

1. Radio > Download From Radio FIRST, and save that file.
   It's your backup, and it gives CHIRP the radio's own settings.
2. Open the channel list (AB_BC_Road_Channels_CHIRP.csv in SPUD's notes)
   and copy the channels you want into empty slots.
3. Radio > Upload To Radio.

Full steps: SPUD notes, Radio basics, 'How do I program a radio?'"
if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v zenity >/dev/null; then
  zenity --info --title="CHIRP: read the radio first" --no-wrap --text="$R" 2>/dev/null
else printf '\n%s\n\n' "$R"; fi
"$a" "$@" 2>/dev/null || exec "$a" --appimage-extract-and-run "$@"
CHIRPRUN
    chmod +x "$HOME/.local/bin/chirp"
    echo "   CHIRP is ready: in the desktop, open a terminal and type  chirp"
    # the programming cable shows up as a serial port; only the dialout group may use it
    if ! id -nG | grep -qw dialout && command -v sudo >/dev/null; then
      sudo usermod -aG dialout "$USER" && echo "   (you can use radio cables after you log out and back in once)"
    fi
  fi
fi
CSV="$(dirname "$0")/spud-knowledge/AB_BC_Road_Channels_CHIRP.csv"
[ -f "$CSV" ] || CSV="$HOME/spud-knowledge/AB_BC_Road_Channels_CHIRP.csv"
[ -f "$CSV" ] && cp "$CSV" "$SHELF/" && echo "   road channel list on the take-away shelf too"

echo
if [ $fails = 0 ]; then echo "Done. Phones get the apps at spudnet.net (Take-away shelf); the laptop has Fldigi and QSSTV in"
  echo "T > Field tools > Radio messages and pictures."
else echo "!! Some parts didn't download (above). Run it again later: it only fetches what's missing."; fi
exit $fails
