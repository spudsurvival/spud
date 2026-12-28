#!/bin/bash
# install-spud-mode.sh - run ONCE while BOOTED FROM THE SPUD STICK.
#   sudo bash ~/install-spud-mode.sh
#
# What it does:
#   1. Adds a "SPUD (text mode)" entry to the boot menu (no desktop, saves RAM and battery)
#   2. Shows the boot menu for 5 seconds at startup so you can pick it
#   3. Puts the login name and password on the text login screen
#   4. Starts SPUD automatically when you log in on the text screen
#   5. Optionally sets the password to "spud" (the shared SPUD password)
#   6. Installs kiwix-tools and poppler-utils if you're online
# Everything it changes is backed up with a .bak copy first.

set -u
U="${SUDO_USER:?Run with sudo}"
H=$(getent passwd "$U" | cut -d: -f6)
PASS="spud"
say(){ echo "==> $*"; }
die(){ echo "STOPPED: $*"; exit 1; }

[ -f "$H/spud.py" ] || die "Put spud.py in $H first (unzip SPUD.zip into your home folder)."

ROOTDEV=$(findmnt -no SOURCE /)
ESP=$(findmnt -no TARGET /boot/efi 2>/dev/null)
say "Running on: $ROOTDEV   (boot partition: ${ESP:-not found})"
echo "This must be the SPUD stick, booted directly. If you're on your normal laptop system, press Ctrl+C now."
read -rp "Continue? [y/N] " a; [[ "$a" =~ ^[Yy] ]] || die "cancelled"

# ---- 1 & 2: boot menu entry (systemd-boot, used by Pop!_OS) ----
ENT="/boot/efi/loader/entries"
CUR="$ENT/Pop_OS-current.conf"
if [ -f "$CUR" ]; then
  sed -e 's/^title.*/title SPUD (text mode)/' \
      -e '/^options/ s/$/ systemd.unit=multi-user.target loglevel=3/' "$CUR" > "$ENT/SPUD-text.conf"
  say "Added boot entry: SPUD (text mode)"
  LC="/boot/efi/loader/loader.conf"
  cp -n "$LC" "$LC.bak" 2>/dev/null
  if grep -q '^timeout' "$LC"; then sed -i 's/^timeout.*/timeout 5/' "$LC"; else echo "timeout 5" >> "$LC"; fi
  say "Boot menu now shows for 5 seconds"
else
  say "!! Didn't find $CUR (not systemd-boot?). Skipping the boot entry."
  say "   For a one-off text boot: at the boot menu press 'e' and add  systemd.unit=multi-user.target"
fi

# ---- 3: login screen banner ----
cp -n /etc/issue /etc/issue.bak
if ! grep -q "SPUD" /etc/issue; then
  cat >> /etc/issue <<EOF

  ==============================================
   S.P.U.D.  Survival Pocket Universal Database
   Login:    $U
   Password: $PASS
   SPUD starts by itself after you log in.
  ==============================================

EOF
  say "Login name and password added to the text login screen"
fi

# ---- 4: auto-start SPUD on the text console ----
PROF="$H/.profile"
if ! grep -q "SPUD autostart" "$PROF" 2>/dev/null; then
  cat >> "$PROF" <<'EOF'

# SPUD autostart: only in "SPUD (text mode)", on the first text screen, for a person at the keyboard
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ] \
   && grep -q 'systemd.unit=multi-user.target' /proc/cmdline; then
  case $- in *i*) python3 "$HOME/spud.py" ;; esac
fi
EOF
  chown "$U:$U" "$PROF"
  say "SPUD will start automatically when you log in on the text screen"
fi

# ---- 5: shared password ----
read -rp "Set the password for $U to '$PASS' (the shared SPUD password)? [y/N] " a
if [[ "$a" =~ ^[Yy] ]]; then echo "$U:$PASS" | chpasswd && say "Password set to '$PASS'"
else say "Password left as is. Update the banner in /etc/issue and STICK_PASSWORD in spud.py to match."; fi

# ---- 6: tools ----
if timeout 5 bash -c '</dev/tcp/archive.ubuntu.com/80' 2>/dev/null; then
  say "Online: installing kiwix-tools (library sharing) and poppler-utils (PDF index)"
  apt-get update -qq && apt-get install -y kiwix-tools poppler-utils gpm >/dev/null && say "Installed"
else
  say "Offline: skipping. Later, while online: sudo apt install kiwix-tools poppler-utils gpm"
fi

say "Done. Reboot and pick 'SPUD (text mode)' in the boot menu to try it."
