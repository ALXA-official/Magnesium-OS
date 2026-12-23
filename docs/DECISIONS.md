# Decision Log

Confirmed architecture decisions, newest first.
Each entry records what was decided, when, and why.

## 2026-12-23 — Confirmed decisions (M0/M1.1)

1. **Compositor: labwc (Phase 1).** No custom Wayland compositor.
   Vapor Glass shell components are built separately from the
   compositor, so the compositor can be replaced later without
   rewriting the shell.
2. **Magnesium Android deferred from v1.** The Debian 13 kernel has
   no Android binder driver; Waydroid would need a DKMS module.
   The architecture keeps an extension point for future integration,
   but Android is not part of v1.
3. **Font: Noto Sans (SIL Open Font License 1.1).** Free for
   commercial use, redistributable, well maintained.
4. **Filesystem: ext4 default for v1.** Simple, reliable, no extra
   tooling. btrfs/snapshots may come later for SafeUpdate.
5. **Wine64 only for v1.** Wine32 needs i386 multiarch (extra size
   and attack surface). Optional Wine32 may come in a later release.

## 2026-12-23 — M1.2 build recipe

- Build a console-only live ISO with `live-build`; no installer or desktop yet.
- Target Debian 13 (Trixie), amd64, `minbase`, and disabled `Recommends`.
- Use a hybrid BIOS/UEFI layout with `syslinux` and `grub-efi`; Secure Boot
  remains `auto` so signed packages are used when available.
- Keep generated files in the ignored `build/live-build/work/` directory.
- The first real build and boot test must happen in a Debian 13 VM; M1.3
  will automate the QEMU smoke test.

## Earlier decisions from the architecture review (2026-12-23)

- Base: Debian 13 (Trixie), amd64, stock kernel. No custom kernel.
- Build tool: `live-build` (live + installer images from one config).
- UI toolkit: GTK4. Tooling language: Python (MGX, FirstRun, setup service).
- `.mgx` = signed container converted to `.deb` and installed via
  APT/dpkg. No new executable format, no forked package manager.
- Boot: Debian shim-signed GRUB (Secure Boot preserved).
- Recovery: same live image, recovery session (no separate partition in v1).
- SafeUpdate v1: signed APT updates + user-controlled restarts;
  filesystem snapshots later, if at all.
