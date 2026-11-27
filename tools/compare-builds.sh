#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Reproducibility check: compare two copies of a bin/targets/<target>/<subtarget>
# directory from independent builds of the same omu.lock.
#
# Usage: compare-builds.sh <dirA> <dirB> [unsquashfs]
# Prints SAME/DIFF per artefact. When the root filesystems differ, unpacks both
# (needs unsquashfs; inside the container use
# /work/fork/firmware/staging_dir/host/bin/unsquashfs4) and lists the files
# whose contents differ.
set -uo pipefail
A="${1:?usage: $0 <dirA> <dirB> [unsquashfs]}"; B="${2:?}"; UNSQ="${3:-unsquashfs}"
rc=0
for f in $(cd "$A" && ls *.img.gz *.bin *.manifest 2>/dev/null); do
  if [ ! -e "$B/$f" ]; then echo "ONLY-A $f"; rc=1; continue; fi
  ha=$(sha256sum < "$A/$f" | cut -c1-64); hb=$(sha256sum < "$B/$f" | cut -c1-64)
  if [ "$ha" = "$hb" ]; then echo "SAME   $f  $ha"; else echo "DIFF   $f"; rc=1; fi
done
ra=$(ls "$A"/*-squashfs-rootfs.img.gz 2>/dev/null | head -1)
if [ "$rc" != 0 ] && [ -n "$ra" ] && command -v "$UNSQ" >/dev/null; then
  W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
  for s in A B; do
    d=$([ $s = A ] && echo "$A" || echo "$B")
    gzip -dc "$d/$(basename "$ra")" > "$W/$s.sqfs" 2>/dev/null
    "$UNSQ" -q -no-progress -no-xattrs -ignore-errors -no-exit-code -d "$W/$s" "$W/$s.sqfs" >/dev/null 2>&1
  done
  echo "--- files that differ inside the root filesystem:"
  diff -rq "$W/A" "$W/B" | sed "s|$W/||g" | head -50
fi
[ "$rc" = 0 ] && echo "RESULT: builds are bit-identical" || echo "RESULT: builds differ"
exit $rc
