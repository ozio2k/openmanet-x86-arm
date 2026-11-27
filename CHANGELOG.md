# Changelog

All notable changes to OpenMANET x86-ARM are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Versions are `<upstream OpenMANET version>-omu.<n>`; see [`docs/RELEASING.md`](docs/RELEASING.md).

## [Unreleased]

Nothing yet.

## [1.8.1-omu.1] - 2026-11-27 (experimental alpha)

First public release: an experimental alpha with x86-64 and ARMv8 images and their corresponding source. `SHA256SUMS` is signed with the project release key (`keys/`). No sustained HaLow radio link has been shown on generic hardware. Based on upstream OpenMANET **1.8.1** (firmware `641b69d1`, packages `22fef8b2`, openmanetd `dc2e0bd3`). The exact commits are in [`omu.lock`](omu.lock).

The project was renamed from the provisional "OpenMANET Universal" to **OpenMANET x86-ARM** before this first release; images identify as `OpenMANET x86-ARM 24.10 1.8.1` and the repository is `github.com/ozio2k/openmanet-x86-arm`.

### Added

- Board `generic-x86-64`: OpenWrt x86/64 image (legacy BIOS and UEFI) for generic PCs with a USB Morse Micro MM8108 HaLow radio (for example the Gateworks GW16170). Includes common PC Ethernet, graphics and Wi-Fi drivers, and virtio for virtual machines.
- Board `generic-armv8`: OpenWrt armsr/armv8 (UEFI) image with the same USB radio stack. Tested in QEMU only.
- `bsp-generic-pc` package:
  - a board ID that openmanetd recognises;
  - gpsd uses a USB GNSS receiver (`/dev/ttyACM0`) instead of the Raspberry Pi HAT UART, which on ARMv8 is the serial console (found by the ARMv8 VM smoke test);
  - a guard that stops the Morse SDIO chip-reset script from unbinding a PC's SD card reader;
  - `omu-halow-diag`, a read-only diagnostic for the USB radio and its USB controller.
- openmanetd recognises the board IDs `omu,generic-x86-64` and `omu,generic-armv8` (GNSS, BLOS and comms enabled).
- A kernel log message that explains `-110` USB probe failures (radio left running by another OS; power-cycle it).
- Build tooling:
  - a rootless build container;
  - source pinning (`omu.lock`, `tools/fetch-sources.sh`);
  - image policy checks;
  - a QEMU smoke test, and a three-VM batman-adv mesh test that checks openmanetd's alfred records reach every node;
  - a reproducibility test;
  - release packaging with SHA-256 checksums and a corresponding-source bundle.
- Release signing: OpenSSH signatures of `SHA256SUMS` with an offline maintainer key (`tools/sign-release.sh`, `tools/verify-release.sh`, `tools/new-signing-key.sh`), with a self-test (`tools/test-signing.sh`). No permanent key has been created yet.
- Distribution gate: `tools/distribution-clearance.txt`, enforced by `tools/release.sh` and CI. No images are published while a licence item is open.
- Hardware validation procedures (`docs/hardware-validation.md`) with on-node scripts for the USB stability and two-node mesh tests.
- GitHub Actions:
  - CI: lint, secret scan, signing self-test, openmanetd unit tests, source `govulncheck`, and a regression check that the upstream Raspberry Pi config is unchanged.
  - Firmware builds for both boards, with image policy checks, a binary `govulncheck` of the shipped openmanetd and QEMU smoke tests for x86-64 and ARMv8. Only text evidence is uploaded; images only when distribution is cleared.
  - Weekly reproducibility check on two independent runners per board.
  - A draft-release workflow, gated on distribution clearance.
- Documentation: installation, hardware, hardware validation, recovery, troubleshooting, building, development, branching, releasing, upstream contribution, security, contributing, AI disclosure, and the audit reports (including licence clearance and the name review).

### Changed

- openmanetd is built from a pinned commit instead of upstream's moving `main` branch, and its package licence field is corrected from MIT to GPL-3.0-only. Its source tarball is named by commit and checked against a pinned hash, so a cached download from an older pin can never be reused.
- **Security:** the Go toolchain moves from 1.26.4 to 1.26.11, and openmanetd's `golang.org/x/net` from 0.59.0 to 0.63.0 and `golang.org/x/crypto` from 0.57.0 to 0.59.0. This fixes the 27 known vulnerabilities `govulncheck` found in the openmanetd binary (S15). openmanetd's `go` directive is now 1.26.11, so older toolchains refuse to build it.
- openmanetd submodules use HTTPS URLs, so source downloads work without SSH keys.
- Generic images ship the Morse Micro licence texts and `WHENCE.md` with the firmware. They also leave out the NetPrisma and Quectel board files, whose licence Morse lists as unknown.
- **openmanetd no longer uses go-alfred.** A new GPL-3.0 pure-Go client (`internal/alfredsock`) talks to the stock alfred daemon over its socket, so the binary no longer contains unlicensed or GPL-2.0-only code. Tested against the real alfred daemon.
- **The Gateworks GW16170 board file is no longer shipped.** `omu-bcf` installs it from Gateworks on the device, with a SHA-256 check; a login notice and `omu-halow-diag` point to it.
- Generic images leave out the Edgeport USB-serial firmware, whose licence terms ("Allegedly GPLv2+, but no source visible") cannot be met.
- Releases bundle the licence texts of all third-party firmware in the images (linux-firmware, mt76, ath11k-firmware, wireless-regdb).
- Generic images build reproducibly:
  - LuCI's random cache token is now derived from the package version and `SOURCE_DATE_EPOCH`;
  - the kernel build user and host are fixed.

### Known issues

- The GW16170 can draw more than a 500 mA USB 2.0 port supplies; repeated USB disconnects have been seen on a low-power PC. Use a powered USB hub.
- A radio initialised by another OS needs a power cycle before OpenMANET can use it (`-110`).
- Upstream security defaults are unchanged. See [`SECURITY.md`](SECURITY.md).
- The GW16170 board file must be installed on each node with `omu-bcf` (it is not shipped; see `docs/install.md`, step 5).
