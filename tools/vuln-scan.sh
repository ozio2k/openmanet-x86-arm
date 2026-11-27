#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Known-vulnerability scan (govulncheck) of the openmanetd that actually ships:
# the binary is extracted from the built image's root filesystem and scanned
# in binary mode. With --source, also scans the pinned openmanetd source tree.
# Run inside the build container. Needs network access for the Go toolchain and
# the Go vulnerability database. Exit 0 only if nothing is found.
#
# Usage: vuln-scan.sh <images dir> [--source]
#   e.g. vuln-scan.sh /work/images/build/generic-x86-64 --source
set -euo pipefail
DIR="${1:?usage: $0 <images dir> [--source]}"
GOVULNCHECK_VERSION=v1.10.0
GO_VERSION=go1.26.11
export GOPATH=/work/.home/go GOCACHE=/work/.home/gocache GOFLAGS=-modcacherw GOTOOLCHAIN=$GO_VERSION
UNSQ="${UNSQ:-/work/fork/firmware/staging_dir/host/bin/unsquashfs4}"
GV="$GOPATH/bin/govulncheck"
[ -x "$GV" ] && "$GV" -version 2>/dev/null | grep -q "$GOVULNCHECK_VERSION" \
  || go install "golang.org/x/vuln/cmd/govulncheck@$GOVULNCHECK_VERSION"
PATH="$(go env GOROOT)/bin:$PATH"

W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
gzip -dc "$(ls "$DIR"/*-squashfs-rootfs.img.gz | head -1)" > "$W/rootfs.sqfs"
"$UNSQ" -q -no-progress -no-xattrs -ignore-errors -no-exit-code -d "$W/r" "$W/rootfs.sqfs" usr/bin/openmanetd >/dev/null 2>&1
B="$W/r/usr/bin/openmanetd"
[ -f "$B" ] || { echo "FAIL  openmanetd not found in the image"; exit 1; }

rc=0
echo "== $(date -u +%FT%TZ) govulncheck $GOVULNCHECK_VERSION, binary mode"
echo "image: $(basename "$DIR"), openmanetd sha256 $(sha256sum < "$B" | cut -c1-64)"
go version -m "$B" | grep -E "^\S|golang.org/x/(net|crypto)\s" | sed "s|$W/r/||"
"$GV" -mode binary "$B" || rc=1
if [ "${2:-}" = "--source" ]; then
  echo "== source mode: /work/fork/openmanetd at $(git -C /work/fork/openmanetd rev-parse --short HEAD)"
  (cd /work/fork/openmanetd && CGO_ENABLED=1 "$GV" ./...) || rc=1
fi
[ $rc = 0 ] && echo "RESULT: no known vulnerabilities" || echo "RESULT: vulnerabilities found"
exit $rc
