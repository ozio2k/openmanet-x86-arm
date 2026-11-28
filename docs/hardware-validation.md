# Hardware validation procedures

These procedures produce the **physical-hardware** evidence that virtual machines can't: whether the HaLow radio stays on USB, and whether two real radios form a mesh. Results go in `evidence/` and in the "Physical hardware" rows of the README.

Virtual-machine tests (QEMU, `mac80211_hwsim`) prove the software stack, but they never touch a real radio, USB bus or power supply. A VM result must never be reported as a hardware result. See [`TEST_PLAN.md`](TEST_PLAN.md) for which test is which.

## Before you start

**Safety and rules:**
- Attach the antenna before the radio is powered. Never transmit without an antenna.
- Use only the frequency band and power your country allows. In the US that is 902–928 MHz, and the image's default country is `US`.
- If a radio or adapter has misbehaved (resets, heat, smell), stop and check it before plugging it into further ports.
- Before connecting a node to a network you use, turn off its DHCP server (`uci set dhcp.lan.ignore=1; uci commit dhcp; /etc/init.d/dnsmasq restart`). Otherwise it hands out `10.41.x` addresses to other devices. See [`SECURITY.md`](../SECURITY.md) for the other defaults.

**Copying the scripts to a node.** OpenWrt's SSH server (dropbear) does not support SFTP, so use legacy SCP mode:

```sh
scp -O tools/hw/omu-usb-stability.sh tools/hw/omu-mesh-check.sh root@<node-ip>:/tmp/
```

Both scripts are read-only: they watch and report but change no settings. Their output is plain text suitable for `evidence/`, and the mesh script masks MAC addresses.

**Recording.** For each run, note the host, USB port, hub or cable, TX power, antenna and image (the SHA-256 from the release, or `omu-build.stamp`). Save outputs as `evidence/t-hw-<host>-<test>-<detail>.txt`. Remove MAC addresses, serial numbers, hostnames and SSID suffixes before committing, and use a generic host label (for example `pc1`) rather than a model or owner name.

## One-command kit (single radio, no network needed)

`tools/hw/prep-hw-test.sh` prepares two USB sticks on a Linux computer: stick A gets the signed release image plus a launcher, and stick B (FAT32, label `OMUTEST`) gets the test scripts, the GW16170 board file and a checklist. On the node, `sh /boot/omu-test` installs the board file on the first run (then power-cycle), and on the second run records diagnostics and three USB stability watches: idle; idle with USB power management off; and with `tools/hw/omu-load.lua` sending broadcast traffic. Everything is written to stick B as it goes. Reconnects are counted from the radio's USB device number, so brief drops are not missed.

Limitation: when the radio is in upstream's default access-point mode with no stations, broadcast traffic does not leave the radio (check the multicast TX queue in `load-info.txt`), so the load watch is not a transmit test in that mode.

## HW-USB-1: powered USB hub test

**Question:** does the GW16170 stay on the USB bus for 30 minutes, and do any USB drops (test T-HW-5) go away when the radio has its own power supply?

**Hardware:**
- An x86-64 PC running OpenMANET x86-ARM, from its internal drive or a USB stick.
- A GW16170 with its USB adapter and cable.
- A **powered** USB 2.0 hub with its own mains adapter rated at least 2 A. Prefer a hub that does not back-feed power into the host port; reputable hubs say so, and cheap ones often do back-feed.
- An antenna on the radio.

**Steps:**
1. Power everything off. Unplug the PC from the wall for 30 s, so the radio starts cold (warm-chip `-110` faults are covered by T-HW-1).
2. Connect the hub's mains adapter. Connect the hub to a PC USB port, and the GW16170 to the hub.
3. Power the PC on and log in (console or SSH).
4. Confirm the radio is behind the hub: `lsusb -t` should show the Morse device (`325b:8100`) under a hub entry.
5. Copy the scripts (see above) and run the 30-minute watch at the default TX power:
   ```sh
   sh /tmp/omu-usb-stability.sh 30 > /tmp/hw-usb-1-hub-default.txt 2>&1; echo rc=$?
   ```
6. Repeat at 10 dBm. This runtime-only setting is undone by a reboot. Find the interface with `iw dev`, for example `wlh0`:
   ```sh
   iw dev wlh0 set txpower fixed 1000
   sh /tmp/omu-usb-stability.sh 30 > /tmp/hw-usb-1-hub-10dbm.txt 2>&1; echo rc=$?
   ```
7. Copy both result files off the node (`scp -O root@<node-ip>:/tmp/hw-usb-1-*.txt evidence/`) and rename them `t-hw-<host>-usb-stability-hub-<power>.txt`.

**Pass:** `RESULT: PASS` in both runs: no USB drop and no interface loss in 30 minutes.

**Interpreting the result:**

| Result | Meaning | Next step |
|---|---|---|
| Pass with the hub (it failed without one) | The PC's port can't supply the radio's current | Document "powered hub or Y-cable required" in `docs/hardware.md`. Then run HW-MESH. |
| Fails with the hub, same pattern | Probably not port power | Try another cable (one change at a time). Then try the radio on another known-good host. Capture `dmesg` around a drop. |
| Fails differently (for example over-current messages) | Hub or cable problem | Try a different hub. |

## HW-MESH: two-node HaLow mesh

**Question:** does an OpenMANET x86-ARM node form a working HaLow mesh with a stock upstream OpenMANET node? This covers T-INT-1 (802.11s link), T-INT-2 (batman-adv), T-INT-3 (alfred data) and T-HW-5 (stability under load).

**Hardware:**
- **Node A:** an x86-64 PC with OpenMANET x86-ARM and the GW16170, run only after HW-USB-1 passes.
- **Node B:** a node running **upstream** OpenMANET 1.8.1 (for example a Raspberry Pi with a HaLow HAT).
- Antennas on both. Place the nodes 2–5 m apart for the first run.

**Configure the mesh:**
1. On both nodes, set the same region (US), mesh ID, mesh password (SAE) and channel. Use upstream's setup page in the web UI and write the values down. They are not secret test values, but don't reuse a password you use elsewhere.
2. Upstream's mesh bootstrap deletes the `lan` interface and reboots (finding S13). Expect that, and keep console access to node A.
3. Note each node's mesh IP address, shown in the web UI or by `ip -4 addr show bat0`.

**Run the checks:**
1. Basic mesh, on node A (and on node B if it has the script):
   ```sh
   sh /tmp/omu-mesh-check.sh <node-B-mesh-IP> 100 > /tmp/hw-mesh-basic.txt 2>&1; echo rc=$?
   ```
   Pass: the interface is in mesh-point mode, at least one 802.11s peer link is `ESTAB`, batman-adv sees a neighbour, and ping loss is under 5 %.
2. OpenMANET data (T-INT-3): in **both** web UIs, check that the other node appears with its position or gateway data. Take screenshots, with no personal data in them.
3. Stability under load, 30 minutes (T-HW-5): run the USB watch and an iperf load together.
   - On node B: `iperf -s`
   - On node A, in two SSH sessions:
     ```sh
     sh /tmp/omu-usb-stability.sh 30 > /tmp/hw-mesh-usb.txt 2>&1
     sh /tmp/omu-mesh-check.sh <node-B-mesh-IP> 100 1800 > /tmp/hw-mesh-load.txt 2>&1
     ```
   Pass: both report `RESULT: PASS`. The iperf throughput is recorded as information; there is no fixed threshold yet.
4. Optional range step: repeat check 1 at greater distances. Record the distance, signal (in the mesh-check output) and loss.

**Save** the outputs as `evidence/t-hw-mesh-<check>.txt`. Then update the README rows "GW16170 USB link stays up" and "Real HaLow mesh link, interoperability with upstream OpenMANET nodes". Only the tests that passed count.

## What these tests do not cover

- PCs, hubs, radios or ARMv8 hardware other than the ones tested. Each new combination needs its own HW-USB-1 run before it is listed in [`hardware.md`](hardware.md).
- Long-term soak (days), temperature, or battery operation.
- Interoperability with OpenMANET releases other than 1.8.1.
- PTT audio quality. VM tests covered the multicast transport only.
