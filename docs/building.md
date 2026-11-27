# Building OpenMANET x86-ARM

All builds run inside a rootless container, so the host only needs Podman. The same commands run locally and in CI.

## Requirements

- Linux host with **Podman** (rootless). Docker works if you adapt `tools/omu-container.sh`.
- About **60 GB** of free disk space per board, 8 GB of RAM or more, and as many CPU cores as you can spare. A first build takes 1–3 hours. Rebuilds take 10–20 minutes.
- Internet access during the build: OpenWrt downloads source archives, and openmanetd's Go modules are fetched and checked against `go.sum`.

## Steps

```sh
git clone -b omu/project https://github.com/ozio2k/openmanet-x86-arm.git openmanet-x86-arm
cd openmanet-x86-arm
tools/fetch-sources.sh      # clones the three forks (github.com/ozio2k/…; set OMU_GITHUB_OWNER for others) at the commits in omu.lock
tools/omu-container.sh /work/tools/omu-build.sh generic-x86-64
tools/omu-container.sh /work/tools/check-image.sh /work/fork/firmware/bin/targets/x86/64
tools/vm/smoke-test.sh fork/firmware/bin/targets/x86/64/*-squashfs-combined-efi.img.gz   # needs qemu-system-x86 and OVMF
```

- For ARMv8, use `generic-armv8` and `bin/targets/armsr/armv8`.
- Images land in `fork/firmware/bin/targets/<target>/<subtarget>/`, and a full build log is written to `evidence/build/`.
- The first `omu-container.sh` run builds the container image from `tools/Containerfile`.

## How the build is pinned

| Input | Pinned by |
|---|---|
| Fork sources | `omu.lock`: a full commit for each fork, checked to descend from the named upstream commit |
| OpenWrt feeds (packages, luci, routing, telephony, morse, gateworks) | `feeds.conf`: generated from the firmware fork's `feeds.conf.default`, where every feed is pinned by commit |
| openmanetd | Exact commit in `packages/openmanetd/Makefile` |
| Package sources | OpenWrt `PKG_HASH` / `PKG_MIRROR_HASH` for each download |
| Go toolchain | `lang/golang/golang1.26` in the packages feed (Go 1.26.11, source tarball hash) |
| Go modules | `go.sum` |
| Build container base | `ubuntu:24.04` by digest in `tools/Containerfile` |
| Timestamps | OpenWrt's `SOURCE_DATE_EPOCH`, taken from the firmware fork's last commit |

**Not pinned:** the Ubuntu packages installed into the container come from the live Ubuntu archive. They supply the host tools that bootstrap OpenWrt's own toolchain. OpenWrt builds its own compiler, so their effect on the images is expected to be small, but it has not been measured. Pinning them, for example to `snapshot.ubuntu.com`, is future work.

## Reproducibility

`tools/repro-test.sh <board> <target>` does two complete clean builds (`make clean`, then a full build) in the same tree and compares every artefact byte for byte with `tools/compare-builds.sh`. Result for this release (2026-11-27, `generic-x86-64`, `omu.lock` with firmware `db211e7c`, packages `b7bcab64` and openmanetd `9be26587`): **bit-identical**. The kernel, both combined images (`…-combined.img.gz` `7185a681…`, `…-combined-efi.img.gz` `09bd3639…`), the root filesystem and the manifest all match (`evidence/reproducibility-x86-64.txt`). ARMv8 has not had a reproducibility run.

Two sources of non-determinism in upstream were found and fixed for the generic boards (firmware commit `07790b0`):
- **LuCI cache token:** a random token from `/dev/urandom` in every web template, now derived from the package version and `SOURCE_DATE_EPOCH`;
- **Kernel build identity:** the kernel recorded the build user and host (for example `ubuntu@<container id>`), now fixed values.

**Incremental builds are not release builds.** A rebuild on top of an earlier build (for example after building the other board in the same tree) reproduces the kernel and package list but can leave stale package metadata: `libc` listed as depending on `libgcc1` instead of `libgcc` (`evidence/reproducibility-x86-64-incremental.txt`). Release images therefore come only from clean builds:
- `OMU_CLEAN=1 tools/omu-build.sh …` writes `omu-build.stamp` with `clean`;
- `tools/release.sh` refuses anything else;
- CI always builds clean.

**Known remaining difference between *independent* build trees:** `/etc/opkg/keys/<id>`, the public package-signing key that each build tree generates. See [`RELEASING.md`](RELEASING.md#package-signing-key).

## Updating pins

See [`BRANCHING.md`](BRANCHING.md). Never point `omu.lock` at an unpushed or unreviewed commit; CI builds exactly what the lock file names.
