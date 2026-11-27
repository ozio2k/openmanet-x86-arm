# Build Plan (Phase 2 onward; proposed)

None of these steps has been run.

All builds happen in `~/openmanet-universal/`, with no system installs. Only steps marked ⛔ need explicit approval.

## 0. Workspace

```
openmanet-universal/
  upstream/            pristine clones (read-only reference; commits in UPSTREAM_AUDIT.md)
  upstream/thirdparty/ Morse driver/firmware at pinned tags
  fork/                (Phase 2) working branches: firmware, packages, openmanetd
  build-tests/         throwaway compile tests
  evidence/            logs backing every claim
```

The fork stays local. Nothing is pushed anywhere without authorisation.

## 1. Build host prerequisites

The deps list is from `firmware/README.md`; the README tests Ubuntu 24.04.

- Use a rootless **Podman/Docker container** (Ubuntu 24.04) so nothing is installed on the host.
- ⛔ This needs approval if Podman or Docker is not already present on the host.

## 2. Track A: OpenWrt generic images

1. `fork/firmware`: add `boards/generic-x86-64/target_diffconfig`:
   ```
   CONFIG_TARGET_x86=y
   CONFIG_TARGET_x86_64=y
   CONFIG_TARGET_x86_64_DEVICE_generic=y
   CONFIG_GRUB_EFI_IMAGES=y
   CONFIG_TARGET_ROOTFS_PARTSIZE=1024
   CONFIG_PACKAGE_kmod-mm8108=y
   CONFIG_PACKAGE_mm8108-firmware=y
   CONFIG_PACKAGE_netifd-morse=y
   CONFIG_PACKAGE_kmod-usb-xhci-hcd=y
   CONFIG_PACKAGE_kmod-drm-i915=y
   CONFIG_PACKAGE_bsp-generic-pc=y
   ```
   Then add symlinks to the shared `*_diffconfig` files, as the existing boards use (the setup script enforces symlinks: `openmanet_setup.sh:268-275`).
2. Add a similar `boards/generic-armv8` (`CONFIG_TARGET_armsr_armv8=y`).
3. `fork/packages`: add `boards/bsp-generic-pc` with:
   - DMI-based `board.d`.
   - The USB Morse hotplug rule (reuse `morse-usb-device.hotplug`).
   - uci-defaults that, like upstream, **leave the radio disabled until a country is chosen.**
4. Pin openmanetd to a commit and add a hash; drop `main` / `skip`.
5. Build:
   ```
   ./scripts/openmanet_setup.sh -i -b generic-x86-64
   make download
   make -j16 V=s 2>&1 | tee evidence/build-x86-64.log
   ```
6. Outputs go to `bin/targets/x86/64/*-combined-efi.img.gz` with `sha256sums`. Record the hashes.
7. **First validation in QEMU/OVMF**, with no hardware. Then USB passthrough of the GW16170 (⛔ hardware use approval).
8. **Regression:** build `ekh-bcm2711` from the fork and diff its `.config` and package manifest against an upstream build. They must be identical except for intentional changes.

## 3. openmanetd refactor

1. Add the `internal/platform` interfaces. Move the existing UCI, ubus and procd code behind `platform/openwrt` without any behaviour change.
2. The upstream unit tests must pass unchanged (`make test`).
3. Add `platform/native` (systemd D-Bus, nl80211, networkd and nft renderers) with unit tests using fixtures.
4. Cross-build:
   ```
   GOOS=linux GOARCH=amd64 CGO_ENABLED=1 make build
   GOOS=linux GOARCH=arm64 CGO_ENABLED=1 make build
   ```
   The arm64 build uses an aarch64 cross toolchain in the container.

## 4. Track B: native packages

1. Kernel **B1**:
   - Linux 6.12.y LTS source, with backports-6.12.61 integrated (as OpenWrt does) and patches `900-*` to `999-*` applied.
   - Morse driver as an in-tree or external module, built against that tree.
   - Package as `linux-image-omu` (.deb) with a separate GRUB entry.
   - ⛔ Installing a kernel on any machine needs approval.
2. Build `hostapd_s1g`, `wpa_supplicant_s1g` and `morse_cli` from the MorseMicro tags.
3. Packages:
   - `openmanetd`
   - `omu-radiod`
   - `omu-morse-firmware`: SLA, plus the firmware and BCFs
   - `omu-net-config`: systemd units, networkd and nft templates
4. **Secure Boot:** a project MOK signs the kernel and modules. ⛔ Enrolling a MOK on a machine needs approval.

## 5. Reproducibility

- Pin every feed and source by hash. Upstream already does this, except openmanetd.
- Record the toolchain and container image digests.
- Produce an SBOM (`go-licenses`, OpenWrt package manifest).
