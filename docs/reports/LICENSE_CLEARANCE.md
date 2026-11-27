# Licence clearance for binary distribution

Status: 2026-11-27. This is an engineering analysis, not legal advice. Where it says a component "cannot be distributed", it means we have found no permission that covers it, so we do not assume one. A maintainer, with legal advice where needed, decides when an item is cleared.

The machine-readable list is [`tools/distribution-clearance.txt`](../../tools/distribution-clearance.txt). `tools/release.sh` refuses to build a release while any line in it says `open`, and the CI build uploads no firmware until a maintainer sets the repository variable `OMU_DISTRIBUTION_CLEARED`.

## Summary

| ID | Component | Status | Blocks the source-only alpha? | Blocks images? |
|---|---|---|---|---|
| C1 | go-alfred, and the openmanetd binary that contains it | 🔴 **Open** | No | **Yes** |
| C2 | Gateworks GW16170 board file `bcf_mm8108_m20_us.bin` | 🔴 **Open** | No | **Yes** |
| C3 | Morse Micro firmware and the Morse/AzureWave BCFs | ✅ Cleared | — | No |
| C4 | NetPrisma and Quectel BCFs | ⛔ Excluded from generic images | — | No |
| C5 | linux-firmware, mt76, ath11k and wireless-regdb files in the image | ✅ Cleared, licence texts bundled | — | No |
| C6 | Edgeport USB-serial firmware | ⛔ Excluded from generic images | — | No |
| C7 | OpenWrt and OpenMANET GPL code | ✅ Cleared via the corresponding-source tarball | — | No (once C1 and C2 are resolved) |

**What the source-only alpha distributes:** this repository plus three GitHub forks (firmware, packages and openmanetd) made with GitHub's Fork button. The forks contain upstream's public history plus our commits. Our commits add no third-party binaries. go-alfred is referenced only as a git submodule pointer to `OpenMANET/go-alfred`; we copy none of its code. The GW16170 BCF is already in upstream `OpenMANET/packages`; a GitHub fork shows it under the licence the uploader grants GitHub's users to fork public repositories (GitHub Terms of Service, section D.5). We do not copy it anywhere else. The alpha does **not** publish firmware images or a source tarball, and both would contain C1 and C2.

## 1. go-alfred and openmanetd (C1)

### Facts, each checked in the source

- `OpenMANET/go-alfred` has **no licence file**, and GitHub's API reports `license: null` for the repository as of 2026-11-27. openmanetd pins commit `fd791ef2` as the submodule `internal/alfred`. Its history has six commits by two OpenMANET contributors.
- go-alfred's own code consists of Go bindings plus `binding.c`, `batadv_stub.c` and seven one-line `*_wrap.c` files.
- Those wrappers **`#include` alfred's C sources directly**: `hash.c`, `netsock.c`, `server.c`, `recv.c`, `send.c`, `unix_sock.c` and `util.c`. alfred comes from the open-mesh submodule `alfred` at `6fe64808`.
- Those alfred files are marked `SPDX-License-Identifier: GPL-2.0`. alfred's own `LICENSES/preferred/GPL-2.0` defines that tag as *"GNU General Public License (GPL) version 2 only"*. The two MIT files, `list.h` and `packet.h`, are not the problem.
- openmanetd is licensed GPL-3.0 (its `LICENSE` file). It uses only go-alfred's **client** API (`NewClient`, `WithSocketPath`, `Request`, `Set`), in `internal/mgmt` (node, gateway, address reservation, mesh neighbours) and `internal/batman-adv`.
- The image already runs the stock OpenWrt `alfred` daemon (`/usr/sbin/alfred`, GPL-2.0) as a separate process. openmanetd talks to it over its UNIX socket.

### What follows

1. **go-alfred's own code carries no grant of rights.** Without a licence, nobody but its authors may copy, modify or distribute it, whether as source or compiled into a binary.
2. **The openmanetd binary combines GPL-3.0 code with GPL-2.0-only code in one program.** GPL-2.0-only and GPL-3.0 are incompatible: each requires the whole combined work to be distributed under its own terms. A third party such as this project therefore cannot distribute that binary in compliance with both licences.
3. Both points apply to **every** openmanetd binary, upstream's included. This project has not raised them with upstream, at the maintainer's decision.

### Ways to resolve it (none assumed)

| Option | What it takes | Under our control? |
|---|---|---|
| **R1. Replace go-alfred** (recommended) | Write an independent pure-Go client for alfred's UNIX-socket protocol and license it GPL-3.0. The protocol's packet layout is in alfred's MIT-licensed `packet.h`. openmanetd needs only *request* and *set*. That removes both the unlicensed code and the GPL-2.0-only code from the binary, while the stock `alfred` daemon keeps running as its own program. Estimated at a few hundred lines plus tests. It needs a careful provenance note (written from `packet.h` and the protocol behaviour, not from alfred's GPL-2.0 `client.c`), and VM mesh tests (T-VM-2) to show alfred data still flows. | Yes. It's a design change to openmanetd, so it needs the maintainer's go-ahead; it is also a good candidate to offer upstream. |
| R2. Licence from the authors | The go-alfred authors add a licence, and openmanetd's copyright holders make the combination distributable (for example by removing the in-process alfred code, or by licensing terms compatible with GPL-2.0-only). | No. It needs upstream, and the maintainer has chosen not to contact them for now. |
| R3. Build without go-alfred | Disable openmanetd's alfred features. This loses node, gateway and address-reservation data, which are core OpenMANET functions. | Yes, but not useful. |

## 2. Gateworks GW16170 board file (C2)

### Facts

- The board file is `bcf_mm8108_m20_us.bin` (2,479 bytes, SHA-256 `7fdc1f9e…e1e2`). It is installed as `bcf_boardtype_0808.bin` and is required for the GW16170 radio. Morse's board database lists the type as `0808,02US,mm8108_m20_us,MM8108`.
- It is **byte-identical** to the copy in Gateworks' own OpenWrt feed (`Gateworks/gw-openwrt-packages`, `gateworks/morse-micro/mm8108-firmware/files/`), added on 2026-01-16 by a Gateworks engineer. The commit message describes the package but states no licence terms. `Signed-off-by` is a developer certificate, not a licence.
- That feed's `Makefile` header reads *"Copyright 2026 Gateworks. This is free software, licensed under the 3-Clause BSD License. See /LICENSE for more information."* The repository has **no `LICENSE` file**, and GitHub reports `license: null`. The header is the standard OpenWrt package-Makefile template, and it covers that Makefile. We find no statement that it extends to the binary in `files/`.
- Morse's `morse-firmware` repository (release `mm8108-2.0.0` and the current default branch) ships BCFs only for `azurewave`, `morsemicro`, `netprisma` and `quectel`, each with its own `LICENSE`. **There is no Gateworks BCF and no Gateworks licence there.**
- In OpenMANET, the file sits in `OpenMANET/packages` (`morse-micro/mm8108-firmware/files/`) with no licence file next to it.

### What follows

No public source gives permission to redistribute this file. It is plausible that Gateworks intends it to be redistributed with its products, and the BSD header may express that intent, but **we do not assume it.** Images containing it are not distributed.

### Ways to resolve it

| Option | What it takes |
|---|---|
| **B1. Bring your own BCF** (recommended for the first image release) | Build images without the GW16170 BCF. `omu-halow-diag` and the docs then tell the user how to copy the file from Gateworks' own source (their feed or their support) to `/lib/firmware/morse/`. Because the user fetches it, we never redistribute it. Small change: drop one `INSTALL_DATA` line in our packages fork and add a diagnostic hint. |
| B2. Written terms from Gateworks | Gateworks confirms the licence for the file, for example by adding a `LICENSE` that covers `files/`. This needs contact with Gateworks; the maintainer has chosen not to make it for now. |
| B3. Morse publishes it | If Morse adds a Gateworks BCF with a licence to `morse-firmware`, as it has for AzureWave, use that copy. Re-check this at each Morse release. |

## 3. Morse Micro firmware and BCFs (C3, C4)

- `mm8108b2-rl.bin` and the `bcf/morsemicro` and `bcf/azurewave` files are covered by the **Morse Micro Binary Distribution License Agreement**. §3(b) allows reproduction and distribution in binary form for use with Morse Micro chips; §4 requires a copy of the agreement with the binaries. Generic images install it at `/usr/share/licenses/mm8108-firmware/` and `/usr/share/licenses/morse-board-config/`, and releases include it in `LICENSES/` (packages `fcbab70`, firmware `b8b230f`).
- Morse's `WHENCE.md` lists the NetPrisma (`bcf_wcx040_fc.bin`) and Quectel (`bcf_fgh100*.bin`) BCFs as **"License: Unknown"**. They are not installed on generic boards, and `tools/check-image.sh` fails if they reappear.

## 4. Other third-party firmware in the images (C5, C6)

Every one of the 125 files under `/lib/firmware` in the x86-64 image was matched against the `WHENCE` of the linux-firmware tarball the build used (`linux-firmware-20241110`), or against the package it comes from:

| Files | Source | Terms |
|---|---|---|
| `ath10k/QCA6174` (4) | linux-firmware | Redistributable (`LICENSE.QualcommAtheros_ath10k`) |
| `ath11k/WCN6855` (6) | ath11k-firmware | Redistributable (`LICENSE.qca_firmware`) |
| `ath9k_htc` (2) | linux-firmware | Free software (`LICENCE.open-ath9k-htc-firmware`) |
| `bnx2` (5) | linux-firmware | Permission granted to distribute (text in `WHENCE`) |
| `i915` (33) | linux-firmware | Redistributable (`LICENSE.i915`) |
| `iwlwifi-*` (3) | linux-firmware | Redistributable (`LICENCE.iwlwifi_firmware`) |
| `mediatek/mt7915*`, `mt7916*` (6) | linux-firmware | Redistributable (`LICENCE.mediatek`) |
| `mt7603_e*.bin`, `mt7662*.bin` (4) | mt76, linux-firmware | Redistributable (`firmware/LICENSE`, `LICENCE.ralink_a_mediatek_company_firmware`) |
| `rt2870.bin` (1) | linux-firmware | Redistributable (`LICENCE.ralink-firmware.txt`) |
| `rtl_nic` (34) | linux-firmware | Redistributable (`LICENCE.rtlwifi_firmware.txt`), or permission granted (text in `WHENCE`) |
| `regulatory.db` (1) | wireless-regdb | ISC |
| `morse/*` (22) | Morse | See §3 |
| **`edgeport/*` (4)** | linux-firmware | **"Allegedly GPLv2+, but no source visible"** |

- **C5:** most of these licences require the licence text to accompany the binaries. `tools/release.sh` now copies `WHENCE` and every `LICENCE*` and `LICENSE*` file from the exact linux-firmware, mt76, ath11k-firmware and wireless-regdb tarballs into the release's `LICENSES/`.
- **C6:** Edgeport firmware claims the GPL, but its source isn't available, so a distributor can't meet the GPL's source obligation. It is pulled in by upstream's shared `boards/common/kmods_diffconfig`. Generic boards now switch it off in their own `target_diffconfig`, and `tools/check-image.sh` fails if it ships. Upstream boards are unchanged.

## 5. GPL corresponding source (C7)

`tools/release.sh --sources` builds the corresponding source: `git archive` of every pinned fork and of this repository, plus the OpenWrt `dl/` directory. That covers every upstream tarball, the openmanetd tarball with its submodules, and the Go module cache. The tarball is attached to the same release as the images (GPL-3.0 §6(d), GPL-2.0 §3(a)). It contains go-alfred and the GW16170 BCF too, so it is subject to C1 and C2 like the images.

## 6. Re-checking

Re-run this review when any pin in `omu.lock` changes, when Morse or Gateworks publish new releases, or before every release. The tooling checks C4 and C6 automatically (`check-image.sh`), and the release gate covers C1 and C2. A licence change upstream (go-alfred gaining a `LICENSE`, Gateworks adding one) shows in the GitHub API's `license` field and in the files themselves.
