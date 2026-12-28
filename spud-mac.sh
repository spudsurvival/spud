#!/usr/bin/env bash
# spud-mac.sh - Mac kit for SPUD. Safe to re-run.
#   Older Intel Macs (Mac mini, iMac, MacBook from about 2008 to 2017) mostly have Broadcom Wi-Fi, which needs
#   an extra driver on Linux. This keeps that driver and everything needed to build it, as install files, so a
#   SPUD booted on a found Mac can get Wi-Fi (and share SpudNet) with no internet:  ~/spud-debs/mac
set -u
DEBS="$HOME/spud-debs/mac"; mkdir -p "$DEBS"
fails=0
echo "==== Mac kit ===="
echo
if ! command -v apt-get >/dev/null || [ -n "${TERMUX_VERSION:-}" ]; then
  echo "!! This needs a SPUD laptop (Pop!_OS), not a phone."; exit 1
fi
KVER=$(uname -r)
PKGS="bcmwl-kernel-source dkms linux-headers-$KVER"
echo "== Broadcom Wi-Fi driver and the tools to build it for this SPUD's kernel ($KVER)"
deps=$(apt-cache depends --recurse --no-recommends --no-suggests --no-conflicts --no-breaks --no-replaces --no-enhances $PKGS 2>/dev/null \
       | grep '^[a-zA-Z0-9]' | sort -u)
[ -n "$deps" ] || { echo "   !! apt doesn't know these packages yet. Run:  sudo apt update   then this again."; exit 1; }
# The found Mac boots this same SPUD, so it already has everything installed here: keep only what isn't,
# plus the three named packages themselves (whatever this laptop has).
want=""
for d in $deps; do
  case " $PKGS " in *" $d "*) want="$want $d"; continue ;; esac
  dpkg-query -W -f='${Status}' "$d" 2>/dev/null | grep -q "install ok installed" || want="$want $d"
done
echo "   fetching $(echo $want | wc -w) install files..."
LOG="$DEBS/download.log"; : > "$LOG"
# all at once is quick, but one package apt can't fetch spoils the lot: then one at a time
(cd "$DEBS" && { apt-get download $want >>"$LOG" 2>&1 || for d in $want; do apt-get download "$d" >>"$LOG" 2>&1; done; })
for p in $PKGS; do
  ls "$DEBS"/"${p}"_*.deb >/dev/null 2>&1 && continue
  # the server dropped it (an older kernel's headers, say) but it's installed here: rebuild the install file from this copy
  if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "install ok installed"; then
    command -v dpkg-repack >/dev/null || sudo apt-get install -y dpkg-repack >>"$LOG" 2>&1
    if command -v dpkg-repack >/dev/null && (cd "$DEBS" && sudo dpkg-repack "$p" >>"$LOG" 2>&1); then
      sudo chown "$(id -u):$(id -g)" "$DEBS"/"${p}"_*.deb 2>/dev/null
      echo "   $p: no longer on the server, so rebuilt it from the copy installed here"; continue
    fi
  fi
  echo "   !! missing: $p"; fails=1
  why=$(cd "$DEBS" && apt-get download "$p" 2>&1 | grep -E "^E:|^W:" | head -2)
  [ -n "$why" ] && echo "$why" | sed 's/^/      apt says: /'
  c=$(apt-cache policy "$p" 2>/dev/null | grep "Candidate:")
  { [ -z "$c" ] || echo "$c" | grep -q "(none)"; } && echo "      (apt doesn't know this package: sudo apt update, then run this again)"
  case "$p" in linux-headers-*) echo "      (this SPUD's kernel is older than the server's: sudo apt update && sudo apt full-upgrade, restart, then run this again)" ;; esac
done
n=$(ls "$DEBS"/*.deb 2>/dev/null | wc -l)
echo "   install files kept: $n in ~/spud-debs/mac ($(du -sh "$DEBS" | cut -f1))"
cat > "$DEBS/install-on-the-mac.sh" <<'X'
#!/usr/bin/env bash
# Run on the Mac, booted into SPUD:  bash ~/spud-debs/mac/install-on-the-mac.sh
cd "$(dirname "$0")" || exit 1
echo "Installing the Broadcom Wi-Fi driver (no internet needed; takes a few minutes to build)..."
sudo apt-get install -y --no-download ./*.deb || sudo dpkg -i ./*.deb
sudo modprobe -r b43 bcma ssb brcmsmac 2>/dev/null; sudo modprobe wl && echo "Done: Wi-Fi should show up now." \
  || echo "!! The driver didn't load. If this Mac has a T2 chip (2018 and later), its Wi-Fi needs a special kernel."
X
chmod +x "$DEBS/install-on-the-mac.sh"
echo
[ $fails = 0 ] && echo "Done. On a found Mac: SPUD's Health check (D) says if it needs this, and how." || echo "!! Some parts didn't download. Run it again later."
exit $fails
