#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Create the release-signing key. Run once, by the maintainer, in an
# interactive terminal: ssh-keygen asks for a passphrase.
#
# The private key stays outside the repository (default
# ~/.config/omu-release/omu-release-ed25519, override with OMU_SIGNING_KEY).
# The public key and the allowed_signers file are written to keys/ in this
# repository, to be committed.
#
# Usage: tools/new-signing-key.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
KEY="${OMU_SIGNING_KEY:-${XDG_CONFIG_HOME:-$HOME/.config}/omu-release/omu-release-ed25519}"
PRINCIPAL=release@openmanet-universal
NAMESPACE=omu-release

[ -e "$KEY" ] && { echo "Refusing: $KEY already exists. Delete it yourself if you really mean to replace it." >&2; exit 1; }
[ -t 0 ] || { echo "Run this in an interactive terminal (it asks for a passphrase)." >&2; exit 1; }

( umask 077; mkdir -p "$(dirname "$KEY")" )
echo "Choose a strong passphrase. You need it for every release, and it cannot be recovered."
ssh-keygen -q -t ed25519 -a 100 -C "OpenMANET Universal release signing key" -f "$KEY"
chmod 600 "$KEY"

mkdir -p "$ROOT/keys"
install -m 644 "$KEY.pub" "$ROOT/keys/omu-release-ed25519.pub"
printf '%s namespaces="%s" %s\n' "$PRINCIPAL" "$NAMESPACE" "$(cut -d' ' -f1,2 "$KEY.pub")" > "$ROOT/keys/allowed_signers"
chmod 644 "$ROOT/keys/allowed_signers"

echo
echo "Private key: $KEY  (back it up offline, with its passphrase)"
echo "Public key and allowed_signers written to keys/. Fingerprint:"
ssh-keygen -l -f "$KEY.pub"
