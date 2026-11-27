# Versioning and releases

## Version numbers

`<upstream OpenMANET version>-omu.<n>`, for example `1.8.1-omu.1`:
- The first part is the upstream OpenMANET release the forks are based on, so users can tell which upstream features and fixes they have.
- `omu.<n>` counts OpenMANET x86-ARM releases on that base, starting at 1.
- Git tags add a `v`: `v1.8.1-omu.1`.

The version lives in one place, `OMU_VERSION` in [`omu.lock`](../omu.lock). The images' own `/etc/openwrt_release` still reports the upstream `OpenMANET 24.10 1.8.1` string; the release file names carry the full version.

## What a release contains

`tools/release.sh` produces `dist/openmanet-x86-arm-<version>/`:

| File | Content |
|---|---|
| `openmanet-x86-arm-<v>-generic-x86-64-squashfs-combined.img.gz` | x86-64, legacy BIOS |
| `openmanet-x86-arm-<v>-generic-x86-64-squashfs-combined-efi.img.gz` | x86-64, UEFI (also boots legacy BIOS) |
| `openmanet-x86-arm-<v>-generic-armv8-squashfs-combined-efi.img.gz` | ARMv8, UEFI |
| `*.manifest` | Every package and version in each image |
| `*-config.buildinfo`, `*-feeds.buildinfo`, `*-version.buildinfo` | The exact build configuration |
| `SOURCES.txt` | Commit of this repository and of every fork and feed |
| `LICENSES/` (on GitHub: `…-LICENSES.tar`, because release assets are flat) | GPL-3.0, OpenWrt `COPYING`, the Morse Micro licence and `WHENCE.md`, linux-firmware's `WHENCE` and vendor licences, the mt76, ath11k-firmware and wireless-regdb licences, `NOTICE.md` |
| `openmanet-x86-arm-<v>-sources.tar` (split into `.partNN` above 2 GB) | Corresponding source: `git archive` of every pinned fork and this repository, plus the OpenWrt `dl/` directory |
| `SHA256SUMS` | SHA-256 of every file above |
| `SHA256SUMS.sig` | OpenSSH signature of `SHA256SUMS` by the release key (namespace `omu-release`), added by a maintainer |

## Distribution gate

No release is built while a licensing item is open:
- `tools/release.sh` reads [`tools/distribution-clearance.txt`](../tools/distribution-clearance.txt) and refuses to run while any line says `open`. `OMU_LOCAL_TEST=1` overrides that for local testing; the output is then named `…-LOCAL-TEST-NOT-FOR-DISTRIBUTION` and contains a notice.
- In CI, firmware images are uploaded, and the draft-release job runs, only when the repository variable `OMU_DISTRIBUTION_CLEARED` is `true`. Otherwise CI uploads only text evidence (checksums, manifests, test results).
- A maintainer changes an item to `cleared` only with the evidence recorded in [`reports/LICENSE_CLEARANCE.md`](reports/LICENSE_CLEARANCE.md), and sets the CI variable only when no item is open.

## Release checklist

1. `CHANGELOG.md`: move the entries under the new version and set its date.
2. `omu.lock`: set `OMU_VERSION` and confirm the three fork commits are the reviewed ones.
3. Run locally (or confirm CI did):
   - **clean** builds for both boards (`OMU_CLEAN=1`); `tools/release.sh` refuses incremental builds;
   - `tools/check-image.sh` on each board;
   - `tools/vm/smoke-test.sh` on the x86-64 UEFI image;
   - `tools/repro-test.sh generic-x86-64 x86/64`, which must report "bit-identical".
4. Rerun the hardware tests that the release notes claim. Every claim in the notes links to evidence.
5. Tag the version at each fork's locked commit and in this repository: `v<version>` in this repository (the release tag) and in the packages and openmanetd forks, and `firmware-v<version>` in the firmware fork, because this repository's `omu/project` branch lives in the same GitHub repository. Create `omu/<upstream-version>` in each fork if it doesn't exist.
6. Push the tags. The **Build firmware** workflow builds both boards, assembles the release with `tools/release.sh --sources`, and creates a **draft** GitHub release with every file attached.
7. A maintainer downloads the draft's files, checks them against a local clean build of the same tag (`tools/compare-builds.sh`, or compare the two `tools/rootfs-hashes.sh` fingerprints), and reads the notes.
8. The maintainer signs locally: `tools/sign-release.sh <folder with the draft's files>`. The script refuses unless every file in `SHA256SUMS` is present and matches, then verifies its own signature. Upload `SHA256SUMS.sig` to the draft (`gh release upload v<version> SHA256SUMS.sig`).
9. Publish the release by hand. Nothing is published automatically.

## Checksums and signatures

`SHA256SUMS` covers every release file. `SHA256SUMS.sig` is an OpenSSH signature (`ssh-keygen -Y sign`, Ed25519) by the project's release key. Users verify both with `tools/verify-release.sh`, or by hand as described in [`keys/README.md`](../keys/README.md).

Why OpenSSH signatures: they need nothing beyond OpenSSH 8.1+, which is already on Linux, macOS and Windows 10/11. The key holds no personal name or email address. Signatures are bound to a namespace (`omu-release`), so a signature made for another purpose can't be replayed here.

The private key never leaves the maintainer's machine: not in the repository, not in CI, not in GitHub secrets. That is why CI makes only an unsigned draft. `.gitignore` refuses private-key file names, and CI fails if anything other than public keys appears in `keys/`. The workflow is tested on every CI run with throwaway keys (`tools/test-signing.sh`).

**Status:** the permanent release key was created on 2026-11-27 (fingerprint `SHA256:xpVo7JkYADy2sL5D8xScbq23A53l1K8C28nGFQ+Bm9k`); its public half is in [`keys/`](../keys/README.md). Its identity label `release@openmanet-x86-arm` contains the provisional project name; if the name changes, keep the key and the label, or announce a new key through a signed notice.

## Package signing key

OpenWrt signs its package index with a per-build `usign` key (`key-build`, created in the build tree, git-ignored) and installs the public half into the image (`/etc/opkg/keys/`). Releases don't ship a package repository, so the key matters only for `opkg` indexes built alongside the image. Implications:
- Each build tree generates its own key, so **two independent build trees differ in that one file**. `tools/repro-test.sh` rebuilds in the same tree and is unaffected. Comparing a CI build with a local build will show `/etc/opkg/keys/*` as the expected difference.
- To make CI and local builds match exactly, keep a project key outside the repository and provide it to CI as a secret, as upstream's workflow does with `USIGN_PRIVATE_KEY`. That is a maintainer decision.

## Corresponding source and how long to keep it

The GPL requires anyone who distributes the binaries to make the corresponding source available. The source tarball is attached to the **same** release as the images, which satisfies GPL-3.0 §6(d) and GPL-2.0 §3(a) ("accompanied by"). Never delete a release's source assets while its images are still downloadable.
