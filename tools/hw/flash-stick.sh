#!/bin/bash
# Write an OpenMANET image to the Kingston stick ONLY (matched by serial and
# removable flag), then verify the write. Usage: sudo bash flash-stick.sh <legacy|efi> <stick-serial>
# (find the serial with: lsblk -o NAME,SIZE,MODEL,SERIAL)
set -euo pipefail
SERIAL="${2:?usage: $0 <legacy|efi> <stick-serial>  (lsblk -o NAME,SIZE,MODEL,SERIAL)}"
DIR="$(cd "$(dirname "$0")/../.." && pwd)/images/x86-64-diag"
case "${1:-legacy}" in
  legacy) IMG=$DIR/openmanet-24.10-1.8.1-x86-64-generic-squashfs-combined.img.gz ;;
  efi)    IMG=$DIR/openmanet-24.10-1.8.1-x86-64-generic-squashfs-combined-efi.img.gz ;;
  *) echo "usage: $0 <legacy|efi> <stick-serial>"; exit 2 ;;
esac
( cd "$DIR" && sha256sum -c --ignore-missing --quiet sha256sums ) || { echo "image checksum FAILED; not writing"; exit 1; }
DEV=""
for d in /sys/block/sd*; do
  s=$(udevadm info --query=property --path="$d" 2>/dev/null | sed -n 's/^ID_SERIAL_SHORT=//p')
  [ "$s" = "$SERIAL" ] && DEV=/dev/$(basename "$d")
done
[ -n "$DEV" ] || { echo "Stick (serial $SERIAL) not found; nothing written."; exit 1; }
[ "$(cat "/sys/block/$(basename "$DEV")/removable")" = 1 ] || { echo "$DEV not removable; refusing."; exit 1; }
lsblk -o NAME,SIZE,MODEL,SERIAL,MOUNTPOINTS "$DEV"
if lsblk -no MOUNTPOINTS "$DEV" | grep -q .; then echo "$DEV has mounted partitions; unmount them first."; exit 1; fi
read -r -p "ERASE $DEV and write $(basename "$IMG")? Type YES: " a; [ "$a" = YES ] || { echo "aborted"; exit 1; }
zcat "$IMG" | dd of="$DEV" bs=4M conv=fsync status=progress
sync
N=$(zcat "$IMG" | wc -c)
if cmp -n "$N" <(zcat "$IMG") "$DEV"; then echo "WRITE VERIFIED: $DEV matches $(basename "$IMG")"; else echo "VERIFY FAILED"; exit 1; fi
