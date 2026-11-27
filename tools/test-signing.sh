#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Self-test of the release-signing scripts, with throwaway keys in a temporary
# directory (never the real release key). Used by CI.
# Usage: tools/test-signing.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
fail=0
expect() { # <want rc> <name> <cmd...>
  local want="$1" name="$2"; shift 2
  "$@" >"$T/out" 2>&1; local rc=$?
  if { [ "$want" = 0 ] && [ $rc = 0 ]; } || { [ "$want" != 0 ] && [ $rc != 0 ]; }; then echo "PASS  $name"
  else echo "FAIL  $name (rc=$rc)"; sed 's/^/      /' "$T/out"; fail=1; fi
}
mkdir -p "$T/repo/tools" "$T/repo/keys" "$T/rel" "$T/dl"
cp "$ROOT/tools/sign-release.sh" "$ROOT/tools/verify-release.sh" "$T/repo/tools/"
ssh-keygen -q -t ed25519 -N '' -C test -f "$T/k"
ssh-keygen -q -t ed25519 -N '' -C other -f "$T/k2"
cp "$T/k.pub" "$T/repo/keys/omu-release-ed25519.pub"
printf 'release@openmanet-universal namespaces="omu-release" %s\n' "$(cut -d' ' -f1,2 "$T/k.pub")" > "$T/repo/keys/allowed_signers"
echo image > "$T/rel/a.img.gz"; echo notes > "$T/rel/b.txt"
(cd "$T/rel" && sha256sum a.img.gz b.txt > SHA256SUMS)
S="$T/repo/tools/sign-release.sh"; V="$T/repo/tools/verify-release.sh"

expect 0 "sign and verify a complete release"        env OMU_SIGNING_KEY="$T/k" "$S" "$T/rel"
echo x >> "$T/rel/b.txt"
expect 1 "tampered file is rejected"                  "$V" "$T/rel"
echo notes > "$T/rel/b.txt"; cp "$T/rel/SHA256SUMS" "$T/sums"
sed -i '1s/^./0/' "$T/rel/SHA256SUMS"
expect 1 "tampered SHA256SUMS is rejected"            "$V" "$T/rel"
cp "$T/sums" "$T/rel/SHA256SUMS"
expect 1 "signing with a key not in keys/ refuses"    env OMU_SIGNING_KEY="$T/k2" "$S" "$T/rel"
mv "$T/rel/b.txt" "$T/b"
expect 1 "signing a release with a missing file refuses" env OMU_SIGNING_KEY="$T/k" "$S" "$T/rel"
mv "$T/b" "$T/rel/b.txt"
cp "$T/rel/SHA256SUMS" "$T/rel/SHA256SUMS.sig" "$T/rel/a.img.gz" "$T/dl/"
expect 0 "partial download verifies"                  "$V" "$T/dl"
rm -f "$T/dl/SHA256SUMS.sig"; ssh-keygen -q -Y sign -f "$T/k" -n file "$T/dl/SHA256SUMS"
expect 1 "signature in another namespace is rejected" "$V" "$T/dl"
rm -f "$T/dl/SHA256SUMS.sig"; ssh-keygen -q -Y sign -f "$T/k2" -n omu-release "$T/dl/SHA256SUMS"
expect 1 "signature by an unlisted key is rejected"   "$V" "$T/dl"
rm -f "$T/dl/SHA256SUMS.sig"
expect 1 "missing signature is rejected"              "$V" "$T/dl"

[ $fail = 0 ] && echo "RESULT: signing workflow tests passed" || echo "RESULT: signing workflow tests FAILED"
exit $fail
