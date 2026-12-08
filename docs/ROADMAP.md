# Roadmap

## Now

_Last updated: 2026-12-08._ Update this section in every pull request that
changes it, as it will be once the pull request is merged.

- **State**: phase 1 is released: [`v0.1.0`](https://github.com/FlorianRuen/Envelo/releases/tag/v0.1.0),
  the offline Android app. The maintainer is testing it on a phone.
- **Next, maintainer**: report what the first test finds as issues (bug
  report form); merge Renovate's dependency PRs as they come (when one
  fails at "Get dependencies, as locked", its `pubspec.lock` must be
  updated: see [CONTRIBUTING.md](../CONTRIBUTING.md#dependencies)).
- **Next, agents**: fix the reported bugs (`bug` issues, see
  [AGENTS.md](../AGENTS.md#fixing-bugs)). The [UI refresh](#ui-refresh)
  comes before phase 2: screenshots of every screen are rendered,
  checked by CI (#35) and shown in the READMEs (#36). The design
  language (spec 0002) is in place (#38, #39, #40); the maintainer found
  it too plain and approved prototypes of a more modern look (spec 0004):
  the floating navigation and home (#42), add expense with its keypad
  (#43), settings and transactions (#44) are done. The maintainer confirms
  the choices listed in spec 0004's Decisions. Next, the onboarding (spec
  0003), then the envelopes, recurring and editors in the same style.
  Before
  `v0.1.1`, the spec for release notes from a changelog (phase 1
  follow-ups).
- **Later, maintainer**: once the Screenshots check has passed a few pull
  requests without a random failure, make it required on `main` (spec
  0001, AC10).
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

Merged in #7 to #10, released in `v0.1.0`. No spec: built from the ADRs,
before specs existed.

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
| First release, `v0.1.0` | `done` | Published 2026-12-07. The release check misread apksigner 37's output and refused correctly signed APKs; fixed in #12 and #13. |
| Release notes from a changelog, in English and French | `to spec` | Needed before `v0.1.1`: the app shows the notes to people before they update, and today they are GitHub's generated list of pull requests, for developers, in English, shown as raw Markdown. Decided (2026-12-07): notes in English and French. For the spec: a `CHANGELOG.md` written for users and filled in by each pull request; the release workflow publishing the version's section; both languages in the notes or only the app's language; showing Markdown in the app. |
| In-app update tested on a real device | `blocked` | Needs a second release to update to. Check the permission screen and the system installer. |
| Dependencies and CI actions up to date | `done` | Renovate set up (#15, #29, #32, #34). Actions (#23), Flutter 3.50.2 and the Android build toolchain (#30, #17), Dart packages (#31, #18). On the Dependency Dashboard, waiting on Flutter: `test` (needs a newer `test_api` than `flutter_test` pins) and `androidx.core` (needs compileSdk 37). |

## UI refresh

Decided (2026-12-07): a "calm fintech" look (lots of air, big readable
numbers, soft cards, one accent colour, subtle motion), and a quick-start
onboarding with the rest suggested later. Screenshots first, so that every
redesign pull request shows its screens before and after.

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Screenshots generated from the app: rendering and the CI check | `done` | [0001](specs/0001-generated-screenshots.md) | #35 | Part 1 of 3. |
| Screenshots: gallery in the READMEs | `done` | [0001](specs/0001-generated-screenshots.md) | #36 | Part 2 of 3. |
| Screenshots: "Screens" section of the release notes | `ready` | [0001](specs/0001-generated-screenshots.md) | – | Part 3, with the release notes from a changelog if its spec is ready. |
| Design language: typeface, colours and themes, spacing | `done` | [0002](specs/0002-design-language.md) | #38 | Part 1 of 3: Manrope, green-teal accent, envelope palette, contrast check. |
| Design language: shared widgets, rounded envelope icons, motion | `done` | [0002](specs/0002-design-language.md) | #39 | Part 2 of 3: hero amount, envelope card, progress bar, amount row and input, section header, empty state, sheet; 41 rounded icons; status words. |
| Design language: applied to the existing screens | `done` | [0002](specs/0002-design-language.md) | #40 | Part 3 of 3: widgets and rounded icons on every screen, no page animation when animations are off, a check at 200 % text size. |
| Onboarding: quick start in a few steps, the rest suggested from home | `ready` | [0003](specs/0003-onboarding-quick-start.md) | – | Changes the setup decided for phase 1 (household asked up front). First name required. |
| Modern screens: tokens, floating navigation and home | `done` | [0004](specs/0004-modern-screens.md) | #42 | Part 1 of 3: eyebrows, radii, inverted pills, near-black dark theme; floating bar with "+"; home in tiles with an envelope grid; settings from home. |
| Modern screens: add expense with keypad and effect line | `done` | [0004](specs/0004-modern-screens.md) | #43 | Part 2 of 3: full screen, in-app keypad, what will be left in the envelope, envelope tiles, quick dates, note; editing and deleting on the same screen. |
| Modern screens: settings with the household card, transactions by day | `done` | [0004](specs/0004-modern-screens.md) | #44 | Part 3 of 3: settings as rounded rows under a household card; transactions with a summary, a day strip, filter pills, days with their total, and search. |
| Other screens redesigned: envelopes, recurring, editors | `to spec` | – | – | After spec 0004, in its style. |
| Logo and app icon | `to spec` | – | – | Separate from the design language (spec 0002, Q8). |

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
- Home: a ring "84 € left of 1,445 €", per-envelope bars "278 / 320 €",
  a strip of the days expenses were noted (ideas from the prototypes of
  spec 0004)
