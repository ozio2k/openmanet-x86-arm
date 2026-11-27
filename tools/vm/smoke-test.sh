#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Boot an x86-64 or ARMv8 image in QEMU (UEFI, no host networking) and check
# the basics. The board is taken from the image name (armv8 -> generic-armv8).
# ARMv8 runs under TCG emulation on x86 hosts, so its timeouts are longer.
# Usage: tools/vm/smoke-test.sh <combined-efi.img.gz> [evidence-file]
# Exit 0 only if every check passes. Uses VM slot 9 so it never collides with
# the mesh-test VMs (1-3).
set -euo pipefail
IMG_GZ="${1:?usage: $0 <combined-efi.img.gz> [evidence-file]}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
EVID="${2:-$ROOT/evidence/t-vm-smoke.txt}"
RUN="$ROOT/vm-run"; N=9; S="$ROOT/tools/vm/serial.py"
case "$(basename "$IMG_GZ")" in
  *armv8*|*armsr*) BOARD=omu,generic-armv8; export OMU_VM_ARCH=aarch64; SLOW=4 ;;
  *)               BOARD=omu,generic-x86-64; export OMU_VM_ARCH=x86_64;  SLOW=1 ;;
esac
[ "$OMU_VM_ARCH" = x86_64 ] && [ ! -w /dev/kvm ] && SLOW=3
mkdir -p "$RUN"; rm -f "$RUN/vm$N.img" "$RUN/vm$N-vars.fd"
gzip -dc "$IMG_GZ" > "$RUN/smoke-src.img" 2>/dev/null || true
"$ROOT/tools/vm/run-vm.sh" $N "$RUN/smoke-src.img" > "$RUN/vm$N.qemu.log" 2>&1 &
QPID=$!
trap 'kill $QPID 2>/dev/null || true; wait $QPID 2>/dev/null || true; rm -f "$RUN/smoke-src.img" "$RUN/vm$N.img" "$RUN/vm$N-vars.fd"' EXIT
for _ in $(seq 50); do [ -S "$RUN/vm$N.sock" ] && break; sleep 0.2; done

FAIL=0
check() { # <description> <shell command run in the VM> [timeout seconds]
  if out=$(python3 "$S" "$RUN/vm$N.sock" run "$2" "$(( ${3:-60} * SLOW ))" 2>&1); then echo "PASS  $1"; else echo "FAIL  $1"; FAIL=1; fi
  printf '%s\n' "$out" | sed 's/^/      /'
}
{
  echo "== $(date -u +%FT%TZ) smoke test of $(basename "$IMG_GZ") sha256 $(sha256sum < "$IMG_GZ" | cut -c1-64)"
  if python3 "$S" "$RUN/vm$N.sock" wait-boot $(( 300 * SLOW )) | grep -q BOOTED; then echo "PASS  boots to a root shell"; else echo "FAIL  boot"; exit 1; fi
  sleep $(( 45 * SLOW ))   # let procd start late services
  check "release identifies as OpenMANET Universal (not an upstream release)" ". /etc/openwrt_release; echo \$DISTRIB_DESCRIPTION; echo \$DISTRIB_DESCRIPTION | grep -q '^OpenMANET Universal 24.10 1.8.1'"
  check "board id is $BOARD" "jsonfilter -i /etc/board.json -e @.model.id | grep -x $BOARD"
  check "openmanetd is running (starts ~90 s after boot)" "for i in \$(seq $(( 24 * SLOW ))); do pidof openmanetd && exit 0; sleep 5; done; exit 1" 150
  check "HaLow and mesh modules load" "lsmod | grep -E '^(morse|dot11ah|batman_adv) ' | awk '{print \$1}' | sort | tr '\\n' ' ' | grep -q 'batman_adv dot11ah morse'"
  check "Morse chip-reset guard enabled" "/etc/init.d/omu-morse-fix enabled"
  check "omu-halow-diag runs read-only" "omu-halow-diag >/dev/null 2>&1; ls /tmp/omu-halow-diag-*.txt"
  check "Morse licence texts installed" "ls /usr/share/licenses/mm8108-firmware/LICENSE /usr/share/licenses/morse-board-config/LICENSE.morsemicro"
  check "no BCFs with unknown licence" "! ls /lib/firmware/morse/bcf_wcx040_fc.bin /lib/firmware/morse/bcf_fgh100*.bin 2>/dev/null"
  check "GW16170 board file not shipped; omu-bcf reports it missing" "! omu-bcf status; [ ! -f /lib/firmware/morse/bcf_mm8108_m20_us.bin ] && [ -L /lib/firmware/morse/bcf_boardtype_0808.bin ]"
  # Without a radio there is no bat0, so openmanetd's mesh workers stop at
  # batctl before calling alfred; record exchange is tested by mesh-test.sh.
  check "openmanetd starts its alfred client (records: see tools/vm/mesh-test.sh)" "logread | grep -m1 'Alfred Client Started'"
  check "openmanetd reads alfred without client errors" "logread | grep -E 'alfred: (connect|send|read|unexpected|push_data|truncated|data block)|alfred daemon reported an error' | tail -3; ! logread | grep -qE 'alfred: (connect|send|read|unexpected|push_data|truncated|data block)|alfred daemon reported an error'"
  check "gpsd is not pointed at the serial console" "d=\$(uci -q get gpsd.core.device); echo \$d; ! grep -qw \"\${d#/dev/}\" /sys/class/tty/console/active"
  check "validation type recorded: virtual machine ($OMU_VM_ARCH, QEMU), not physical hardware" "uname -m"
  [ "$FAIL" = 0 ] && echo "RESULT: smoke test PASSED" || echo "RESULT: smoke test FAILED"
} 2>&1 | tee "$EVID"
grep -q "RESULT: smoke test PASSED" "$EVID"
