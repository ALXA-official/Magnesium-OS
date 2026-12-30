# Security Policy

## Reporting a vulnerability

Please report security issues privately through GitHub:
**Security → Report a vulnerability** on this repository
(GitHub Security Advisories). Do not open a public issue for
unpatched vulnerabilities.

Include: affected version, steps to reproduce, and impact.

## Supported versions

Magnesium OS is pre-release. Security fixes target the current
development branch until the first stable release.

## Security principles

- Least privilege: the FirstRun UI never runs as root; privileged
  work goes through a restricted, polkit-gated D-Bus service with
  validated operations only.
- Signed updates: SafeUpdate verifies package signatures and
  integrity before installing.
- Minimal attack surface: no unnecessary background services,
  no telemetry, optional subsystems disabled by default.
- Secure Boot: the Debian shim-signed GRUB chain is preserved.
