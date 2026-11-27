# Development guide

How to work on OpenMANET Universal day to day: where things are, how to change them, and how to test before you open a pull request. Building from scratch is in [`building.md`](building.md), contribution rules are in [`CONTRIBUTING.md`](../CONTRIBUTING.md), and upstream updates are in [`BRANCHING.md`](BRANCHING.md).

## Layout

```
omu.lock                 exact commits of the three forks (the build's only source pins)
tools/                   build, test, release and signing scripts
  omu-container.sh       run anything inside the pinned build container (/work = repo)
  omu-build.sh           build one board (OMU_CLEAN=1 for a release-grade clean build)
  check-image.sh         image policy checks (licences, uncleared files, keys, paths)
  vuln-scan.sh           govulncheck of the openmanetd inside an image (+ --source)
  repro-test.sh          two clean builds, byte-for-byte comparison
  rootfs-hashes.sh       text fingerprint of a build, for comparing without copying images
  release.sh             assemble a release (refuses while licence items are open)
  sign-release.sh, verify-release.sh, new-signing-key.sh, test-signing.sh
  distribution-clearance.txt   licence gate read by release.sh and CI
  vm/                    QEMU harness: run-vm.sh, serial.py, smoke-test.sh
  hw/                    hardware procedures' scripts (run by a person, on a node)
fork/{firmware,packages,openmanetd}   the forks (git-ignored; tools/fetch-sources.sh)
images/build/<board>/    copied build outputs with omu-build.stamp (git-ignored)
evidence/                test results that back every claim in the README
docs/, docs/reports/     user documentation and audit reports
```

## Where a change goes

| You want to change | Repository | Typical files |
|---|---|---|
| Which packages a generic image contains | fork `firmware` | `boards/generic-*/target_diffconfig` (applied after upstream's `boards/common/*`) |
| A patch to an OpenWrt feed for the generic boards | fork `firmware` | `patches/generic-x86-64/NNNN-*.patch` (`generic-armv8` symlinks to it) |
| Board support: board ID, first-boot defaults, diagnostics | fork `packages` | `boards/bsp-generic-pc/` (bump `PKG_RELEASE`) |
| Morse driver or firmware packaging | fork `packages` | `morse-micro/` |
| openmanetd behaviour | fork `openmanetd` | Go code; then pin the new commit in `packages/openmanetd/Makefile` (`PKG_SOURCE_VERSION` and `PKG_MIRROR_HASH`) |
| Build, test or release tooling, CI, docs | this repository | `tools/`, `.github/workflows/`, `docs/` |

Never edit upstream's shared files (`boards/common/*`, other boards' configs) to change generic boards. The CI job **upstream-regression** fails if the Raspberry Pi configuration changes.

## The edit, build and test loop

1. Make the change in a fork on `omu/main`, and commit it there (see [`BRANCHING.md`](BRANCHING.md) for commit hygiene).
2. Update `omu.lock` to the new fork commit. For a packages change, also update the `openmanet` line in `fork/firmware/feeds.conf`, which `tools/fetch-sources.sh` writes from the lock.
3. Build:
   ```sh
   tools/omu-container.sh /work/tools/omu-build.sh generic-x86-64              # incremental, for iteration
   tools/omu-container.sh env OMU_CLEAN=1 /work/tools/omu-build.sh generic-x86-64   # clean, before a PR
   ```
4. Test:
   ```sh
   tools/omu-container.sh /work/tools/check-image.sh /work/images/build/generic-x86-64
   tools/omu-container.sh /work/tools/vuln-scan.sh  /work/images/build/generic-x86-64 --source
   tools/vm/smoke-test.sh images/build/generic-x86-64/*-combined-efi.img.gz      # VM, KVM if available
   tools/vm/smoke-test.sh images/build/generic-armv8/*-combined-efi.img.gz       # VM, emulated (~10 min)
   ```
5. For openmanetd code, run its unit tests in the container. The host may lack the C libraries it needs (opus, opusfile):
   ```sh
   tools/omu-container.sh sh -c 'cd /work/fork/openmanetd && GOPATH=/work/.home/go GOTOOLCHAIN=auto CGO_ENABLED=1 go test ./internal/...'
   ```
6. Before a release, or after a change to the build itself: `tools/omu-container.sh /work/tools/repro-test.sh generic-x86-64 x86/64` must report "bit-identical".

Incremental builds are fine while you iterate, but they leave stale package metadata. Only clean builds can be released; `release.sh` checks the `omu-build.stamp`.

## Updating a dependency pin

- **openmanetd:** commit in the fork. Set `PKG_SOURCE_VERSION` in `packages/openmanetd/Makefile`, then download the source twice with `PKG_MIRROR_HASH=skip` and check that the two tarballs hash the same (see the packages commit `057bb1e` for the method). Put that hash in `PKG_MIRROR_HASH`.
- **Go toolchain:** `packages/lang/golang/golang1.26/Makefile`: `GO_VERSION_PATCH`, and `PKG_HASH` from <https://go.dev/dl/?mode=json>. Raise the `go` line in openmanetd's `go.mod` to the same version, so an older toolchain refuses to build it.
- **Go modules:** `go get <module>@<version> && go mod tidy` in the fork. Then run `vuln-scan.sh --source`.

## Virtual machines versus hardware

The QEMU harness (`tools/vm/`) boots real images with no host networking and talks to them over a serial socket. It proves the software: boot, services, modules, mesh protocols over simulated radios or wired links. It **never** proves radio, USB or power behaviour. Report VM results as VM results. Hardware procedures are in [`hardware-validation.md`](hardware-validation.md). They are run by a person, who approves each session.

## Evidence rules

Every "verified" claim in the README links to a file in `evidence/`. Before committing evidence:
- remove MAC addresses, SSID suffixes, serial numbers, hostnames and local IP addresses that aren't the image defaults;
- don't commit full console logs (they are git-ignored for that reason);
- name the file after the test ID: `t-vm-…`, `t-hw-…`, `check-image-…`, `vuln-scan-…`.

## Style

- Shell: `#!/bin/bash` with `set -euo pipefail` for host tools, POSIX `sh` for scripts that run on a node (BusyBox ash). Add an SPDX header, and take every input as an argument.
- No personal paths or names in committed files. CI rejects `/home/<user>/` paths and secret patterns.
- Workflows: pin actions by commit SHA. `shell: bash` (with pipefail) is the default for every workflow.
