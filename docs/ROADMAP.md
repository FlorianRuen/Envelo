# Roadmap

## Now

_Last updated: 2026-12-07._ Update this section in every pull request that
changes it, as it will be once the pull request is merged.

- **State**: phase 1 is on `main` (#7 to #10): the offline Android app is
  complete. No release has been published yet.
- **Next, maintainer**: tag `v0.1.0` ([RELEASING.md](RELEASING.md)), check
  the published release, install it on a phone.
- **Next, agents**: write the spec for phase 2 encryption, then the change
  log and merge, then the Google Drive backend.
- **Waiting**: a second release (`v0.1.1`) to test the in-app update end to
  end on a real device.

## Statuses

| Status | Meaning | Next step |
| --- | --- | --- |
| `to spec` | Planned, nothing written yet. | Write a spec ([docs/specs](specs/README.md)). |
| `spec draft` | Spec in a pull request, or with open questions. | The maintainer answers the questions and merges the spec. |
| `ready` | Spec `Accepted` and merged, or no spec needed. | Implement it. |
| `in progress` | Implementation pull request open. | Review, merge. |
| `done` | Merged. The release that ships it is noted when there is one. | – |
| `blocked` | Cannot move; the reason is in the notes. | Remove the blocker. |

Rules:

- Only a `ready` item can be implemented.
- Every item links its spec and its pull requests as soon as they exist.
- An item too big for one pull request is split into rows here.
- Ideas that are not planned stay under [Later](#later), without a status.

## Phase 0: foundations ✅

Merged in #1.

- Architecture decisions ([ADRs](adr/README.md))
- Pub workspace: `packages/envelo_core` + `app/`
- Budget engine in pure Dart, tested: money, dates, periods, allocations over
  time, recurring rules, period summary
- App shell: navigation, light/dark/system theme, French and English
- Continuous integration: format, analyze, tests, Android build

## Phase 1: usable on Android, offline ✅

Merged in #7 to #10. No spec: built from the ADRs, before specs existed.

| Item | Status | PR |
| --- | --- | --- |
| `packages/envelo_data`: SQLite storage (drift), migrations | `done` | #7 |
| Setup assistant: language, currency, household and incomes, period start day, envelopes from a template, existing subscriptions | `done` | #8 |
| Envelopes: create, edit, reorder, archive; allocation changes | `done` | #8 |
| Transactions: quick add (amount, envelope, description, expense or refund), edit, delete with undo, list per period | `done` | #8 |
| Recurring operations: fixed or per-month prices, automatic posting and catch-up | `done` | #8 |
| Home: left to allocate, envelopes with progress, upcoming payments, daily allowance, days until the next period | `done` | #8 |
| Browse past periods | `done` | #8 |
| Backup and restore to a file | `done` | #8 |
| Signed release APKs on GitHub, in-app updater | `done` | #9 |
| User guide (French and English) | `done` | #10 |

### Follow-ups

| Item | Status | Notes |
| --- | --- | --- |
| First release, `v0.1.0` | `ready` | Maintainer: push the tag. |
| In-app update tested on a real device | `blocked` | Needs a second release to update to. Check the permission screen and the system installer. |

## Phase 2: sync and desktop

Design: [ADR 0005](adr/0005-sync-and-encryption.md). Order: encryption, then
change log and merge, then the backend; desktop is independent.

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Encryption: passphrase, data key, recovery key | `to spec` | – | – | Argon2id parameters, key wrapping, what happens when both are lost. |
| Per-device change logs and merge | `to spec` | – | – | Hybrid logical clocks, field-level last write wins, tombstones, snapshots. |
| Google Drive backend | `to spec` | – | – | `SyncBackend` interface, `drive.appdata` scope, OAuth client id, no Play Services requirement. |
| Linux, Windows and macOS builds | `to spec` | – | – | Packaging, signing, how desktop gets updates ([ADR 0006](adr/0006-distribution-and-updates.md) covers Android only). |

## Phase 3: comfort

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Web version (PWA) | `to spec` | – | – | Storage in the browser, sync. |
| Charts and reports | `to spec` | – | – | |
| Notifications: upcoming payment, envelope at 80 % | `to spec` | – | – | |
| App lock (PIN, biometrics), hide amounts | `to spec` | – | – | |

## Later

Not planned yet. Moving one of these into a phase is the maintainer's call.

- Accounts and reconciliation, CSV/OFX import, split transactions
- Rollover and savings envelopes, spreading yearly payments
- WebDAV / Nextcloud / local folder sync, F-Droid build
- Several budgets, more languages and currencies, home-screen widget
- Moving the period start off weekends and bank holidays
