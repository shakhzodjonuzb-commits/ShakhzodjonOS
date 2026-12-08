#!/usr/bin/env bash
# Build ShakhzodOS-amd64.iso with Debian live-build.
# Needs a real (privileged) Debian/Ubuntu host or container - NOT Termux/PRoot.
# Env: SHAKHZODOS_VERSION (0.1.0)  ENABLE_INSTALLER=1 (adds Calamares)  CLEAN=1 (fresh build)
#      SHAKHZODOS_BOOTLOADERS (grub-pc,grub-efi; fallback: syslinux,grub-efi)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/build/work"
OUT="$ROOT/build/out"
VERSION="${SHAKHZODOS_VERSION:-0.1.0}"
log() { printf '\033[1;36m[build]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "run as root: sudo $0"
for t in lb debootstrap mksquashfs xorriso rsync; do
    command -v "$t" >/dev/null || die "missing tool '$t' (apt install live-build debootstrap squashfs-tools xorriso rsync grub-pc-bin grub-efi-amd64-bin mtools dosfstools)"
done
probe="$(mktemp -d)"
if ! mount -t tmpfs tmpfs "$probe" 2>/dev/null; then
    rmdir "$probe"
    die "mount() is not permitted here (PRoot/unprivileged container?). Use GitHub Actions: see README."
fi
umount "$probe"; rmdir "$probe"
avail_gb=$(( $(df --output=avail -k "$ROOT" | tail -1) / 1024 / 1024 ))
[ "$avail_gb" -ge 10 ] || die "need >= 10 GB free, have ${avail_gb} GB"

[ "${CLEAN:-0}" = 1 ] && { log "CLEAN=1: removing $WORK"; rm -rf "$WORK"; }
mkdir -p "$WORK/config" "$OUT"

log "Assembling live-build tree"
rsync -a --delete "$ROOT/config/auto/" "$WORK/auto/"
rsync -a "$ROOT/config/package-lists" "$ROOT/config/hooks" "$WORK/config/"
rsync -a --delete "$ROOT/system/rootfs/" "$WORK/config/includes.chroot/"
mkdir -p "$WORK/config/includes.chroot/opt/shakhzodos/welcome/src"
cp "$ROOT"/runtime/welcome/*.java "$WORK/config/includes.chroot/opt/shakhzodos/welcome/src/"
if [ "${ENABLE_INSTALLER:-0}" = 1 ]; then
    log "Installer enabled (Calamares, experimental)"
    cp "$ROOT/system/optional-packages/installer.list.chroot" "$WORK/config/package-lists/"
else
    rm -f "$WORK/config/package-lists/installer.list.chroot"
fi
commit="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
cat > "$WORK/config/includes.chroot/etc/shakhzodos-release" <<EOT
NAME=ShakhzodOS
VERSION=$VERSION
BASE="Debian 13 (trixie)"
BUILD_DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ)
GIT_COMMIT=$commit
EOT
chmod +x "$WORK"/auto/* "$WORK"/config/hooks/live/* "$WORK"/config/includes.chroot/usr/local/bin/* \
         "$WORK/config/includes.chroot/etc/skel/.xinitrc"

cd "$WORK"
log "lb config"
lb config
log "lb build (30-60+ min; log: $WORK/build.log)"
lb build

iso="$(find "$WORK" -maxdepth 1 -name '*.iso' | head -n1)"
[ -n "$iso" ] || die "no ISO produced - see $WORK/build.log"
cp "$iso" "$OUT/ShakhzodOS-amd64.iso"
cp "$WORK/build.log" "$OUT/build.log" 2>/dev/null || true
( cd "$OUT" && sha256sum ShakhzodOS-amd64.iso > ShakhzodOS-amd64.iso.sha256 )
log "ISO: $OUT/ShakhzodOS-amd64.iso ($(du -h "$OUT/ShakhzodOS-amd64.iso" | cut -f1))"
bash "$ROOT/scripts/verify-iso.sh" "$OUT/ShakhzodOS-amd64.iso"
