# Licence clearance for binary distribution

Status: 2026-11-27 (C1 resolved and C2 excluded on the same day; see the **Resolution** subsections). This is an engineering analysis, not legal advice. Where it says a component "cannot be distributed", it means we have found no permission that covers it, so we do not assume one. A maintainer, with legal advice where needed, decides when an item is cleared.

The machine-readable list is [`tools/distribution-clearance.txt`](../../tools/distribution-clearance.txt). `tools/release.sh` refuses to build a release while any line in it says `open`, and the CI build uploads no firmware until a maintainer sets the repository variable `OMU_DISTRIBUTION_CLEARED`.

## Summary

| ID | Component | Status | Blocks the source-only alpha? | Blocks images? |
|---|---|---|---|---|
| C1 | go-alfred, and the openmanetd binary that contained it | ✅ **Resolved:** go-alfred replaced by our own GPL-3.0 client | — | No |
| C2 | Gateworks GW16170 board file `bcf_mm8108_m20_us.bin` | ⛔ **Excluded:** not shipped; the user installs it from Gateworks (`omu-bcf`) | — | No |
| C3 | Morse Micro firmware and the Morse/AzureWave BCFs | ✅ Cleared | — | No |
| C4 | NetPrisma and Quectel BCFs | ⛔ Excluded from generic images | — | No |
| C5 | linux-firmware, mt76, ath11k and wireless-regdb files in the image | ✅ Cleared, licence texts bundled | — | No |
| C6 | Edgeport USB-serial firmware | ⛔ Excluded from generic images | — | No |
| C7 | OpenWrt and OpenMANET GPL code | ✅ Cleared via the corresponding-source tarball (which leaves out the C2 file and stale go-alfred tarballs) | — | No |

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

### Resolution (option R1, 2026-11-27)

- **openmanetd `ac5463da`** removes go-alfred: the `internal/alfred` submodule, the `go.mod` requirement and its `replace`. A new package, `internal/alfredsock` (package name `alfred`, GPL-3.0-only), implements the client side of alfred's UNIX-socket protocol (*request* and *set*) in pure Go.
- **Provenance.** Written from the packet layout in alfred's MIT-licensed `packet.h`, and from the daemon's observable replies on its socket (a raw dump of one reply; see the commit). No code from alfred's GPL-2.0 sources or from go-alfred was used. Only go-alfred's exported names and signatures (`Record`, `Client`, `ReadClient`, `WriteClient`, `ReadWriteClient`, `NewClient`, `WithSocketPath`), read with `go doc`, were matched so call sites stay unchanged. Written with AI assistance (see `AI_DISCLOSURE.md`); a human should review it before it is offered upstream.
- **Behaviour.** The stock OpenWrt `alfred` daemon (GPL-2.0) still runs as a separate program, as before. openmanetd now talks to it only over its socket.
- **Evidence:**
  - unit tests (fake daemon, race detector) and openmanetd's full suite, 43 packages: `evidence/openmanetd-test-alfredsock.log`;
  - interoperability with the **real** alfred daemon (2024.0) in both directions: `evidence/t-alfredsock-interop.txt`;
  - on the OpenWrt image (alfred 2025.4), the smoke test checks that openmanetd's records appear in the daemon;
  - `tools/check-image.sh` fails if the binary contains go-alfred;
  - every Go module compiled into openmanetd has a GPL-3.0-compatible licence (MIT, BSD, Apache-2.0, ISC, Unlicense): `evidence/openmanetd-go-module-licences.txt`.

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

### Resolution (option B1, "bring your own BCF", 2026-11-27)

- **packages `46ff0344`** adds the build option `CONFIG_MM8108_FIRMWARE_GW_BCF` to `mm8108-firmware`. It defaults to on, so upstream boards are unchanged. **firmware `08b55259`** turns it off for both generic boards. Generic images then contain only the link `bcf_boardtype_0808.bin → bcf_mm8108_m20_us.bin`, and no file.
- `omu-bcf` (in `bsp-generic-pc`) installs the file on the device. It downloads it from Gateworks' own repository at the commit our build pins (`raw.githubusercontent.com/Gateworks/gw-openwrt-packages/d1d23cd…/…/bcf_mm8108_m20_us.bin`), or takes a copy the user already has. It refuses any file whose SHA-256 isn't `7fdc1f9e…e1e2`, and it keeps the file across `sysupgrade`. A login notice and `omu-halow-diag` point to it when a radio is present without the file.
- Because the user fetches the file from Gateworks, this project never redistributes it. `tools/check-image.sh` fails if an image contains it, and `tools/release.sh --sources` leaves it out of the source tarball.
- The file still exists in the history of the `packages` fork, which is GitHub's copy of upstream `OpenMANET/packages` and is covered by GitHub's fork terms. It is not copied anywhere else.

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

`tools/release.sh --sources` builds the corresponding source: `git archive` of every pinned fork and of this repository, plus the OpenWrt `dl/` directory. That covers every upstream tarball, the openmanetd tarball with its submodules, and the Go module cache. The tarball is attached to the same release as the images (GPL-3.0 §6(d), GPL-2.0 §3(a)). Since C1 and C2 were resolved, it leaves out the GW16170 BCF (excluded from the packages fork's archive) and any older openmanetd tarballs in `dl/` that still contained go-alfred. Only the pinned openmanetd source is included.

## 6. Re-checking

Re-run this review when any pin in `omu.lock` changes, when Morse or Gateworks publish new releases, or before every release. The tooling checks C4 and C6 automatically (`check-image.sh`), and the release gate covers C1 and C2. A licence change upstream (go-alfred gaining a `LICENSE`, Gateworks adding one) shows in the GitHub API's `license` field and in the files themselves.
