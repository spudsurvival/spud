#!/usr/bin/env bash
# spud-android.sh - puts the Android apps a phone or tablet needs to become a SPUD node on the take-away shelf.
#   Termux      a Linux terminal for Android (the GitHub build: the Play Store one is too old to install packages)
#   Termux:API  lets SPUD on Android pop up warnings and vibrate
#   Kiwix       the full (standalone) version, which can open archives anywhere on the device and the SD card,
#               and share them from its own hotspot
set -u
SHELF="$HOME/spudnet-shelf"; mkdir -p "$SHELF"; fails=0
UA="SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)"
echo "==== Android node kit ===="; echo
# adb on THIS laptop: Tools > Tablet by cable installs these apps over USB and freezes the tablet's updates
if ! command -v adb >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1 && [ -z "${PREFIX:-}" ]; then
  echo "   adb (the Android cable tool) for this laptop"; sudo apt-get install -y adb >/dev/null 2>&1 || echo "   !! couldn't install adb (try: sudo apt install adb)"
fi

fetch() {  # fetch URL FILE
  [ -s "$2" ] && { echo "   have: $(basename "$2")"; return 0; }
  echo "   $(basename "$2")"
  if curl -fL --retry 3 -A "$UA" -o "$2.part" "$1" && [ "$(head -c 2 "$2.part")" = "PK" ]; then mv "$2.part" "$2"
  else rm -f "$2.part"; echo "   !! didn't download: $1"; fails=1; return 1; fi
}

github_apk() {  # github_apk OWNER/REPO PATTERN NAME
  ls "$SHELF/$3"-*.apk >/dev/null 2>&1 && { echo "   have: $3"; return 0; }
  url=$(curl -fsSL -A "$UA" "https://api.github.com/repos/$1/releases/latest" | grep -o '"browser_download_url": *"[^"]*"' \
        | grep -o 'https://[^"]*' | grep -E "$2" | head -1)
  [ -n "$url" ] || { echo "   !! couldn't find $3 on GitHub"; fails=1; return 1; }
  fetch "$url" "$SHELF/$3-$(basename "$url")"
}

if [ "${1:-}" = "rtranslator" ]; then  # the phone's own offline translator: Get more > Offline translator app for phones
  echo "== RTranslator: talk-and-translate with no internet (needs a phone with 6 GB of memory or more)"
  github_apk niedev/RTranslator 'RTranslator[^/]*\.apk$' RTranslator
  MD="$HOME/spud-debs/rtranslator"; mkdir -p "$MD"
  # its language models (about 1.2 GB) live on GitHub's 2.0.0 release; the app takes them from its folder instead
  # of downloading (RTranslator's Sideloading.md). SPUD puts them there: Tools > Tablet by cable > T
  urls=$(curl -fsSL -A "$UA" "https://api.github.com/repos/niedev/RTranslator/releases/tags/2.0.0" \
         | grep -o '"browser_download_url": *"[^"]*"' | grep -o 'https://[^"]*\.onnx')
  [ -n "$urls" ] || { echo "   !! couldn't list RTranslator's models on GitHub"; exit 1; }
  for u in $urls; do
    out="$MD/$(basename "$u")"
    [ -s "$out" ] && { echo "   have: $(basename "$u")"; continue; }
    echo "   $(basename "$u")"
    curl -fL --retry 3 -C - -A "$UA" -o "$out.part" "$u" && mv "$out.part" "$out" || { echo "   !! didn't download: $u"; fails=1; }
  done
  echo "$urls" | sed 's#.*/##' > "$MD/list.txt"
  [ $fails = 0 ] && echo && echo "Done. To put it on a phone with no internet: Tools > Tablet by cable on this laptop (I installs the app, T the models)."
  exit $fails
fi

github_apk termux/termux-app 'arm64-v8a\.apk$' Termux
if [ "${1:-}" = "arm" ]; then           # older 32-bit phones and tablets need Termux's 32-bit build
  ls "$SHELF"/Termux-32bit-*.apk >/dev/null 2>&1 && echo "   have: Termux (32-bit)" || {
    url=$(curl -fsSL -A "$UA" "https://api.github.com/repos/termux/termux-app/releases/latest" | grep -o '"browser_download_url": *"[^"]*"' \
          | grep -o 'https://[^"]*' | grep -E 'armeabi-v7a\.apk$' | head -1)
    [ -n "$url" ] && fetch "$url" "$SHELF/Termux-32bit-$(basename "$url")" || { echo "   !! couldn't find Termux's 32-bit build"; fails=1; }; }
fi
github_apk termux/termux-api '\.apk$' Termux-API
github_apk termux/termux-widget '\.apk$' Termux-Widget   # one-tap home-screen buttons: no typing on glass
github_apk pyamsoft/tetherfi '\.apk$' TetherFi   # a hotspot for Wi-Fi-only tablets (Wi-Fi Direct group, no root)
if ! ls "$SHELF"/Kiwix-*.apk >/dev/null 2>&1; then
  # F-Droid's build of the standalone app; if that version has moved on, take the newest from F-Droid's index page
  fetch "https://f-droid.org/repo/org.kiwix.kiwixmobile.standalone_7231955.apk" "$SHELF/Kiwix-standalone.apk" || {
    fails=0
    code=$(curl -fsSL -A "$UA" "https://f-droid.org/en/packages/org.kiwix.kiwixmobile.standalone/" \
           | grep -o 'org.kiwix.kiwixmobile.standalone_[0-9]*\.apk' | head -1)
    [ -n "$code" ] && fetch "https://f-droid.org/repo/$code" "$SHELF/Kiwix-standalone.apk" || fails=1
  }
else echo "   have: Kiwix"; fi
if ! ls "$SHELF"/Briar*.apk >/dev/null 2>&1; then
  # Briar: encrypted messages phone to phone over Bluetooth or Wi-Fi, no internet and no SPUD needed (Android only)
  code=$(curl -fsSL -A "$UA" "https://f-droid.org/en/packages/org.briarproject.briar.android/" \
         | grep -o 'org.briarproject.briar.android_[0-9]*\.apk' | head -1)
  if [ -n "$code" ]; then fetch "https://f-droid.org/repo/$code" "$SHELF/Briar.apk"
  else echo "   !! couldn't find Briar on F-Droid just now"; fails=1; fi
else echo "   have: Briar"; fi

echo
echo "== Termux packages (so a phone with NO internet can still set up SPUD)"
# Termux normally downloads Python etc. from the internet. Keep a copy of them, and everything they need,
# on the take-away shelf; SpudNet hands them to phones. aarch64 = nearly every phone from the last 8 years;
# add 'arm' after the script name for very old 32-bit phones.
ARCHES="aarch64"; [ "${1:-}" = "arm" ] && ARCHES="aarch64 arm"
for arch in $ARCHES; do
  D="$SHELF/termux-debs/$arch"; mkdir -p "$D"
  python3 - "$arch" "$D" <<'PY' || fails=1
import sys, os, gzip, io, re, urllib.request
arch, dest = sys.argv[1], sys.argv[2]
REPO = "https://packages-cf.termux.dev/apt/termux-main"
WANT = ["python", "curl", "termux-api", "libusb", "llama-cpp", "openssl", "ca-certificates",
        "poppler",          # pdftotext: lets the phone build the book index
        "kiwix-tools",      # kiwix-serve: the node shares archives itself, no Kiwix app hotspot needed
        "android-tools"]    # adb: a tablet freezes its own update programs over Wireless debugging (Tools > Tablet)
# Everything a fresh Termux already has. Installing new Python pulls in new core libraries, and apt then wants
# to bring these up to date too. Carrying them all means the phone never has to reach the internet for it.
WANT += """apt bash bzip2 command-not-found coreutils dash debianutils dialog diffutils dos2unix dpkg ed findutils
gawk gpgv grep gzip inetutils less libandroid-glob libandroid-posix-semaphore libandroid-selinux libandroid-support
libassuan libbz2 libc++ libcap-ng libcurl libevent libgcrypt libgmp libgnutls libgpg-error libiconv libidn2 liblz4
liblzma libmd libmpfr libnettle libnghttp2 libnghttp3 libngtcp2 libnpth libsmartcols libssh2 libtirpc libunbound
libunistring lsof nano ncurses ncurses-ui-libs net-tools patch pcre2 procps psmisc readline sed tar termux-am
termux-am-socket termux-exec termux-keyring termux-licenses termux-tools unzip util-linux xxhash xz-utils zlib zstd""".split()
ua = {"User-Agent": "SPUD/1.0 (offline survival library; +https://spudsurvival.github.io/spud/)"}
def get(url): return urllib.request.urlopen(urllib.request.Request(url, headers=ua), timeout=60).read()
try: idx = gzip.decompress(get(f"{REPO}/dists/stable/main/binary-{arch}/Packages.gz")).decode()
except Exception: idx = get(f"{REPO}/dists/stable/main/binary-{arch}/Packages").decode()
pk = {}
for block in idx.split("\n\n"):
    f = dict(re.findall(r"^([A-Za-z-]+): (.*)$", block, re.M))
    if "Package" in f: pk[f["Package"]] = f
    for prov in re.split(r",\s*", f.get("Provides", "")):
        n = prov.split(" ")[0].strip()
        if n and n not in pk: pk.setdefault("__prov__" + n, f)
WANT += [f["Package"] for k, f in pk.items() if not k.startswith("__prov__") and f.get("Essential") == "yes"]
need, todo = {}, list(WANT)
while todo:
    n = todo.pop()
    f = pk.get(n) or pk.get("__prov__" + n)
    if not f or f["Package"] in need: continue
    need[f["Package"]] = f
    for field in ("Depends", "Pre-Depends"):
        for dep in re.split(r",\s*", f.get(field, "")):
            alt = dep.split("|")[0].strip().split(" ")[0]
            if alt: todo.append(alt)
names = []
for n, f in sorted(need.items()):
    orig = os.path.basename(f["Filename"])
    fn = orig.replace(":", "_")      # some names carry an epoch ("1:2026..."): ':' breaks web addresses and Windows drives
    out = os.path.join(dest, fn); names.append(fn)
    if not os.path.exists(out) and os.path.exists(os.path.join(dest, orig)): os.replace(os.path.join(dest, orig), out)
    if os.path.exists(out) and os.path.getsize(out) == int(f.get("Size", 0) or 0): continue
    print("   " + fn, flush=True)
    data = get(f"{REPO}/{f['Filename']}"); open(out + ".part", "wb").write(data); os.replace(out + ".part", out)
for old in os.listdir(dest):                       # drop versions no longer needed
    if old.endswith(".deb") and old not in names: os.remove(os.path.join(dest, old))
open(os.path.join(dest, "list.txt"), "w").write("\n".join(names) + "\n")
print(f"   {len(names)} packages for {arch}")
PY
done

echo
if [ $fails = 0 ]; then
  echo "Done. On the phone or tablet: open SpudNet > Take-away shelf, install Termux, Termux-API, Termux-Widget, Kiwix, Briar and TetherFi"
  echo "(allow 'install unknown apps'), then follow 'Make this phone a SPUD node' on SpudNet's home page."
else echo "!! Some didn't download (above). Run it again later: it only fetches what's missing."; fi
exit $fails
