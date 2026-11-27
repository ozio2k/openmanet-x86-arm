# Hardware Compatibility — Phase 1 Assessment

**Nothing in this document has been physically tested.** "Expected" means inferred from source; every row needs the corresponding TEST_PLAN test before any compatibility is claimed.

Tags: **[V]** verified in source or by observation; **[A]** assumption.

## Physical test targets

**Scope:** generic x86-64 and ARMv8 computers with a USB-attached MM8108 radio.

| Target | Arch | HaLow path | Track A (OpenWrt) expectation | Track B (native) expectation | Blockers / notes |
|---|---|---|---|---|---|
| Generic Intel / AMD PC | x86-64 | USB (MM8108) | Expected [A]. The x86/64 target exists [V]. | Pinned kernel [A] | Secure Boot; NIC drivers need the matching kmods |
| Raspberry Pi CM4 | aarch64 | SPI / SDIO HAT or USB | **Upstream-supported**: board `ekh-bcm2711` (README table: CM4 "✅ Tested" upstream) [V that upstream claims it] | Possible on RPi OS with B1 [A] | Must stay unchanged; regression baseline |
| Gateworks GW16170 | USB device | MM8108-M20 | Upstream-supported on Pi4 / Venice (`firmware/README.md` HaLow table) [V that upstream claims it] | Same driver [A] | BCF `bcf_mm8108_m20_us.bin` has **no licence file** in `packages` [V]. Power draw (see below). |


## Interfaces by platform

| Interface | RPi / CM4 | Generic PC | Driver support |
|---|---|---|---|
| USB (MM8108 `325b:8100`) | ✅ upstream | ✅ expected [A] | Yes [V] |
| SDIO (MM6108) | ✅ upstream | ❌ no host slot | Yes |
| SPI (MM6108 HAT) | ✅ upstream | ❌ | Yes |
| PCIe / M.2 HaLow | — | ❌ | **No driver front-end** [V] |

## Still to verify before Phase 2 claims

- [ ] USB power budget for the GW16170 (Gateworks datasheet plus a measurement).
- [ ] Whether the GW16170 enumerates as `325b/8100/200`. This is what the hotplug script expects (`morse-usb-device.hotplug:59-60`) [V that the script expects it].
- [ ] OTP board type on the GW16170 maps to `bcf_boardtype_0808.bin`. That is the symlink `mm8108-firmware/Makefile` creates [V that the symlink is created].
