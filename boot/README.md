# Boot

Bootloaders: GRUB (BIOS via grub-pc, UEFI via grub-efi), configured in `config/auto/config`.
Default kernel parameters (override with `SHAKHZODOS_BOOTAPPEND`):
`boot=live components hostname=shakhzodos username=user locales=en_US.UTF-8 keyboard-layouts=us,uz console=tty0 console=ttyS0,115200`
The trailing `console=ttyS0` lets QEMU/CI read the boot self-check over serial.
If `grub-pc` is rejected by your live-build version, build with `SHAKHZODOS_BOOTLOADERS=syslinux,grub-efi`.
