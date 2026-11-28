#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Prepare the two USB sticks for the one-command hardware test
# (tools/hw/omu-hw-run.sh). Run on a Linux computer:
#   sudo bash tools/hw/prep-hw-test.sh
#
#   Stick A (boot stick):    ERASED, gets the signed release's x86-64 UEFI image
#                            plus the launcher /boot/omu-test.
#   Stick B (results stick): ERASED, formatted FAT32 with label OMUTEST, gets the
#                            test scripts, the GW16170 board file and a checklist.
#
# Sticks are chosen by serial number and must be removable USB disks; the
# script refuses internal disks and anything mounted, and asks for YES before
# erasing each one.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
REL="$ROOT/dist/openmanet-x86-arm-1.8.1-omu.1"
IMG="$REL/openmanet-x86-arm-1.8.1-omu.1-generic-x86-64-squashfs-combined-efi.img.gz"
BCF="$ROOT/images/hw-test/bcf_mm8108_m20_us.bin"
BCF_SHA=7fdc1f9ed7ecb1cae20369383eb9d24878230226a4ac09c16a7680acd4a5e1e2

[ "$(id -u)" = 0 ] || { echo "Run with sudo."; exit 1; }
[ -f "$IMG" ] || { echo "Release image not found: $IMG"; exit 1; }
[ "$(sha256sum < "$BCF" | cut -c1-64)" = "$BCF_SHA" ] || { echo "Board file missing or wrong: $BCF"; exit 1; }

echo "== Checking the release signature and checksums"
"$ROOT/tools/verify-release.sh" "$REL" | tail -n1

find_stick() { # <serial> -> /dev/sdX, or fail
  local d s
  for d in /sys/block/sd*; do
    s=$(udevadm info --query=property --path="$d" 2>/dev/null | sed -n 's/^ID_SERIAL_SHORT=//p')
    if [ "$s" = "$1" ]; then echo "/dev/$(basename "$d")"; return 0; fi
  done
  return 1
}
check_stick() { # <dev>
  local b; b=$(basename "$1")
  [ "$(cat "/sys/block/$b/removable")" = 1 ] || [ "$(udevadm info --query=property --name="$1" | sed -n 's/^ID_BUS=//p')" = usb ] \
    || { echo "$1 is not a removable USB disk; refusing."; exit 1; }
  if lsblk -no MOUNTPOINTS "$1" | grep -q .; then
    echo "$1 has mounted partitions. Eject them in your file manager first, then run this again."; exit 1
  fi
}
confirm() { # <dev> <what>
  lsblk -o NAME,SIZE,MODEL,SERIAL "$1"
  read -r -p "ERASE $1 and $2? Type YES: " a; [ "$a" = YES ] || { echo "Aborted; nothing written."; exit 1; }
}

echo
echo "== USB disks now connected"
lsblk -d -o NAME,SIZE,TRAN,RM,MODEL,SERIAL | awk 'NR==1 || $3=="usb"'
echo
read -r -p "Serial of stick A (becomes the OpenMANET boot stick): " SA
read -r -p "Serial of stick B (becomes the results stick):        " SB
[ "$SA" != "$SB" ] || { echo "The two sticks must be different."; exit 1; }
A=$(find_stick "$SA") || { echo "No disk with serial $SA."; exit 1; }
B=$(find_stick "$SB") || { echo "No disk with serial $SB."; exit 1; }
check_stick "$A"; check_stick "$B"

# OpenWrt images carry metadata after the gzip stream; gzip then warns
# "trailing garbage ignored" and exits 2. That is expected, not an error.
img() { gzip -dc "$IMG" 2>/dev/null || [ $? -le 2 ]; }
N=$(img | wc -c)
if cmp -s -n "$N" <(img) "$A"; then
  echo; echo "Stick A already holds this image; not rewriting it."
else
  echo; confirm "$A" "write OpenMANET x86-ARM 1.8.1-omu.1 (x86-64 UEFI) to it"
  img | dd of="$A" bs=4M conv=fsync status=progress
  sync
fi
cmp -n "$N" <(img) "$A" && echo "Stick A: WRITE VERIFIED" || { echo "Stick A: VERIFY FAILED"; exit 1; }
# Add the launcher to the boot partition (mounted at /boot on the node).
partprobe "$A" 2>/dev/null || blockdev --rereadpt "$A"; udevadm settle; sleep 1
M=$(mktemp -d); mount "${A}1" "$M"; [ -d "$M/boot" ] || { echo "Stick A: no boot/ folder on partition 1"; umount "$M"; exit 1; }; cp "$ROOT/tools/hw/omu-test" "$M/boot/omu-test"; sync; umount "$M"; rmdir "$M"
echo "Stick A: launcher added (sh /boot/omu-test)"

echo; confirm "$B" "format it FAT32 as OMUTEST"
wipefs -aq "$B"
printf 'label: dos\n,,c\n' | sfdisk -q "$B"
udevadm settle; sleep 1
P="${B}1"
mkfs.vfat -F 32 -n OMUTEST "$P" >/dev/null
M=$(mktemp -d)
mount "$P" "$M"
cp "$ROOT/tools/hw/omu-hw-run.sh" "$ROOT/tools/hw/omu-usb-stability.sh" "$ROOT/tools/hw/omu-load.lua" "$BCF" "$M/"
cp "$ROOT/tools/hw/HW-TEST-CHECKLIST.txt" "$M/"
mkdir -p "$M/results"
sync; umount "$M"; rmdir "$M"
echo "Stick B: ready (OMUTEST: test scripts, board file, checklist)."
echo
echo "Both sticks are ready. Follow HW-TEST-CHECKLIST.txt (also on stick B)."
