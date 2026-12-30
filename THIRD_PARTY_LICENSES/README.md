# Third-Party Licences

Every third-party component used by Magnesium OS is listed here with
its licence. An entry must exist **before** the component ships in a
release.

## Current entries

| Component | Licence | Notes |
|---|---|---|
| Noto Sans (planned UI font) | SIL Open Font License 1.1 | Font files not yet added; see `docs/DECISIONS.md`. |
| Debian 13 packages (kernel, systemd, labwc, GTK, …) | Various (see each package's `copyright` file) | Included via APT; full list generated as an SBOM at release time. |

## Rules

- Never add a component without recording its licence here.
- Never bundle proprietary assets (GApps, Windows files, proprietary
  fonts/artwork). See `LEGAL_COMPLIANCE.md`.
