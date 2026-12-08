# ShakhzodOS - project brief (condensed)

Independent Debian 13 (trixie, amd64) based distribution with an original Java/JavaFX desktop shell
and a JAR-based application format (app.json). Existing Linux kernel; BIOS + UEFI via GRUB; live-build ISO;
installer later. Rules: no fake functionality, no placeholder features, verify every milestone, Linux shell
must stay reachable if the Java desktop crashes.

Phases: 1 Debian base ISO -> 2 Java runtime -> 3 Desktop shell -> 4 JAR app ecosystem ->
5 System integration -> 6 Installer -> 7 Release.
Current: Phase 1 (build system). Do not start the desktop before the base boots and is verified.
