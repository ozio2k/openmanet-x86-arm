#!/bin/bash
# Boot one OpenMANET x86-ARM VM (UEFI) for testing: x86-64 by default,
# ARMv8 with OMU_VM_ARCH=aarch64 (QEMU virt machine). No host network:
#  - eth0: QEMU user-net, restrict=on (no host or internet access), "lan"
#  - eth1: loopback-only multicast L2 "mesh" segment shared by all test VMs
# Serial console on a unix socket for scripted control.
# Usage: run-vm.sh <n> <image.img>     (image is copied; the original is untouched)
set -euo pipefail
N="$1"; SRC="$2"
RUN="$(cd "$(dirname "$0")/../.." && pwd)/vm-run"; mkdir -p "$RUN"
DISK="$RUN/vm$N.img"; VARS="$RUN/vm$N-vars.fd"
[ -f "$DISK" ] || { cp "$SRC" "$DISK"; truncate -s 2G "$DISK"; }
ARCH="${OMU_VM_ARCH:-x86_64}"
NET="-netdev user,id=lan,restrict=on -device virtio-net-pci,netdev=lan,mac=$(printf '52:54:00:42:00:%02x' "$N")
     -netdev socket,id=mesh,mcast=239.255.41.1:41041,localaddr=127.0.0.1
     -device virtio-net-pci,netdev=mesh,mac=$(printf '52:54:00:41:00:%02x' "$N")"
# shellcheck disable=SC2054  # commas are QEMU option syntax, not array separators
CTL=(-display none -serial unix:"$RUN/vm$N.sock",server=on,wait=off -monitor unix:"$RUN/vm$N.mon",server=on,wait=off)
if [ "$ARCH" = aarch64 ]; then
  # UEFI firmware: Arch Linux (edk2-aarch64) or Debian/Ubuntu (qemu-efi-aarch64).
  for f in /usr/share/edk2/aarch64/QEMU_EFI.fd /usr/share/qemu-efi-aarch64/QEMU_EFI.fd; do
    [ -f "$f" ] && { EFI="$f"; break; }
  done
  : "${EFI:?aarch64 UEFI firmware not found (install edk2-aarch64 or qemu-efi-aarch64)}"
  ACCEL=tcg; [ "$(uname -m)" = aarch64 ] && [ -w /dev/kvm ] && ACCEL=kvm
  # shellcheck disable=SC2086
  exec qemu-system-aarch64 -name "omu-vm$N" -machine virt,accel=$ACCEL -cpu max -smp 2 -m 1024 \
    -bios "$EFI" -drive file="$DISK",format=raw,if=virtio $NET "${CTL[@]}"
fi
# UEFI firmware: Arch Linux (edk2-ovmf) or Debian/Ubuntu (ovmf) locations.
for d in /usr/share/edk2/x64:OVMF_CODE.4m.fd:OVMF_VARS.4m.fd /usr/share/OVMF:OVMF_CODE_4M.fd:OVMF_VARS_4M.fd; do
  IFS=: read -r dir code vars <<< "$d"
  [ -f "$dir/$code" ] && { OVMF_CODE="$dir/$code"; OVMF_VARS="$dir/$vars"; break; }
done
: "${OVMF_CODE:?OVMF firmware not found (install edk2-ovmf or ovmf)}"
ACCEL=kvm; [ -w /dev/kvm ] || ACCEL=tcg
[ -f "$VARS" ] || cp "$OVMF_VARS" "$VARS"
# shellcheck disable=SC2086
exec qemu-system-x86_64 -name "omu-vm$N" -machine q35,accel=$ACCEL -cpu max -smp 2 -m 1024 \
  -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
  -drive if=pflash,format=raw,file="$VARS" \
  -drive file="$DISK",format=raw,if=virtio $NET "${CTL[@]}" ${OMU_VM_EXTRA:-}
