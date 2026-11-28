# Test Plan

Paths in this file (`evidence/…`, `tools/…`) are relative to the repository root.

**Validation types.** Every test is one of: **Build** (compiles, policy checks), **VM** (QEMU virtual machines with simulated radios or wired links: proves the software, never radios, USB or power) or **Hardware** (a physical computer with a physical radio). The section headings below say which. A VM pass is never reported as a hardware pass.

Rule: **a test passes only when its evidence is captured in `evidence/`** (logs, `iw` and `batctl` output, pcap). Results as of 2026-11-25 are in the Status column; anything without a status has not been run.

## Build tests

| ID | Test | Pass criterion | Status |
|---|---|---|---|
| T-BLD-0 | Compile Morse mm8108-2.0.0 against a stock modern kernel (7.3.4) | Informational | **Run: FAILED, 68 errors** (`evidence/morse_driver-mm8108-2.0.0_vs_linux-7.3.4.build.log`) |
| T-BLD-1 | Upstream `ekh-bcm2711` builds from the fork, unchanged | Image built; manifest identical to upstream | **Config level PASSED:** fork vs upstream `.config` identical, 7,747 lines, 0 differences (`evidence/regress/`). A full RPi image compile has not been run. |
| T-BLD-2 | `generic-x86-64` image builds | `combined-efi.img.gz` and sha256 produced | **PASSED** on the third run (runs 1–2 failed, fixed; logs kept). `combined-efi.img.gz` sha256 `b139dbb8…967e` (`evidence/x86-64-image-sha256sums.txt`). |
| T-BLD-3 | `generic-armv8` image builds | Image produced | **PASSED** on the first run. `combined-efi.img.gz` sha256 `c6f05ae4…3a77`. Boots under QEMU aarch64 UEFI: board ID `omu,generic-armv8`, morse, dot11ah and batman_adv loaded, openmanetd running (`evidence/t-vm-a64-boot.txt`). |
| T-BLD-4 | openmanetd `make test` after the refactor | 100 % of upstream tests pass | **PASSED for the Phase 2 board change:** `go test ./internal/...`, 42 ok and 27 with no tests; gofmt clean (`evidence/openmanetd-test-fork.log`). The platform refactor itself is Phase 4. |
| T-BLD-5 | Native kernel B1 plus Morse driver builds | `morse.ko` and `dot11ah.ko` link against it; `modinfo` vermagic matches | Not run |
| T-BLD-6 | Reproducible x86-64 image | Two clean builds of one `omu.lock` are bit-identical | **PASSED** for the final lock (firmware `db211e7c`, packages `b7bcab64`, openmanetd `9be26587`) and for the four locks before it: kernel, both images, rootfs and manifest identical; UEFI image `09bd3639…` (`evidence/reproducibility-x86-64.txt`). Before the LuCI/kernel fix: FAILED. CI repeats it weekly on two independent runners per board (`reproducibility.yml`, not yet run on GitHub). |
| T-BLD-7 | Image policy (`tools/check-image.sh`) | Licence texts present; no unknown-licence BCFs; no Edgeport firmware; radio files present; no private keys or build-host paths | **PASSED** on both boards, 16 checks (`evidence/check-image-generic-*.txt`) |
| T-BLD-8 | Dependency vulnerabilities (`tools/vuln-scan.sh`, govulncheck v1.10.0) | No known vulnerabilities in the shipped openmanetd | **PASSED:** 0 detected in the binary extracted from each image (x86-64, ARMv8) and in the source (`evidence/vuln-scan-generic-*.txt`). Before the fix: FAILED, 27 findings (`evidence/govulncheck-openmanetd-binary.txt`). |
| T-BLD-9 | Release signing workflow (`tools/test-signing.sh`, throwaway keys) | Good signatures verify; tampered files or sums, wrong key, wrong namespace and missing signature are rejected; signing refuses an incomplete release | **PASSED** 9 of 9 (`evidence/t-sign-workflow.txt`) |
| T-BLD-10 | Distribution gate | `tools/release.sh` refuses while any clearance item is open | **PASSED:** refused, listing C1 and C2 |
| T-BLD-11 | alfred client interoperability (`go test -tags integration ./internal/alfredsock`, real alfred daemon) | openmanetd's `Set` is read by the alfred CLI; data set with the alfred CLI is read by `Request` with version and source; empty and 32 KiB round trips | **PASSED** against alfred 2024.0 (`evidence/t-alfredsock-interop.txt`); unit tests with `-race` and openmanetd's 43 packages pass (`evidence/openmanetd-test-alfredsock.log`) |
| T-BLD-12 | Licences of every Go module compiled into openmanetd | No unlicensed or GPL-3.0-incompatible module | **PASSED:** 78 modules, MIT/BSD/Apache-2.0/ISC/Unlicense (`evidence/openmanetd-go-module-licences.txt`) |

## Virtual tests (no radios)

| ID | Test | Pass criterion | Status |
|---|---|---|---|
| T-VM-1 | x86-64 image boots in QEMU/OVMF | Login prompt; openmanetd running; ports bound only as configured | **PASSED** boot and services. Board ID `omu,generic-x86-64`; morse, dot11ah and batman_adv loaded; chipreset guard active. Ports bind to all interfaces, as S1 (upstream default). |
| T-VM-2 | Three VMs on a wired L2 segment + batman-adv (`tools/vm/mesh-test.sh`) | `batctl n` shows neighbours; full IP mesh; openmanetd's alfred records exchanged | **PASSED** on UEFI image `09bd3639…` with the pure-Go alfred client: BATMAN_V, 2 neighbours per node, full IP mesh 0 % loss, alfred 102 (node) and 103 (neighbours) 3 of 3 on every node, 0 alfred client errors; 100 and 101 have 0 (no gateway; fixed test addresses) (`evidence/t-vm-2-mesh-alfred.txt`). |
| T-VM-3 | PTT multicast across VMs | RTP on `239.192.41.1:38801` decodes as Opus | **Transport PASSED:** PTT `239.192.41.1:38801` and ATAK `239.2.3.1:6969` datagrams were received on both peers. Opus decoding was **not tested** (comms off, no audio device). |
| T-VM-4 | Transactional config: apply a bad config | Automatic rollback within 120 s; connectivity restored | Not run (Phase 4 feature) |
| T-VM-5 | SAE 802.11s mesh on two `mac80211_hwsim` radios (non-S1G) | plink ESTAB, authorized | **PASSED** (`evidence/t-vm-5-sae-mesh.txt`) |
| T-VM-6 | QEMU smoke test (`tools/vm/smoke-test.sh`), x86-64 UEFI with KVM | Boots; release identifies as OpenMANET x86-ARM; board ID; openmanetd running; HaLow and mesh modules; reset guard; diag tool; licence files; no unknown BCFs; GW16170 board file not shipped (`omu-bcf` reports it missing); openmanetd starts its alfred client and logs no client errors (a single VM has no `bat0`, so record exchange is T-VM-2); gpsd not on the console | **PASSED** 14 of 14 on UEFI image `09bd3639…` (`evidence/t-vm-smoke-x86-64.txt`) |
| T-VM-7 | Same smoke test, ARMv8 UEFI (QEMU `virt`, emulated) | Same | **PASSED** 14 of 14 on `f6740087…`; an earlier run found the gpsd console bug, since fixed (`evidence/t-vm-smoke-armv8.txt`) |

## Security tests

| ID | Test | Pass criterion |
|---|---|---|
| T-SEC-1 | Port scan from a non-mesh interface (native) | No openmanetd ports reachable |
| T-SEC-2 | Empty-password login | Rejected |
| T-SEC-3 | ApplySetup without a setup token | 401 / 403 |
| T-SEC-4 | WebSocket from a foreign Origin | 403 |
| T-SEC-5 | Process listing and logs contain no SAE key or tokens | `ps`, journal and log grep are clean |
| T-SEC-6 | Fuzz config inputs (interface names, channels, country) | Rejected with no subprocess spawned |

## Hardware tests (⛔ each session needs approval; nothing on production machines)

| ID | Target | Test | Pass criterion | Status |
|---|---|---|---|---|
| T-HW-1 | Generic PC + GW16170 | USB enumerate | `325b:8100`; driver probes; firmware and BCF load (`dmesg`) | Results from private test hardware are not published; rerun with the procedures in `hardware-validation.md` and publish anonymised evidence. |
| T-HW-2 | Same | Country set | `iw reg get` / `morse_cli` show the chosen country; no "Regdom not found in BCF" message | Results from private test hardware are not published; rerun with the procedures in `hardware-validation.md` and publish anonymised evidence. |
| T-HW-3 | x86-64 PC | USB boot | Boots; console; GW16170 works; internal disks untouched (hash before and after) | Results from private test hardware are not published; rerun with the procedures in `hardware-validation.md` and publish anonymised evidence. |
| T-HW-3b | x86-64 PC | Install to the internal drive | Internal install reads back identical to the image | Results from private test hardware are not published; rerun with the procedures in `hardware-validation.md` and publish anonymised evidence. |
| T-HW-4 | CM4 (upstream board) | Regression on the fork build | Same behaviour as an upstream image | Config level only (T-BLD-1) |
| T-HW-5 | USB power | GW16170 at maximum TX power | No brown-out or USB resets during a 30-minute iperf run | **Partly.** Single radio, one PC, default AP mode at 27 dBm: about one USB reconnect every 2 min from a USB-A port (USB power management ruled out); 0 in about 13 min from a USB-C port. Real over-the-air load and the 30-minute run are still open (`evidence/t-hw-pc1-*.txt`). |

Procedures for the open hardware tests: [`hardware-validation.md`](hardware-validation.md). **HW-USB-1** (powered hub) settles T-HW-5's cause; **HW-MESH** covers T-INT-1–3 and T-HW-5 under load.

## Interoperability tests with upstream nodes

| ID | Test | Pass criterion |
|---|---|---|
| T-INT-1 | Generic node joins a mesh of stock OpenMANET nodes | SAE peering established; `iw mesh` plinks ESTAB |
| T-INT-2 | batman-adv | BATMAN_V originators both ways; gateway announcements seen |
| T-INT-3 | alfred | Node, position and gateway records visible in both UIs |
| T-INT-4 | PTT and ATAK | Two-way PTT audio; CoT SA visible on ATAK clients on both sides |
| T-INT-5 | BLOS | VXLAN over Tailscale between a generic node and an upstream node |
| T-INT-6 | Soak | 24 h mesh with ≥ 3 nodes; no driver resets; throughput logged |

## Regulatory tests

| ID | Test | Pass criterion |
|---|---|---|
| T-REG-1 | Radio stays disabled until a country is set | No TX before country configuration (spectrum check if available) |
| T-REG-2 | Country/BCF mismatch | Bring-up refused; no fallback to the first regdom (see ROADMAP R-REG) |
