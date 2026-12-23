# Legal Compliance

This document records how Magnesium OS handles licences and legal
obligations. It is a project policy summary, not legal advice.

## 1. Our own code

- Original code: GPL-3.0-or-later (see `LICENSE`, `COPYRIGHT.md`).
- Exceptions must be declared in the file itself and in `COPYRIGHT.md`.

## 2. Third-party components

- Every third-party component gets an entry in `THIRD_PARTY_LICENSES/`
  before it is included in a release.
- A CycloneDX SBOM is generated at release time.

## 3. Firmware

- Debian 13 firmware lives in the `non-free-firmware` component.
- We include only firmware packages that Debian itself redistributes.
- Firmware is documented in `THIRD_PARTY_LICENSES/`; it is not ours.

## 4. Never bundled

The following are never included in Magnesium OS images or packages:

- Google Mobile Services / GApps images
- Windows installation media, Windows DLLs, or Windows fonts
- The virtio-win driver ISO
- Proprietary fonts or artwork from any source

## 5. Fonts

- UI font: Noto Sans (SIL Open Font License 1.1).
- Only OFL/Apache-licensed fonts may be used.

## 6. Names and trademarks

- "Powered by Debian GNU/Linux" may be used; implying Debian
  endorsement is not allowed.
- Subsystems are named "Magnesium Android" and "Magnesium Windows"
  with clear "based on Waydroid / Wine" attribution.
- The Android 4.1.2 dialog style is a usability reference only —
  no copied assets, code, or exact visuals.
