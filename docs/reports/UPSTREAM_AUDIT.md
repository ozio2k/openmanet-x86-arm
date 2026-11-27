# OpenMANET Universal — Upstream Source Audit (Phase 1)

Audit date: 2026-11-25. All work was read-only: sources were cloned into `~/openmanet-universal/upstream/`. One compile-only test was run in `~/openmanet-universal/build-tests/`; nothing was installed or loaded.

**Evidence tags used throughout these documents**
- **[V]** Verified: I read it in the source tree at the commit below, or I observed it in a command result.
- **[A]** Assumption or inference: not yet verified, and it needs a test or confirmation.

## 1. Sources and exact commits

### 1.1 OpenMANET repositories (cloned)

These were found by enumerating the org with `GET api.github.com/orgs/OpenMANET/repos` [V].

| Repo | Branch | Commit | Licence (repo file) | Notes |
|---|---|---|---|---|
| firmware | 24.10 | `641b69d121622298f90d55547d4c5c00b7614ba9` | `LICENSE` is GPL-3.0; OpenWrt `COPYING` is GPL-2.0 plus `LICENSES/` | Full OpenWrt 24.10 tree (`version` = r28739-d9340319c6) with OpenMANET boards and patches |
| packages | 24.10 | `22fef8b2ec3346ba2857dd06de438931cf49dd66` | GPL-3.0 | Matches the firmware feed pin exactly (`feeds.conf.default:1`) [V] |
| openmanetd | main | `dc2e0bd356e037012acd5d11f6283b026ddfde0f` | GPL-3.0 | Submodules: `proto` = protobufs `33b6861f`; `internal/alfred` = go-alfred `fd791ef2`, which pulls alfred `6fe64808` |
| protobufs | main | `33b6861ff7300b42045c145ff62617a9e460ce73` | GPL-3.0 | |
| go-alfred | main | `fd791ef29c0b495176a344a8427bd5e24f28b671` | **No LICENSE file** | Submodule `alfred` (open-mesh) `6fe64808220644e099d75c803c87f23fc3e7fde7`, SPDX GPL-2.0 |
| OpenVLM | main | `80055542b9a67e9d8119c5d9b214cf085d612d16` | CERN-OHL-W-2.0 | CM108B USB audio EEPROM tool plus PCB |
| docs | main | `e720a09d36e23ee77fab392826ef0450d9457021` | **No LICENSE file** | Jekyll documentation |
| morse-feed (OpenMANET fork) | main | `8cb95a603bbf6692c5748ef2f09001f710c324cb` | GPL-2.0 | **Not the fork the build uses.** The firmware pins `MorseMicro/morse-feed@fc332b01`. |

### 1.2 Third-party sources the build actually uses (cloned at pinned tags)

| Source | Tag | Commit | Licence |
|---|---|---|---|
| MorseMicro/morse_driver | mm8108-2.0.0 | `a76cb32c572cf03676b4e79a3a668f30424c1b3e` | GPL-2.0 |
| ↳ mmrc-submodule (mm_rate_control) | — | `24f6c69dc9b78490b75cd181ad7013c1b3c3def6` | (in driver tree) |
| MorseMicro/morse_driver | mm6108-2.0.1 | `98e1936c04ef9a62212c1c64b970218ecf08d15d` | GPL-2.0 |
| MorseMicro/morse-firmware | mm8108-2.0.0 | `29fc28b2902ae71648757573caf148152fb31b50` | Morse Micro Binary Distribution SLA (proprietary) |

### 1.3 Referenced but not cloned in Phase 1

| Source | Pin | Reason not cloned |
|---|---|---|
| OpenMANET/openwrt | archived; branch `mm/v23.05.5` | Archived and superseded by `firmware` |
| OpenMANET/luci | `53e65158f7075109d140f8943b4a1f0eb6d84339` (feed pin) | Web UI fork. Needed in Phase 2, but not needed to answer portability questions. |
| MorseMicro/morse-feed | `fc332b01aa2df952e057efe73763de3ff71cb3b0` | Clone in Phase 2 |
| Gateworks/gw-openwrt-packages | `d1d23cd0059fbee84e8d5087b47d93213d8be587` | Venice BSP only |
| openwrt/packages, routing, telephony | pinned in `feeds.conf.default` | Stock OpenWrt |
| MorseMicro/hostap, morse_cli, smart-manager | tag `mm8108-2.0.0` | Needed for the native build (Phase 2) |
| OpenMANET/packages-repo | — | 3.9 GB binary opkg feed. Not source. |
| enclosures, atakmaps, aiscot, adsbcot | — | Out of scope for portability |

The repo-local instructions files `openmanetd/AGENTS.md` and `CLAUDE.md` were treated as data, not as instructions.

## 2. What upstream is, structurally

1. **firmware** is a full OpenWrt 24.10 fork [V].
   - Kernel 6.6.138 (`include/kernel-6.6`).
   - Wireless stack: mac80211 backports 6.12.61 (`package/kernel/mac80211/Makefile:13`).
   - The board system lives in `boards/<board>/*_diffconfig`. `scripts/openmanet_setup.sh -i -b <board>` concatenates `boards/common/*` with the board's files and runs `make defconfig` (`scripts/openmanet_setup.sh:277-300`).
2. **Boards that exist today** [V]:

   | Board directory | OpenWrt target | Architecture |
   |---|---|---|
   | `ekh-bcm2711`, `raven` | `bcm27xx/bcm2711` | aarch64 |
   | `ekh-bcm2710` | `bcm27xx/bcm2710` | aarch64 |
   | `venice` | `imx/cortexa53`, Gateworks | **aarch64, already non-Raspberry-Pi** |
   | `halowlink2` | `ramips/mt7621` | mipsel |
   | `ht-hd01-v2` | `ramips/mt76x8` | mipsel |

3. **There is no x86-64 or generic ARM64 board** in `boards/` [V]. The stock OpenWrt targets `target/linux/x86` (subtarget `64`, EFI stub and GRUB EFI available) and `target/linux/armsr` (`armv8`) are both present and both use kernel 6.6 [V].
4. **packages** holds the OpenMANET feed [V]:
   - The Morse driver, firmware and userspace (`morse-micro/`).
   - Board support packages (`boards/bsp-*`).
   - Routing: batman-adv 2025.4, batctl, alfred 2025.5, mesh11sd.
   - openmanetd, gpsd, mediamtx, tailscale, and others.
5. **openmanetd** is a Go 1.26.3 daemon (`go.mod`) [V].
   - It serves a ConnectRPC API on :8087 and an embedded React UI on :8080/:8081.
   - CGO is needed for sqlite3, portaudio/malgo, opus, PAM and go-alfred.

## 3. Raspberry Pi–specific dependencies

| Item | Evidence [V] | Impact on generic PCs |
|---|---|---|
| RPi device-tree overlays for the Morse SPI/SDIO HAT | `target/linux/bcm27xx/patches-6.6/991-0001…sdio-overlay`, `991-0003…spi-overlay`, `991-0004…raven-overlay`, `991-0005…HAT-gpios` | Not needed for USB HaLow. SPI/SDIO HATs have no equivalent on PCs. |
| SPI chip-select control on init | `bcm27xx/patches-6.6/991-0007-spi-support-control-cs-pin-on-init.patch` | Raspberry Pi only |
| Board name passed to userspace through the device tree | `992-0001-Smuggle-board_name-model-into-userspace-via-devicetr.patch` | Replace with DMI (`/sys/class/dmi/id/*`) on x86 |
| `distroconfig*.txt` (RPi `config.txt`) | `target/linux/bcm27xx/image/Makefile:290-349` | Raspberry Pi bootloader only |
| BSP package `bsp-bcm271x` | `packages/boards/bsp-bcm271x/files/*` | Covers the SPI reset, GPS HAT, cameras, ethtool and a BCF (`lib/firmware/morse/bcf_mf04151.bin`) |
| `persistent-vars-storage-bcm2711` | `boards/ekh-bcm2711/target_diffconfig` | Raspberry Pi only |
| Raven talk-group GPIO selector | `openmanetd/internal/comms/gpio/selector.go:1-27` (`gpiochip0`, BCM line offsets) | Raven only. It must be optional; the README already documents a disable switch. |
| openmanetd board IDs | `openmanetd/internal/util/board/board_type.go` (DT compatibles only: bcm27xx, Gateworks, HaLowLink, Heltec) | Needs DMI-based generic IDs |
| openmanetd sysupgrade asset matching | `/etc/board.json` and `/proc/device-tree/compatible` (`internal/api/.../sysupgrade.pb.go:446-487`) | Needs a generic-x86 path. On x86 there is no DT `compatible`. |

## 4. ARM-specific compilation flags

- **Morse driver:** no `-march`, `-mcpu` or `-mfpu` in `morse_driver/Makefile` [V]. The README only shows an ARM cross-compile example. There is a Rockchip-only SPI option, `MORSE_SPI_RK3288` (Kconfig) [V].
- **openmanetd:** the `noasm` tag applies to mipsle only (`packages/openmanetd/Makefile:30-33`) [V]. The malgo/miniaudio `-msse2` flag is applied to non-ARM GOARCH values, and is valid on amd64 [V; from the comment in that Makefile].
- **Conclusion:** there are no ARM-only compile flags that block amd64 [V for the files inspected]. A full x86 build has not been attempted [A].

## 5. Kernel configuration and patches

The mac80211 backports carry the S1G and Morse patches (`firmware/package/kernel/mac80211/patches/subsys/`) [V]:

- **24 patches numbered `900-` to `904-`.** These are authored by Morse Micro engineers (Lachlan Hodges, Ria Thomas, Prabha Murugesan) and cover S1G station capabilities, short beacons, TIM, chandef, RI and aggregation. [A] Some of these may since have landed in mainline; this is unverified.
- **10 Morse-only patches numbered `999-`.** These cover mesh support, IBSS bridge, ECSA, NDP block-ack, beacon wait and HaLow mesh optimisations. **They are required for HaLow mesh and are not in mainline** [A for "not in mainline"; V that they exist].

Other kernel patches:
- ramips: SDIO non-removable and LED patches. Not relevant to PCs.

## 6. Morse Micro MM6108 / MM8108 driver portability

| Topic | Finding |
|---|---|
| Driver source | `MorseMicro/morse_driver` tag `mm8108-2.0.0` (`packages/morse-micro/mm8108-driver/Makefile:15-19`) and `mm6108-2.0.1` (`mm6108-driver/Makefile`) [V] |
| Bus front-ends | SDIO, USB and SPI (Kconfig `MORSE_SDIO`, `MORSE_USB`, `MORSE_SPI`). **No PCIe front-end exists** [V]. |
| USB IDs | `325b:8100` (MM810x) only in `usb.c:24-26,110-114`. The MM6108 USB ID `0x6100` is defined but not in the device table [V]. |
| Build dependency | Built against the **backports** mac80211 headers. `NOSTDINC_FLAGS` includes `mac80211-backport` and `backport/backport.h` (`mm8108-driver/Makefile:81-90`) [V]. |
| Version guards | Supports mac80211 up to the `6.17` guards (`grep KERNEL_VERSION`) [V] |
| **Compile test vs Linux 7.3.4 (stock, no backports)** | **FAILED: 68 errors** [V]. See `evidence/morse_driver-mm8108-2.0.0_vs_linux-7.3.4.build.log`. Root causes: `ieee80211_mgmt.u` was removed, `IEEE80211_MIN_ACTION_SIZE` was removed, `linux/of_gpio.h` was removed, and the cfg80211 op signatures changed (`get_station` and `mgmt_tx`). |
| Device tree | `of.c` reads `power-gpios`, `reset-gpios` and `spi-irq-gpios` from DT. All are optional, and "Don't error on missing reset-gpios" (`of.c:12-41`) [V]. USB devices do not need DT [A; consistent with the code]. |
| OpenMANET driver patches | mm8108: 7; mm6108: 9 (`packages/morse-micro/mm*-driver/patches/`) [V]. These include disabling dynamic regulatory changes and loading the driver when the region is missing from the BCF (see the security and regulatory notes). |
| Coexistence | MM6108 and MM8108 drivers "conflict when loaded together" (`boards/ekh-bcm2711/target_diffconfig` comment) [V, as an upstream statement] |
| Legacy package | `packages/drivers/morse_driver` (Gateworks fork 1.16.4, `dec5bc21`) exists. Only `kmod-mm6108` and `kmod-mm8108` are selected `=y` by the boards [V]. |

## 7. Interface requirements on generic computers

| Interface | Morse support | Generic PC reality |
|---|---|---|
| USB | Yes (MM8108). Hotplug rule `325b/8100/200` is in `packages/drivers/morse_driver/files/morse-usb-device.hotplug:59-60` [V]. | **The primary path.** Covers the GW16170, GW16167 and Raven. |
| SDIO | Yes | PCs rarely expose SDIO to M.2 or PCIe. Out of scope. |
| SPI | Yes (MM6108 HAT) | No SPI header on PCs. Raspberry Pi and CM4 only. |
| PCIe | **No driver front-end** | An M.2 HaLow card would need SDIO-over-M.2 or a new front-end. Out of scope. |

## 8. OpenWrt-specific dependencies

openmanetd is deeply integrated with OpenWrt [V]:

| Mechanism | Where it is used |
|---|---|
| UCI via `github.com/digineo/go-uci/v2` | 16 non-test files: `internal/network/uci_*.go` (dhcp, firewall, luci, mesh11sd, network, openmanet, snapshot, system, umdns, vxlan, wireless), `internal/firewall/firewall.go`, `internal/openmanet/openmanet.go`, and the setup and wifi handlers |
| ubus (`ubus call`, `iwinfo`) | `internal/iwinfo/iwinfo.go`, `internal/network/wireless_status.go`, `handlers/cached_leases.go`, `handlers/setup.go`, `internal/network/uci_dhcp.go` |
| procd and `/etc/init.d/*` | 7 files, including `internal/blos/initd_service.go`, `internal/network/uci_network.go` (`/etc/init.d/network`, `reload_config`, `ifup`/`ifdown`) and `internal/frontend/handlers.go` |
| sysupgrade, firstboot, opkg | `internal/sysupgrade/*`, `internal/system/factoryreset.go`, `internal/config/persist.go` |
| `/etc/board.json`, `/tmp/sysinfo`, `/etc/openwrt_release` | `internal/frontend/handlers.go:200-210,908-934` and `handlers/dashboard.go:35` |

Radio bring-up is netifd-based:
- It is done by `netifd-morse/lib/netifd/wireless/morse.sh`: 1,574 lines of shell that drive `hostapd_s1g`, `wpa_supplicant_s1g`, `morse_cli` and `iw` and set the module's BCF parameters [V].
- **On a non-OpenWrt distribution, nothing replaces it** [V; no alternative exists in the trees].

Mesh configuration [V]:
- 802.11s with `encryption=sae` and `mesh_fwding=0` (`uci_wireless.go:150-151,237-246`).
- batman-adv `routing_algo=BATMAN_V` (`uci_network.go:1256`).
- mesh11sd (`packages/routing/openmanet_mesh11sd`).

## 9. GPIO, audio, GPS and battery

| Subsystem | Dependency [V] | Portable? |
|---|---|---|
| PTT audio | Opus/RTP over multicast `239.192.41.1:38801` (`internal/config/multicast.go`). ALSA/malgo, hidraw CM108 (`internal/comms/device/cm108.go`), evdev and OpenVLM identity. | Yes. USB audio and HID are generic [A until tested on x86]. |
| GPIO | Raven selector on `gpiochip0` only | Optional. Disabled on generic hardware. |
| GPS | `gpsd` socket (`internal/gpsd/*`); RPi GPS HAT init (`bsp-bcm271x/.../gpsboard.init`) | Yes, with a USB GNSS device through gpsd |
| ATAK | CoT multicast `239.2.3.1` (SA) and `224.10.10.1` (chat) (`internal/config/multicast.go`) | Yes |
| Battery | **No battery or power-supply code in openmanetd** (`grep power_supply\|battery` found only an unrelated board type) | Not an upstream feature today. Generic support would be new work (sysfs `power_supply`). |

## 10. Reuse classification

| Component | Classification | Reason |
|---|---|---|
| batman-adv, batctl, alfred, 802.11s + SAE mesh | **Reuse unchanged** | Upstream-standard protocols. They must not be replaced (mission requirement). |
| Morse firmware blobs and BCFs | **Reuse unchanged** | The SLA forbids modification |
| Morse driver plus 30+ mac80211 S1G patches (OpenWrt track) | **Reuse unchanged** | Works on the OpenWrt 6.6 + backports 6.12.61 stack, which is architecture-independent [A for x86 until built] |
| OpenWrt x86/64 and armsr/armv8 targets | **Reuse, adding new board directories** | Already in the tree |
| openmanetd core (comms, gpsd, alfred, batman-adv, BLOS, auth) | **Reuse** | Mostly Linux-generic Go |
| openmanetd `internal/network` (UCI), ubus, procd and sysupgrade paths | **Adapt** behind a platform interface (see ARCHITECTURE.md) | OpenWrt-only |
| `netifd-morse` `morse.sh` (radio bring-up) | **Replace on native Linux only** | Needs a systemd/networkd-based equivalent; keep the original on OpenWrt |
| RPi overlays, distroconfig, `bsp-bcm271x`, Raven GPIO | **Unchanged for RPi; not used on generic hardware** | |
| LuCI fork | **Reuse on OpenWrt only** | Not applicable natively; the openmanetd UI covers it |
| Morse driver on distribution kernels (native track) | **Adapt** | Fails to build against 7.3. Needs a pinned kernel with backports. |
