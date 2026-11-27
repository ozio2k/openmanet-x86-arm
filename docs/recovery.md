# Recovery

OpenMANET Universal keeps its system on a read-only SquashFS partition and your settings in a separate overlay. Most problems can be fixed without reflashing.

## Lost the root password, or settings broke networking: failsafe mode

1. Connect a keyboard and monitor (or a serial console).
2. Reboot. When the console shows **"Press the [f] key and hit [enter] to enter failsafe mode"**, press `f` then Enter.
3. You get a root shell with your settings **not** applied. Failsafe networking uses OpenMANET's preinit address, `10.41.254.1`, on the Ethernet port (not OpenWrt's usual `192.168.1.1`).
4. Either mount the overlay and fix the setting:
   ```sh
   mount_root
   passwd            # or edit /etc/config/... with vi
   reboot
   ```
   or erase all settings (see below).

## Factory reset (erase all settings)

From a normal or failsafe shell:
```sh
firstboot -y && reboot
```
This wipes the overlay: passwords, mesh keys, network configuration and installed packages. The system partition is untouched.

## Reflash the USB stick

Write the image again as in [install.md](install.md#3-write-it-to-a-usb-stick). If SquashFS errors persist on a freshly written and verified stick, the stick or its USB port is failing; see [troubleshooting](troubleshooting.md#squashfs-errors-unable-to-read-).

## Reflash or restore an internal drive

The system can't overwrite its own running disk, so boot something else:
- **Recommended:** a standard Linux live USB (any distribution). From it, write the image with `dd` as in [install.md](install.md#5-optional-install-to-the-internal-drive). If you made a backup, restore it with `dd` the same way.
- **An OpenMANET Universal stick of the same version** has the same partition IDs as the internal drive. The system may then mount the internal drive's root instead of the stick's. Avoid it, or disconnect the internal drive if possible.

## The radio is "stuck" (`-110`, no interface)

Power the computer off at the wall, or unplug the radio, for 10 seconds, then boot again. See [troubleshooting](troubleshooting.md#probe-failed-with-error--110).
