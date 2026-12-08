# ShakhzodOS

Debian 13 (trixie, amd64) based distribution with an original Java/JavaFX desktop (planned) and JAR apps.
**Status: Phase 1 - bootable base ISO build system.** The desktop is not started on purpose.

## What Phase 1 contains
- live-build config: GRUB BIOS + UEFI hybrid ISO, Debian kernel, OpenJDK 21, OpenJFX, NetworkManager, BlueZ, PipeWire, non-free firmware (Wi-Fi/GPU), QEMU guest agents.
- Live session: autologin on tty1 -> `startx` -> temporary openbox + **JavaFX Welcome app** (system/hardware/network/audio report, save report, terminal, reboot/power off). If X or Java crashes you keep a normal shell; tty2-6 are plain logins.
- Boot self-check service printing `SHAKHZODOS-BOOT-OK mode=BIOS|UEFI ... javafx=yes welcome_jar=yes` to the console/serial.
- `shakhzodos-info` CLI report, us+uz keyboard layouts (Alt+Shift), os-release/issue/motd branding.
- Optional Calamares installer: `ENABLE_INSTALLER=1` (experimental).
- Scripts: `build-iso.sh`, `verify-iso.sh` (BIOS/UEFI/kernel/squashfs checks), `test-qemu.sh` (headless boot test, BIOS + UEFI), `lint.sh`, `termux-ci.sh`.
- GitHub Actions: lint -> build (debian:trixie privileged container) -> QEMU boot test (BIOS + UEFI matrix) -> release on `v*` tags.

## Build (from Termux, via GitHub Actions)
PRoot cannot do mount/chroot, so the ISO is built in CI:
```
pkg install git gh && gh auth login
git init && git add -A && git commit -m "ShakhzodOS phase 1"
gh repo create ShakhzodOS --private --source=. --push
./scripts/termux-ci.sh "update"     # push, watch build, download ISO to build/out/
```
## Build locally (real Debian/Ubuntu, root)
```
sudo apt install live-build debootstrap squashfs-tools xorriso rsync grub-pc-bin grub-efi-amd64-bin mtools dosfstools
sudo ./scripts/build-iso.sh          # -> build/out/ShakhzodOS-amd64.iso (+ .sha256)
```
Options: `CLEAN=1`, `ENABLE_INSTALLER=1`, `SHAKHZODOS_VERSION=0.1.1`, `SHAKHZODOS_BOOTLOADERS=syslinux,grub-efi`.
## Test
```
./scripts/verify-iso.sh build/out/ShakhzodOS-amd64.iso
./scripts/test-qemu.sh build/out/ShakhzodOS-amd64.iso uefi   # or bios (needs qemu-system-x86, ovmf)
```
## Honest verification status
Written in a sandbox with **no network, no live-build, no QEMU, no Java**. Only shell syntax was checked.
**The ISO has not been built or booted yet.** First CI run will likely need small fixes (package names,
`grub-pc` bootloader option, `includes.chroot` handling, JavaFX compile). The CI boot test is the real gate.

## Layout
`config/` live-build (auto, package lists, hooks) | `system/rootfs/` files copied into the image | `runtime/welcome/` JavaFX app |
`boot/` boot notes | `desktop/`, `applications/`, `installer/` placeholders for Phases 3-6 | `scripts/` | `.github/workflows/`

## Roadmap
Phase 2 Java runtime session -> 3 desktop shell -> 4 JAR app manager (app.json validation first) -> 5 system integration -> 6 installer -> 7 release.
