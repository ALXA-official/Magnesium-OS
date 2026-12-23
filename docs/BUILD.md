# Building Magnesium OS

This guide explains how to build and test Magnesium OS images.
It is written for beginners: every step says what it does and why.

## Prerequisites (coming in M1.2)

- A Debian 13 machine (or a VM running Debian 13)
- `live-build`, `qemu-system-x86`, `ovmf` packages
- ~10 GB free disk space for build work

## Build the ISO (coming in M1.2)

```sh
build/scripts/build-iso.sh
```

This will produce a bootable live ISO. The script and live-build
configuration arrive in milestone M1.2 — they do not exist yet.

## Test in QEMU (coming in M1.3)

```sh
build/scripts/test-boot.sh
```

Boots the ISO in a virtual machine and runs a smoke test.

## Rules

- Never commit ISO images, kernel binaries, or build output to git.
  `.gitignore` enforces this; if a large file appears in `git status`,
  stop and check.
- Builds must be reproducible: same config → same ISO.
