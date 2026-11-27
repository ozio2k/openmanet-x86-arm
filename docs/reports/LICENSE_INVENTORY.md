# Licence Inventory

> **Decisions and current status** for binary distribution are in [`LICENSE_CLEARANCE.md`](LICENSE_CLEARANCE.md), which supersedes the open items below (2026-11-27).

This is not legal advice. Items marked **⚠** need review by the project maintainer or counsel before any redistribution.

Tags: **[V]** read from the licence file or header, **[A]** assumption.

| Component | Commit / tag | Licence | Evidence | Redistribution notes |
|---|---|---|---|---|
| OpenMANET firmware (OpenWrt fork) | `641b69d1` | Top-level `LICENSE` GPL-3.0; OpenWrt `COPYING` GPL-2.0; per-file licences in `LICENSES/` (BSD-2/3, GPL-1.0/2.0, ISC, MIT, Linux-syscall-note) | [V] | Standard OpenWrt obligations: offer corresponding source for images |
| OpenMANET packages | `22fef8b2` | GPL-3.0 (repo); individual Makefiles state their own (e.g. mm8108-driver "GPLv2", mm8108-firmware Makefile "BSD-3-Clause") | [V] | |
| openmanetd | `dc2e0bd3` | GPL-3.0 (`LICENSE`) | [V] | **⚠ The OpenWrt Makefile says `PKG_LICENSE:=MIT`** (`packages/openmanetd/Makefile:13`), which contradicts the repo. Correct the metadata in the fork. |
| protobufs | `33b6861f` | GPL-3.0 | [V] | |
| go-alfred | `fd791ef2` | **No LICENSE file** | [V] | **⚠ It `#include`s alfred C sources** (`hash_wrap.c` → `alfred/hash.c`), and alfred is **SPDX `GPL-2.0`** (12 files) [V]. Under SPDX convention `GPL-2.0` means GPL-2.0-only [A]. openmanetd (GPL-3.0) links go-alfred statically. **GPL-2.0-only code combined with GPL-3.0 code is generally considered incompatible.** This needs owner or legal review. |
| alfred (open-mesh) | `6fe64808` | GPL-2.0 | SPDX headers [V] | |
| batman-adv / batctl / alfred packages | 2025.4 / 2025.5 | GPL-2.0 (upstream) [A] | | |
| OpenVLM | `80055542` | CERN-OHL-W-2.0 (repo `LICENSE`) | [V] | ⚠ The licence is a hardware licence. The Go CLI's software licence is unclear [A]. |
| docs | `e720a09d` | **No LICENSE file** | [V] | ⚠ Do not copy docs text into the fork without permission or a stated licence. Link to it instead. |
| morse-feed (OpenMANET fork) | `8cb95a60` | GPL-2.0 | [V] | |
| Morse driver | mm8108-2.0.0 `a76cb32c`, mm6108-2.0.1 `98e1936c` | GPL-2.0 | `LICENSE` [V] | Source must accompany binaries |
| **Morse firmware and BCFs** | morse-firmware mm8108-2.0.0 `29fc28b2` | **Morse Micro Binary Distribution SLA** (proprietary) | `firmware/LICENSE`, identical to `bcf/morsemicro/LICENSE` [V] | §3(b): may "reproduce and distribute the Software complete, unmodified … solely for use with a hardware product that includes" a Morse HaLow chip. §4: ship a copy of the SLA and keep notices. Must not modify or reverse-engineer. §10: export restrictions. **Shipping it in a generic image is permitted only for use with Morse hardware** [V text; interpretation A]. Recommendation: put the blobs in a separate `omu-morse-firmware` package with the SLA. |
| `bcf_mm8108_m20_us.bin` (GW16170 BCF) | packages `e4b5ba0` ("add vendor morse micro packages") | **No licence file next to it** | [V] | ⚠ Provenance is presumed Gateworks [A]. Obtain explicit redistribution terms. |
| `bsp-bcm271x/.../bcf_mf04151.bin` | packages | No licence file nearby | [V] | ⚠ Same as above. RPi only. |
| MorseMicro hostap fork | mm8108-2.0.0 | BSD-3-Clause (hostap upstream) [A] | Not cloned | |
| LuCI fork | `53e65158` | Apache-2.0 (GitHub API) [V] | | |
| Go module dependencies | `openmanetd/go.sum` | Mixed (MIT, BSD, Apache-2.0) [A] | | Generate SBOM in Phase 2 (`go-licenses`) |

## Fork obligations

- Keep every upstream `LICENSE`, `COPYING` and copyright header.
- Add a `NOTICE` that attributes OpenMANET, OpenWrt and Morse Micro.
- Offer complete corresponding source for all GPL binaries in images.
- Proprietary Morse blobs go in a separately named package with the SLA. Mark them in the image manifest.

## Release-preparation update (2026-11-26)

| Item | Finding | Status in OpenMANET Universal |
|---|---|---|
| Morse SLA §4 (copy of the agreement must accompany the firmware) | Upstream images ship `mm8108b2-rl.bin` and about 26 BCFs with **no licence text** [V, image root filesystem] | **Fixed:** `/usr/share/licenses/mm8108-firmware/` and `/usr/share/licenses/morse-board-config/` (packages `fcbab70`, firmware `b8b230f`); checked by `tools/check-image.sh` |
| NetPrisma and Quectel BCFs (`bcf_wcx040_fc.bin`, `bcf_fgh100*.bin`) | morse-firmware `WHENCE.md` says **"License: Unknown"** [V] | **Fixed for generic boards:** no longer installed (firmware `b8b230f`). Upstream Pi images still ship them. |
| GW16170 BCF `bcf_mm8108_m20_us.bin` | **Byte-identical** (sha256 `7fdc1f9e…e1e2`) to the copy Gateworks publishes in its own feed (`Gateworks/gw-openwrt-packages`, commit `d1d23cd`, by a Gateworks engineer) [V]. Provenance: Gateworks. No licence is stated next to either copy. | ⚠ **Open.** Redistributed as upstream and Gateworks do; explicit terms not obtained. |
| go-alfred (no licence) embedding GPL-2.0 alfred into GPL-3.0 openmanetd | Unchanged from Phase 1 | ⚠ **Open.** This affects every openmanetd binary, upstream's included. |
| Our own files | Board configs, scripts and patches in the forks: SPDX `GPL-2.0-only` for BSP and driver-patch files, matching the surrounding packages; repository tooling `GPL-3.0-only` | Done |
| Corresponding source (GPL-2.0 §3, GPL-3.0 §6) | `tools/release.sh --sources` bundles `git archive`s of every pinned fork, this repository and the OpenWrt `dl/` directory from the release build; the release workflow attaches it to the same GitHub release as the images | Implemented; not yet exercised on a real release |
