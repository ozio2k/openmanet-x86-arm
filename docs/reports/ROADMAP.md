# Roadmap

## Phase 1: source audit ✅ (this delivery; awaiting review)

## Phase 2: Track A, OpenWrt generic images (no hardware changes)

1. Create local fork branches in `fork/`.
2. Make the openmanetd pin reproducible.
3. Add `boards/generic-x86-64` and `boards/generic-armv8`, plus `bsp-generic-pc`.
4. Build the images.
5. Run the T-BLD and T-VM tests in QEMU.
6. Run the RPi regression build (T-BLD-1).

**Exit criterion:** an x86-64 image boots in a VM and the RPi image is unchanged.

## Phase 3: hardware bring-up (⛔ needs approval for each device)

1. Generic PC plus GW16170 (T-HW-1/2/5).
2. USB boot on an x86-64 PC (T-HW-3).
3. CM4 regression (T-HW-4).
4. Interoperability with upstream nodes (T-INT-1…4).

## Phase 4: openmanetd platform abstraction

1. Add `internal/platform`. Move the OpenWrt code behind it with zero behaviour change.
2. Build the native back-ends.
3. Make the security hardening defaults native-only (SECURITY_REVIEW requirements 1–11).
4. Offer the hardening upstream as an opt-in. That needs the maintainer's authorisation before anything is submitted.

## Phase 5: Track B, native install

1. Pinned kernel package (B1) and the Morse userspace builds.
2. `omu-radiod` and the transactional network configuration.
3. Packages for Debian 13 / Ubuntu 24.04 on amd64 and arm64.
4. Secure Boot signing.
5. Re-run the T-INT tests against upstream.

## Phase 6: hardening and soak

T-INT-6 soak, an SBOM, licence clean-up, documentation, and release candidates (local only).

## Tracked risks

| ID | Risk | Mitigation |
|---|---|---|
| R-DRV | Morse driver and mac80211 patches tie us to kernel 6.6 / backports 6.12 | Track A first; B1 pinned kernel; follow Morse releases |
| R-REG | The OpenMANET driver patch forces the "first regdom" when the country is not in the BCF ("This is a obviously a terrible hack", `016-load-driver-if-region-not-in-bcf.patch`). Dynamic regulatory changes are disabled (`008-…`). Country is hard-coded to US (`mm8108-driver/Makefile:53,74`; `99_morse_radio_defaults:56`). | Fork: refuse bring-up until the country is in the BCF list; the radio stays disabled by default; no hard-coded US outside US builds. The operator is responsible for local rules (e.g. FCC Part 15 for 902–928 MHz in the US). |
| R-LIC | GPL-2.0-only alfred inside GPL-3.0 openmanetd; BCFs without licence files; Morse SLA | Maintainer or legal review before any distribution |
| R-SB | Secure Boot on PCs | Track A requires disabling it; B1 uses MOK signing |
| R-PWR | USB power for the GW16170 | Powered hub; measurement (T-HW-5) |
