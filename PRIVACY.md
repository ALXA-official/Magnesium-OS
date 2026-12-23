# Privacy

Magnesium OS is designed to work without accounts, tracking, or telemetry.

## What we do not do

- No telemetry or usage analytics.
- No advertising or tracking identifiers.
- No mandatory online accounts.
- No background uploads of user data.

## What stays on your device

- Setup state (`/var/lib/magnesium/first-run/state.json`) is local.
- Package metadata and update checks happen only when you ask
  (or when you enable automatic updates yourself).
- Optional subsystems (Android, Windows) are off until you install them.

## Network use

- The system contacts Debian mirrors only for package updates and
  firmware you choose to install.
- FirstRun works fully offline; subsystem installation can be
  deferred or done later through MGX.

## Your data

- Recovery tools never overwrite personal files without your explicit
  consent (see `docs/ARCHITECTURE_REVIEW.md` §14).
