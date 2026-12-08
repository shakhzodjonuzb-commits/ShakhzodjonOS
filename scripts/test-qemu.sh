#!/usr/bin/env bash
# Boot the ISO headless in QEMU and wait for the SHAKHZODOS-BOOT-OK serial marker.
# Usage: test-qemu.sh ISO [bios|uefi] [timeout_seconds]
# Exit: 0 boot + Java stack OK | 1 no boot/timeout/wrong mode | 2 booted but Java/JavaFX/welcome missing
set -uo pipefail
ISO="${1:?usage: $0 ISO [bios|uefi] [timeout]}"; MODE="${2:-bios}"; TMO="${3:-900}"
command -v qemu-system-x86_64 >/dev/null || { echo "install qemu-system-x86"; exit 1; }
LOG="$(mktemp)"; args=()
if [ "$MODE" = uefi ]; then
    if [ -f /usr/share/OVMF/OVMF_CODE_4M.fd ] && [ -f /usr/share/OVMF/OVMF_VARS_4M.fd ]; then
        VARS="$(mktemp)"; cp /usr/share/OVMF/OVMF_VARS_4M.fd "$VARS"
        args+=(-drive "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd"
               -drive "if=pflash,format=raw,file=$VARS")
    elif [ -f /usr/share/ovmf/OVMF.fd ]; then args+=(-bios /usr/share/ovmf/OVMF.fd)
    else echo "OVMF firmware not found (apt install ovmf)"; exit 1; fi
fi
if [ -w /dev/kvm ]; then acc=(-accel kvm -cpu host); else acc=(-accel tcg -cpu max); echo "(no KVM: slow TCG emulation)"; fi
qemu-system-x86_64 -machine q35 "${acc[@]}" -m 2048 -smp 2 "${args[@]}" \
    -cdrom "$ISO" -boot d -display none -serial "file:$LOG" -no-reboot \
    -netdev user,id=n0 -device virtio-net-pci,netdev=n0 &
QP=$!; trap 'kill $QP 2>/dev/null' EXIT
echo "Booting $ISO in $MODE mode (timeout ${TMO}s)..."
end=$((SECONDS + TMO))
while [ $SECONDS -lt $end ]; do
    if grep -q 'SHAKHZODOS-BOOT-OK' "$LOG"; then
        line="$(grep -a 'SHAKHZODOS-BOOT-OK' "$LOG" | tail -n1)"; echo "$line"
        want=$([ "$MODE" = uefi ] && echo UEFI || echo BIOS)
        echo "$line" | grep -q "mode=$want" || { echo "FAIL: expected mode=$want"; exit 1; }
        echo "$line" | grep -q 'javafx=yes' && echo "$line" | grep -q 'welcome_jar=yes' \
            || { echo "BOOT OK but Java stack incomplete (see javafx=/welcome_jar=)"; exit 2; }
        echo "PASS ($MODE)"; exit 0
    fi
    kill -0 $QP 2>/dev/null || { echo "QEMU exited early"; tail -n 40 "$LOG"; exit 1; }
    sleep 5
done
echo "FAIL: marker not seen in ${TMO}s. Last serial output:"; tail -n 40 "$LOG"; exit 1
