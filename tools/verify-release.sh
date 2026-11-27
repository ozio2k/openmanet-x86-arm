#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Verify a downloaded release: first that SHA256SUMS was signed by the
# project's release key, then that the downloaded files match it. Files you
# did not download are skipped. Needs OpenSSH 8.1 or later.
#
# Usage: tools/verify-release.sh <dir with SHA256SUMS and SHA256SUMS.sig> [allowed_signers]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${1:?usage: tools/verify-release.sh <release dir> [allowed_signers]}"
SIGNERS="${2:-$ROOT/keys/allowed_signers}"

for f in "$DIR/SHA256SUMS" "$DIR/SHA256SUMS.sig" "$SIGNERS"; do
  [ -f "$f" ] || { echo "$f not found" >&2; exit 1; }
done
ssh-keygen -Y verify -f "$SIGNERS" -I release@openmanet-universal -n omu-release \
  -s "$DIR/SHA256SUMS.sig" < "$DIR/SHA256SUMS" \
  || { echo "SIGNATURE CHECK FAILED: do not use these files." >&2; exit 1; }
(cd "$DIR" && sha256sum --strict -c --ignore-missing SHA256SUMS) \
  || { echo "CHECKSUM CHECK FAILED: do not use these files." >&2; exit 1; }
echo "OK: signature valid and every downloaded file matches."
