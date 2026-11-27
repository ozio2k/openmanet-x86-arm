#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Sign a release's SHA256SUMS with the maintainer's release key, writing
# SHA256SUMS.sig next to it. Run in an interactive terminal: ssh-keygen asks
# for the key's passphrase.
#
# Before signing, every file listed in SHA256SUMS must be present and match,
# so only a complete, checked release gets a signature. Afterwards the
# signature is verified against keys/allowed_signers.
#
# Usage: tools/sign-release.sh <release dir>     (e.g. dist/openmanet-universal-1.8.1-omu.1)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${1:?usage: tools/sign-release.sh <release dir>}"
KEY="${OMU_SIGNING_KEY:-${XDG_CONFIG_HOME:-$HOME/.config}/omu-release/omu-release-ed25519}"
NAMESPACE=omu-release

[ -f "$DIR/SHA256SUMS" ] || { echo "$DIR/SHA256SUMS not found" >&2; exit 1; }
[ -f "$KEY" ] || { echo "Signing key $KEY not found (create it with tools/new-signing-key.sh, or set OMU_SIGNING_KEY)" >&2; exit 1; }
[ -f "$ROOT/keys/allowed_signers" ] || { echo "keys/allowed_signers not found" >&2; exit 1; }
# The key must be the one this repository publishes.
[ "$(cut -d' ' -f1,2 "$KEY.pub")" = "$(cut -d' ' -f1,2 "$ROOT/keys/omu-release-ed25519.pub")" ] \
  || { echo "$KEY.pub does not match keys/omu-release-ed25519.pub" >&2; exit 1; }

echo "Checking every file in SHA256SUMS..."
(cd "$DIR" && sha256sum --strict --quiet -c SHA256SUMS) || { echo "Not signing: files missing or checksums wrong." >&2; exit 1; }

rm -f "$DIR/SHA256SUMS.sig"
ssh-keygen -q -Y sign -f "$KEY" -n "$NAMESPACE" "$DIR/SHA256SUMS"
echo "Wrote $DIR/SHA256SUMS.sig"
"$ROOT/tools/verify-release.sh" "$DIR"
