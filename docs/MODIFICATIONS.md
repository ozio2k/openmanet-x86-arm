# Modifications relative to upstream OpenMANET

OpenMANET x86-ARM is a small set of changes on top of upstream OpenMANET. Everything upstream ships for its own boards (Raspberry Pi, Gateworks Venice, HaLowLink 2, Heltec HD01 v2, Raven) is unchanged. The exact commits are pinned in [`omu.lock`](../omu.lock).

| Repository | Upstream base | Fork branch | Changes |
|---|---|---|---|
| [OpenMANET/firmware](https://github.com/OpenMANET/firmware) | tag `1.8.1` (`641b69d1`) | `omu/main` | 7 commits, 10 files, all new |
| [OpenMANET/packages](https://github.com/OpenMANET/packages) | `24.10` at `22fef8b2` (the 1.8.1 release) | `omu/main` | 12 commits, 9 new files, 3 edited |
| [OpenMANET/openmanetd](https://github.com/OpenMANET/openmanetd) | `main` at `dc2e0bd3` | `omu/main` | 7 commits, 26 files (3 new, 1 removed, 22 edited) |

Upstream history, authorship, licences and copyright headers are kept intact. Each fork is upstream plus our commits on top; nothing upstream is rewritten.

## firmware

| Commit | Change | Why |
|---|---|---|
| `490ea23` boards: add generic-x86-64 and generic-armv8 boards | New `boards/generic-x86-64/` and `boards/generic-armv8/` (`target_diffconfig`, plus symlinks to the shared `usb_diffconfig` and `utils_diffconfig`) | OpenWrt `x86/64` and `armsr/armv8` targets with a USB MM8108 HaLow radio, common PC NICs and GPUs, virtio for VMs. 9P kmods are disabled because `NET_9P_XEN` has no default on x86_64 and stops `syncconfig`. |
| `7874aff` patches(generic): ship only Morse BCFs with a known licence | New `patches/generic-{x86-64,armv8}/0001-…patch`, applied to the Morse feed by `openmanet_setup.sh -b` | Morse's own `WHENCE.md` lists the NetPrisma and Quectel board files as "License: Unknown". The patch leaves them out and installs the licence texts for the files that are shipped. |
| `07790b0` generic boards: make image builds reproducible | New `patches/generic-*/0002-luci-deterministic-cache-token.patch`; `CONFIG_KERNEL_BUILD_USER`/`_DOMAIN` set in both `target_diffconfig` files | LuCI stamped a random token from `/dev/urandom` into its templates, and the kernel embedded the build user and host (for example `ubuntu@<container id>`). Both made identical sources produce different images, and the second leaks the builder's identity. |
| `09a06dfa` generic boards: leave out Edgeport USB-serial firmware | `boards/generic-{x86-64,armv8}/target_diffconfig`: `kmod-usb-serial-edgeport` and `edgeport-firmware` not set | linux-firmware `WHENCE`: "Allegedly GPLv2+, but no source visible", so its terms can't be met. Upstream's shared `boards/common/kmods_diffconfig` is untouched. |
| `6233bd5c` generic boards: do not ship the Gateworks GW16170 board file | `boards/generic-{x86-64,armv8}/target_diffconfig`: `CONFIG_MM8108_FIRMWARE_GW_BCF` not set | Gateworks states no redistribution terms (clearance C2); users install it with `omu-bcf`. |
| `f16e4125` generic boards: identify the release as OpenMANET x86-ARM | `boards/generic-{x86-64,armv8}/target_diffconfig`: `CONFIG_VERSION_DIST`, `CONFIG_VERSION_HOME_URL`, `CONFIG_VERSION_BUG_URL`, `CONFIG_VERSION_SUPPORT_URL` | Images and `/etc/openwrt_release` say OpenMANET x86-ARM, so they can't be mistaken for an upstream release. `CONFIG_VERSION_CODE` stays 1.8.1 because openmanetd parses it. |
| `db211e7c` Rename OpenMANET Universal to OpenMANET x86-ARM | `boards/generic-{x86-64,armv8}/target_diffconfig` (`CONFIG_VERSION_DIST`, `CONFIG_VERSION_MANUFACTURER`, `CONFIG_KERNEL_BUILD_DOMAIN`, the three URLs), comments in two patches | Image identity `OpenMANET x86-ARM 24.10 1.8.1`, file prefix `openmanet-x86-arm-`, links to `github.com/ozio2k/openmanet-x86-arm`. |

## packages

| Commit | Change | Why |
|---|---|---|
| `e54a6f5` openmanetd: build a pinned commit and fix the licence field | `openmanetd/Makefile`: build `file:///work/fork/openmanetd` at a fixed commit instead of upstream `main` with `PKG_HASH:=skip`; `PKG_LICENSE` changed from `MIT` to `GPL-3.0-only` | Reproducible builds (upstream finding S8). openmanetd's `LICENSE` is GPL-3.0, not MIT. |
| `54f2494` bsp-generic-pc: add board support for generic computers | New package `boards/bsp-generic-pc/` with `99_omu_board_id`, `omu-morse-fix` and `omu-halow-diag` | Gives openmanetd a board ID; stops the Morse SDIO chip-reset script unbinding a PC's SD card reader (the same fix upstream uses on Venice); adds a read-only USB radio diagnostic. |
| `d52cc1c` mm8108-driver: explain USB probe timeouts in the kernel log | New driver patch `020-omu-usb-probe-timeout-hint.patch` (one `dev_err` line) | The 2.0.0 USB probe never resets the chip, so a radio left running by another OS fails with `-110`. The message tells the user to power-cycle it. No behaviour change. |
| `dfd3730` mm8108-firmware: ship the Morse Micro licence with the firmware | `morse-micro/mm8108-firmware/Makefile` installs `LICENSE` and `WHENCE.md` to `/usr/share/licenses/mm8108-firmware/` | §4 of the Morse Micro Binary Distribution License Agreement requires a copy of the agreement with redistributed firmware. Upstream images do not include it. |
| `f122736` openmanetd: name the source tarball by commit and verify its hash | `openmanetd/Makefile`: `PKG_SOURCE` includes the commit; `PKG_MIRROR_HASH` pinned | With a fixed tarball name and the hash skipped, OpenWrt silently reused a cached tarball from the previous pin. Found while preparing the release. The hash was checked to be stable across two downloads. |
| `f9e7ffad` bsp-generic-pc: point gpsd at a USB GNSS receiver | `boards/bsp-generic-pc/files/uci-defaults/90-omu-gpsd` (new), `Makefile` (`PKG_RELEASE` 4) | Upstream's gpsd default `/dev/ttyAMA0` is the Pi HAT UART. It doesn't exist on PCs, and it is the serial console on ARMv8, where gpsd's probes corrupted the console (found by the ARMv8 smoke test). Only that default is changed, to `/dev/ttyACM0`. |
| `cb04f638` mm8108-firmware, bsp-generic-pc: let users install the GW16170 BCF | `mm8108-firmware`: option `CONFIG_MM8108_FIRMWARE_GW_BCF` (default on; upstream boards unchanged), `PKG_RELEASE` 3. `bsp-generic-pc`: `omu-bcf`, login notice, sysupgrade keep-list, diag hint, `PKG_RELEASE` 5 | Clearance C2: the image carries only the `bcf_boardtype_0808.bin` link; the user fetches the file from Gateworks, checked by SHA-256. |
| `a79154b2` openmanetd: pin ac5463da | `openmanetd/Makefile`: `PKG_SOURCE_VERSION`, `PKG_MIRROR_HASH` (stable across two downloads) | Picks up the go-alfred replacement below. |
| `2384d67a` openmanetd: drop the alfred C bindings build step | `openmanetd/Makefile`: `Build/Configure` no longer runs `make` in `internal/alfred/alfred` | That directory went away with go-alfred; openmanetd talks to the alfred daemon over its socket. |
| `b7bcab64` Rename OpenMANET Universal to OpenMANET x86-ARM; openmanetd: pin 9be26587 | `bsp-generic-pc` comments and maintainer field, `omu-bcf` text, driver patch header; `openmanetd/Makefile` (`PKG_SOURCE_VERSION`, `PKG_MIRROR_HASH`, stable across two downloads) | Picks up the version-parsing fixes below. |
| `0922d65` golang1.26: update to 1.26.11 | `lang/golang/golang1.26/Makefile`: `GO_VERSION_PATCH` 4 → 11 and the source hash from go.dev | Go 1.26.5–1.26.11 fix 20 standard-library vulnerabilities found in openmanetd (S15). |
| `69d8899` openmanetd: pin 64962e68 | `openmanetd/Makefile`: new `PKG_SOURCE_VERSION` and `PKG_MIRROR_HASH` (stable across two downloads) | Picks up the openmanetd dependency fix below. |

## openmanetd

These commits follow openmanetd's own commit rules (Conventional Commits, no attribution trailers) so they could be offered upstream unchanged.

| Commit | Change | Why |
|---|---|---|
| `85fc9bc1` feat(board): recognise generic x86-64 and armv8 boards | `internal/util/board/`: board types `omu,generic-x86-64` and `omu,generic-armv8`; GNSS, BLOS and comms enabled, GPIO selection off; tests extended | Without a known board ID openmanetd disables its features. |
| `bccca3b9` build(submodules): use https urls | `.gitmodules`: SSH → HTTPS for `go-alfred` and `protobufs` | The OpenWrt download step clones submodules; SSH URLs fail on hosts without GitHub SSH keys. Upstream CI works around this with `git config url.insteadOf`. |
| `64962e68` fix(deps): build with Go 1.26.11 and bump golang.org/x/net, x/crypto | `go.mod`, `go.sum`: `go 1.26.11`; `x/net` 0.63.0; `x/crypto` 0.59.0; `x/sys`, `x/sync`, `x/text` via `go mod tidy` | Clears the 7 module vulnerabilities (S15); the `go` directive makes older, vulnerable toolchains refuse to build. 42 test packages pass. |
| `ac5463da` refactor(alfred): replace go-alfred with a pure-Go socket client | New `internal/alfredsock` (package `alfred`, GPL-3.0-only) with unit and integration tests; 10 import paths changed; `internal/alfred` submodule and the go-alfred module removed | Clearance C1: go-alfred had no licence and compiled GPL-2.0-only alfred sources into the GPL-3.0 binary. openmanetd needs only *request* and *set*. |
| `8964acef` fix(sysupgrade): parse versions after distribution names with digits | `internal/sysupgrade/version.go` and its test | `descriptionRE` stopped at the first digit after "OpenMANET", so `OpenMANET x86-ARM 24.10 1.8.1` gave no version. It now skips lazily to the first X.Y.Z. Upstream's descriptions parse as before. |
| `78f8e4b6` chore: rename OpenMANET Universal to OpenMANET x86-ARM | Copyright headers in `internal/alfredsock`, a comment in `internal/util/board` | Name only. |
| `9be26587` fix(system): parse the OpenMANET version after distribution names with digits | `internal/system/firmware.go` and its test | Same fix for `openmanetVersionRE`, which fills `OpenMANETVer` in the firmware info. |

## This repository (new; not a fork)

- Build tooling: a rootless build container (`tools/Containerfile`, `tools/omu-container.sh`, `tools/omu-build.sh`), source pinning (`omu.lock`, `tools/fetch-sources.sh`), image policy checks (`tools/check-image.sh`), reproducibility comparison (`tools/compare-builds.sh`) and release packaging (`tools/release.sh`).
- Tests: the QEMU VM harness (`tools/vm/`), a USB-stick flasher with serial-number matching (`tools/hw/`), and GitHub Actions workflows (`.github/workflows/`).
- Documentation and audit reports (`docs/`), with test evidence in `evidence/`.

## What is deliberately *not* changed

- None of upstream's security defaults (findings S1–S14 in [`SECURITY.md`](../SECURITY.md)): they need a design that upstream can share, and changing them silently would surprise existing users.
- No upstream board, package or feed outside the generic boards. The `ekh-bcm2711` (Raspberry Pi 4 / CM4) configuration produced from the fork is identical, line for line, to upstream's (CI job `upstream-regression`).
- The Morse driver itself, apart from the one diagnostic log line.
