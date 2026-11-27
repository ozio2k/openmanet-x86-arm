#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Release policy checks on a built OpenMANET Universal image. Run inside the
# build container after tools/omu-build.sh.
#
# Usage: check-image.sh <bin/targets/... directory>
#   e.g. check-image.sh /work/fork/firmware/bin/targets/x86/64
# Optional: OMU_FORBIDDEN_STRINGS="regex" also fails the check if any file in
# the root filesystem matches (use it locally for personal data; never commit
# the patterns).
set -euo pipefail
DIR="${1:?usage: $0 <bin/targets/<target>/<subtarget>>}"
TREE="$(cd "$DIR/../../../.." && pwd)"
[ -x "$TREE/staging_dir/host/bin/unsquashfs4" ] || TREE=/work/fork/firmware
UNSQ="${UNSQ:-$TREE/staging_dir/host/bin/unsquashfs4}"
[ -x "$UNSQ" ] || { echo "unsquashfs not found (set UNSQ=)"; exit 1; }
FAIL=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; FAIL=1; }

cd "$DIR"
sha256sum -c --quiet --ignore-missing sha256sums && pass "sha256sums match the files" || fail "sha256sums mismatch"

ROOTFS_GZ=$(ls ./*-squashfs-rootfs.img.gz | head -1)
WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
gzip -dc "$ROOTFS_GZ" > "$WORK/rootfs.sqfs" 2>/dev/null || true
"$UNSQ" -q -no-progress -no-xattrs -ignore-errors -no-exit-code -d "$WORK/root" "$WORK/rootfs.sqfs" >/dev/null 2>&1
R="$WORK/root"; [ -x "$R/sbin/init" ] || { echo "FAIL  could not unpack the root filesystem"; exit 1; }

# 1. Licence obligations for Morse Micro binaries.
for f in usr/share/licenses/mm8108-firmware/LICENSE usr/share/licenses/mm8108-firmware/WHENCE.md \
         usr/share/licenses/morse-board-config/LICENSE.morsemicro usr/share/licenses/morse-board-config/WHENCE.md; do
  [ -s "$R/$f" ] && pass "licence text present: /$f" || fail "missing licence text: /$f"
done
# 2. No board configuration files whose licence is unknown (morse-firmware WHENCE.md).
bad=$(cd "$R/lib/firmware/morse" && ls bcf_wcx040_fc.bin bcf_fgh100*.bin 2>/dev/null || true)
[ -z "$bad" ] && pass "no BCFs with unknown licence" || fail "BCFs with unknown licence shipped: $bad"
# 2b. No third-party firmware whose licence terms cannot be met (linux-firmware
# WHENCE: edgeport is "Allegedly GPLv2+, but no source visible").
bad=$(ls -d "$R"/lib/firmware/edgeport 2>/dev/null | sed "s|$R||" || true)
[ -z "$bad" ] && pass "no firmware with unmeetable licence terms (edgeport)" || fail "firmware with unmeetable licence terms shipped: $bad"
# 3. HaLow radio support for the generic boards.
for f in lib/firmware/morse/mm8108b2-rl.bin usr/sbin/omu-bcf \
         usr/sbin/omu-halow-diag etc/board.d/99_omu_board_id etc/init.d/omu-morse-fix usr/bin/openmanetd; do
  [ -e "$R/$f" ] && pass "present: /$f" || fail "missing: /$f"
done
# 3b. Licence clearance C2: the Gateworks GW16170 board file has no stated
# redistribution terms, so it must not ship; only the link omu-bcf fills in.
if [ -f "$R/lib/firmware/morse/bcf_mm8108_m20_us.bin" ]; then fail "Gateworks GW16170 board file is shipped (clearance C2)"
elif [ -L "$R/lib/firmware/morse/bcf_boardtype_0808.bin" ]; then pass "GW16170 board file not shipped; bcf_boardtype_0808.bin link waits for omu-bcf"
else fail "bcf_boardtype_0808.bin link missing"; fi
# 3c. Licence clearance C1: openmanetd must not contain go-alfred or alfred's
# GPL-2.0 C sources (they arrive only through go-alfred).
if grep -aqE 'github.com/openmanet/go-alfred|go_alfred_' "$R/usr/bin/openmanetd"; then fail "openmanetd contains go-alfred (clearance C1)"
else pass "openmanetd contains no go-alfred code"; fi
ko=$(find "$R/lib/modules" -name morse.ko | head -1)
if [ -n "$ko" ] && grep -aq "OMU: chip did not answer USB commands" "$ko"; then pass "morse.ko carries the USB timeout hint"; else fail "morse.ko missing or without the USB timeout hint"; fi
# 4. No private keys or build-host paths in the root filesystem.
keys=$(grep -rlaE -- '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----' "$R" 2>/dev/null | sed "s|^$R||" || true)
[ -z "$keys" ] && pass "no private keys in rootfs" || fail "private key material in: $keys"
paths=$(grep -rlaE '(^|[^A-Za-z0-9_.-])/home/[a-z_][a-z0-9_-]*/' "$R" 2>/dev/null | sed "s|^$R||" | head -5 || true)
[ -z "$paths" ] && pass "no /home/<user>/ build paths in rootfs" || fail "build-host paths in: $paths"
if [ -n "${OMU_FORBIDDEN_STRINGS:-}" ]; then
  hits=$(grep -rlaE -- "$OMU_FORBIDDEN_STRINGS" "$R" 2>/dev/null | sed "s|^$R||" | head -5 || true)
  [ -z "$hits" ] && pass "no forbidden strings" || fail "forbidden strings in: $hits"
fi

[ "$FAIL" = 0 ] && echo "RESULT: all image checks passed" || { echo "RESULT: image checks FAILED"; exit 1; }
