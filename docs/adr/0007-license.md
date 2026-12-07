# 0007. GPL-3.0-only

- Status: Accepted
- Date: 2026-12-07

## Context

Permissive licenses (MIT, Apache-2.0) let anyone ship a closed version, for
example a copy with ads and trackers. For an app that handles personal
finances and promises privacy, improvements should stay open.

## Decision

Envelo is licensed under the **GNU General Public License v3.0 only**
(`GPL-3.0-only`). Anyone can use, study, modify and redistribute it; any
distributed modified version must be released under the same license, with
its source.

Contributions are accepted under the same license (inbound = outbound), with
no contributor license agreement.

## Consequences

- Compatible with F-Droid.
- Code copied from GPL-incompatible projects cannot be included.
- Code from other GPL projects can be reused if their notices are kept (for
  example GymMane requires the "Based on GymMane by InlitX" attribution).
