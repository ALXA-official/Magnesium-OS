# Magnesium OS — Architecture & Design Review v0.1

**Date:** 2026-12-23
**Base:** Debian 13 (Trixie), amd64
**Status:** Architecture review complete; M0/M1.1 scaffolding and the M1.2
console ISO recipe are implemented. A real Debian 13 build and boot test are
still pending. The original review was written before implementation began.
**Repo state at review time:** empty except `LICENSE` (GPL-3.0).

This document answers the eight questions in the specification's "FIRST TASK" section, and flags the technical issues found during review. Nothing here is final until confirmed — the next step (Milestone M1) starts only after this review is approved.

---

## 0. Key findings (read this first)

1. **The Debian 13 kernel has no Android binder driver** (`CONFIG_ANDROID_BINDER_IPC` is not set in Debian's kernel config). Waydroid cannot start without it. This is the #1 risk for the Magnesium Android subsystem. Mitigation: ship a small DKMS package (`magnesium-binder-dkms`) that builds the binder module against Debian's kernel headers — this keeps the stock Debian kernel, as the spec requires. It must be rebuilt/verified on every kernel update. **Decision needed before M8b.**
2. **Writing a full Wayland compositor from scratch is the largest scope risk in the project.** The spec's Core / Orbit / Flow / Pulse are *shell components* (panel, launcher, task switcher, notification daemon), not a compositor. Recommended approach: Phase 1 uses an existing, maintained wlroots-based compositor (e.g. labwc) with Vapor Glass shell components as ordinary Wayland clients; a custom compositor is only considered later, if ever. This still delivers an original Vapor Glass desktop.
3. **`.mgx` should be a signed container, not a new package system.** Recommended: `.mgx` = archive (tar.zst) containing `manifest.json`, payload, icon, licence, and a signature. MGX converts it to a `.deb` locally and installs via APT/dpkg, so dependency resolution, removal, and updates all reuse Debian machinery. No new executable format, no forked package manager.
4. **Wine 32-bit support needs i386 multiarch** (`wine32`, `libc6:i386`, …). Debian 13 still ships these packages, but they add size and attack surface. Recommend: Wine64 first, Wine32 as an explicit opt-in inside the Windows subsystem.
5. **Secure Boot:** Debian's GRUB is signed through Microsoft's shim chain. A future custom boot menu must keep that chain (or ship its own MOK) — do not break Secure Boot to theme the boot menu.
6. **SafeUpdate rollback is not free.** Recommend: v1 = signed APT updates + dpkg robustness + user-controlled restarts. Filesystem snapshots (btrfs/snapper) are an optional later layer, not a v1 promise. Default filesystem: ext4.
7. **Recovery does not need a separate partition in v1.** The same live image can boot a recovery session (GRUB entry "Magnesium Recovery"). Simpler, smaller, and testable.
8. **Firmware:** Debian 13 puts firmware in the `non-free-firmware` component. The build must enable it and include `firmware-linux` plus common packages, or Wi-Fi/GPU will silently fail on real hardware. Firmware blobs are non-free — see §6.
9. **GApps / Google services must never be bundled.** Ship Waydroid with FOSS (AOSP) images only; GAPPS images are separate downloads under their own terms.
10. **Windows VM:** do not bundle Windows media or the virtio-win ISO. Use the e1000 network model by default, or let the user fetch drivers themselves.

---

## 1. Architecture diagram

```
┌──────────────────────────────────────────────────────────────────────┐
│  HARDWARE  (UEFI PC, 64-bit, GPU/llvmpipe fallback, Wi-Fi, audio)    │
└──────────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────▼───────────────────────────────────────┐
│  DEBIAN 13 KERNEL (stock)  +  magnesium-binder-dkms (optional, M8b)  │
│  systemd  ·  udev  ·  NetworkManager  ·  PipeWire/WirePlumber       │
│  Mesa / libinput / xkbcommon  ·  XWayland (compatibility)           │
└──────────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────▼───────────────────────────────────────┐
│  DISPLAY LAYER — Wayland                                             │
│  Phase 1: labwc (wlroots) as window manager                          │
│  Phase 2 (optional, later): custom Vapor Glass compositor            │
└──────────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────▼───────────────────────────────────────┐
│  VAPOR GLASS SHELL  (Wayland clients, GTK4)                          │
│   Core   — workspace / window overview                               │
│   Orbit  — application launcher                                      │
│   Flow   — running apps / task switcher                              │
│   Pulse  — notifications, clock, system status                       │
│   MgUI library — MgDialog, MgButton, MgWindow, MgPanel,              │
│                    MgNotification, MgInput, MgSwitch, MgProgress,    │
│                    MgMenu  (shared by all Magnesium apps)            │
└──────────────────────────────────────────────────────────────────────┘
                              │
┌──────────────┬──────────────────┬──────────────────┬────────────────┐
│  FIRST-RUN   │  MGX MANAGER     │  SAFEUPDATE      │  APP STUDIO    │
│  UI (user)   │  (Python)        │  (Python)        │  (later)       │
│  + Setup     │  .mgx → .deb     │  signed APT      │  editor,       │
│  Service     │  → APT/dpkg      │  staged updates  │  terminal,     │
│  (privileged │                  │  restart control │  MGX packager  │
│  D-Bus svc)  │                  │                  │                │
└──────────────┴──────────────────┴──────────────────┴────────────────┘
                              │
┌──────────────────────────────▼───────────────────────────────────────┐
│  OPTIONAL SUBSYSTEMS  (installed only with explicit consent)         │
│   Magnesium Android  — Waydroid + binder DKMS + AOSP image (FOSS)    │
│   Magnesium Windows  — Wine (Wine64; Wine32 opt-in)                  │
│   Windows VM         — QEMU/KVM, user-supplied Windows media         │
└──────────────────────────────────────────────────────────────────────┘
                              │
┌──────────────────────────────▼───────────────────────────────────────┐
│  BOOT / RECOVERY                                                     │
│   GRUB (Debian shim-signed) → Plymouth splash → systemd              │
│   Recovery = same live image, recovery session (no Vapor Glass)      │
└──────────────────────────────────────────────────────────────────────┘
```

**Design decisions behind this diagram:**

- **Toolkit: GTK4** for the shell and all Magnesium apps. It is the best-maintained desktop toolkit on Debian, has first-class Wayland support, and its CSS theming maps directly onto Vapor Glass design tokens (colours, radii, spacing as CSS variables generated from one token file). Python (PyGObject) for MGX, FirstRun, and the setup service — fastest development, excellent D-Bus support, already present on a Debian base.
- **Privilege separation:** FirstRun UI runs as the user; a small D-Bus service (polkit-gated, allowlist of validated operations only) does privileged work. The UI never runs as root.
- **One token file** (`ui/tokens/vapor-glass.json`) generates CSS variables, Plymouth theme colours, and icon palette — so VOID/NEBULA/ION/CYAN/PLASMA/AURORA/FROST stay consistent everywhere.
- **Low-resource mode** = a shell flag that disables transparency, blur, and animation and forces opaque rendering. It must be a first-class mode, not an afterthought.

---

## 2. Dependency map

| Layer | Component | Source | Licence | Notes |
|---|---|---|---|---|
| Kernel | Debian `linux-image-amd64` | Debian 13 | GPL-2.0 | Stock kernel, per spec. No custom kernel. |
| Init | systemd | Debian 13 | LGPL-2.1 | Minimal service set; mask unnecessary units. |
| Bootloader | GRUB + Debian shim | Debian 13 | GPL-3.0 | Keep shim chain for Secure Boot. |
| Splash | Plymouth | Debian 13 | GPL-2.0 | Custom theme under `branding/plymouth/`. |
| Display | Mesa, libinput, xkbcommon | Debian 13 | MIT/Apache | llvmpipe fallback for old GPUs. |
| Window manager (Ph.1) | labwc (wlroots) | Debian 13 | GPL-2.0 | Replaceable later; shell is compositor-agnostic. |
| Compatibility | XWayland | Debian 13 | MIT | Needed by Wine and legacy apps. |
| Audio | PipeWire + WirePlumber | Debian 13 | LGPL-2.1 | |
| Network | NetworkManager | Debian 13 | GPL-2.0 | |
| Firmware | `firmware-linux` + common pkgs | `non-free-firmware` | Non-free (per package) | Enable component in build; document in legal docs. |
| UI toolkit | GTK4, PyGObject | Debian 13 | LGPL-2.1 | Shell + apps + FirstRun UI. |
| D-Bus | D-Bus, polkit, `jeepney` (Python) | Debian 13 | AFL/GPL | Setup service IPC. |
| Packages | APT, dpkg | Debian 13 | GPL | MGX sits on top; never replaces. |
| Android | Waydroid + AOSP system image | upstream | Apache-2.0 (code); AOSP images FOSS | Needs binder DKMS (see §0.1). No GApps bundled. |
| Windows compat | Wine (Wine64; Wine32 opt-in) | Debian 13 | LGPL-2.1 | i386 multiarch only if user opts in. |
| Windows VM | QEMU/KVM, `libvirt` (optional) | Debian 13 | GPL-2.0 | User supplies Windows media + licence. |
| Build | `live-build`, `debootstrap` | Debian 13 | GPL | ISO builds; never committed to git. |
| Dev/CI | GitHub Actions (VM runners) | — | — | Build + boot-test ISOs in QEMU. |

**Internal dependencies (our own components):**

```
MgUI library ──► GTK4, vapor-glass tokens
Vapor Glass shell ──► MgUI, labwc (Wayland), Pulse notification daemon
FirstRun UI ──► MgUI, D-Bus ──► Setup Service ──► MGX ──► APT/dpkg
MGX ──► .mgx parser, signature verifier, .deb converter, APT/dpkg
SafeUpdate ──► APT (signed repos), dpkg, systemd (restart control)
Recovery session ──► live image tools (fsck, dpkg --configure, backup restore)
App Studio (later) ──► MgUI, MGX packager
```

---

## 3. Proposed repository structure

Refines the spec's §19 layout. Additions: `tokens/` (single source of design tokens), `ci/` (build/test automation), `sbom/` (generated, git-ignored or released as artifacts), `tests/` (VM boot tests).

```
Magnesium-OS/
├── README.md                    # project intro, status, links to docs
├── LICENSE                      # GPL-3.0-or-later (exists)
├── COPYRIGHT.md                 # original-work declaration
├── LEGAL_COMPLIANCE.md
├── PRIVACY.md
├── SECURITY.md
├── THIRD_PARTY_LICENSES/        # per-dependency licence texts
├── docs/
│   ├── ARCHITECTURE_REVIEW.md   # this file
│   ├── BUILD.md                 # how to build the ISO (M1)
│   ├── MGX_FORMAT.md            # .mgx container spec (M4)
│   ├── FIRSTRUN_STATE.md        # state machine + journal (M5)
│   └── ROADMAP.md               # milestones & exit criteria
├── build/
│   ├── live-build/              # live-build config (auto/, hooks/, package lists)
│   ├── scripts/                 # build-iso.sh, test-boot.sh (QEMU)
│   └── package-lists/           # minimal package set, firmware list
├── branding/
│   ├── logo/                    # original Magnesium symbol (SVG source)
│   ├── plymouth/                # splash theme
│   └── grub/                    # boot menu theme (later)
├── ui/
│   ├── tokens/                  # vapor-glass.json → CSS variables
│   └── components/              # MgUI library (GTK4/Python)
├── desktop/
│   └── vapor-glass/             # shell: Core, Orbit, Flow, Pulse
├── setup/
│   └── first-run/               # UI + setup service + state manager
├── mgx/
│   ├── package-format/          # .mgx spec + parser + packager
│   └── manager/                 # MGX install/remove/update
├── subsystems/
│   ├── android/                 # Waydroid integration + binder DKMS
│   └── windows/                 # Wine + QEMU/KVM integration
├── recovery/                    # recovery session tools
├── safeupdate/                  # update engine
├── app-studio/                  # (later)
└── ci/                          # GitHub Actions workflows
```

Rules (from spec, restated): no ISOs, kernel binaries/archives, or generated artifacts in git. SBOM generated at release time, not committed as source.

---

## 4. Debian 13 minimal build strategy

**Tool: `live-build`** (Debian's official live-image builder). It produces a bootable ISO from a package list — reproducible, scriptable, and CI-friendly. `debootstrap` is the lower-level alternative; live-build is preferred because it already handles the ISO/hybrid layout, GRUB, and the installer/live split.

**Image variants (build both from the same config):**

1. **Live image** — boots to a session; used for testing, recovery, and "try before install". This is the M1 deliverable.
2. **Installer image** — Debian installer (handles partitioning, accounts) → then FirstRun handles Magnesium-specific setup. Keeps the spec's rule that FirstRun does not repeat Debian installer's job.

**Minimal package set (starting point, trimmed during M1):**

```
systemd systemd-sysv
linux-image-amd64
grub-pc-bin / grub-efi-amd64-bin (+ shim-signed for Secure Boot)
plymouth
network-manager
pipewire wireplumber
mesa / libgl / vulkan (llvmpipe fallback)
xwayland
labwc            (Phase 1 window manager)
python3 python3-gi gir1.2-gtk-4.0  (MgUI + tools)
firmware-linux + firmware-* (common: ath, iwlwifi, b43 handled carefully, etc.)
openssh-server   (optional, for VM testing — off by default)
qemu-guest-agent (only in VM test images)
```

Explicitly **excluded**: browsers, office suites, games, media players, desktop environments (GNOME/KDE/etc.), `snapd`, telemetry of any kind. `Recommends` disabled in the build to keep the image minimal.

**Firmware:** enable `non-free-firmware` in the build's sources list; include `firmware-linux` and the common firmware packages. Document clearly that these are non-free (see §6).

**Kernel:** stock Debian `linux-image-amd64`. No custom kernel. The only kernel-adjacent addition is the optional binder DKMS module (M8b), built against Debian kernel headers.

**Filesystem:** ext4 default. btrfs optional later (SafeUpdate snapshots). No LVM complexity in v1.

**Reproducibility:** the build is a script (`build/scripts/build-iso.sh`) that runs `lb config` + `lb build` from the committed config. CI builds the ISO and boot-tests it in QEMU on every push.

**What we do NOT do:** no remastering Debian's official ISOs, no copying Debian's installer images, no committing build output.

---

## 5. Roadmap

Each milestone has an exit criterion — it is not "done" until the criterion passes in QEMU (and, where noted, on real hardware later).

| # | Milestone | Exit criterion |
|---|---|---|
| M0 | Repo scaffolding: legal docs, design tokens, original logo, this review | Docs merged; tokens file generates CSS variables |
| **M1** | **Bootable live ISO, console only** | ISO boots in QEMU to a systemd console; network up; build script reproducible in CI |
| M2 | Wayland session + Vapor Glass shell skeleton (Core/Orbit/Flow/Pulse) on labwc | Shell starts, panel/launcher/notifications/clock visible; low-resource mode works |
| M3 | MgUI component library + dialog system | All 9 components demoed in one test app; keyboard nav, focus rings, reduced-motion verified |
| M4 | MGX format + manager | A sample `.mgx` app installs, updates, and removes cleanly via APT/dpkg underneath |
| M5 | FirstRun + setup service + state machine | Fresh install → FirstRun once → `state.json` = `completed`; power-loss mid-install resumes safely |
| M6 | Plymouth splash + GRUB theming | Quiet boot with original branding; errors still visible |
| M7 | SafeUpdate | Signed updates, staged install, user-controlled restart, interrupted update recovers |
| M8a | Magnesium Windows (Wine) | Sample Windows app runs in an isolated prefix; shortcuts + associations work |
| M8b | Magnesium Android (Waydroid + binder DKMS) | Sample Android app runs as a desktop window; clipboard + notifications integrated |
| M8c | Windows VM (QEMU/KVM) | VM installs from user-supplied media; no bundled Windows files |
| M9 | Recovery session | Boot recovery entry; repair config, check disk health, restore backup — with consent prompts |
| M10 | App Studio (progressive) | Editor + terminal + MGX packager; build a `.mgx` from inside App Studio |

Order rationale: bootable system first (M1), then the visible desktop (M2–M3), then the package system (M4), then setup (M5), then polish (M6–M7), then optional subsystems (M8), then recovery (M9), then dev tools (M10). Subsystems come late because they depend on a stable base and carry the most external risk.

---

## 6. Licensing risks & third-party considerations

| Risk | Detail | Mitigation |
|---|---|---|
| **Own code licence** | Spec says GPL-3.0-or-later "where appropriate". Mixed licensing is fine, but be deliberate per component. | `LICENSE` (GPL-3.0) for original code; note exceptions in `COPYRIGHT.md`. |
| **Debian packages** | Each `.deb` carries its own licence; the ISO is a compilation. We do not claim ownership of upstream code. | `THIRD_PARTY_LICENSES/` + SBOM at release; `LEGAL_COMPLIANCE.md` states Magnesium is not an official Debian product. |
| **Firmware (non-free-firmware)** | Firmware blobs are non-free; redistribution is allowed by Debian but must be documented. Some firmware (e.g. Broadcom) has stricter terms. | Include only firmware Debian itself redistributes; list in `THIRD_PARTY_LICENSES/`; never add firmware from other sources. |
| **Waydroid / AOSP** | Waydroid is Apache-2.0; AOSP images are FOSS. **GApps images are proprietary and must not be bundled or linked as "included".** | Ship FOSS images only. If GAPPS support is ever offered, it is a user-downloaded, user-accepted separate step. |
| **Wine** | LGPL-2.1 — fine to ship. Wine itself does not include Windows DLLs; some apps need them (user-supplied). | Never bundle Windows DLLs or fonts. |
| **Windows VM** | Windows media, licence, and virtio-win drivers are not ours to redistribute. | User supplies media; default to e1000 NIC so no extra drivers are needed. |
| **Fonts** | Must be OFL/Apache-licensed (e.g. Noto, DejaVu, Inter). No proprietary fonts. | Pick one OFL family in M0; record licence in `THIRD_PARTY_LICENSES/`. |
| **Android 4.1.2 dialog reference** | Usability inspiration only. No copied assets, code, or exact visuals. | Original implementation; document the reference as inspiration, not derivation. |
| **Trademarks** | "Powered by Debian GNU/Linux" is fine; implying endorsement is not. "Android" and "Windows" names must be used descriptively (compatibility), not as product names implying affiliation. | Legal review of branding before M6; subsystem names stay "Magnesium Android/Windows" with "based on Waydroid/Wine" attribution. |
| **SBOM** | Required by spec. | Generate CycloneDX SBOM from the package list at release time (CI artifact). |

---

## 7. Hardware compatibility risks

| Risk | Impact | Mitigation |
|---|---|---|
| **No binder in Debian kernel** | Waydroid fails to start (M8b blocker). | Binder DKMS package; verify on every kernel update; gate M8b on a preflight check (`/dev/binder*` exists). |
| **Old GPUs / no hardware accel** | Wayland compositor needs GPU or falls back to llvmpipe (slow, high CPU). | Test in QEMU with `virtio-gpu` and llvmpipe; low-resource mode forces opaque rendering; never promise hardware before testing (per spec). |
| **Wi-Fi firmware missing** | No network on many laptops → install/update/FirstRun offline paths break. | `non-free-firmware` enabled; common firmware packages included; offline setup path tested. |
| **32-bit Wine** | i386 multiarch doubles some library footprint; older CPUs without 64-bit support are out of scope anyway (Debian 13 is amd64-only). | Wine64 default; Wine32 opt-in. Document minimum CPU honestly. |
| **KVM unavailable** | Windows VM needs hardware virtualization; many VMs/old PCs lack it. | Detect `/dev/kvm`; hide the VM option gracefully when unavailable. |
| **Low RAM (2–4 GB)** | Shell + subsystems can exceed memory; Waydroid especially. | Minimal base, no background indexing/telemetry; subsystems off by default; document realistic minimums after testing. |
| **Secure Boot** | Custom GRUB/boot menu can break the shim chain. | Keep Debian shim-signed GRUB; custom boot UI only via signed components. |
| **UEFI vs Legacy BIOS** | Spec: UEFI first, Legacy later. | M1 targets UEFI (OVMF in QEMU); Legacy BIOS is a later stretch goal, not a blocker. |
| **Display scaling / HiDPI** | GTK4 handles scaling, but shell components must be tested at 100%/150%/200%. | M2 exit criteria include scaling checks. |

---

## 8. Recommended first milestone: M1 — Bootable live ISO (console)

**Why this first:** everything else — desktop, MGX, FirstRun, subsystems — sits on top of a bootable Debian base. M1 is small, fully testable in a VM, and proves the build pipeline (live-build config, package list, CI) before any UI code exists. It also follows the spec's "small, testable stages" rule: no desktop, no dialogs, no packaging yet.

**What M1 delivers:**

1. `build/live-build/` config + `build/package-lists/minimal.list` (the §4 package set).
2. `build/scripts/build-iso.sh` — one command builds the ISO.
3. `build/scripts/test-boot.sh` — boots the ISO in QEMU, waits for a login prompt, runs a smoke test (`systemctl is-system-running`, `ip link`, `ls /dev/kvm` report).
4. CI workflow that builds the ISO and runs the boot test on every push.
5. `docs/BUILD.md` — how to build and test, written for beginners.

**Exit criteria:**

- ISO boots in QEMU (UEFI/OVMF) to a console login within a reasonable time.
- `systemctl is-system-running` reports `running` (or `degraded` only for known-benign reasons).
- Network interface comes up (DHCP in QEMU).
- The same script builds the same ISO on a clean machine/CI runner.
- No ISO or build artifacts committed to git.

**Explicitly out of scope for M1:** desktop environment, Vapor Glass UI, MGX, FirstRun, installer image, subsystems, splash theming. Those are M2+.

**Suggested M1 sub-steps (one at a time, with confirmation between each, per §20):**

1. M1.1 — Repo scaffolding (M0): legal docs, tokens file, logo, `docs/BUILD.md` skeleton.
2. M1.2 — live-build config + minimal package list; first ISO build on a local machine.
3. M1.3 — QEMU boot test script; fix boot issues until the smoke test passes.
4. M1.4 — CI workflow (build + boot test on push).

---

## Open decisions needed before implementation

1. **Compositor strategy** — approve Phase 1 = labwc + shell components (recommended), or insist on a custom compositor from the start (much larger scope)?
2. **Binder DKMS** — approve shipping a DKMS module package for Waydroid (recommended), or drop Magnesium Android from v1?
3. **Font choice** — pick an OFL font family for M0 (e.g. Noto Sans / Inter).
4. **Default filesystem** — ext4 (recommended) vs btrfs from the start?
5. **Wine32** — include as opt-in from the beginning, or Wine64 only in v1?

*Update 2026-12-23: all five open decisions are confirmed — labwc Phase 1,
Android deferred from v1, Noto Sans (OFL), ext4 default, Wine64-only.
See `docs/DECISIONS.md`. M0/M1.1 scaffolding and the M1.2 console ISO recipe
are complete. M1.2 still requires a real Debian 13 build and boot test;
M1.3 will add the automated QEMU smoke test.*
