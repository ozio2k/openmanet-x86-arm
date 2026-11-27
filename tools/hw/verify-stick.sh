#!/bin/bash
# READ-ONLY check of the OpenMANET x86-64 USB stick against the built image.
# Finds the stick by serial number (never guesses a device), reads it, writes nothing.
# Usage: sudo bash verify-stick.sh <stick-serial>   (find it with: lsblk -o NAME,SIZE,MODEL,SERIAL)
set -euo pipefail
SERIAL="${1:?usage: $0 <stick-serial>  (lsblk -o NAME,SIZE,MODEL,SERIAL)}"
SQ_SHA=c7bc297d242f0ded71355009747f3a3202d78896e25f5cefe314bca545cba2f9   # squashfs, 47236538 bytes
SQ_LEN=47236538; SQ_OFF=$((66048*512))
P1_SHA=a4f9cc55b3c79ceb330e16d5de9eb8320de81fff80b9c253584135dd6844a711   # boot partition, 32 MiB
P1_OFF=$((512*512)); P1_LEN=$((65536*512))
OUT="$(cd "$(dirname "$0")/../.." && pwd)/evidence/t-hw-stick-verify.txt"

DEV=""
for d in /sys/block/sd*; do
  s=$(udevadm info --query=property --path="$d" 2>/dev/null | sed -n 's/^ID_SERIAL_SHORT=//p')
  [ "$s" = "$SERIAL" ] && DEV=/dev/$(basename "$d")
done
[ -n "$DEV" ] || { echo "Stick with serial $SERIAL not found; nothing done."; exit 1; }
[ "$(cat "/sys/block/$(basename "$DEV")/removable")" = 1 ] || { echo "$DEV is not removable; refusing."; exit 1; }

{
echo "== $(date -Is) device $DEV serial $SERIAL (read-only)"
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS "$DEV"
sq=$(dd if="$DEV" iflag=skip_bytes,count_bytes skip=$SQ_OFF count=$SQ_LEN bs=4M status=none | sha256sum | cut -c1-64)
p1=$(dd if="$DEV" iflag=skip_bytes,count_bytes skip=$P1_OFF count=$P1_LEN bs=4M status=none | sha256sum | cut -c1-64)
[ "$sq" = "$SQ_SHA" ] && echo "SQUASHFS ROOT: MATCHES IMAGE" || echo "SQUASHFS ROOT: DIFFERS ($sq)"
[ "$p1" = "$P1_SHA" ] && echo "BOOT PARTITION: MATCHES IMAGE" || echo "BOOT PARTITION: DIFFERS ($p1) - can be normal if OpenWrt touched /boot"
echo "Read errors in kernel log since boot for $(basename $DEV):"
journalctl -k -b 0 --no-pager | grep -i -E "$(basename $DEV).*(error|I/O)|blk_update_request" | tail -5 || true
} 2>&1 | tee "$OUT"
[ -n "${SUDO_USER:-}" ] && chown "$SUDO_USER:" "$OUT" 2>/dev/null || true
