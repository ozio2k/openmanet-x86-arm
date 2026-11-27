#!/bin/sh
# Run a command in the rootless OpenMANET Universal build container.
# Workspace is mounted at /work; processes run as the invoking user (keep-id),
# so no files are created as root and OpenWrt's "don't build as root" holds.
set -eu
W=$(cd "$(dirname "$0")/.." && pwd)
IMG=localhost/omu-build:ubuntu24.04
if ! podman image exists "$IMG"; then
  podman build -t "$IMG" -f "$W/tools/Containerfile" "$W/tools"
fi
exec podman run --rm --userns=keep-id --security-opt label=disable --hostname omu-build \
  -v "$W:/work" -v "$W:$W" -w /work -e HOME=/work/.home "$IMG" "$@"
