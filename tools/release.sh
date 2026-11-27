#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Assemble a release directory from finished builds:
#   dist/openmanet-universal-<version>/
#     openmanet-universal-<version>-<board>-<image>.img.gz   firmware images
#     *.manifest, *.buildinfo                                  package list, build config
#     SOURCES.txt                                              exact commits of every input
#     LICENSES/                                                licence texts for redistributed binaries
#     SHA256SUMS                                               checksums of everything above
# With --sources, also writes openmanet-universal-<version>-sources.tar
# (git archives of the pinned forks and this repository, plus the OpenWrt dl/
# directory), which is the corresponding source for the GPL binaries.
#
# Distribution gate: tools/distribution-clearance.txt lists every component
# whose redistribution terms are not yet confirmed. While any item is "open",
# this script refuses to assemble a release. OMU_LOCAL_TEST=1 overrides that for
# local testing only: the output directory is then named
# ...-LOCAL-TEST-NOT-FOR-DISTRIBUTION and contains a notice saying so.
#
# Usage: tools/release.sh [--sources]      (run from anywhere; reads omu.lock)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION=$(sed -n 's/^OMU_VERSION=//p' "$ROOT/omu.lock")
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+-omu\.[0-9]+$ ]] || { echo "bad OMU_VERSION '$VERSION'" >&2; exit 1; }
FW="$ROOT/fork/firmware"
OUT="$ROOT/dist/openmanet-universal-$VERSION"
OPEN=$(awk '!/^[[:space:]]*(#|$)/ && $2=="open"' "$ROOT/tools/distribution-clearance.txt")
if [ -n "$OPEN" ]; then
  if [ "${OMU_LOCAL_TEST:-0}" = 1 ]; then
    OUT="$OUT-LOCAL-TEST-NOT-FOR-DISTRIBUTION"
    echo "WARNING: open distribution-clearance items; building a local test release only:" >&2
  else
    echo "Refusing: these components are not cleared for redistribution (tools/distribution-clearance.txt):" >&2
    echo "$OPEN" | sed 's/^/  /' >&2
    echo "Set OMU_LOCAL_TEST=1 for a local, not-for-distribution test release." >&2
    exit 1
  fi
  echo "$OPEN" | sed 's/^/  /' >&2
fi
WITH_SOURCES=0; [ "${1:-}" = "--sources" ] && WITH_SOURCES=1

# Refuse to package images that were not built from the locked commits.
grep -vE '^\s*(#|$|OMU_VERSION=)' "$ROOT/omu.lock" | while read -r name commit _; do
  have=$(git -C "$ROOT/fork/$name" rev-parse HEAD)
  [ "$have" = "$commit" ] || { echo "fork/$name is at $have, omu.lock says $commit" >&2; exit 1; }
  git -C "$ROOT/fork/$name" diff --quiet HEAD || { echo "fork/$name has uncommitted changes" >&2; exit 1; }
done

STAMP="$(sha256sum < "$ROOT/omu.lock" | cut -c1-64) clean"
PARTIAL="${OMU_RELEASE_PARTIAL:-0}"   # 1 = allow a release without every board (local testing only)
missing() { if [ "$PARTIAL" = 1 ]; then echo "SKIP  $*"; else echo "ERROR $* (set OMU_RELEASE_PARTIAL=1 to skip)" >&2; exit 1; fi; }
if [ -n "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ]; then missing "this repository has uncommitted changes, so SOURCES.txt would not describe it"; fi
rm -rf "$OUT"; mkdir -p "$OUT/LICENSES"
copy_board() { # <board> <bin/targets subdir>
  local board="$1" dir="$ROOT/images/build/$1" f base
  if [ ! -d "$dir" ]; then missing "$board: $dir not built"; return 0; fi
  # Only package images built from exactly this omu.lock (stamp written by omu-build.sh).
  if [ "$(cat "$dir/omu-build.stamp" 2>/dev/null)" != "$STAMP" ]; then missing "$board: images in $dir were not built cleanly from the current omu.lock (use OMU_CLEAN=1 tools/omu-build.sh)"; return 0; fi
  (cd "$dir" && sha256sum -c --quiet --ignore-missing sha256sums) || { echo "$dir: checksum mismatch" >&2; exit 1; }
  for f in "$dir"/*-squashfs-combined*.img.gz "$dir"/*.manifest "$dir"/config.buildinfo "$dir"/feeds.buildinfo "$dir"/version.buildinfo; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      openmanet-*-generic.manifest) base="openmanet-universal-$VERSION-$board.manifest" ;;
      openmanet-*) base="openmanet-universal-$VERSION-$board-${base#*-generic-}" ;;
      *) base="openmanet-universal-$VERSION-$board-$base" ;;
    esac
    cp "$f" "$OUT/$base"
  done
}
copy_board generic-x86-64
copy_board generic-armv8

{
  echo "OpenMANET Universal $VERSION"
  echo "This repository: $(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo 'not a git checkout')"
  grep -vE '^\s*(#|$|OMU_VERSION=)' "$ROOT/omu.lock" | while read -r name commit up_url up_base up_ref; do
    echo "$name: $commit (upstream $up_url $up_ref at $up_base)"
  done
  echo "feeds:"; sed 's/^/  /' "$FW/feeds.conf"
} > "$OUT/SOURCES.txt"

# Licence texts that must travel with the binaries.
cp "$ROOT/LICENSE" "$OUT/LICENSES/GPL-3.0.txt"
cp "$FW/COPYING" "$OUT/LICENSES/OpenWrt-COPYING.txt"
# Morse Micro licence texts, exactly as installed in the images: taken from the
# first packaged image's root filesystem (works without a build tree, e.g. in
# the CI release job). Needs unsquashfs (squashfs-tools), or set UNSQ.
UNSQ="${UNSQ:-$(command -v unsquashfs || echo "$FW/staging_dir/host/bin/unsquashfs4")}"
rootfs=$(ls "$ROOT"/images/build/generic-*/*-squashfs-rootfs.img.gz 2>/dev/null | head -1 || true)
[ -n "$rootfs" ] || { echo "no root filesystem image found to take licence texts from" >&2; exit 1; }
LW=$(mktemp -d); trap 'rm -rf "$LW"' EXIT
gzip -dc "$rootfs" > "$LW/rootfs.sqfs"
"$UNSQ" -q -no-progress -no-xattrs -ignore-errors -no-exit-code -d "$LW/r" "$LW/rootfs.sqfs" usr/share/licenses >/dev/null 2>&1 || true
lic="$LW/r/usr/share/licenses"
[ -s "$lic/mm8108-firmware/LICENSE" ] || { echo "Morse licence texts not found in $rootfs" >&2; exit 1; }
cp "$lic/mm8108-firmware/LICENSE" "$OUT/LICENSES/MorseMicro-Binary-Distribution-License.txt"
cp "$lic/mm8108-firmware/WHENCE.md" "$OUT/LICENSES/MorseMicro-WHENCE.md"
for f in "$lic"/morse-board-config/LICENSE.*; do cp "$f" "$OUT/LICENSES/MorseMicro-BCF-$(basename "$f")"; done
cp "$ROOT/NOTICE.md" "$OUT/LICENSES/NOTICE.md"
# Third-party firmware in the images (linux-firmware, mt76, ath11k, regdb):
# most licences require their text to accompany the binaries. Taken from the
# exact source tarballs the build used.
fwlic() { # <dl glob> <dest name> <member patterns...>
  local t; t=$(ls "$FW"/dl/$1 2>/dev/null | head -1 || true)
  [ -n "$t" ] || { echo "source tarball $1 not found in $FW/dl (needed for licence texts)" >&2; exit 1; }
  shift; local dest="$OUT/LICENSES/$1"; shift
  mkdir -p "$dest"
  tar -C "$dest" --strip-components=1 --wildcards -xf "$t" "$@"
}
fwlic 'linux-firmware-*.tar.*' linux-firmware '*/WHENCE' '*/LICEN[CS]E*'
fwlic 'mt76-*.tar.*' mt76-firmware '*/firmware/LICENSE'
fwlic 'ath11k-firmware-*.tar.*' ath11k-firmware '*/LICENSE.qca_firmware'
fwlic 'wireless-regdb-*.tar.*' wireless-regdb '*/LICENSE'

if [ "$WITH_SOURCES" = 1 ]; then
  S="$OUT/openmanet-universal-$VERSION-sources"; mkdir -p "$S"
  git -C "$ROOT" archive --prefix=openmanet-universal/ -o "$S/openmanet-universal.tar" HEAD
  # Clearance C2: the Gateworks GW16170 board file is not redistributed, so it
  # is left out of the packages fork's archive as well as the images.
  grep -vE '^\s*(#|$|OMU_VERSION=)' "$ROOT/omu.lock" | while read -r name commit _; do
    git -C "$ROOT/fork/$name" archive --prefix="$name/" -o "$S/$name.tar" "$commit" -- . \
      ':(exclude)morse-micro/mm8108-firmware/files/bcf_mm8108_m20_us.bin'
  done
  # dl/ can hold source tarballs of earlier openmanetd pins (with go-alfred,
  # clearance C1). Ship only the one the build used.
  omd=$(awk '$1=="openmanetd"{print $2}' "$ROOT/omu.lock")
  [ -f "$FW/dl/openmanetd-1.4.0-$omd.tar.zst" ] || { echo "dl/openmanetd tarball for $omd missing" >&2; exit 1; }
  tar -C "$FW" --exclude='dl/openmanetd-*' -cf "$S/openwrt-dl.tar" dl
  tar -C "$FW" -rf "$S/openwrt-dl.tar" "dl/openmanetd-1.4.0-$omd.tar.zst"
  tar -C "$OUT" -cf "$OUT/openmanet-universal-$VERSION-sources.tar" "$(basename "$S")"
  rm -rf "$S"
fi

if [ -n "$OPEN" ]; then
  { echo "LOCAL TEST BUILD - NOT FOR DISTRIBUTION"
    echo "These components are not cleared for redistribution:"; echo "$OPEN"; } > "$OUT/NOT-FOR-DISTRIBUTION.txt"
fi
(cd "$OUT" && find . -type f ! -name SHA256SUMS -printf '%P\n' | LC_ALL=C sort | xargs -d '\n' sha256sum > SHA256SUMS)
echo "Release assembled in $OUT"; cat "$OUT/SHA256SUMS"
