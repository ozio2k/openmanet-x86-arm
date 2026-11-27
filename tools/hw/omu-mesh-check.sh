#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-only
# HW-MESH-1..4: is this node in a working HaLow mesh with its peer? Runs ON an
# OpenMANET node (BusyBox ash). Read-only apart from the test traffic it sends.
#
# Checks, in order:
#   1. a Morse interface in mesh-point mode exists          (radio up as mesh)
#   2. at least one 802.11s peer link is ESTAB               (HaLow link, SAE)
#   3. batman-adv sees at least one neighbour                (routing)
#   4. alfred holds records from more than this node         (OpenMANET data)
#   5. the peer answers ping over the mesh, < 5 % loss       (traffic)
#   6. optional: iperf (v2) throughput to the peer           (needs iperf -s on the peer)
#
# Usage: sh /tmp/omu-mesh-check.sh <peer mesh IP> [ping count, default 100, one per second] [iperf seconds, 0 = skip]
# Exit 0 = every required check passed.
PEER="${1:?usage: omu-mesh-check.sh <peer mesh IP> [ping count] [iperf seconds]}"
COUNT=${2:-100}; IPERF=${3:-0}
case "$PEER" in *[!0-9.]*) echo "peer must be an IPv4 address" >&2; exit 2 ;; esac
case "$COUNT$IPERF" in *[!0-9]*) echo "counts must be whole numbers" >&2; exit 2 ;; esac
FAIL=0
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; FAIL=1; }

echo "== HW-MESH check against $PEER"
echo "date (UTC): $(date -u '+%Y-%m-%dT%H:%M:%SZ')   board: $(cat /tmp/sysinfo/board_name 2>/dev/null)"
. /etc/openwrt_release 2>/dev/null; echo "release: $DISTRIB_DESCRIPTION   kernel: $(uname -r)"

MESH=""
for n in /sys/class/net/*; do
  d=$(readlink "$n/device/driver" 2>/dev/null) || continue
  case "$d" in *morse*) ;; *) continue ;; esac
  i=$(basename "$n")
  iw dev "$i" info 2>/dev/null | grep -q 'type mesh point' && MESH=$i
done
if [ -n "$MESH" ]; then
  pass "Morse interface $MESH is in mesh-point mode"
  iw dev "$MESH" info | grep -E 'channel|txpower' | sed 's/^/      /'
else
  fail "no Morse interface in mesh-point mode"
fi

if [ -n "$MESH" ]; then
  est=$(iw dev "$MESH" station dump 2>/dev/null | grep -c 'mesh plink:.*ESTAB')
  [ "$est" -ge 1 ] && pass "$est 802.11s peer link(s) ESTAB" || fail "no ESTAB 802.11s peer link"
  iw dev "$MESH" station dump 2>/dev/null | grep -E '^Station|plink|signal:|tx bitrate|rx bitrate|authorized' \
    | sed -E 's/([0-9a-f]{2}:){5}[0-9a-f]{2}/<mac>/g; s/^/      /'
fi

nb=$(batctl n 2>/dev/null | grep -cE '([0-9a-f]{2}:){5}')
[ "$nb" -ge 1 ] && pass "batman-adv: $nb neighbour(s)" || fail "batman-adv: no neighbours"
batctl o 2>/dev/null | sed -E 's/([0-9a-f]{2}:){5}[0-9a-f]{2}/<mac>/g; s/^/      /' | head -10

# OpenMANET's alfred data types are 100-103 (seen in the VM mesh test T-VM-2).
srcs=$(for t in 100 101 102 103; do alfred -r "$t" 2>/dev/null; done | grep -oE '([0-9a-f]{2}:){5}[0-9a-f]{2}' | sort -u | wc -l)
[ "$srcs" -ge 2 ] && pass "alfred: records from $srcs nodes (types 100-103)" \
  || fail "alfred: records from $srcs node(s) only (types 100-103); expected this node and its peer"

out=$(ping -c "$COUNT" -W 2 "$PEER" 2>&1)
loss=$(echo "$out" | sed -n 's/.* \([0-9.]*\)% packet loss.*/\1/p'); loss=${loss:-100}
echo "$out" | tail -2 | sed 's/^/      /'
if [ "${loss%%.*}" -lt 5 ]; then pass "ping $PEER: $loss % loss over $COUNT packets"; else fail "ping $PEER: $loss % loss"; fi

if [ "$IPERF" -gt 0 ]; then
  echo "INFO  iperf to $PEER for $IPERF s (peer must run 'iperf -s')"
  iperf -c "$PEER" -t "$IPERF" -i 10 2>&1 | sed 's/^/      /'
fi

[ "$FAIL" = 0 ] && echo "RESULT: PASS" || echo "RESULT: FAIL"
exit $FAIL
