# Notices and attribution

OpenMANET Universal is an **unofficial** derivative of OpenMANET. It is not affiliated with, endorsed by or supported by the OpenMANET project, OpenWrt, Morse Micro, Gateworks or any other project named here. Names and trademarks belong to their owners and are used only to identify the software and hardware this project works with.

## Upstream projects

| Component | Source | Licence |
|---|---|---|
| OpenMANET firmware, packages, openmanetd, protobufs | <https://github.com/OpenMANET> | GPL-3.0 (repository `LICENSE` files); individual packages state their own licences |
| OpenWrt | <https://openwrt.org> (via OpenMANET firmware) | GPL-2.0 (`COPYING`), with per-file licences in `LICENSES/` |
| Linux kernel | <https://kernel.org> (via OpenWrt) | GPL-2.0 with the Linux-syscall-note |
| Morse Micro driver (`morse_driver` mm8108-2.0.0) | <https://github.com/MorseMicro> | GPL-2.0 |
| Morse Micro firmware and board configuration files | <https://github.com/MorseMicro/morse-firmware> (mm8108-2.0.0) | **Proprietary:** Morse Micro Binary Distribution License Agreement, see below |
| Morse Micro OpenWrt feed (`morse-feed`) | <https://github.com/MorseMicro/morse-feed> | GPL-2.0 |
| Gateworks GW16170 board configuration file (`bcf_mm8108_m20_us.bin`) | Gateworks, <https://github.com/Gateworks/gw-openwrt-packages> | No licence stated by the publisher. **Not included** in OpenMANET Universal images or source bundles; users install it from Gateworks with `omu-bcf` (`docs/reports/LICENSE_CLEARANCE.md`, C2) |
| batman-adv, batctl, alfred | <https://www.open-mesh.org> | GPL-2.0 |
| alfred client in openmanetd (`internal/alfredsock`) | This project, in the openmanetd fork | GPL-3.0-only. Replaces go-alfred, which had no licence and embedded GPL-2.0-only alfred sources; go-alfred is no longer used (`docs/reports/LICENSE_CLEARANCE.md`, C1) |
| Third-party device firmware (linux-firmware, mt76, ath11k-firmware, wireless-regdb) | <https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git> and the respective projects | Redistributable under the per-vendor licences named in linux-firmware's `WHENCE`; the texts are attached to every release in `LICENSES/`. The Edgeport firmware ("Allegedly GPLv2+, but no source visible") is not included. |
| LuCI (OpenMANET fork) | <https://github.com/OpenMANET/luci> | Apache-2.0 |
| Go module dependencies of openmanetd | listed in openmanetd's `go.sum` | Mostly MIT, BSD-3-Clause and Apache-2.0 |

Every image's `.manifest` file lists the exact packages it contains. Their licences are recorded in each package's OpenWrt `Makefile` (`PKG_LICENSE`).

## Proprietary Morse Micro binaries

Images contain the Morse Micro firmware `mm8108b2-rl.bin` and Morse Micro and AzureWave board configuration files. They are redistributed **complete and unmodified**, **solely for use with hardware that includes a Morse Micro Wi-Fi HaLow chip**, under the Morse Micro Binary Distribution License Agreement. A copy of the agreement and Morse's `WHENCE.md` are installed in every image under `/usr/share/licenses/mm8108-firmware/` and `/usr/share/licenses/morse-board-config/`, and attached to every release. The agreement prohibits modifying or reverse-engineering these files and imposes export restrictions (§10); read it before redistributing.

Board configuration files that Morse's `WHENCE.md` lists as "License: Unknown" (NetPrisma, Quectel) are **not** included in OpenMANET Universal images.

## Corresponding source

Each release includes, or links from the same release page, the complete corresponding source for the GPL-licensed binaries in its images:
- the pinned commits of every fork;
- this repository;
- the OpenWrt `dl/` source archives used for the build.

`tools/release.sh --sources` produces it.

## Trademarks

- **OpenMANET** is the name of the OpenMANET project. "OpenMANET Universal" is a provisional name for this unofficial project, which is not affiliated with or endorsed by OpenMANET; see `docs/reports/NAME_REVIEW.md`.
- **OpenWrt** is a registered trademark of Software Freedom Conservancy. This project is not sponsored, endorsed or affiliated with OpenWrt or Software Freedom Conservancy; it uses the name only to say that its firmware is based on OpenWrt.
- **Wi-Fi HaLow** is a trademark of Wi-Fi Alliance.
- **Morse Micro**, **Gateworks**, and **Raspberry Pi** are trademarks of their respective owners, used only to identify hardware and software.
