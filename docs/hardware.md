# Supported hardware

Support levels:
- **Verified:** tested on that exact hardware, with evidence in `evidence/`.
- **Expected:** should work because the same drivers and image are used, but not tested.
- **Unsupported:** known not to work, or not built.

## Computers

| Hardware | Image | Level | Notes |
|---|---|---|---|
| QEMU/KVM x86-64 (q35, OVMF or SeaBIOS) | `generic-x86-64` | **Verified:** boot, services, 3-node mesh (wired), SAE mesh on simulated radios | No HaLow radio; uses virtio |
| QEMU ARMv8 (`virt`, UEFI) | `generic-armv8` | **Verified:** boot, board ID, modules, openmanetd | No HaLow radio |
| Other x86-64 PCs (64-bit CPU, ≥ 1 GB RAM, ≥ 2 GB storage, USB 2.0 or newer) | `generic-x86-64` | **Expected** | Turn off UEFI Secure Boot (unsupported). Ethernet drivers included: Intel e1000/e1000e/igb/igc, Realtek r8169, virtio. Graphics: i915, amdgpu. |
| ARMv8 boards with UEFI firmware (SystemReady / "armsr" class) | `generic-armv8` | **Expected** | Needs UEFI boot and a USB host port. Device-tree-only boards are not covered. |
| Raspberry Pi, Gateworks Venice, HaLowLink 2, Heltec HD01 v2, Raven | Upstream OpenMANET images | Use **upstream** images | This project does not change those boards |

## HaLow radios

| Radio | Interface | Level | Notes |
|---|---|---|---|
| **Gateworks GW16170** (Morse Micro MM8108), via a USB adapter | USB, ID `325b:8100` | **Target radio**; physical results not yet published | Images don't include its board file: install it once with `omu-bcf install --download` ([install, step 5](install.md#4-first-boot)). **Use a powered USB hub**: at up to 27 dBm the radio can draw more than a 500 mA port supplies. If another OS initialised it, power-cycle it first ([troubleshooting](troubleshooting.md#probe-failed-with-error--110)). |
| Other MM8108 USB modules | USB | **Expected**, if they enumerate as `325b:8100` and use a board file shipped in the image | Board files with unknown licences (NetPrisma, Quectel) are not shipped |
| Seeed Wio-WM6108 / WM1302 HAT (MM6108) | SPI or SDIO | **Unsupported** on PCs | Needs an SPI or SDIO bus with GPIO lines, which PCs don't expose; the MM6108 driver is not built into the generic images. Use upstream's Raspberry Pi MM6108 images. |
| PCIe or M.2 HaLow cards | PCIe | **Unsupported** | The Morse driver has no PCIe front end. M.2/mini-PCIe cards work only if the card wires the chip to the slot's USB pins and you use a USB adapter. |

## Limits that apply everywhere

- **Secure Boot:** unsupported. The OpenWrt GRUB and kernel are not signed.
- **Regulatory domain:** images are built and tested for **US** only. Operating in another country needs the matching country setting and board file, and you are responsible for local rules.
- **Clock:** there is no network time until a node has internet access. A fresh image starts at its build date.
