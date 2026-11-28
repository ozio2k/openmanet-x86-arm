# OpenMANET x86-ARM

OpenMANET x86-ARM builds [OpenMANET](https://github.com/OpenMANET) — the Wi-Fi HaLow (802.11ah) mesh radio firmware based on OpenWrt — for **generic x86-64 and ARMv8 computers** with a USB-attached Morse Micro MM8108 radio, such as the Gateworks GW16170. Upstream OpenMANET targets Raspberry Pi and a few embedded boards; this project adds two generic boards and keeps everything else as upstream ships it.

> ⚠️ **This project was vibe coded. Use it at your own risk.** It comes with no warranty of any kind (see the GPL licences). Review and test it yourself before relying on it.

> **Status: experimental alpha.** Source code and build tooling are published. Firmware images are cleared for redistribution (see [Distribution status](#distribution-status)), but no sustained HaLow radio link has been shown on generic hardware yet. Do not deploy this where a working radio link matters.
>
> This is an **unofficial, independent** project. It is not affiliated with or endorsed by the OpenMANET project, OpenWrt, Morse Micro or Gateworks. "OpenMANET x86-ARM" is a provisional name ([name review](docs/reports/NAME_REVIEW.md)).

## What works, and how we know

Every result links to test evidence in [`evidence/`](evidence/). The **Validation** column says what kind of test it was:
- **Build:** the software compiles and the images pass policy checks.
- **VM:** tested in QEMU virtual machines, with simulated radios or wired links. It proves the software stack, but **not** radios, USB or power.
- **Hardware:** tested on a physical computer with a physical radio.

See [`docs/TEST_PLAN.md`](docs/TEST_PLAN.md) for the full plan and [`docs/hardware-validation.md`](docs/hardware-validation.md) for the hardware procedures.

| Area | Validation | Status | Evidence |
|---|---|---|---|
| x86-64 and ARMv8 images build from pinned sources | Build | ✅ Verified | `evidence/build/`, `evidence/check-image-generic-*.txt` |
| Image policy: licence texts present; no uncleared, unknown-licence or Edgeport firmware; no keys or build paths | Build | ✅ Verified (both boards) | `evidence/check-image-generic-*.txt` |
| No known vulnerabilities in the shipped openmanetd (`govulncheck`; was 27, now 0) | Build | ✅ Verified (both boards) | `evidence/vuln-scan-generic-*.txt` |
| Bit-for-bit reproducible x86-64 build (two clean builds) | Build | ✅ Verified | `evidence/reproducibility-x86-64.txt` |
| Upstream Raspberry Pi 4/CM4 configuration unchanged by the fork | Build | ✅ Verified (7,747 config lines identical) | `evidence/regress/` |
| openmanetd unit tests with the fork's changes | Build | ✅ Verified (42 packages) | `evidence/openmanetd-test-go1.26.11.log` |
| Release signing and verification tooling | Build | ✅ Verified with throwaway keys (no release key yet) | `evidence/t-sign-workflow.txt` |
| Boots and runs services: x86-64 UEFI and legacy BIOS, ARMv8 UEFI | VM | ✅ Verified | `evidence/t-vm-smoke-*.txt`, `t-vm-bios-diag-image.txt` |
| 3-node batman-adv mesh, alfred data exchange (wired) | VM | ✅ Verified | `evidence/t-vm-2-*.txt` |
| PTT and ATAK multicast transport across the mesh | VM | ✅ Verified (transport only; audio not tested) | `evidence/t-vm-3-multicast.txt` |
| SAE-encrypted 802.11s mesh (simulated `mac80211_hwsim` radios) | VM | ✅ Verified | `evidence/t-vm-5-sae-mesh.txt` |
| Boots on a physical x86-64 PC; GW16170 radio enumerates and loads firmware and its board file | Hardware | ✅ Verified (one PC, after a cold boot) | `evidence/t-hw-pc1-usb-stability-direct-port.txt`, `t-hw-pc1-usb-pm-ab.txt`, `t-hw-pc1-usb-c-power.txt` |
| GW16170 USB link stays up | Hardware | ⚠️ Partly: 0 reconnects in about 13 min with its carrier board powered from a **USB-C** port; a reconnect about every 2 min on a 500 mA **USB-A** port. Long runs and real transmit load not tested yet | `evidence/t-hw-pc1-usb-stability-direct-port.txt`, `t-hw-pc1-usb-pm-ab.txt`, `t-hw-pc1-usb-c-power.txt` |
| Real HaLow mesh link; interoperability with upstream OpenMANET nodes | Hardware | ⏳ Not tested (HW-MESH) | — |
| ARMv8 on real hardware | Hardware | ⏳ Not tested | — |

**Not supported:** SPI/SDIO HaLow radios on PCs (for example the Seeed Wio-WM6108; there is no SPI bus to wire them to), PCIe/M.2 HaLow cards (the Morse driver has no PCIe front end), UEFI Secure Boot, and openmanetd's in-app firmware update on generic boards.

## Distribution status

| Item | Status |
|---|---|
| Source code (this repository and three forks) | Published |
| Firmware images | **Licensing cleared:** openmanetd no longer contains go-alfred (C1 resolved), and the Gateworks GW16170 board file is not shipped; you install it from Gateworks with `omu-bcf` (C2). See [`docs/reports/LICENSE_CLEARANCE.md`](docs/reports/LICENSE_CLEARANCE.md). **Published:** [1.8.1-omu.1](https://github.com/ozio2k/openmanet-x86-arm/releases) (x86-64 and ARMv8, with the corresponding source). |
| Release signatures | Releases are signed (`SHA256SUMS.sig`) with the project key in [`keys/`](keys/README.md), fingerprint `SHA256:xpVo7JkYADy2sL5D8xScbq23A53l1K8C28nGFQ+Bm9k` |

## Known issues

1. **USB power for the radio.** The GW16170 needs more current than a 500 mA USB-A port supplies. On one PC, a radio whose carrier board was powered from a USB-A port reset itself and reconnected about every 2 minutes (no error logged first); on that PC's **USB-C** port it ran with no reconnects. Power the radio from a **USB-C port** or a **powered USB hub** ([HW-USB-1](docs/hardware-validation.md#hw-usb-1-powered-usb-hub-test), [troubleshooting](docs/troubleshooting.md#the-radio-keeps-disconnecting)).
2. **`-110` probe failure after a warm reboot.** If another OS (for example a recent Linux kernel with the in-tree `mm81x` driver) loaded firmware into the radio, the OpenMANET 2.0.0 USB driver can't talk to it until the radio loses power. Power the computer off at the wall, or unplug the radio. See [troubleshooting](docs/troubleshooting.md#probe-failed-with-error--110).
3. **Upstream security defaults apply** (root without a password, web UI on every interface, DHCP server on the Ethernet port). Read [`SECURITY.md`](SECURITY.md) before connecting a node to any network you care about.

## Getting started

- **Download an image** from the [Releases page](https://github.com/ozio2k/openmanet-x86-arm/releases), or **build one**: [`docs/building.md`](docs/building.md)
- **Install it:** [`docs/install.md`](docs/install.md)
- **Supported hardware:** [`docs/hardware.md`](docs/hardware.md)
- **Recovery** (failsafe mode, reflashing, factory reset): [`docs/recovery.md`](docs/recovery.md)
- **Troubleshooting:** [`docs/troubleshooting.md`](docs/troubleshooting.md)
- **Develop:** [`docs/development.md`](docs/development.md)
- **Validate on hardware:** [`docs/hardware-validation.md`](docs/hardware-validation.md)

## How the project is organised

This branch (`omu/project` of the [`ozio2k/openmanet-x86-arm`](https://github.com/ozio2k/openmanet-x86-arm) fork) holds the build tooling, CI, documentation and test evidence. Clone it with `git clone -b omu/project https://github.com/ozio2k/openmanet-x86-arm.git openmanet-x86-arm`. The firmware itself comes from the `omu/main` branches of three forks of upstream repositories, pinned by commit in [`omu.lock`](omu.lock):

| Fork | Upstream | What changes |
|---|---|---|
| [`firmware`](https://github.com/ozio2k/openmanet-x86-arm/tree/omu/main) | [OpenMANET/firmware](https://github.com/OpenMANET/firmware) | Two generic board configs; a licence patch for the Morse board files |
| [`packages`](https://github.com/ozio2k/packages/tree/omu/main) | [OpenMANET/packages](https://github.com/OpenMANET/packages) | A board support package, a diagnostic tool, a driver log message, licence fixes, a pinned openmanetd |
| [`openmanetd`](https://github.com/ozio2k/openmanetd/tree/omu/main) | [OpenMANET/openmanetd](https://github.com/OpenMANET/openmanetd) | Recognises the two generic board IDs |

The complete list of changes is in [`docs/MODIFICATIONS.md`](docs/MODIFICATIONS.md). Branching and upstream updates are described in [`docs/BRANCHING.md`](docs/BRANCHING.md), versioning and releases in [`docs/RELEASING.md`](docs/RELEASING.md), and how improvements go back to OpenMANET in [`docs/UPSTREAM_CONTRIBUTION.md`](docs/UPSTREAM_CONTRIBUTION.md).

## Contributing and security

- [`CONTRIBUTING.md`](CONTRIBUTING.md): how to propose changes, and the rules for test evidence.
- [`SECURITY.md`](SECURITY.md): how to report a vulnerability, and the known issues in the defaults.

## Licence

The tooling and documentation in this repository are licensed under the **GNU General Public License v3.0 only** ([`LICENSE`](LICENSE)). Each fork keeps its upstream licences: OpenMANET is GPL-3.0, OpenWrt is GPL-2.0 with per-file licences, and the Morse Micro driver is GPL-2.0. Firmware images also contain **proprietary Morse Micro firmware and board configuration files**, redistributed unmodified under the Morse Micro Binary Distribution License Agreement, solely for use with hardware that contains a Morse Micro chip. Attribution and third-party notices are in [`NOTICE.md`](NOTICE.md), and open licensing questions are in [`docs/reports/LICENSE_INVENTORY.md`](docs/reports/LICENSE_INVENTORY.md).
