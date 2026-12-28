#!/bin/bash
# spud-diet-setup.sh - turns a fresh, minimal Debian 13 install into a SPUD (SPUD OS, or Diet SPUD if it has XFCE).
#
# On the new Debian, while it's on the same Wi-Fi as a SPUD that is sharing (any SPUD will do):
#     sudo apt install -y wget              (Debian's desktop installs come without it)
#     wget <that SPUD's address>/get/diet   (saves this script as "diet")
#     bash diet
# Run it again any time: every step checks what's already done and carries on.
#
# What it does:
#   1. Turns on Debian's firmware and extra-software sections, installs Wi-Fi/Bluetooth firmware and SPUD's tools
#   2. Makes the stick boot on any computer, not just the one it was installed on
#   3. Turns the empty space on the stick into the "SPUD" library part (exFAT: Windows and Macs can read it)
#   4. Logs in and starts SPUD by itself at power-on
#   5. Hands Wi-Fi to NetworkManager (so SPUD can share Wi-Fi), keeping the Wi-Fi you set up during install
#   6. Gets SPUD itself from the SPUD nearby, sets up spudnet.net, then lets you pick what else to copy
# Every system file it changes is backed up first as  <file>.pre-spud

set -u
B="${SPUD_FROM:-__SPUD_BASE__}"          # the SPUD this came from (filled in when it's handed out)
say(){ echo; echo "==> $*"; }
note(){ echo "    $*"; }
die(){ echo; echo "STOPPED: $*"; exit 1; }
ask(){ local a; read -rp "    $1 [y/N] " a </dev/tty; [[ "$a" =~ ^[Yy] ]]; }
backup(){ [ -e "$1" ] && [ ! -e "$1.pre-spud" ] && sudo cp -a "$1" "$1.pre-spud"; return 0; }

echo "==== SPUD on Debian: setup ===="
[ "$(id -u)" = 0 ] && die "Run it as your normal login (spud), not as root: it asks for the password when it needs to."
grep -qi '^ID=debian' /etc/os-release 2>/dev/null || die "This is for Debian. On Pop!_OS, use SPUD's normal setup."
VER=$(. /etc/os-release; echo "${VERSION_ID:-?}")
[ "$VER" = 13 ] || note "This is Debian $VER; it's made for Debian 13. Carrying on."
sudo -v || die "Your login needs sudo. (In the Debian installer, leave the root password blank: then it has sudo.)"
U=$(id -un); H="$HOME"
DESK=0; dpkg -s xfce4-session >/dev/null 2>&1 && DESK=1
[ $DESK = 1 ] && FLAVOUR="Diet SPUD (XFCE)" || FLAVOUR="SPUD OS (no desktop)"
note "Making: $FLAVOUR   for login: $U"

online(){ timeout 6 bash -c '</dev/tcp/deb.debian.org/80' 2>/dev/null; }

# ---------------------------------------------------------------- 1. firmware and tools
say "1. Firmware and SPUD's tools"
for f in /etc/apt/sources.list.d/debian.sources /etc/apt/sources.list; do
  [ -f "$f" ] || continue
  if [[ "$f" == *.sources ]]; then
    grep -q '^Components:.*non-free-firmware' "$f" && grep -q '^Components:.*contrib' "$f" && continue
    backup "$f"; sudo sed -i -E 's/^Components:.*/Components: main contrib non-free non-free-firmware/' "$f"
  else
    grep -qE '^deb .* main' "$f" || continue
    grep -qE '^deb .*non-free-firmware' "$f" && grep -qE '^deb .*contrib' "$f" && continue
    backup "$f"; sudo sed -i -E '/^deb(-src)? /{s/ contrib| non-free-firmware| non-free//g; s/ main( |$)/ main contrib non-free non-free-firmware\1/}' "$f"
  fi
  note "Turned on Debian's contrib, non-free and firmware sections in $(basename "$f")"
done
# A Debian set up from a DVD or the live image may still list the install media first: don't wait for it.
[ -f /etc/apt/sources.list ] && grep -q '^deb cdrom:' /etc/apt/sources.list && { backup /etc/apt/sources.list; sudo sed -i 's/^deb cdrom:/# deb cdrom:/' /etc/apt/sources.list; }

WANT="python3 python3-libzim network-manager bluez rfkill iw wireless-regdb dnsmasq-base rsync curl wget
 poppler-utils ffmpeg kiwix-tools exfatprogs efibootmgr pciutils usbutils less nano
 firmware-linux-free firmware-linux-nonfree firmware-misc-nonfree firmware-iwlwifi firmware-realtek
 firmware-atheros firmware-brcm80211 firmware-libertas firmware-mediatek firmware-intel-sound firmware-sof-signed
 firmware-amd-graphics intel-microcode amd64-microcode console-setup locales
 w3m libspa-0.2-bluetooth"
# w3m: a browser for the bare text screen (SPUD's T > Web browser); libspa-0.2-bluetooth: sound to Bluetooth headphones
[ $DESK = 1 ] && WANT="$WANT xfce4-terminal lightdm firefox-esr"
if online; then
  sudo apt-get update -qq || note "!! apt couldn't refresh its lists (carrying on with what it has)"
  have=""; skip=""
  for p in $WANT; do
    c=$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/{print $2}')
    if [ -n "$c" ] && [ "$c" != "(none)" ]; then have="$have $p"; else skip="$skip $p"; fi
  done
  note "Installing $(echo $have | wc -w) packages (a few hundred MB: a slow stick takes a while)..."
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q $have || {
    note "Some didn't install together; trying one at a time..."
    for p in $have; do sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$p" >/dev/null 2>&1 || note "!! $p didn't install"; done; }
  [ -n "$skip" ] && note "Not in this Debian's lists (fine, skipped):$skip"
  sudo apt-get clean          # the downloaded install files aren't needed once installed: frees a GB or so
else
  note "!! No internet right now: skipping the packages. Run this again when online (home Wi-Fi)."
fi
python3 -c "import curses" 2>/dev/null || die "Python 3 isn't working, and SPUD needs it. Get online and run this again."
# Plain UTF-8 everywhere, so SPUD's potato draws properly on the text screen too
if ! locale -a 2>/dev/null | grep -qi '^en_US.utf8$\|^C.utf8$'; then
  backup /etc/locale.gen; sudo sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen; sudo locale-gen >/dev/null 2>&1
fi
grep -q '^LANG=.*UTF-8' /etc/default/locale 2>/dev/null || { backup /etc/default/locale; echo 'LANG=en_US.UTF-8' | sudo tee /etc/default/locale >/dev/null; }

# ---------------------------------------------------------------- 2. boot on any computer
say "2. Boot on any computer"
if [ -d /sys/firmware/efi ] && command -v grub-install >/dev/null; then
  # Debian's own question for this, answered once, so kernel updates keep the copy up to date too
  echo "grub-efi-amd64 grub2/force_efi_extra_removable boolean true" | sudo debconf-set-selections
  if sudo grub-install --target=x86_64-efi --efi-directory=/boot/efi --removable >/dev/null 2>&1; then
    note "Done: the stick now boots on any computer that can boot from USB (UEFI)."
  else note "!! Couldn't write the any-computer boot files. It still boots on this laptop."; fi
  if [ -n "$(efibootmgr 2>/dev/null | grep -i debian)" ]; then
    note "This laptop's boot menu also got a 'debian' entry; that's harmless. Pull the stick and the laptop boots as before."
  fi
else
  note "This laptop started the installer in old BIOS mode: the stick boots on BIOS computers. Fine to leave."
fi
if command -v update-grub >/dev/null && [ ! -f /etc/grub.d/42_spud_safe ]; then
  # A boot choice that works with any graphics card: cards newer than Debian knows leave the desktop black otherwise.
  sudo tee /etc/grub.d/42_spud_safe >/dev/null <<'SPUDGRUB'
#!/bin/sh
# SPUD: a safe-screen boot choice (plain screen driver: works on every graphics card, just less sharp)
K=$(ls -1 /boot/vmlinuz-* 2>/dev/null | sort -V | tail -1); [ -n "$K" ] || exit 0
V=${K#/boot/vmlinuz-}; R=$(findmnt -no UUID /)
cat <<MENU
menuentry "SPUD - safe screen (any graphics card)" {
  search --no-floppy --fs-uuid --set=root $R
  linux $K root=UUID=$R ro quiet nomodeset
  initrd /boot/initrd.img-$V
}
MENU
SPUDGRUB
  sudo chmod +x /etc/grub.d/42_spud_safe
  backup /etc/default/grub
  sudo sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=4/' /etc/default/grub
  if grep -q '^GRUB_TIMEOUT_STYLE=' /etc/default/grub; then
    sudo sed -i 's/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' /etc/default/grub
  else
    echo 'GRUB_TIMEOUT_STYLE=menu' | sudo tee -a /etc/default/grub >/dev/null
  fi
  sudo update-grub >/dev/null 2>&1 && note "Boot menu: 'SPUD - safe screen' added, for graphics cards Debian doesn't know yet."
fi

# ---------------------------------------------------------------- 3. library part
say "3. The SPUD library part"
SHARE=/srv/spud-share
ROOTPART=$(findmnt -no SOURCE /)
DISK=/dev/$(lsblk -no PKNAME "$ROOTPART" | head -1)
if grep -qs " $SHARE " /etc/fstab; then
  note "Already set up ($SHARE)."
elif [ -b "$DISK" ]; then
  # the biggest empty stretch on the stick, in bytes (lines of: start end sectors size)
  FREEB=$(sudo sfdisk --list-free --bytes "$DISK" 2>/dev/null | awk '$1 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ {if ($4+0>m) m=$4+0} END{printf "%d", m}')
  GB=$(( ${FREEB:-0} / 1000000000 ))
  if [ "$GB" -ge 4 ]; then
    echo "    $DISK ($(lsblk -dno SIZE,MODEL "$DISK" | xargs)) has $GB GB empty after the system."
    if ask "Make that the SPUD library part (exFAT, named SPUD)? Only the EMPTY space is used."; then
      backup /etc/fstab
      echo 'type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="SPUD"' | sudo sfdisk --append --no-reread -q "$DISK" >/dev/null 2>&1
      sudo partx -u "$DISK" 2>/dev/null; sudo udevadm settle; sleep 2
      NEW=$(lsblk -lnpo NAME,PARTLABEL "$DISK" | awk '$2=="SPUD"{print $1}' | tail -1)
      if [ -b "${NEW:-}" ]; then
        sudo mkfs.exfat -L SPUD "$NEW" >/dev/null && UUID=$(sudo blkid -s UUID -o value "$NEW")
        sudo mkdir -p "$SHARE"
        echo "UUID=$UUID $SHARE exfat uid=$(id -u),gid=$(id -g),umask=022,nofail,x-systemd.device-timeout=5 0 0" | sudo tee -a /etc/fstab >/dev/null
        sudo systemctl daemon-reload; sudo mount "$SHARE" && note "Library part ready: $GB GB at $SHARE"
        for t in zim models maps Media "Documents/Survival Books"; do
          mkdir -p "$SHARE/$t"; [ -e "$H/$t" ] || { mkdir -p "$(dirname "$H/$t")"; ln -s "$SHARE/$t" "$H/$t"; }
        done
      else
        note "!! The new part didn't show up. Reboot and run this again: it picks up where it stopped."
      fi
    else note "Skipped: books, maps and archives will go in the system part."; fi
  else
    note "No empty space after the system (it was all used at install). Books and archives go in the system part."
  fi
fi

# ---------------------------------------------------------------- 4. start SPUD at power-on
say "4. Start SPUD at power-on"
if [ $DESK = 0 ]; then
  D=/etc/systemd/system/getty@tty1.service.d
  if [ ! -f "$D/spud-autologin.conf" ]; then
    sudo mkdir -p "$D"
    printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin %s --noclear %%I $TERM\n' "$U" | sudo tee "$D/spud-autologin.conf" >/dev/null
    note "Logs in by itself on the first text screen."
  fi
  if ! grep -q "SPUD autostart" "$H/.profile" 2>/dev/null; then
    cat >> "$H/.profile" <<'EOF'

# SPUD autostart (SPUD OS): the first text screen opens SPUD. Quit SPUD for a normal prompt; type  exit  to go back.
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ] && [ -f "$HOME/spud.py" ]; then
  case $- in *i*) python3 "$HOME/spud.py" ;; esac
fi
EOF
    note "SPUD opens by itself after that login."
  fi
  # A bigger, clearer text font for the green screen
  if [ -f /etc/default/console-setup ] && ! grep -q '^FONTFACE="Terminus"' /etc/default/console-setup; then
    backup /etc/default/console-setup
    sudo sed -i -e 's/^FONTFACE=.*/FONTFACE="Terminus"/' -e 's/^FONTSIZE=.*/FONTSIZE="8x16"/' /etc/default/console-setup
  fi
else
  C=/etc/lightdm/lightdm.conf
  if [ -f "$C" ] && ! grep -q "^autologin-user=$U" "$C"; then
    backup "$C"
    sudo sed -i "/^\[Seat:\*\]/a autologin-user=$U\nautologin-user-timeout=0" "$C"
    note "The desktop logs in by itself."
  fi
  # If the desktop can't start (a graphics card newer than Debian knows), the first text screen still opens SPUD.
  D=/etc/systemd/system/getty@tty1.service.d
  if [ ! -f "$D/spud-autologin.conf" ]; then
    sudo mkdir -p "$D"
    printf '[Service]\nExecStart=\nExecStart=-/sbin/agetty --autologin %s --noclear %%I $TERM\n' "$U" | sudo tee "$D/spud-autologin.conf" >/dev/null
  fi
  if ! grep -q "SPUD autostart" "$H/.profile" 2>/dev/null; then
    cat >> "$H/.profile" <<'SPUDPROFILE'

# SPUD autostart (Diet SPUD): if the desktop hasn't come up after a few seconds (graphics it can't drive),
# the first text screen opens SPUD instead. When the desktop works, this screen just waits at a prompt.
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ] && [ -f "$HOME/spud.py" ]; then
  case $- in *i*)
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do pgrep -x Xorg >/dev/null && break; sleep 1; done
    pgrep -x Xorg >/dev/null || python3 "$HOME/spud.py" ;;
  esac
fi
SPUDPROFILE
    note "No desktop? The text screen opens SPUD by itself."
  fi
  mkdir -p "$H/.config/autostart"
  cat > "$H/.config/autostart/spud.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=SPUD
Exec=xfce4-terminal --maximize --title=SPUD -x python3 $H/spud.py
X-GNOME-Autostart-enabled=true
EOF
  note "SPUD opens in a full-screen window when the desktop starts."
fi
grep -q "alias spud=" "$H/.bashrc" 2>/dev/null || echo "alias spud='python3 ~/spud.py'" >> "$H/.bashrc"
echo "$FLAVOUR" | sudo tee /etc/spud-os >/dev/null

# ---------------------------------------------------------------- 5. Wi-Fi to NetworkManager
say "5. Wi-Fi handed to NetworkManager (so SPUD can share Wi-Fi)"
if command -v nmcli >/dev/null; then
  I=/etc/network/interfaces
  if [ -f "$I" ] && grep -qE '^(allow-hotplug|auto) +(wl|en|eth)' "$I"; then
    # keep the Wi-Fi typed in during install, as a NetworkManager connection, before taking it from the old way
    SSID=$(awk '/wpa-ssid/{sub(/^[ \t]*wpa-ssid[ \t]+/,""); print; exit}' "$I" | tr -d '"')
    PSK=$(awk '/wpa-psk/{sub(/^[ \t]*wpa-psk[ \t]+/,""); print; exit}' "$I" | tr -d '"')
    if [ -n "$SSID" ] && ! nmcli -t -f NAME connection show 2>/dev/null | grep -qxF "$SSID"; then
      if [ -n "$PSK" ]; then sudo nmcli connection add type wifi ifname "*" con-name "$SSID" ssid "$SSID" \
             wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$PSK" connection.autoconnect yes >/dev/null 2>&1
      else sudo nmcli connection add type wifi ifname "*" con-name "$SSID" ssid "$SSID" connection.autoconnect yes >/dev/null 2>&1; fi
      note "Saved '$SSID' for NetworkManager."
    fi
    backup "$I"
    printf '# Networks are handled by NetworkManager (SPUD shares Wi-Fi through it).\n# The old setup is in interfaces.pre-spud\nsource /etc/network/interfaces.d/*\nauto lo\niface lo inet loopback\n' | sudo tee "$I" >/dev/null
    note "Done. It takes over at the next restart (Wi-Fi stays as it is until then)."
  else
    note "Already handled by NetworkManager."
  fi
  sudo systemctl enable NetworkManager >/dev/null 2>&1
else
  note "!! NetworkManager isn't installed (no internet earlier?). Run this again when online."
fi

# ---------------------------------------------------------------- 6. SPUD itself
say "6. SPUD itself, from the SPUD nearby"
if [[ "$B" == __* ]] || [ -z "$B" ]; then
  read -rp "    Address of the SPUD to copy from (e.g. 192.168.1.50 or 10.42.0.1): " a </dev/tty
  B="http://${a#http://}"
fi
if [ ! -f "$H/spud.py" ] || ask "SPUD is already here. Get the newest from $B anyway?"; then
  if wget -q -O "$H/.spud-new.py" "$B/get/f/spud.py" && grep -q "SPUD_VERSION" "$H/.spud-new.py"; then
    mv "$H/.spud-new.py" "$H/spud.py"; note "Got SPUD $(grep -m1 -o 'SPUD_VERSION = "[^"]*"' "$H/spud.py" | cut -d'"' -f2)"
  else
    rm -f "$H/.spud-new.py"
    die "Couldn't reach a SPUD at $B. On that SPUD: sharing on? Same Wi-Fi? Then run this again:
       SPUD_FROM=http://<its address> bash spud-diet-setup.sh"
  fi
fi
cp -f "$0" "$H/spud-diet-setup.sh" 2>/dev/null || wget -q -O "$H/spud-diet-setup.sh" "$B/get/diet" 2>/dev/null
note "Setting up spudnet.net for phones..."
sudo python3 "$H/spud.py" --setup-spudnet </dev/tty >/dev/null 2>&1 && note "spudnet.net: ready" || note "(spudnet.net setup didn't finish: SPUD's W screen explains; fine to carry on)"

echo
echo "==== Setup done: $FLAVOUR ===="
echo "Next: pick what to copy from $B (books, maps, archives, a small AI model)."
echo "On a slow stick, big things take hours: you can stop with Ctrl+C any time, and carry on later"
echo "from SPUD (T > Update from another SPUD)."
if ask "Pick and copy now?"; then
  python3 "$H/spud.py" --get-from "$B" </dev/tty
fi
echo
echo "Restart to finish:  sudo reboot"
echo "It comes up straight into SPUD. Log in name: $U"
