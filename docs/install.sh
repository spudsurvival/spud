#!/bin/sh
# SPUD installer: puts SPUD on this Android phone/tablet (in Termux) or this Linux laptop, from the internet.
#   curl -fsSL https://spudsurvival.github.io/spud/install.sh | sh
# Safe to run again: it updates SPUD and never touches your books, maps, notes or your own plan.
REPO="spudsurvival/spud"
set -u
say() { printf '%s\n' "$*"; }
die() { say ""; say "!! $*"; exit 1; }
main() {      # (all in one function: run only once the whole script has arrived, since "curl | sh" streams it)
say "==== Installing SPUD: the potato with a purpose ===="

ANDROID=no
case "${PREFIX:-}" in *com.termux*) ANDROID=yes ;; esac

if [ "$ANDROID" = yes ]; then
  say "This is an Android device (Termux). Getting the basics: 5 to 15 minutes the first time, longer on slow Wi-Fi."
  say "Lots of text scrolls past: that's normal. Leave the screen on and wait for SPUD's next message."
  say ""
  # never stop to ask (a fresh Termux can ask about its settings files mid-update, and nobody would see it)
  O="-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
  export DEBIAN_FRONTEND=noninteractive
  pkg update $O </dev/null || say "(the update had a hiccup: carrying on)"
  pkg install $O python curl unzip termux-api </dev/null || pkg install $O python curl unzip </dev/null \
    || die "Couldn't install Python. Check the internet, then run this line again."
  command -v python3 >/dev/null || die "Python didn't install. Check the internet, then run this line again."
  if [ ! -d "$HOME/storage/shared" ]; then
    say ""; say "Android will ask to let Termux use your files: tap ALLOW."
    termux-setup-storage; sleep 5
  fi
  if [ -d "$HOME/storage/shared" ]; then        # big things go where file managers and the Kiwix app can see them
    S="$HOME/storage/shared/SPUD"; mkdir -p "$S/zim" "$S/models" "$S/maps" "$S/Media" "$S/Survival Books" "$HOME/Documents"
    for d in zim models maps Media; do [ -e "$HOME/$d" ] || ln -s "$S/$d" "$HOME/$d"; done
    [ -e "$HOME/Documents/Survival Books" ] || ln -s "$S/Survival Books" "$HOME/Documents/Survival Books"
  fi
else
  command -v python3 >/dev/null || die "SPUD needs Python 3. Every Linux desktop has it: try  sudo apt install python3"
  command -v curl >/dev/null || die "This needs curl:  sudo apt install curl   then run the line again."
  command -v unzip >/dev/null || { say "Getting unzip (asks for your password)..."; sudo apt-get install -y unzip >/dev/null 2>&1; }
  command -v unzip >/dev/null || die "This needs unzip:  sudo apt install unzip   then run the line again."
fi

say ""; say "Finding the newest SPUD..."
URL="${SPUD_ZIP:-}"                                   # (a different download, if someone points it at one)
[ -n "$URL" ] || URL=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" 2>/dev/null \
      | grep -o '"browser_download_url": *"[^"]*\.zip"' | grep -o 'https://[^"]*' | head -1)
[ -n "$URL" ] || URL="https://github.com/$REPO/archive/refs/heads/main.zip"      # no release yet: the newest code
TMP="${TMPDIR:-/tmp}/spud-install.$$"; mkdir -p "$TMP"
say "Downloading $(basename "$URL") (a few MB)..."
curl -fL --progress-bar -o "$TMP/spud.zip" "$URL" || die "The download didn't finish. Check the internet and run the line again."
unzip -q -o "$TMP/spud.zip" -d "$TMP/x" || die "The download was damaged. Run the line again."
SRC=$(dirname "$(find "$TMP/x" -name spud.py -type f | head -1)")
[ -f "$SRC/spud.py" ] || die "That download doesn't contain SPUD. Run the line again later."

say "Putting SPUD in place..."
cd "$SRC" || die "Couldn't open the download."
for f in *; do
  case "$f" in LICENSE|README.md|CREDITS.md|HOSTING.md|set-github-name.sh|docs|*.zip) continue ;; esac
  if [ -d "$f" ]; then
    mkdir -p "$HOME/$f"
    for g in "$f"/*; do                       # notes: update SPUD's own, never replace a plan someone filled in
      case "$g" in */my-plan*) [ -e "$HOME/$g" ] && continue ;; esac
      cp -R "$g" "$HOME/$g"
    done
  else
    cp "$f" "$HOME/$f"
  fi
done
cd "$HOME"; rm -rf "$TMP"
python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "$HOME/spud.py" || die "SPUD didn't arrive whole. Run the line again."

if [ "$ANDROID" = yes ]; then
  python3 "$HOME/spud.py" --android-finish </dev/tty
  say ""; say "Start SPUD any time by typing:  spud"
  say "Next, inside SPUD: G (Get more) downloads books, maps and more while you have internet."
else
  say ""; say "Finishing setup on this computer (it asks for your password once)..."
  [ -n "${SPUD_NO_SETUP:-}" ] || python3 "$HOME/spud.py" --setup </dev/tty
  say ""; say "Start SPUD with the Potato Launcher icon, or by typing:  python3 ~/spud.py"
  say "Next, inside SPUD: G (Get more) downloads books, maps and more while you have internet."
fi
}
main "$@"
