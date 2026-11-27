#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Write a text fingerprint of a build: the image checksums plus the SHA-256 of
# every file (and target of every symlink) in the root filesystem. Two builds
# can then be compared by diffing two small text files, without copying or
# publishing the images themselves. Run inside the build container.
#
# Usage: rootfs-hashes.sh <images dir> > fingerprint.txt
set -euo pipefail
DIR="${1:?usage: $0 <images dir>}"
UNSQ="${UNSQ:-/work/fork/firmware/staging_dir/host/bin/unsquashfs4}"
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
echo "## image checksums"
(cd "$DIR" && LC_ALL=C sort -k2 sha256sums | grep -E '\.(img\.gz|bin|manifest)$')
echo "## root filesystem"
gzip -dc "$(ls "$DIR"/*-squashfs-rootfs.img.gz | head -1)" > "$W/rootfs.sqfs"
"$UNSQ" -q -no-progress -no-xattrs -ignore-errors -no-exit-code -d "$W/r" "$W/rootfs.sqfs" >/dev/null 2>&1
cd "$W/r"
find . \( -type f -o -type l \) -print0 | LC_ALL=C sort -z | while IFS= read -r -d '' f; do
  if [ -L "$f" ]; then printf 'link %s -> %s\n' "${f#./}" "$(readlink "$f")"
  else printf '%s %s\n' "$(sha256sum < "$f" | cut -c1-64)" "${f#./}"; fi
done
