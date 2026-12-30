# Magnesium OS

An original operating system built on **Debian 13 (Trixie)**, with its own
desktop design language (**Vapor Glass**), its own application package format
(**`.mgx`**, managed by **MGX** on top of APT/dpkg), first-boot setup
(**Magnesium FirstRun**), recovery environment (**Magnesium Recovery**), update
system (**Magnesium SafeUpdate**), and development environment (**App Studio**).

> Magnesium OS is an independent project. It is not an official Debian product
> and does not imply Debian endorsement. See `LEGAL_COMPLIANCE.md`.

## Status

**Pre-development.** The architecture review is complete; implementation has
not started. See [`docs/ARCHITECTURE_REVIEW.md`](docs/ARCHITECTURE_REVIEW.md)
for the full plan, dependency map, roadmap, and risk analysis.

## First milestone

**M1 — a minimal, bootable Debian 13 live ISO** (console only), built with
`live-build` and boot-tested in QEMU. M1.2 now provides the build recipe and
script; M1.3 will add the automated boot test. No desktop, packaging, or setup
code until the base boots reliably.

## Layout

See the repository structure in
[`docs/ARCHITECTURE_REVIEW.md` §3](docs/ARCHITECTURE_REVIEW.md#3-proposed-repository-structure).
No ISOs, kernel binaries, or generated build artifacts are committed to git.

## Licence

Original Magnesium software is licensed under **GPL-3.0-or-later** unless
otherwise noted. Third-party components retain their own licences — see
`THIRD_PARTY_LICENSES/` and `LEGAL_COMPLIANCE.md`.
