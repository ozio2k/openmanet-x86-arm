# Troubleshooting

Start with the built-in diagnostic. It changes nothing, and writes a report to `/tmp` (RAM):
```sh
omu-halow-diag
less /tmp/omu-halow-diag-*.txt
```
It reports:
- the radio's USB port, speed and power request;
- which driver claimed it;
- its USB controller;
- **whether the radio shares a USB controller with the boot disk**;
- the firmware files;
- the wireless interfaces;
- the relevant kernel log lines.

Include the report when you ask for help, after removing any MAC addresses you don't want to share.

## Probe failed with error -110

```
morse_usb_cmd: timed out waiting for urb
morse_usb_reg32_read failed -110
probe failed with error -110
OMU: chip did not answer USB commands (-ETIMEDOUT) ...
```
**Cause:** the radio is not in its power-on state. The Morse 2.0.0 USB driver never resets the chip; it expects the boot ROM. If another operating system's driver loaded firmware into the radio (Linux 7.3+ has an in-tree `mm81x` driver that does), the chip keeps running that firmware through a warm reboot, because many PCs keep USB powered.

**Fix:** power the computer off at the wall, or unplug the radio, then boot **straight** into OpenMANET.

## Radio found, but no HaLow interface: board file missing

```
Direct firmware load for morse/bcf_boardtype_0808.bin failed with error -2
morse_usb ...: BCF morse/bcf_boardtype_0808.bin not found
```
or a login message saying "HaLow radio found, but its board file is not installed". Images don't ship the GW16170 board file (see [install, step 5](install.md#4-first-boot)). Run `omu-bcf status`, then `omu-bcf install --download` (or `omu-bcf install <file>`), and power-cycle the radio.

## The radio keeps disconnecting

```
usb 2-1: USB disconnect, device number 7
morse_usb ...: morse_usb_reg32_write failed -19
usb 2-1: new high-speed USB device number 8 using ehci-pci
```
The radio drops off the bus and comes back, reloads its firmware, and the access point or mesh restarts. The disconnect is the first event each time, so the radio is resetting or losing power; it is not a driver command failure.

**Most likely cause:** the USB port's current limit (usually 500 mA on USB 2.0). Signs that point to power rather than the driver: drops at random intervals, on more than one USB controller, at any TX power, with no over-current messages, while the same radio and cable are stable on another host. **Try a powered USB hub**, or power the radio's carrier board from a USB-C port (or a USB Y-cable that draws power from two ports). Tested result: on one PC the radio reconnected about every 2 minutes from a USB-A port, with or without USB power management, and not once from a USB-C port (`evidence/t-hw-pc1-usb-c-power.txt`). Please report your result in an issue, whether it fixes the problem or not.

## SquashFS errors: "Unable to read …"

```
SQUASHFS error: Unable to read directory block
SQUASHFS error: Unable to read metadata cache entry
```
SquashFS is read-only, so the filesystem is not "corrupted". The kernel failed to *read* the boot disk. Typical causes:
- the stick, or its USB controller, reset. A radio fault on the **same** controller can do this; `omu-halow-diag` prints a WARNING when they share one;
- the stick was moved or knocked;
- a worn-out stick.

**Fix:**
1. Put the radio and the stick on different USB controllers, for example a front port and a rear port. Rerun `omu-halow-diag` to confirm.
2. Reflash and verify the stick, or install to the internal drive.

## The node hands out addresses on my network / my devices lost internet

The image runs a DHCP server on its Ethernet port. Unplug the node, then reconnect the affected devices (turn Wi-Fi off and on, or replug the cable) so they get a lease from your real router again. On the node:
```sh
uci set dhcp.lan.ignore=1; uci commit dhcp; /etc/init.d/dnsmasq restart
```

## SSH says "Permission denied" with an empty password

That's intended: SSH refuses empty passwords. Set one at the console (`passwd`), or add a public key to `/etc/dropbear/authorized_keys` (mode 600).

## Can't reach the web UI

- The default address is `http://10.41.254.1:8080` (HTTPS on `:8081`, self-signed).
- Your computer needs an address in `10.41.0.0/16`: from the node's DHCP server, or set by hand (for example `10.41.254.2/16`).
- After setup, the node may reboot with a new mesh address. Try `http://<hostname>.local:8080`.

## No HaLow interface, but no errors

- `dmesg | grep -i morse` shows whether firmware loaded ("Loaded firmware from morse/mm8108b2-rl.bin").
- `iw reg get` should show country **US** (the only regulatory domain tested).
- The radio is disabled until configured. Run the setup wizard.

## The clock is wrong

The node has no battery-backed time source of its own until it reaches the internet (NTP). A fresh image starts at its build date. That is harmless for the mesh, but it makes log timestamps misleading.
