# OpenMANET Universal — Proposed Architecture

Status: **proposal for review.** Nothing below has been implemented.

Evidence tags: **[V]** verified, **[A]** assumption. Sources are in UPSTREAM_AUDIT.md.

## Design principles

1. **Do not fork the radio stack per platform.** Every OpenMANET node today runs the same OpenWrt kernel 6.6, mac80211 backports 6.12.61 with the S1G and Morse patches, and the Morse 2.0.x driver and firmware [V]. Generic nodes must run *that same stack*. Interoperability depends on it, and mixing mac80211 implementations on one HaLow mesh is untested [A].
2. **Keep the routing.** batman-adv BATMAN_V over 802.11s with SAE, alfred datatypes 100–103 and the multicast groups stay as they are [V].
3. **Keep the Raspberry Pi first-class.** All changes are additive: new board directories and new platform back-ends. Existing boards are untouched.

## Two deployment tracks

```
                 ┌───────────────── shared ─────────────────┐
                 │ openmanetd (Go)  · protobufs · go-alfred │
                 │ batman-adv 2025.4 · alfred · batctl      │
                 │ Morse driver 2.0.x + fw + BCF (unmodified)│
                 │ mac80211 backports 6.12.61 + S1G patches │
                 │ hostapd_s1g / wpa_supplicant_s1g / morse_cli │
                 └──────────────┬───────────────┬───────────┘
          Track A (standalone)  │               │  Track B (native)
 ┌──────────────────────────────▼──┐   ┌────────▼──────────────────────────────┐
 │ OpenWrt 24.10 image             │   │ Debian 13 / Ubuntu 24.04 host         │
 │ boards/generic-x86-64 (x86/64)  │   │ pinned kernel "linux-omu" 6.12 LTS    │
 │ boards/generic-armv8 (armsr)    │   │  + backports 6.12.61 (S1G patches)    │
 │ UCI · netifd-morse · procd      │   │  OR signed DKMS of backports+morse    │
 │ openmanetd platform=openwrt     │   │ systemd units · omu-radiod (new)      │
 │ EFI GRUB image, USB/SSD boot    │   │ openmanetd platform=native            │
 └─────────────────────────────────┘   └───────────────────────────────────────┘
```

### Track A: standalone OpenWrt firmware for generic computers (recommended first)

- **New boards:** `firmware/boards/generic-x86-64/target_diffconfig` (`CONFIG_TARGET_x86_64=y`) and `generic-armv8` (`CONFIG_TARGET_armsr_armv8=y`). They layer `boards/common/*` exactly as the existing boards do (`scripts/openmanet_setup.sh:277-300`) [V that the mechanism exists].
- **Package set:**
  - Radio: `kmod-mm8108`, `mm8108-firmware` and `netifd-morse` (USB only).
  - Board support: a new `bsp-generic-pc` holding a USB hotplug rule, DMI-based `board.d` naming, and uci-defaults.
  - Desktop hardware kmods: `kmod-usb-xhci-hcd`, `kmod-drm-i915`, `kmod-usb-hid` and `kmod-hid-generic` [V that these kmod definitions exist in the tree].
- **openmanetd:** gains a generic board ID derived from DMI (`sys_vendor` and `product_name`). The sysupgrade asset match becomes `x86-64-generic-…`.
- **Images:** `generic-ext4-combined-efi.img.gz` (GRUB EFI). The first boot is from USB, so it is non-destructive to the installed OS. Installing to an internal disk is an explicit, separate step.
- **Why first:** it reuses ~95 % of the upstream stack unchanged and gives the reference behaviour that the native track is compared against. [A] This is a source-size estimate, not a measurement.

### Track B: native install on existing Linux distributions

**Kernel side (the hard part).** Stock distribution kernels lack the Morse `999-*` mesh patches, and the 2.0.0 driver fails to build against Linux 7.3 [V]. Options, in order of recommendation:

1. **B1 (recommended): a pinned OpenMANET kernel package.**
   - Linux 6.12 LTS with the backports-6.12.61 subsystem (mac80211, cfg80211) patched in-tree, plus the Morse driver and batman-adv.
   - Shipped as a separate boot entry, so the distribution kernel stays as the fallback.
   - Signed with a project MOK for Secure Boot.
2. **B2: DKMS of backports plus the Morse driver against the distribution kernel.**
   - backports replaces `cfg80211.ko` and `mac80211.ko` *system-wide*, so every Wi-Fi driver on the host must also come from backports.
   - It breaks on every distribution kernel ABI bump. Higher risk.
3. **Rejected: porting the Morse mesh patches to each distribution kernel.** The maintenance cost is unbounded.

**Userspace side:**

- **openmanetd**, built for linux/amd64 and linux/arm64 with `platform=native`.
- **omu-radiod (new, small)** replaces the role of `netifd-morse/morse.sh`:
  - It renders validated `hostapd_s1g` and `wpa_supplicant_s1g` mesh configs.
  - It loads the module with `bcf=` and `country=` parameters.
  - It brings up `bat0` through netlink.
  - It runs as a systemd unit with only `CAP_NET_ADMIN` and `CAP_NET_RAW`.
- **systemd-networkd** handles `bat0` and the bridge. **nftables** is used with a dedicated `inet openmanet` table, so the host firewall is never edited wholesale.

## openmanetd platform abstraction (the change upstream needs)

Introduce `internal/platform`, with the OpenWrt implementation being a straight move of the existing code:

| Interface | OpenWrt back-end (existing code) | Native back-end (new) |
|---|---|---|
| `ConfigStore` (network, wireless, dhcp, firewall, vxlan) | `internal/network/uci_*.go` | Typed YAML/TOML under `/etc/openmanet/`. Rendered to networkd, hostapd_s1g, dnsmasq and nft. Applied transactionally. |
| `ServiceManager` | `/etc/init.d/*`, `reload_config`, ifup/ifdown | systemd D-Bus (`org.freedesktop.systemd1`), allow-listed units only |
| `WirelessStatus` | `ubus call iwinfo` | nl80211 via `mdlayher/wifi` (already a dependency) [V in `go.mod`] |
| `BoardInfo` | `/etc/board.json`, DT `compatible` | DMI and `/etc/os-release` |
| `Upgrader` | sysupgrade | Disabled. Updates come from the distribution package manager. |
| `FactoryReset` | firstboot | Remove `/etc/openmanet` state, after confirmation |

The OpenWrt behaviour must stay byte-for-byte identical. That is enforced by running upstream's existing tests unchanged.

**Transactional network changes (native):**
1. Render the new configuration into a staging directory and validate it (`hostapd -t` style checks, `nft -c`, `networkctl` dry checks).
2. Snapshot the current configuration and apply it.
3. Arm a 120-second rollback timer.
4. The change is confirmed through the authenticated API; with no confirmation, roll back automatically.

This mirrors the existing `internal/network/uci_snapshot.go` concept [V that the file exists].

## Privilege model (native)

| Process | User | Privileges |
|---|---|---|
| `openmanetd` (API and UI) | `openmanet` (system user) | None beyond binding its ports. Talks to the helper over a root-owned Unix socket with `SO_PEERCRED` checks. |
| `omu-radiod` / network helper | `root`, with systemd hardening | `CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW`, `ProtectSystem=strict`, `ReadWritePaths=/etc/openmanet /run/openmanet`, `NoNewPrivileges` |
| `alfred`, `batadv-vis` | `root` → evaluate `CAP_NET_RAW` only | |
| Web terminal | **Disabled by default on native.** It spawns `/bin/login` (`internal/terminal/config.go:54`). | |

## Compatibility with upstream nodes

A generic node is "compatible" only when it matches *all* of the following, and only once that is proven by tests (TEST_PLAN T-INT-*):

- The same Morse firmware major/minor version.
- The same country, channel and bandwidth.
- The same mesh ID and SAE key.
- BATMAN_V.
- alfred datatypes 100–103 with version 1.
- PTT on `239.192.41.1:38801` with Opus.
- CoT on `239.2.3.1`.
