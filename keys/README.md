# Release signing keys

This directory holds the **public** half of the OpenMANET x86-ARM release-signing key. Private keys never belong here: `.gitignore` admits only `*.pub`, `allowed_signers` and this file, and CI fails if anything else is committed.

**Status:** the release key was created on 2026-11-27. Fingerprint: `SHA256:xpVo7JkYADy2sL5D8xScbq23A53l1K8C28nGFQ+Bm9k` (check it with `ssh-keygen -l -f keys/omu-release-ed25519.pub`). Every release from 1.8.1-omu.1 on is signed with it. The signing scripts are also tested on every CI run with throwaway keys (`tools/test-signing.sh`).

## Files

| File | Content |
|---|---|
| `omu-release-ed25519.pub` | OpenSSH Ed25519 public key |
| `allowed_signers` | The same key in OpenSSH `allowed_signers` format, limited to the `omu-release` signature namespace and the identity `release@openmanet-x86-arm` |

The identity `release@openmanet-x86-arm` is a label, not an email address. It names the role, not a person.

## Verifying a release

You need OpenSSH 8.1 or later (Linux, macOS, Windows 10/11). Download `SHA256SUMS`, `SHA256SUMS.sig` and the files you want into one folder. Then, with this repository checked out:

```sh
tools/verify-release.sh <folder>
```

Or by hand:

```sh
ssh-keygen -Y verify -f keys/allowed_signers -I release@openmanet-x86-arm \
  -n omu-release -s SHA256SUMS.sig < SHA256SUMS
sha256sum -c --ignore-missing SHA256SUMS
```

Both must succeed. Take `allowed_signers` from this repository, not from the release page: a signature only proves something if the key comes from a different place than the files.

## For maintainers

- Create the key once, in a terminal: `tools/new-signing-key.sh`. It asks for a passphrase and refuses to overwrite an existing key. The private key goes to `~/.config/omu-release/` with mode 600.
- Back up the private key and its passphrase offline. A lost key means users must be told about a new one through a channel they already trust.
- Sign a checked release: `tools/sign-release.sh dist/openmanet-x86-arm-<version>`. It refuses to sign unless every file listed in `SHA256SUMS` is present and matches, and it verifies the signature afterwards.
- The key never goes to CI or GitHub secrets. CI produces an unsigned draft; a maintainer verifies it against a local build and signs it locally (see `docs/RELEASING.md`).
- If the key is compromised: remove it from `allowed_signers`, add the new key, publish a signed notice with the new key, and say in `SECURITY.md` which releases were signed with the old one.
