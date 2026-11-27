#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Reproducibility test: two complete clean builds of one board from the same
# omu.lock, then a byte-for-byte comparison. Run inside the build container.
# Usage: repro-test.sh <board> <bin/targets subdir, e.g. x86/64>
set -euo pipefail
BOARD="$1"; TGT="$2"; FW=/work/fork/firmware; OUT=/work/images/repro
for run in 1 2; do
  OMU_CLEAN=1 /work/tools/omu-build.sh "$BOARD" >/dev/null
  rm -rf "$OUT-$run"; mkdir -p "$OUT-$run"; cp -a "$FW/bin/targets/$TGT/." "$OUT-$run/"
  echo "clean build $run done: $(grep combined-efi "$OUT-$run/sha256sums")"
done
/work/tools/compare-builds.sh "$OUT-1" "$OUT-2" "$FW/staging_dir/host/bin/unsquashfs4"
