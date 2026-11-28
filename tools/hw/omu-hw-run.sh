#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# One-command hardware test for an OpenMANET x86-ARM node with a USB HaLow
# radio. Runs ON the node (BusyBox ash) from a FAT32 "results stick" labelled
# OMUTEST, and writes everything to that stick as it goes, so the results
# survive a crash, a power cut or the node being switched off.
#
# Prepare the stick on another Linux computer with tools/hw/prep-hw-test.sh.
# On the node (console login is root, no password on a fresh image):
#   sh /boot/omu-test        (launcher on the boot stick; finds this stick)
#
# Run 1 (fresh node): installs the GW16170 board file from the stick, then
#   asks you to power off, unplug the computer from the wall for 30 s, boot
#   again, and run the same command.
# Run 2: radio diagnostics, then three 20-minute USB stability watches:
#   1. idle, as booted; 2. idle with USB power management (autosuspend, USB 2
#   LPM) turned off for the radio; 3. transmit load with it off (the radio
#   sends continuous broadcast traffic; no second radio is needed).
#   About 11 minutes. Prints PASS or FAIL and the reconnect count per watch.
#
# Changes: installs the board file (run 1). On a node whose HaLow radio has
# not been set up yet (no setup wizard run), it enables the radio for the
# test as a lone 802.11s mesh point (US, upstream's default channel, mesh ID
# omu-hwtest, throwaway SAE key) with upstream's default "MorseMicro" access
# point left off, and restores /etc/config/wireless when it finishes. The load
# traffic is UDP broadcast (omu-load.lua) on the HaLow interface; it stops at the end.
D=$(cd "$(dirname "$0")" && pwd)
MIN=${OMU_HW_MINUTES:-3}   # minutes per watch (3 watches, about 11 minutes in all)
STAMP=$(date '+%Y%m%d-%H%M%S')
R="$D/results/run-$STAMP-$$"
mkdir -p "$R" || { echo "Cannot write to $D (is the results stick mounted read-write?)"; exit 1; }
S="$R/SUMMARY.txt"

say() { echo "$*"; echo "$*" >> "$S"; sync; }
# Flush the stick every 20 s so a power cut loses at most a few seconds.
( while sleep 20; do sync; done ) & SYNCER=$!
trap 'kill $SYNCER 2>/dev/null; sync' EXIT

morse_iface() {
  for n in /sys/class/net/*; do
    d=$(readlink "$n/device/driver" 2>/dev/null) || continue
    case "$d" in *morse*) basename "$n"; return 0 ;; esac
  done
  return 1
}

say "== OpenMANET x86-ARM hardware test, run $STAMP"
. /etc/openwrt_release 2>/dev/null
say "release: $DISTRIB_DESCRIPTION   kernel: $(uname -r)   uptime: $(cut -d' ' -f1 /proc/uptime) s"

# --- run 1: board file
if ! omu-bcf status >/dev/null 2>&1; then
  say "Board file not installed. Installing it from the stick..."
  if omu-bcf install "$D/bcf_mm8108_m20_us.bin" >> "$S" 2>&1; then
    say ""
    say "STEP 1 DONE. Now:"
    say "  1. type: poweroff"
    say "  2. when the screen goes dark, unplug the computer from the wall for 30 seconds"
    say "  3. plug it back in, boot from the OpenMANET stick again, press Enter, and run:"
    say "       sh /boot/omu-test"
    exit 0
  fi
  say "FAILED to install the board file (see above). Stopping."
  exit 1
fi
say "board file: $(omu-bcf status)"

# --- run 2: diagnostics
say "Collecting radio diagnostics..."
{
  echo "== lsusb"; lsusb
  echo; echo "== lsusb -t (is the radio behind the hub?)"; lsusb -t
  echo; echo "== network interfaces"; iw dev
  echo; echo "== kernel log: usb, morse, firmware"; dmesg | grep -iE 'usb|morse|mm81|firmware|-110|over-current'
} > "$R/radio-info.txt" 2>&1
omu-halow-diag > "$R/omu-halow-diag-console.txt" 2>&1
cp /tmp/omu-halow-diag-*.txt "$R/" 2>/dev/null
dmesg > "$R/dmesg-start.txt"; logread > "$R/logread-start.txt" 2>/dev/null
sync

if lsusb | grep -qi '325b:'; then say "radio on USB: yes"; else say "radio on USB: NO (325b device missing)"; fi
for v in /sys/bus/usb/devices/*/idVendor; do
  [ "$(cat "$v" 2>/dev/null)" = 325b ] || continue
  case "$(basename "$(dirname "$v")")" in
    *.*) say "radio behind a hub: yes" ;;
    *)   say "radio behind a hub: NO - it is plugged straight into a computer port. Use the powered hub." ;;
  esac
done
if dmesg | grep -q -- '-110'; then say "kernel log has -110 (USB timeout) errors: YES, see dmesg-start.txt"; else say "kernel log has -110 errors: no"; fi
IF=$(morse_iface)
RESTORE=""
if [ -z "$IF" ]; then
  # Fresh node: the radio exists in UCI but is disabled until upstream's setup
  # wizard runs. Bring it up as a lone mesh point just for this test.
  RADIO=$(uci -q show wireless | sed -n "s/^wireless\.\([^.]*\)\.type='morse'$/\1/p" | head -n1)
  if [ -n "$RADIO" ]; then
    cp /etc/config/wireless "$R/wireless.before"; RESTORE=1
    say "HaLow radio $RADIO is not set up; enabling it for the test (restored at the end)."
    for i in $(uci -q show wireless | sed -n "s/^wireless\.\([^.]*\)\.device='$RADIO'$/\1/p"); do
      uci set "wireless.$i.disabled=1"
    done
    uci batch <<EOB
set wireless.$RADIO.disabled=0
set wireless.$RADIO.country=US
set wireless.omu_hwtest=wifi-iface
set wireless.omu_hwtest.device=$RADIO
set wireless.omu_hwtest.mode=mesh
set wireless.omu_hwtest.mesh_id=omu-hwtest
set wireless.omu_hwtest.encryption=sae
set wireless.omu_hwtest.key=omu-hwtest-only
set wireless.omu_hwtest.mesh_fwding=0
EOB
    uci commit wireless
    wifi up "$RADIO" >> "$S" 2>&1
    n=0; while [ $n -lt 30 ] && [ -z "$(morse_iface)" ]; do sleep 2; n=$((n + 1)); done
    IF=$(morse_iface)
    uci show wireless > "$R/wireless.test.txt" 2>&1
  else
    say "No Morse radio in /etc/config/wireless (wifi config did not detect it)."
    uci show wireless > "$R/wireless.txt" 2>&1
  fi
fi
if [ -n "$IF" ]; then say "HaLow interface: $IF"; iw dev "$IF" info > "$R/iface-info.txt" 2>&1; else say "HaLow interface: NONE"; fi
logread > "$R/logread-after-setup.txt" 2>/dev/null; sync

# --- run 2: stability watches
# Watch 1: idle, as the node boots (baseline).
# Then USB power management off for the radio (no autosuspend, no USB 2 LPM).
# Watch 2: idle with power management off  -> did that change the drop rate?
# Watch 3: transmit load with power management off.
radio_sys() {
  for v in /sys/bus/usb/devices/*/idVendor; do
    [ "$(cat "$v" 2>/dev/null)" = 325b ] && { dirname "$v"; return 0; }
  done
  return 1
}
pm_state() {
  d=$(radio_sys) || { echo "radio not on USB"; return; }
  echo "device $(basename "$d"): control=$(cat "$d/power/control" 2>/dev/null) runtime_status=$(cat "$d/power/runtime_status" 2>/dev/null) usb2_hardware_lpm=$(cat "$d/power/usb2_hardware_lpm" 2>/dev/null || echo n/a) autosuspend_delay_ms=$(cat "$d/power/autosuspend_delay_ms" 2>/dev/null)"
  echo "usbcore: autosuspend=$(cat /sys/module/usbcore/parameters/autosuspend 2>/dev/null) quirks=$(cat /sys/module/usbcore/parameters/quirks 2>/dev/null)"
}
run_watch() { # <n> <label> <file>
  say "USB stability watch $1 of 3: $2, $MIN minutes (started $(date '+%H:%M'))."
  sh "$D/omu-usb-stability.sh" "$MIN" > "$R/$3" 2>&1; rc=$?
  say "watch $1: $(grep '^samples' "$R/$3")"
  say "watch $1: $(tail -n1 "$R/$3")"
  return $rc
}

say ""
say "USB power management at start: $(pm_state | tr '\n' ' ')"
say "Leave the computer alone for about $((MIN * 3 + 5)) minutes. Progress is saved in $R."
run_watch 1 "idle, power management as booted" usb-stability-1-idle.txt; rc1=$?

say ""
say "Turning USB power management off for the radio (runtime only, undone by a reboot)..."
echo -1 > /sys/module/usbcore/parameters/autosuspend 2>> "$S"
echo 325b:8100:k > /sys/module/usbcore/parameters/quirks 2>> "$S"   # k = USB_QUIRK_NO_LPM
d=$(radio_sys) && {
  echo on > "$d/power/control" 2>> "$S"
  [ -f "$d/power/usb2_hardware_lpm" ] && echo 0 > "$d/power/usb2_hardware_lpm" 2>> "$S"
  # Re-attach once so the no-LPM quirk applies from enumeration.
  echo 0 > "$d/authorized"; sleep 2; echo 1 > "$d/authorized"
}
n=0; while [ $n -lt 30 ] && [ -z "$(morse_iface)" ]; do sleep 2; n=$((n + 1)); done
sleep 10
say "USB power management now: $(pm_state | tr '\n' ' ')"
run_watch 2 "idle, power management OFF" usb-stability-2-idle-pm-off.txt; rc2=$?

# Watch 3: keep the radio transmitting. UDP broadcast datagrams go out over
# the air whether or not anything hears them. If the HaLow interface is a
# bridge port, send on the bridge (it floods broadcasts to every port).
say ""
d=$(radio_sys) && echo on > "$d/power/control" 2>/dev/null
IF=$(morse_iface)
txb() { cat "/sys/class/net/$IF/statistics/tx_bytes" 2>/dev/null || echo 0; }
LOADPID=""
if [ -n "$IF" ]; then
  ip link set "$IF" up 2>/dev/null
  OUTDEV=$IF; m=$(readlink "/sys/class/net/$IF/master" 2>/dev/null) && OUTDEV=$(basename "$m")
  { echo "== $IF before load (load sent on $OUTDEV)"; iw dev "$IF" info; ip -s link show "$IF"; } > "$R/load-info.txt" 2>&1
  TX0=$(txb)
  lua "$D/omu-load.lua" "$OUTDEV" $((MIN * 60 + 15)) > "$R/load-generator.txt" 2>&1 & LOADPID=$!
  # Add up what the radio sends. The counter restarts from 0 whenever the
  # radio re-enumerates (new network device), so sum the positive steps.
  ( last=$(txb); total=0
    while sleep 5; do
      IF=$(morse_iface); now=$(txb)
      if [ "$now" -ge "$last" ]; then total=$((total + now - last)); else total=$((total + now)); fi
      last=$now; echo "$total" > "$R/load-txbytes.txt"
    done ) & TXPID=$!
  sleep 10
  TX1=$(txb)
  if [ $((TX1 - TX0)) -gt 100000 ]; then
    say "load: radio is transmitting ($(( (TX1 - TX0) / 1024 )) KiB in 10 s on $IF, sent via $OUTDEV)."
  else
    say "load: WARNING - only $((TX1 - TX0)) bytes sent in 10 s on $IF; the load may not be reaching the radio."
  fi
else
  say "load: no HaLow interface, so no load can be generated; watch 3 runs idle."
fi
run_watch 3 "transmit load, power management OFF" usb-stability-3-load-pm-off.txt; rc3=$?
[ -n "$LOADPID" ] && kill "$LOADPID" "$TXPID" 2>/dev/null
if [ -n "$IF" ]; then
  say "load: $(( $(cat "$R/load-txbytes.txt" 2>/dev/null || echo 0) / 1048576 )) MiB transmitted by the radio during watch 3 ($(cat "$R/load-generator.txt" 2>/dev/null))."
  { echo; echo "== $IF after load"; iw dev "$IF" info; ip -s link show "$IF"; iw dev "$IF" survey dump; } >> "$R/load-info.txt" 2>&1
fi

dmesg > "$R/dmesg-end.txt"; logread > "$R/logread-end.txt" 2>/dev/null
if [ -n "$RESTORE" ]; then
  cp "$R/wireless.before" /etc/config/wireless && wifi >> "$S" 2>&1
  say "Restored the original wireless settings."
fi
say ""
r() { grep -o 'USB reconnects: [0-9]*' "$R/$1" | grep -o '[0-9]*$'; }
say "USB reconnects: watch 1 (idle, as booted) $(r usb-stability-1-idle.txt), watch 2 (idle, PM off) $(r usb-stability-2-idle-pm-off.txt), watch 3 (load, PM off) $(r usb-stability-3-load-pm-off.txt)"
if [ "$rc1" = 0 ] && [ "$rc2" = 0 ] && [ "$rc3" = 0 ]; then
  say "OVERALL: PASS - the radio stayed on USB in all three watches."
else
  say "OVERALL: FAIL - see the files in $R"
fi
say "Done. Type: poweroff   Then remove the OpenMANET stick and boot your normal system,"
say "leaving the results stick plugged in."
