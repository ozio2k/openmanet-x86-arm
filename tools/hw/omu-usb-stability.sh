#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# HW-USB-1: does the HaLow radio stay on the USB bus? Runs ON the OpenMANET
# node (BusyBox ash). Read-only: it changes no settings, it only watches.
#
# Every 5 seconds it checks that the Morse USB device (vendor 325b) is present
# and that a Morse network interface exists, and counts every time either one
# disappears. At the end it prints the kernel log lines about USB and the radio.
#
# Usage (copy to the node first, see docs/hardware-validation.md):
#   sh /tmp/omu-usb-stability.sh [minutes, default 30] > /tmp/usb-stability.txt 2>&1
# Exit 0 = PASS (no drop during the whole run), 1 = FAIL.
DUR=${1:-30}
case "$DUR" in ''|*[!0-9]*) echo "minutes must be a whole number" >&2; exit 2 ;; esac

# The radio's sysfs device directory (e.g. 3-3, or 3-3.1 behind a hub).
radio_dev() {
  for v in /sys/bus/usb/devices/*/idVendor; do
    [ -f "$v" ] && [ "$(cat "$v")" = 325b ] && { dirname "$v"; return 0; }
  done
  return 1
}
usb_present() { radio_dev >/dev/null; }
# bus:devnum changes every time the radio re-enumerates, however briefly it
# was gone, so this catches disconnects shorter than the 5 s sample period.
radio_id() { d=$(radio_dev) && echo "$(cat "$d/busnum"):$(cat "$d/devnum")"; }
morse_ifaces() {
  for n in /sys/class/net/*; do
    d=$(readlink "$n/device/driver" 2>/dev/null) || continue
    case "$d" in *morse*) basename "$n" ;; esac
  done
}

echo "== HW-USB-1 radio USB stability, $DUR minutes"
echo "date (UTC): $(date -u '+%Y-%m-%dT%H:%M:%SZ')   uptime: $(cut -d' ' -f1 /proc/uptime) s"
echo "kernel: $(uname -r)   board: $(cat /tmp/sysinfo/board_name 2>/dev/null)"
. /etc/openwrt_release 2>/dev/null; echo "release: $DISTRIB_DESCRIPTION"
echo "--- USB devices"; lsusb 2>/dev/null
echo "--- USB tree (shows whether the radio is behind a hub)"; lsusb -t 2>/dev/null
rd=$(radio_dev) && case "$(basename "$rd")" in
  *.*) echo "radio behind a hub: yes ($(basename "$rd"))" ;;
  *)   echo "radio behind a hub: NO - plugged straight into a computer port ($(basename "$rd"))" ;;
esac
echo "--- Morse interfaces at start"
for i in $(morse_ifaces); do iw dev "$i" info 2>/dev/null | grep -E 'Interface|type|channel|txpower'; done

start_log=$(dmesg | wc -l)
end=$(( $(date +%s) + DUR * 60 ))
drops=0; ifdrops=0; reenum=0; was_usb=1; was_if=1; samples=0
last_id=$(radio_id)
usb_present || { was_usb=0; echo "WARNING: radio not on USB at start"; }
[ -n "$(morse_ifaces)" ] || { was_if=0; echo "WARNING: no Morse interface at start"; }
echo "--- events"
while [ "$(date +%s)" -lt "$end" ]; do
  samples=$((samples + 1))
  if usb_present; then now_usb=1; else now_usb=0; fi
  if [ -n "$(morse_ifaces)" ]; then now_if=1; else now_if=0; fi
  [ "$was_usb" = 1 ] && [ "$now_usb" = 0 ] && { drops=$((drops + 1)); echo "$(date -u +%T) radio left the USB bus (drop $drops)"; }
  [ "$was_usb" = 0 ] && [ "$now_usb" = 1 ] && echo "$(date -u +%T) radio back on the USB bus"
  [ "$was_if" = 1 ] && [ "$now_if" = 0 ] && { ifdrops=$((ifdrops + 1)); echo "$(date -u +%T) Morse interface gone (loss $ifdrops)"; }
  [ "$was_if" = 0 ] && [ "$now_if" = 1 ] && echo "$(date -u +%T) Morse interface back"
  now_id=$(radio_id)
  if [ -n "$now_id" ] && [ -n "$last_id" ] && [ "$now_id" != "$last_id" ]; then
    reenum=$((reenum + 1)); echo "$(date -u +%T) radio re-enumerated on USB ($last_id -> $now_id, reconnect $reenum)"
  fi
  [ -n "$now_id" ] && last_id=$now_id
  was_usb=$now_usb; was_if=$now_if
  sleep 5
done

echo "--- kernel log during the run (usb, morse, power)"
dmesg | tail -n +"$((start_log + 1))" | grep -iE 'usb|morse|over-current|power|reset' | tail -100
echo "--- summary"
echo "samples: $samples (every 5 s)   USB reconnects: $reenum   USB gone at a sample: $drops   interface losses: $ifdrops"
if [ "$reenum" = 0 ] && [ "$drops" = 0 ] && [ "$ifdrops" = 0 ] && [ "$was_usb" = 1 ] && [ "$was_if" = 1 ]; then
  echo "RESULT: PASS (radio stayed on USB for $DUR minutes)"; exit 0
fi
echo "RESULT: FAIL"; exit 1
