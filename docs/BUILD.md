# Building Magnesium OS

This guide explains how to build and test Magnesium OS images.
It is written for beginners: every step says what it does and why.

## What M1.2 provides

M1.2 adds a console-only, Debian 13 (Trixie) live ISO recipe:

- `build/live-build/auto/config` — the image settings.
- `build/live-build/auto/build` and `auto/clean` — small live-build wrappers.
- `build/live-build/config/package-lists/minimal.list.chroot` — the packages.
- `build/scripts/build-iso.sh` — one-command ISO build.

The image targets **amd64**, uses **`minbase`**, disables **`Recommends`**,
and includes no desktop environment, browser, office suite, game, or media
player. It has a hybrid BIOS/UEFI boot layout; the installer and Vapor Glass
are not part of this milestone.

## Prerequisites

Use a **Debian 13 (Trixie), 64-bit** machine or virtual machine. VirtualBox
is fine for this. You need:

- Root access or `sudo`.
- Internet access to Debian mirrors.
- About 10–15 GB of free disk space for packages and build files.
- The `live-build` package.

Install the build tool inside the Debian 13 VM:

```sh
sudo apt update
sudo apt install live-build
```

QEMU is not needed to build the ISO. The automated QEMU test is M1.3.

## Build the ISO

From the repository root inside the Debian 13 VM:

```sh
sudo build/scripts/build-iso.sh
```

The script checks for `live-build` and root privileges, copies the committed
recipe into an ignored work directory, runs `lb config` and `lb build`, and
prints the resulting ISO path.

The ISO is normally named:

```text
build/live-build/work/magnesium-amd64.hybrid.iso
```

Use the exact path printed by the script if `live-build` chooses a different
name.

**Clean-build behavior:** the script recreates `build/live-build/work/` on
each run. That directory is generated and ignored by Git; do not put personal
files there. A clean build may download packages again.

## Check the scripts without building

These checks do not create an ISO:

```sh
sh -n build/scripts/build-iso.sh
sh -n build/live-build/auto/config
sh -n build/live-build/auto/build
sh -n build/live-build/auto/clean
python3 -m json.tool ui/tokens/vapor-glass.json >/dev/null
```

## Try the ISO in VirtualBox (manual)

After a successful build:

1. Open the VM's **Settings → Storage**.
2. Attach the printed ISO as an optical drive.
3. Enable **UEFI** firmware if your VirtualBox VM supports it.
4. Boot the VM from the optical drive.
5. Wait for a console login. A desktop is not expected in M1.2.

If the boot menu appears, select its default entry. The `quiet` kernel
argument only reduces kernel messages; it does not hide a boot failure.
Stop the VM when testing is finished.

The automated `build/scripts/test-boot.sh` smoke test is **M1.3** and does
not exist yet.

## Rules

- Never commit ISO images, kernel binaries, or build output to git.
  `.gitignore` ignores ISOs and `build/live-build/work/`.
- Builds should be reproducible from the committed recipe.
- Do not add desktop or application packages until their milestones.
