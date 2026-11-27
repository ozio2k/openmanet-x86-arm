# Installing OpenMANET Universal

> **Before you start:** read [`SECURITY.md`](../SECURITY.md#before-you-connect-a-node-to-a-network). A fresh node runs a DHCP server on its Ethernet port and has no root password. **Do not plug it into your home or office network until you have changed that.**

> **Experimental alpha.** Download the images from the [Releases page](https://github.com/ozio2k/firmware/releases); their names start with `openmanet-universal-1.8.1-omu.1-…`. Or build one yourself with [`building.md`](building.md); the files are then in `images/build/<board>/` and their names start with `openmanet-universal-24.10-1.8.1-…`. The steps below apply to both. No sustained HaLow radio link has been shown on generic hardware yet.

## 1. Pick the image

| Your computer | Image file |
|---|---|
| Legacy BIOS, or unsure (for example older thin clients) | `…-generic-x86-64-squashfs-combined.img.gz` |
| UEFI (Secure Boot off) | `…-generic-x86-64-squashfs-combined-efi.img.gz` (also boots on legacy BIOS) |
| ARMv8 with UEFI firmware | `…-generic-armv8-squashfs-combined-efi.img.gz` |

## 2. Check the image

**Your own build:** check it against the build's own checksum list:

```sh
cd images/build/generic-x86-64 && sha256sum -c --ignore-missing sha256sums
```

**A published release:** download the image and `SHA256SUMS` into one folder.

If the release also has `SHA256SUMS.sig`, download it too and, with this repository checked out (OpenSSH 8.1 or later), run:

```sh
tools/verify-release.sh <folder>
```

It checks that the maintainers' release key signed `SHA256SUMS` (the key is in [`keys/`](../keys/README.md); take it from this repository, not from the release page), and then that your files match it. Both checks must pass. Don't continue if either fails.

If the release has no `SHA256SUMS.sig` (1.8.1-omu.1 is unsigned: no permanent release key exists yet), check the checksums only:

```sh
sha256sum -c --ignore-missing SHA256SUMS
```

This catches a damaged download, but not files deliberately replaced together with `SHA256SUMS`. Compare `SHA256SUMS` with the hashes in this repository's `evidence/` (for example `evidence/reproducibility-x86-64.txt`), which are kept in git history separately from the release.

## 3. Write it to a USB stick

The stick is completely erased. Any stick of 2 GB or more works.

**balenaEtcher (any OS):**
1. Choose **Flash from file** and select the `.img.gz` file. Don't unzip it.
2. **Select target** and choose the USB stick. Check its size and name.
3. Click **Flash**. Etcher verifies the write.

Etcher may warn that the image "does not have a partition table" or may not be bootable. Both are normal for OpenWrt images. If your OS then offers to repair or format the stick, decline.

**Linux command line:** find the stick's device name with `lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN`. Then, replacing `/dev/sdX` with that name:
```sh
zcat image.img.gz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress
```
Writing to the wrong device destroys its data. `tools/hw/flash-stick.sh` in this repository refuses any device that isn't removable, isn't the serial number you give it, or is mounted, and it verifies the write.

## 4. First boot

1. Connect the HaLow radio through a **powered USB hub**, and put the stick in a USB port.
2. **Power the computer fully off first, by switching it off at the wall or pulling the power cable.** A radio that another OS has initialised won't respond to OpenMANET until it loses power.
3. Boot from the stick: use the boot menu key (**F12** on Dell machines), or set USB first in the firmware setup.
4. Wait for the console prompt (`root@…:~#`), then:
   ```sh
   passwd                                                        # set a root password
   uci set dhcp.lan.ignore=1; uci commit dhcp; /etc/init.d/dnsmasq restart   # only if you will join an existing LAN
   ```
5. **Install the radio's board file** (Gateworks GW16170). Images don't include it, because Gateworks publishes it without redistribution terms. `omu-bcf` fetches it from Gateworks and checks its SHA-256:
   ```sh
   omu-bcf install --download   # needs internet access on the node
   ```
   If the node has no internet access, download the file on another computer and copy it over:
   ```sh
   # on your computer:
   curl -LO https://raw.githubusercontent.com/Gateworks/gw-openwrt-packages/d1d23cd0059fbee84e8d5087b47d93213d8be587/gateworks/morse-micro/mm8108-firmware/files/bcf_mm8108_m20_us.bin
   scp -O bcf_mm8108_m20_us.bin root@<node-ip>:/tmp/
   # on the node:
   omu-bcf install /tmp/bcf_mm8108_m20_us.bin
   ```
   Then **power-cycle the radio**: unplug it, or switch the computer off at the wall, and start it again. `omu-bcf status` shows whether the file is installed. The file is kept across `sysupgrade`.
6. Check the radio:
   ```sh
   omu-halow-diag      # writes /tmp/omu-halow-diag-*.txt; read its "summary" section
   iw dev              # a wlh0 / mesh interface means the radio is up
   ```
7. Open the web UI at `http://10.41.254.1:8080` from a computer on the same cable or switch, and run the setup wizard. Use the address the node got from your DHCP server instead if you turned its DHCP server off. After setup, the node may reboot once while it reserves its mesh address.

## 5. Optional: install to the internal drive

Running from the internal drive is faster, and keeps the system disk off the USB bus. **This erases the internal drive completely, including any existing operating system.** Back it up first if you might want it back.

1. Boot OpenMANET from the USB stick as above.
2. Identify the internal drive. It is the disk that is **not** removable and **not** the stick you booted from:
   ```sh
   for d in /sys/block/sd* /sys/block/mmcblk* /sys/block/nvme*; do [ -e "$d" ] && echo "$(basename $d) $(( $(cat $d/size)/2048 ))MiB removable=$(cat $d/removable) $(cat $d/device/model 2>/dev/null)"; done
   grep -E '^/dev/(sd|mmc|nvme)' /proc/mounts     # the boot stick's partitions are mounted; the target must not be
   ```
3. Copy the image over the network from another computer. Replace `sdX` with the internal drive; this needs SSH access (set a root password and an SSH key first):
   ```sh
   zcat image.img.gz | ssh root@<node> 'dd of=/dev/sdX bs=1M conv=fsync && sync'
   ```
4. Verify by reading back exactly the image's length and comparing checksums:
   ```sh
   zcat image.img.gz | wc -c                       # N bytes
   zcat image.img.gz | sha256sum
   ssh root@<node> 'head -c N /dev/sdX | sha256sum'
   ```
   The two checksums must be identical.
5. Power off, **remove the USB stick**, and boot. The stick and the internal drive now carry identical partition IDs, so leaving both connected can make the system mount the wrong root filesystem.
6. The internal install is a fresh system: set the root password and the DHCP setting again.

## Updating

The in-app firmware update looks only at upstream OpenMANET releases and finds nothing for generic boards. To update, copy the new `combined` image to the node and run `sysupgrade -v /tmp/<image>.img.gz`. By default this keeps your settings. Or reflash the stick.
