#!/usr/bin/env bash
# spud-kiwix-get.sh URL DEST - fetch a Kiwix archive the fastest way SPUD knows:
#   1. BitTorrent: other people sharing it plus all of Kiwix's mirror servers at once (fastest by far)
#   2. Kiwix's mirrors at once (metalink)
#   3. one plain download
# Every way resumes after an interruption, and checks the file against Kiwix's checksum.
# While it downloads, the file sits in a hidden .downloading folder beside DEST, so a half-finished archive
# is never mistaken for a finished one; it's moved into place only when complete.
set -u
url="$1"; dest="$2"
dir=$(dirname "$dest"); name=$(basename "$url"); hold="$dir/.downloading"
mkdir -p "$hold"
if [ -e "$dir/$name.aria2" ]; then          # an unfinished download sitting in the archive folder itself: adopt it
  mv -f "$dir/$name" "$hold/$name" 2>/dev/null; mv -f "$dir/$name.aria2" "$hold/$name.aria2"
fi
[ -s "$dest" ] && { echo "Have it: $(basename "$dest")"; rmdir "$hold" 2>/dev/null; exit 0; }
done_ok() {
  mv -f "$hold/$name" "$dest" || exit 1
  rm -f "$hold/$name.aria2" "$hold/$name".*torrent; rmdir "$hold" 2>/dev/null
  echo "Finished: $(basename "$dest")"; exit 0
}

if command -v aria2c >/dev/null; then
  # a file without aria2's own progress note (left by another download method) gets checked piece by piece and reused
  check=""; [ -e "$hold/$name" ] && [ ! -e "$hold/$name.aria2" ] && check="-V"
  echo "Downloading by BitTorrent (other sharers + every Kiwix mirror at once)..."
  aria2c $check --follow-torrent=mem --seed-time=0 --file-allocation=none --summary-interval=10 --console-log-level=warn \
    --bt-stop-timeout=900 --max-tries=0 --retry-wait=10 -d "$hold" "$url.torrent" \
    && [ -s "$hold/$name" ] && [ ! -e "$hold/$name.aria2" ] && done_ok
  echo "  (BitTorrent didn't finish; trying Kiwix's mirrors directly)"
  aria2c -c --follow-metalink=mem --file-allocation=none -x 8 -s 8 --summary-interval=10 --console-log-level=warn \
    --max-tries=0 --retry-wait=10 -d "$hold" "$url.meta4" \
    && [ -s "$hold/$name" ] && [ ! -e "$hold/$name.aria2" ] && done_ok
  # aria2 keeps track of which pieces it has (a torrent fills the file out of order), so stay with aria2:
  # a plain "carry on from the end" download would wreck a file with gaps in it
  echo "  (mirrors didn't finish; trying Kiwix's main server)"
  aria2c -c --file-allocation=none --summary-interval=10 --console-log-level=warn --max-tries=0 --retry-wait=10 \
    -d "$hold" -o "$name" "$url" && [ -s "$hold/$name" ] && [ ! -e "$hold/$name.aria2" ] && done_ok
else
  echo "(Tip: 'sudo apt install aria2' makes these downloads much faster. Using a plain download.)"
  curl -fL --retry 10 --retry-delay 10 -C - -o "$hold/$name" "$url" && done_ok
fi
echo "!! The download stopped. Run the same thing again: it carries on where it stopped."
exit 1
