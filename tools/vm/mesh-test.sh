#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# T-VM-2: boot three x86-64 VMs on a shared wired L2 segment (no host
# network), configure batman-adv over it (mesh-config.sh.tmpl), and check that
# every node pings the others over the mesh and that openmanetd's records
# (alfred data types 102 node and 103 mesh neighbours) reach every node.
# Type 100 (gateway) stays empty because no node is a gateway.
# Usage: tools/vm/mesh-test.sh <combined-efi.img.gz> [evidence-file]
set -euo pipefail
IMG_GZ="${1:?usage: $0 <combined-efi.img.gz> [evidence-file]}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
EVID="${2:-$ROOT/evidence/t-vm-2-mesh-alfred.txt}"
RUN="$ROOT/vm-run"; S="$ROOT/tools/vm/serial.py"; TMPL="$ROOT/tools/vm/mesh-config.sh.tmpl"
SLOW=1; [ -w /dev/kvm ] || SLOW=3
mkdir -p "$RUN"
gzip -dc "$IMG_GZ" > "$RUN/mesh-src.img" 2>/dev/null || true
PIDS=()
cleanup() {
  for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null || true; done
  wait 2>/dev/null || true
  for n in 1 2 3; do rm -f "$RUN/vm$n.img" "$RUN/vm$n-vars.fd"; done
  rm -f "$RUN/mesh-src.img"
}
trap cleanup EXIT
for n in 1 2 3; do
  rm -f "$RUN/vm$n.img" "$RUN/vm$n-vars.fd"
  "$ROOT/tools/vm/run-vm.sh" $n "$RUN/mesh-src.img" > "$RUN/vm$n.qemu.log" 2>&1 &
  PIDS+=($!)
done
run() { python3 "$S" "$RUN/vm$1.sock" run "$2" "$(( ${3:-60} * SLOW ))"; }
FAIL=0
{
  echo "== $(date -u +%FT%TZ) T-VM-2 mesh test of $(basename "$IMG_GZ") sha256 $(sha256sum < "$IMG_GZ" | cut -c1-64)"
  for n in 1 2 3; do
    for _ in $(seq 50); do [ -S "$RUN/vm$n.sock" ] && break; sleep 0.2; done
    python3 "$S" "$RUN/vm$n.sock" wait-boot $(( 300 * SLOW )) | grep -q BOOTED || { echo "FAIL  vm$n boot"; exit 1; }
  done
  sleep $(( 45 * SLOW ))
  for n in 1 2 3; do
    sed "s/@N@/$n/g" "$TMPL" > "$RUN/mc$n.sh"
    python3 "$S" "$RUN/vm$n.sock" push "$RUN/mc$n.sh" /tmp/mc.sh >/dev/null
    run $n "sh /tmp/mc.sh" 120 | grep -q CONFIGURED || { echo "FAIL  vm$n mesh configuration"; FAIL=1; }
    rm -f "$RUN/mc$n.sh"
  done
  # openmanetd starts ~90 s after a restart; its node and neighbour workers
  # publish on their own intervals and alfred syncs between nodes.
  ok=0
  for _ in $(seq 40); do
    ok=1
    for n in 1 2 3; do
      c=$(run $n "alfred -r 102 2>/dev/null | grep -c '{'; alfred -r 103 2>/dev/null | grep -c '{'" 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+$' | paste -sd' ' - || true)
      [ "$c" = "3 3" ] || ok=0
    done
    [ $ok = 1 ] && break
    sleep 15
  done
  for n in 1 2 3; do
    echo "===== vm$n"
    run $n "ip -br -4 a show br-ahwlan; logread | grep -E 'netifd: Interface .ahwlan|openmanetd.*(network|reload|restart|uci)' | tail -5" || true
    run $n "batctl n | tail -n +3 | wc -l | sed 's/^/batman neighbours: /'; for m in 1 2 3; do ping -c 3 -W 2 10.99.0.\$m | grep 'packet loss'; done; for t in 100 101 102 103; do echo \"alfred type \$t records: \$(alfred -r \$t 2>/dev/null | grep -c '{')\"; done; logread | grep -cE 'alfred: (connect|send|read|unexpected|push_data|truncated|data block)|alfred daemon reported an error' | sed 's/^/alfred client errors: /'"
  done
  if [ $ok = 1 ]; then echo "PASS  types 102 and 103 have 3 records on every node"; else echo "FAIL  alfred records did not reach 3 on every node"; FAIL=1; fi
  [ "$FAIL" = 0 ] && echo "RESULT: mesh test PASSED" || echo "RESULT: mesh test FAILED"
} 2>&1 | tee "$EVID"
grep -q "RESULT: mesh test PASSED" "$EVID"
