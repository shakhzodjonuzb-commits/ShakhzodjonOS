#!/usr/bin/env bash
# Static ISO checks: BIOS + UEFI El Torito entries, kernel, initrd, squashfs, GRUB config.
set -uo pipefail
ISO="${1:-build/out/ShakhzodOS-amd64.iso}"
command -v xorriso >/dev/null || { echo "xorriso required"; exit 2; }
[ -s "$ISO" ] || { echo "FAIL: $ISO missing/empty"; exit 1; }
fail=0
ok()   { echo "  ok    $*"; }
bad()  { echo "  FAIL  $*"; fail=1; }
warn() { echo "  warn  $*"; }

et="$(xorriso -indev "$ISO" -report_el_torito plain 2>&1)"
echo "$et" | grep -Eq 'boot img.* BIOS' && ok "El Torito BIOS entry" || bad "no BIOS boot entry"
echo "$et" | grep -Eq 'boot img.* UEFI' && ok "El Torito UEFI entry" || bad "no UEFI boot entry"
sa="$(xorriso -indev "$ISO" -report_system_area plain 2>&1)"
echo "$sa" | grep -qi 'GPT' && ok "GPT present (hybrid)" || warn "no GPT in system area"
echo "$sa" | grep -qi 'MBR' && ok "MBR present (hybrid)" || warn "no MBR in system area"

files="$(xorriso -indev "$ISO" -find / -type f 2>/dev/null)"
chk() { echo "$files" | grep -Eqi "$1" && ok "$2" || bad "$2 missing"; }
chk "/live/vmlinuz"              "kernel (/live/vmlinuz*)"
chk "/live/initrd"               "initramfs (/live/initrd*)"
chk "/live/filesystem.squashfs"  "root filesystem squashfs"
chk "/EFI/boot/bootx64.efi"      "EFI fallback loader"
chk "/boot/grub/grub.cfg"        "GRUB config"
echo "SHA256: $(sha256sum "$ISO" | cut -d' ' -f1)"
[ "$fail" = 0 ] && echo "verify-iso: PASS" || echo "verify-iso: FAILED"
exit "$fail"
