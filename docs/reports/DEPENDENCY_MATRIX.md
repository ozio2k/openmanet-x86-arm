# Dependency Matrix

Tags: **[V]** verified, **[A]** assumption.

Column meanings:
- **RPi:** the current upstream on Raspberry Pi.
- **A:** OpenWrt for generic hardware.
- **B:** native distribution install.

## Kernel / radio stack

| Dependency | Version / pin | Source | RPi | A (x86/armsr) | B (native) | Classification |
|---|---|---|---|---|---|---|
| Linux kernel | 6.6.138 | `firmware/include/kernel-6.6` [V] | ✅ | ✅ same | Pinned 6.12 LTS (B1) | Reuse / Adapt |
| mac80211 backports | 6.12.61 + 34 S1G/Morse patches | `firmware/package/kernel/mac80211` [V] | ✅ | ✅ same | Must be carried | Reuse (A) / Adapt (B) |
| Morse driver (mm8108) | tag mm8108-2.0.0 `a76cb32c` + 7 OpenMANET patches | `packages/morse-micro/mm8108-driver` [V] | ✅ | ✅ [A] | Builds only against the backports headers [V fails on 7.3] | Reuse |
| Morse driver (mm6108) | tag mm6108-2.0.1 `98e1936c` + 9 patches | [V] | ✅ | n/a (SPI/SDIO) | n/a | Reuse (RPi only) |
| dot11ah shim module | in the driver tree | `mm8108-driver/Makefile` KernelPackage/dot11ah [V] | ✅ | ✅ | ✅ | Reuse |
| Morse firmware | mm8108b2-rl.bin, morse-firmware `29fc28b2` | [V] | ✅ | ✅ | ✅ | Reuse unmodified (SLA) |
| BCF files | morse-firmware `bcf/*`; `bcf_mm8108_m20_us.bin` (OpenMANET); `bcf_mf04151.bin` (bsp-bcm271x) | [V] | ✅ | ✅ | ✅ | Reuse. Provenance needed for two of them. |
| batman-adv | 2025.4 + 3 patches | `packages/routing/batman-adv` [V] | ✅ | ✅ | In-tree `CONFIG_BATMAN_ADV` or the OpenWrt package | Reuse |

## Userspace (system)

| Dependency | Pin | RPi | A | B | Notes |
|---|---|---|---|---|---|
| hostapd_s1g / wpa_supplicant_s1g | MorseMicro/hostap `mm8108-2.0.0` [V] | ✅ | ✅ | Build from source | Needed for S1G SAE mesh |
| morse_cli | `mm8108-2.0.0` [V] | ✅ | ✅ | Build | |
| smart-manager | `mm8108-2.0.0` [V] | ✅ | ✅ | Optional | |
| netifd-morse (`morse.sh`, 1,574 lines) | packages [V] | ✅ | ✅ | **Replace with omu-radiod** | OpenWrt-only |
| mesh11sd (OpenMANET) | packages [V] | ✅ | ✅ | Replace or omit [A] | UCI-based |
| alfred 2025.5, batctl 2025.4 | packages [V] | ✅ | ✅ | Distribution packages or build | |
| gpsd | packages [V] | ✅ | ✅ | Distribution package | |
| tailscale (BLOS) | packages [V] | ✅ | ✅ | Upstream package | Optional. External control plane (Headscale supported). |
| procd / ubus / UCI / netifd / rpcd | OpenWrt [V] | ✅ | ✅ | **systemd / networkd / nft** | Adapt |
| LuCI fork | `53e65158` [V] | ✅ | ✅ | n/a | |

## openmanetd build

| Dependency | Version | Notes |
|---|---|---|
| Go | 1.26.3 (`openmanetd/go.mod`) [V] | Not installed on this audit host [V] |
| CGO libraries | sqlite3, portaudio/malgo, opus/opusfile, PAM, libevdev, alsa, hidapi, libnl(-tiny) (`packages/openmanetd/Makefile:44-46`) [V] | All available on Debian and Ubuntu [A] |
| go-alfred | `fd791ef2`; compiles alfred C via `#include` (`hash_wrap.c`) [V] | Licence interaction: see LICENSE_INVENTORY.md |
| Frontend | React / Vite with pnpm (`openmanetd/frontend`) [V] | |
| `go-uci/v2` | `v2.0.0-20231120…` [V] | OpenWrt back-end only after the refactor |
| `mdlayher/wifi`, `vishvananda/netlink` | [V] | Basis for the native back-end |

## Runtime network dependencies (optional cloud)

| Endpoint | Used by | Mandatory? |
|---|---|---|
| `https://api.github.com` | sysupgrade release check (`internal/sysupgrade/github.go:16`) [V] | No; user-initiated [A]. Must be off by default natively. |
| `https://huggingface.co/.../ggml-tiny.en.bin` | Whisper speech-to-text model (`internal/frontend/whisper.go:24`) [V] | No; on demand. **No integrity check** [V]. |
| `https://openmanet.github.io/packages-repo/...` | opkg custom feeds (`bsp-common/.../15_openmanet_custom_feeds`) [V] | No |
| Tailscale / Headscale control plane | BLOS | No; opt-in |
