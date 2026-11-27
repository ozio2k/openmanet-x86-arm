#!/bin/bash
# Inside the container: configure and build one OpenMANET board.
# Usage: omu-build.sh <board> [tree]   (tree defaults to /work/fork/firmware)
set -euo pipefail
BOARD="$1"; TREE="${2:-/work/fork/firmware}"
LOGDIR=/work/evidence/build; mkdir -p "$LOGDIR" /work/.home
STAMP=$(date +%Y%m%d-%H%M%S); LOG="$LOGDIR/$BOARD-$(basename "$(dirname "$TREE")")-$STAMP.log"
cd "$TREE"
# OMU_CLEAN=1: start from "make clean" (required for release images).
KIND=incremental
# A fresh tree (no .config yet) is already clean, and "make clean" there would
# start the interactive menuconfig, which fails without a terminal (CI).
if [ "${OMU_CLEAN:-0}" = 1 ]; then
  if [ -f .config ]; then make clean >/dev/null; fi
  KIND=clean
fi
{
  echo "== tree $TREE commit $(git rev-parse HEAD) board $BOARD"
  ./scripts/openmanet_setup.sh -i -b "$BOARD"
  make -j"$(nproc)" download
  make -j"$(nproc)" || make -j1 V=s
  echo "== images"; find bin/targets -newer .config -type f \( -name '*.img.gz' -o -name 'sha256sums' -o -name '*.manifest' \) | sort
  # Record which omu.lock these images came from and whether the build was
  # clean (checked by tools/release.sh: releases use clean builds only, because
  # incremental builds can leave stale package metadata in the image).
  while IFS= read -r d; do
    echo "$(sha256sum < /work/omu.lock | cut -c1-64) $KIND" > "$d/omu-build.stamp"
    # Keep a copy outside bin/: "make clean" for another board deletes all of bin/.
    rm -rf "/work/images/build/$BOARD"; mkdir -p "/work/images/build/$BOARD"
    find "$d" -maxdepth 1 -type f -exec cp -a {} "/work/images/build/$BOARD/" \;
    echo "== copied to images/build/$BOARD"
  done < <(find bin/targets -mindepth 3 -maxdepth 3 -name sha256sums -newer .config -printf '%h\n')
} 2>&1 | tee "$LOG"
