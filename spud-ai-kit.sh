#!/usr/bin/env bash
# spud-ai-kit.sh  -  make SPUD's AI work on any laptop, not just this one.
#
# Run it while online:      bash ~/spud-ai-kit.sh     (or Get more > AI engine and small models)
# It looks at this machine's memory and graphics card and recommends the right models; Enter takes them.
# Works on laptops (asks for your password once, for drivers) and on Android in Termux.
#
# 1. Vulkan graphics drivers  (AMD, Intel, and older NVIDIA cards)
# 2. llama.cpp's official Vulkan build in ~/llama-vulkan
#    - runs on any graphics card, or on the processor alone
#    - checks the processor at start-up, so it won't crash on older CPUs
# 3. Small abliterated (refusals removed) models in ~/models
#    - Huihui Qwen3.5 4B abliterated  (2.7 GB)  for "potato" laptops: 8 GB RAM, no graphics card
#    - Huihui Qwen3.5 9B abliterated  (5.6 GB)  for 16 GB RAM laptops and 8 GB graphics cards
#    - Huihui Qwen3.5 2B abliterated  (1.3 GB)  comes by default (Enter), for 4 GB RAM machines
#    - Qwen3.5 0.8B, 8-bit            (0.8 GB)  comes by default (Enter), for phones and tablets (fits beside Android in 4 GB)
# 4. Optional, only if picked: Google Gemma 4 E4B (5.3 GB + 1 GB eyes) for other languages and photos
#    (16 GB laptops or an 8 GB graphics card; it keeps Google's refusals, unlike the ones above)
#
# Safe to run again: finished downloads are skipped, half-finished ones resume.
set -uo pipefail

VK_DIR="$HOME/llama-vulkan"
MODELS="$HOME/models"
HF=https://huggingface.co
say()  { printf '\n\033[1;32m== %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*"; }

say "Checking the internet"
if ! curl -sfI --max-time 15 "$HF" >/dev/null; then
  echo "Can't reach huggingface.co. Connect to the internet and run this again."; exit 1
fi
ANDROID=no; case "${PREFIX:-}" in *com.termux*) ANDROID=yes ;; esac
RAM_GB=$(awk '/MemTotal/{printf "%d", $2/1048576+0.5}' /proc/meminfo 2>/dev/null); RAM_GB=${RAM_GB:-4}
VRAM_GB=0
if command -v nvidia-smi >/dev/null; then
  v=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | sort -n | tail -1); [ -n "$v" ] && VRAM_GB=$(( (v + 512) / 1024 ))
fi
for f in /sys/class/drm/card*/device/mem_info_vram_total; do        # AMD cards
  [ -r "$f" ] && v=$(( ($(cat "$f") + 536870912) / 1073741824 )) && [ "$v" -gt "$VRAM_GB" ] && VRAM_GB=$v
done

# The models SPUD knows, smallest first:  repo  file  size-check  label
CAT=(
  "unsloth/Qwen3.5-0.8B-GGUF Qwen3.5-0.8B-Q8_0.gguf 780000000|0.8B (0.8 GB): phones and tablets; fits beside Android in 4 GB. Quick, simple answers."
  "mradermacher/Huihui-Qwen3.5-2B-abliterated-i1-GGUF Huihui-Qwen3.5-2B-abliterated.i1-Q4_K_M.gguf 1200000000|2B (1.2 GB): 4 GB laptops, 6-8 GB phones. Good everyday answers."
  "mradermacher/Huihui-Qwen3.5-4B-abliterated-i1-GGUF Huihui-Qwen3.5-4B-abliterated.i1-Q4_K_M.gguf 2600000000|4B (2.6 GB): 8 GB laptops (no graphics card needed). Noticeably smarter."
  "mradermacher/Huihui-Qwen3.5-9B-abliterated-i1-GGUF Huihui-Qwen3.5-9B-abliterated.i1-Q4_K_M.gguf 5500000000|9B (5.5 GB): 16 GB laptops, or a graphics card with 8 GB. The best of these."
  "lmstudio-community/gemma-4-E4B-it-GGUF gemma-4-E4B-it-Q4_K_M.gguf 5200000000 gemma-4-E4B mmproj-gemma-4-E4B-it-BF16.gguf 950000000|Gemma 4 E4B (6.3 GB with its eyes): best for other languages and photos. 16 GB laptops or 8 GB graphics card. Keeps Google's refusals. Only if picked."
)
SIZES=(1 2 3 6 7)        # GB each, rounded up, for the space check
if [ "$ANDROID" = yes ]; then
  if [ "$RAM_GB" -le 5 ]; then REC="1"; elif [ "$RAM_GB" -le 11 ]; then REC="2 1"; else REC="3 1"; fi
  WHAT="this phone/tablet: ${RAM_GB} GB of memory"
else
  if [ "$VRAM_GB" -ge 8 ] || [ "$RAM_GB" -ge 14 ]; then REC="4 3 1"
  elif [ "$RAM_GB" -ge 7 ]; then REC="3 1"
  else REC="2 1"; fi
  WHAT="this computer: ${RAM_GB} GB of memory$([ "$VRAM_GB" -gt 0 ] && echo ", a graphics card with ${VRAM_GB} GB")"
fi

say "Picking AI models for $WHAT"
echo "An AI model is the 'brain' SPUD's Ask uses. Bigger is smarter but needs more memory and is slower."
echo "SPUD answers from your library either way; the model just puts it in plain words."
echo
for i in 1 2 3 4 5; do
  mark="   "; case " $REC " in *" $i "*) mark=" ->";; esac
  echo "$mark $i. ${CAT[$((i-1))]#*|}"
done
echo
echo "  -> = recommended here (the 0.8B is included so this SPUD can hand it to phones on SpudNet)."
read -rp "Press Enter for the recommended ones, or type numbers (like: 2 3), or A for all five: " pick
case "$pick" in "") PICK="$REC" ;; [Aa]*) PICK="1 2 3 4 5" ;; *) PICK=$(echo "$pick" | tr -c '12345\n' ' ') ;; esac
[ -n "$(echo "$PICK" | tr -d ' ')" ] || { echo "(Didn't catch that: taking the recommended ones.)"; PICK="$REC"; }
NEED=1; for i in $PICK; do NEED=$(( NEED + ${SIZES[$((i-1))]} )); done
FREE_GB=$(df -P -k "$HOME" | tail -1 | awk '{printf "%d", $4/1048576}')
echo "Picked: $PICK  (about $NEED GB; free here: ${FREE_GB} GB)"
[ "${FREE_GB:-0}" -lt "$NEED" ] && { echo "Not enough room for those. Free some space or pick smaller ones, then run this again."; exit 1; }

if [ "$ANDROID" = yes ]; then
  say "1/2  The AI engine (llama.cpp, from Termux)"
  if command -v llama-server >/dev/null; then echo "Already here: $(command -v llama-server)"
  else pkg install -y llama-cpp || warn "Couldn't install the engine. Check the internet and run this again."; fi
else
say "1/3  Vulkan drivers (asks for your password)"
sudo apt-get update -qq
sudo apt-get install -y mesa-vulkan-drivers libvulkan1 vulkan-tools libgomp1 \
  || warn "Driver install had a problem. Carrying on; the processor fallback still works."

say "2/3  llama.cpp Vulkan build"
# Ready-to-run engines are on llama.cpp's nightly "bNNNN" releases, not the "vX.Y.Z" ones,
# so ask GitHub for the newest release that has an ubuntu-vulkan-x64 file.
URL=$(curl -s "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=30" \
  | grep -o 'https://[^"]*bin-ubuntu-vulkan-x64\.\(tar\.gz\|zip\)' | head -1)
if [ -z "$URL" ]; then
  warn "Couldn't find a Vulkan build on GitHub. Skipping the engine (see https://github.com/ggml-org/llama.cpp/releases)."
else
  echo "Engine file: $(basename "$URL")"
  TMP=$(mktemp -d); mkdir -p "$TMP/x"
  if curl -fL --progress-bar -o "$TMP/vk" "$URL"; then
    tar -xzf "$TMP/vk" -C "$TMP/x" 2>/dev/null || unzip -q "$TMP/vk" -d "$TMP/x"
  else
    warn "Download failed."
  fi
  SRV=$(find "$TMP/x" -type f -name llama-server 2>/dev/null | head -1)
  if [ -n "$SRV" ]; then
    rm -rf "$VK_DIR.old"; [ -d "$VK_DIR" ] && mv "$VK_DIR" "$VK_DIR.old"
    mkdir -p "$VK_DIR" && cp -a "$(dirname "$SRV")"/. "$VK_DIR"/
    chmod +x "$VK_DIR"/llama-* 2>/dev/null
    basename "$URL" > "$VK_DIR/VERSION"
    rm -rf "$VK_DIR.old"
    echo "Installed to $VK_DIR"
    echo "Devices it can use:"
    LD_LIBRARY_PATH="$VK_DIR" "$VK_DIR/llama-server" --list-devices 2>&1 | sed 's/^/   /' | tail -8
  else
    warn "No llama-server found in the download."
  fi
  rm -rf "$TMP"
fi
fi

say "Models (big downloads: leave it plugged in)"
mkdir -p "$MODELS"
AWAKE=(); command -v systemd-inhibit >/dev/null && [ "$ANDROID" = no ] && AWAKE=(systemd-inhibit --what=sleep:idle:handle-lid-switch --why="SPUD model download")
command -v termux-wake-lock >/dev/null && termux-wake-lock
for i in $PICK; do
  entry="${CAT[$((i-1))]%%|*}"
  read -r repo file minsize sub extra extrasize <<<"$entry"
  dir="$MODELS"; [ -n "${sub:-}" ] && dir="$MODELS/$sub"     # a model with eyes gets its own folder, so SPUD pairs them
  mkdir -p "$dir"
  for pair in "$file $minsize" ${extra:+"$extra $extrasize"}; do
    read -r f min <<<"$pair"
    dest="$dir/$f"
    if [ -f "$dest" ] && [ "$(stat -c %s "$dest")" -ge "$min" ]; then
      echo "Already have $f"; continue
    fi
    echo "Downloading $f"
    if ${AWAKE[@]+"${AWAKE[@]}"} \
         curl -fL -C - --progress-bar -o "$dest.part" "$HF/$repo/resolve/main/$f"; then
      mv "$dest.part" "$dest"
    else
      warn "$f did not finish. Run this script again to resume."
    fi
  done
done

say "Done"
ls -lh "$MODELS"/*.gguf "$MODELS"/*/*.gguf 2>/dev/null | awk '{print "   " $5 "  " $9}'
[ -x "$VK_DIR/llama-server" ] && echo "   Go-anywhere engine: $(cat "$VK_DIR/VERSION" 2>/dev/null)"
echo
echo "Next, in SPUD:"
echo "  T (Tools) > Tune this potato   finds the fastest settings for this machine (a few minutes, once)"
echo "  A (Ask SPUD)                   ask a question: the AI starts by itself and answers from your library"
echo "  M (Model / AI)                 pick a different model any time; D (Health check) shows what it found"
