#!/usr/bin/env bash
# untwin-stick.sh - give a cloned stick its own IDs, so two SPUD sticks can be plugged in together safely.
#
# A stick copied from another stick has the same filesystem IDs. The boot menu finds its system by that ID, so
# with both sticks plugged in, one stick's boot menu can start the OTHER stick's system, and updates can land on
# the wrong stick. This gives the stick you name new IDs and updates its own settings and boot entries to match.
#
#   Run from the OTHER stick (or the laptop's normal system), with the stick to fix plugged in:
#     lsblk -o NAME,SIZE,MODEL,TRAN          (find it: e.g. sdb)
#     sudo bash untwin-stick.sh /dev/sdb
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run with sudo:  sudo bash $0 /dev/sdX"; exit 1; }
DISK="${1:-}"
if [ -z "$DISK" ] || [ ! -b "$DISK" ] || [ "$(lsblk -dno TYPE "$DISK" 2>/dev/null)" != "disk" -a "$(lsblk -dno TYPE "$DISK" 2>/dev/null)" != "loop" ]; then
  echo "Name the whole drive to fix, e.g.:  sudo bash $0 /dev/sdb"; echo; lsblk -o NAME,SIZE,MODEL,TRAN,MOUNTPOINTS; exit 1
fi
ROOTSRC=$(findmnt -no SOURCE /)
ROOTDISK=/dev/$(lsblk -no PKNAME "$ROOTSRC" 2>/dev/null | head -1)
if [ "$DISK" = "$ROOTDISK" ] || [ "$DISK" = "$ROOTSRC" ]; then
  echo "$DISK is the drive you're running from. Plug in the other stick and name that one."; exit 1
fi
RUN_ROOT=${SPUD_TEST_RUN_ROOT:-$(findmnt -no UUID /)}
RUN_ESP=${SPUD_TEST_RUN_ESP:-$(findmnt -no UUID /boot/efi 2>/dev/null)}

# Close anything open on that drive, then find its system and boot partitions.
PARTS=${SPUD_TEST_PARTS:-$(lsblk -lnpo NAME "$DISK" | tail -n +2)}
for p in $PARTS; do umount "$p" 2>/dev/null; done
T=/mnt/untwin; mkdir -p "$T"
ROOTP=""; ESPP=""
for p in $PARTS; do
  case "$(blkid -o value -s TYPE "$p" 2>/dev/null)" in
    ext4) mount -o ro "$p" "$T" 2>/dev/null && { [ -f "$T/etc/fstab" ] && ROOTP=$p; umount "$T"; } ;;
    vfat) mount -o ro "$p" "$T" 2>/dev/null && { [ -d "$T/loader/entries" ] && ESPP=$p; umount "$T"; } ;;
  esac
done
[ -n "$ROOTP" ] || { echo "No Linux system found on $DISK. Stopping."; exit 1; }
OLD_ROOT=$(blkid -o value -s UUID "$ROOTP"); OLD_ESP=""
[ -n "$ESPP" ] && OLD_ESP=$(blkid -o value -s UUID "$ESPP")

echo "Drive to fix: $DISK   ($(lsblk -dno SIZE,MODEL "$DISK" | xargs))"
echo "  system   $ROOTP  ID $OLD_ROOT  $([ "$OLD_ROOT" = "$RUN_ROOT" ] && echo '<- SAME as the system you are running')"
[ -n "$ESPP" ] && echo "  boot     $ESPP  ID $OLD_ESP  $([ "${OLD_ESP^^}" = "${RUN_ESP^^}" ] && echo '<- SAME as the boot partition you are running')"
TWIN_ROOT=0; TWIN_ESP=0
[ "$OLD_ROOT" = "$RUN_ROOT" ] && TWIN_ROOT=1
[ -n "$ESPP" ] && [ "${OLD_ESP^^}" = "${RUN_ESP^^}" ] && TWIN_ESP=1
if [ $TWIN_ROOT = 0 ] && [ $TWIN_ESP = 0 ]; then echo; echo "Its IDs are already its own. Nothing to do."; exit 0; fi
if [ $TWIN_ROOT = 1 ] && [ -z "$ESPP" ]; then
  echo; echo "!! Couldn't find that drive's boot partition (with its boot menu). Changing the system ID without"
  echo "   updating its boot menu would stop it starting, so nothing was changed."; exit 1
fi
echo
echo "This gives that drive new IDs and updates its drive list (fstab) and boot menu to match."
echo "Nothing else on it changes. Its files are untouched."
read -rp "Type YES to continue: " ok
[ "$ok" = "YES" ] || { echo "Cancelled."; exit 1; }

NEW_ROOT="$OLD_ROOT"; NEW_ESP="$OLD_ESP"
if [ $TWIN_ROOT = 1 ]; then
  echo "Checking the system partition first (a minute or two)..."
  e2fsck -fp "$ROOTP"; rc=$?
  [ $rc -le 1 ] || { echo "!! The check found problems (code $rc). Stopping; nothing was changed."; exit 1; }
  NEW_ROOT=$(cat /proc/sys/kernel/random/uuid)
  tune2fs -U "$NEW_ROOT" "$ROOTP" >/dev/null || { echo "!! Couldn't set the new ID. Nothing was changed."; exit 1; }
  echo "  system ID: $OLD_ROOT -> $NEW_ROOT"
fi
if [ $TWIN_ESP = 1 ]; then
  ID=$(od -An -N4 -tx4 /dev/urandom | tr -d ' \n' | tr a-f A-F)
  fatlabel -i "$ESPP" "$ID" >/dev/null 2>&1 || { echo "!! Couldn't set the boot partition's new ID."; }
  NEW_ESP=$(blkid -o value -s UUID "$ESPP")
  echo "  boot ID:   $OLD_ESP -> $NEW_ESP"
fi

# Its own drive list
mount "$ROOTP" "$T" || { echo "!! Couldn't open the system partition to update it."; exit 1; }
cp -a "$T/etc/fstab" "$T/etc/fstab.pre-untwin"
sed -i "s/$OLD_ROOT/$NEW_ROOT/gI" "$T/etc/fstab"
[ $TWIN_ESP = 1 ] && sed -i "s/$OLD_ESP/$NEW_ESP/gI" "$T/etc/fstab"
echo "  drive list: $(grep -c "$NEW_ROOT" "$T/etc/fstab") line(s) now use the new system ID"
umount "$T"

# Its own boot menu
if [ -n "$ESPP" ]; then
  mount "$ESPP" "$T" || { echo "!! Couldn't open the boot partition. Boot entries NOT updated."; exit 1; }
  # Pop keeps each system's kernel in a folder named after the system ID: it moves with the ID.
  if [ "$NEW_ROOT" != "$OLD_ROOT" ] && [ -d "$T/EFI/Pop_OS-$OLD_ROOT" ]; then
    if [ -e "$T/EFI/Pop_OS-$NEW_ROOT" ]; then echo "!! $T/EFI/Pop_OS-$NEW_ROOT already exists - left as is"
    else mv "$T/EFI/Pop_OS-$OLD_ROOT" "$T/EFI/Pop_OS-$NEW_ROOT" && echo "  kernel folder: renamed to match"; fi
  fi
  n=0
  for f in "$T"/loader/entries/*.conf; do
    grep -q "$OLD_ROOT" "$f" || continue
    cp -a "$f" "$f.pre-untwin"; sed -i "s/$OLD_ROOT/$NEW_ROOT/g" "$f"; n=$((n+1))
  done
  echo "  boot menu: $n entr$([ $n = 1 ] && echo y || echo ies) updated"
  for f in "$T"/loader/entries/*.conf; do                  # every kernel the menu names must be there
    k=$(awk '$1=="linux"{print $2}' "$f"); [ -z "$k" ] && continue
    [ -f "$T$k" ] || echo "!! $(basename "$f") points at $k, which isn't on the boot partition - tell whoever helps you"
  done
  umount "$T"
fi
sync
echo
echo "Done. Boot that stick once on its own to check it starts. After that, both sticks can be plugged in together."
