# Roadmap

## Now

_Last updated: 2026-12-17._ Update this section in every pull request that
changes it, as it will be once the pull request is merged.

- **State**: [`v0.7.0`](https://github.com/FlorianRuen/Envelo/releases/tag/v0.7.0)
  is the latest release (2026-12-12), made after the maintainer tested
  v0.6.0: Home and envelope cards that say what is left, spent and to
  come, no per-day figure on Home, planned payments no longer a warning
  ([spec 0019](specs/0019-home-envelope-cards.md),
  [ADR 0014](adr/0014-near-the-limit-from-spending.md), #134, #135,
  #136); every envelope can be chosen in the import, empty envelopes
  leave Home, recurring payees leave To check
  ([spec 0017](specs/0017-import-every-envelope-empty-hidden.md), #131,
  #132); recurring kinds and payments in instalments, with schema 4
  ([spec 0018](specs/0018-recurring-kinds-instalments.md), #133).
  The maintainer asked for no questions before testing: the decisions of
  specs 0017 to 0019 and ADR 0014, and the interpretations listed in PRs
  #144 and #147, are the agent's, accepted in advance, to review after
  testing.
  A launch to find testers is prepared for after `v0.8.0`: the README
  invites testers (#152, done), [LAUNCH.md](LAUNCH.md) holds the channels
  and the draft posts (#154, done; posts do not say how Envelo is built).
  Distribution is decided in
  [ADR 0015](adr/0015-izzyondroid-and-f-droid.md) (#153). On `main`, not
  released yet: the opt-in update check
  ([spec 0020](specs/0020-opt-in-update-check.md),
  [ADR 0016](adr/0016-update-check-with-consent.md), #159), and a
  reproducible release build, checked in CI (#160). F-Droid (#161) waits
  for a release with both.
- **Next, maintainer**: install `v0.7.0` on a phone over v0.6.0 and test
  what tests cannot reach: the update of a real budget to schema 4
  (subscriptions stay subscriptions, the rest become direct debits), Home
  and the envelope cards with real spending, a payment in instalments
  over several months, the quick start and the Settings import with real
  exports. Review the decisions above; each change becomes an issue.
  Release `v0.8.0` (opt-in update check; the first release built with
  `tool/build_release_apks.sh`, so check the release workflow's run and
  the APKs' signatures closely), then check on the phone that the update
  from v0.7.0 keeps the update check on, and slide 4 after a Reset
  everything.
  Decide whether the Reproducible build check becomes required on `main`.
  Choose whether to specify yearly spending (#117) from ADR 0013.
  Make the Screenshots check required on `main` (#61, spec 0001, AC10).
  For the launch (social preview, description and topics are set): ask
  IzzyOnDroid with the draft
  in [LAUNCH.md](LAUNCH.md#repository-requests) and record their answer;
  after `v0.8.0`, post following LAUNCH.md and record each post there.
  Renovate merges its green PRs by itself (#171): look only at the red
  ones, and check that the first one that changes a `pubspec.yaml` goes
  through (see [CONTRIBUTING.md](../CONTRIBUTING.md#dependencies)).
- **Next, agents**: the issues the maintainer opens after testing, and
  the reported bugs (`bug` issues, see
  [AGENTS.md](../AGENTS.md#fixing-bugs)). After `v0.8.0`: prepare the
  F-Droid recipe (#161), and settle how `libsqlite3.so` is built (the
  `sqlite3` package downloads it prebuilt; F-Droid may want it built from
  source, see [RELEASING.md](RELEASING.md#reproducible-build)). The other
  items to spec are for the maintainer to choose.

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
- Every item links its issue, its spec and its pull requests as soon as
  they exist. The issue is where the item is discussed and followed; this
  page is the overview.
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
| Release notes from a changelog, in English and French (#46) | `done` | [Spec 0007](specs/0007-release-notes-changelog.md), implemented in three parts: the changelog files and their CI check (#82), the release workflow (#83), What's new in the app's language with the skipped versions (#87). Needed before the release after `v0.2.0` (whose notes were written by hand): the app shows the notes to people before they update, and today they are GitHub's generated list of pull requests, for developers, in English, shown as raw Markdown. Decided (2026-12-07): notes in English and French. For the spec: a `CHANGELOG.md` written for users and filled in by each pull request; the release workflow publishing the version's section; both languages in the notes or only the app's language; showing Markdown in the app. Released in `v0.4.0`. |
| In-app update tested on a real device | `done` | 2026-12-08: the maintainer updated a phone from `v0.1.0` to `v0.2.0` with the in-app updater; it worked. |
| Dependencies and CI actions up to date | `done` | Renovate set up (#15, #29, #32, #34). Actions (#23), Flutter 3.50.2 and the Android build toolchain (#30, #17), Dart packages (#31, #18). On the Dependency Dashboard, waiting on Flutter: `test` (needs a newer `test_api` than `flutter_test` pins) and `androidx.core` (needs compileSdk 37). |

## UI refresh

Decided (2026-12-07): a "calm fintech" look (lots of air, big readable
numbers, soft cards, one accent colour, subtle motion), and a quick-start
onboarding with the rest suggested later. Screenshots first, so that every
redesign pull request shows its screens before and after.

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Screenshots generated from the app: rendering and the CI check | `done` | [0001](specs/0001-generated-screenshots.md) | #35 | Part 1 of 3, released in `v0.2.0`. |
| Screenshots: gallery in the READMEs | `done` | [0001](specs/0001-generated-screenshots.md) | #36 | Part 2 of 3, released in `v0.2.0`. |
| Screenshots: "Screens" section of the release notes (#47) | `done` | [0001](specs/0001-generated-screenshots.md) | #83 | Part 3, with the release notes from a changelog: built by the same workflow step ([spec 0007](specs/0007-release-notes-changelog.md), R10). Released in `v0.4.0`. |
| Design language: typeface, colours and themes, spacing | `done` | [0002](specs/0002-design-language.md) | #38 | Part 1 of 3: Manrope, green-teal accent, envelope palette, contrast check. Released in `v0.2.0`. |
| Design language: shared widgets, rounded envelope icons, motion | `done` | [0002](specs/0002-design-language.md) | #39 | Part 2 of 3: hero amount, envelope card, progress bar, amount row and input, section header, empty state, sheet; 41 rounded icons; status words. Released in `v0.2.0`. |
| Design language: applied to the existing screens | `done` | [0002](specs/0002-design-language.md) | #40 | Part 3 of 3: widgets and rounded icons on every screen, no page animation when animations are off, a check at 200 % text size. Released in `v0.2.0`. |
| Onboarding: quick start in a few steps, the rest suggested from home (#48) | `done` | [0003](specs/0003-onboarding-quick-start.md) | #67, #72 | Welcome and three steps (#67); the "Finish setting up" card on Home and the screenshots of each step (#72). Changes the setup decided for phase 1 (household asked up front). First name required. Released in `v0.3.0`. |
| Modern screens: tokens, floating navigation and home | `done` | [0004](specs/0004-modern-screens.md) | #42 | Part 1 of 3: eyebrows, radii, inverted pills, near-black dark theme; floating bar with "+"; home in tiles with an envelope grid; settings from home. Released in `v0.2.0`. |
| Modern screens: add expense with keypad and effect line | `done` | [0004](specs/0004-modern-screens.md) | #43 | Part 2 of 3: full screen, in-app keypad, what will be left in the envelope, envelope tiles, quick dates, note; editing and deleting on the same screen. Released in `v0.2.0`. |
| Modern screens: settings with the household card, transactions by day | `done` | [0004](specs/0004-modern-screens.md) | #44 | Part 3 of 3: settings as rounded rows under a household card; transactions with a summary, a day strip, filter pills, days with their total, and search. Released in `v0.2.0`. |
| Other screens redesigned: Envelopes, an envelope's screen, the envelope editor (#49) | `done` | [0008](specs/0008-envelopes-recurring-editors.md) | #90 | Part 1 of 3, in the style of spec 0004: Envelopes with the TO ALLOCATE tile, rows reordered by a long press, archived envelopes folded; a screen per envelope (left, recurring, transactions of the period); the envelope editor full screen. Released in `v0.4.0`. |
| Other screens redesigned: Recurring and its editor (#49) | `done` | [0008](specs/0008-envelopes-recurring-editors.md) | #92 | Part 2 of 3: Recurring with its two tiles and the payments grouped THIS PERIOD / LATER / ENDED (folded); the recurring payment editor full screen, with envelope tiles and day pills, and its delete button. Released in `v0.4.0`. |
| Other screens redesigned: Household and the income editor (#49) | `done` | [0008](specs/0008-envelopes-recurring-editors.md) | #95 | Part 3 of 3: INCOME THIS PERIOD first, then one card per person with their incomes (pay day, amount received) and "Add an income", a card for the incomes of no one in particular; the income editor full screen, with the amount in large type and pay day pills. Released in `v0.4.0`. |
| Logo and app icon (#50) | `done` | [0005](specs/0005-logo-and-app-icon.md) | #71 | Draft E (an open envelope, a gold coin going in); the launch screen follows the theme; the mark on Welcome and in About. Not checked on a phone yet: launcher masks, themed icon, launch screen. Released in `v0.3.0`. |
| Intro slides on first launch (#69) | `done` | [0006](specs/0006-intro-slides.md) | #74 | Four slides with moving pictures before Welcome, on the first launch only, no skip: envelopes, recurring, private, free and up to date. The same points as a page in About. Released in `v0.3.0`. |

## Bank import

Decided (2026-12-11): read a bank's CSV or OFX export, on the device, to
set up the budget from what really happened: each envelope's allocation,
the recurring payments, the income amounts. The first version imports no
transaction (that is in "Later"). Design:
[ADR 0008](adr/0008-bank-statement-import.md). Taken out of "Later" for the
`v0.4.0` milestone.

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Set up from a bank export: ADR and spec (#78) | `done` | [0009](specs/0009-bank-statement-import.md) | #81 | Spec accepted and ADR 0008 accepted with the maintainer's answers (2026-12-11). Crédit Mutuel and BoursoBank layouts checked on real exports; fixtures are synthetic files built from them. |
| Bank export: `packages/envelo_import`, CSV and OFX readers | `done` | [0009](specs/0009-bank-statement-import.md) | #84 | Part 1 of 5. Checked on the maintainer's real Crédit Mutuel and BoursoBank exports (kept out of the repository): every line read, the CSV and the OFX of one account merged without duplicates. Released in `v0.4.0`. |
| Bank export: payee, placement, amounts per period, recurring and salaries in `envelo_core` | `done` | [0009](specs/0009-bank-statement-import.md) | #85 | Part 2 of 5. Pure functions, tested with the spec's two examples. Released in `v0.4.0`. |
| Bank export: schema version 2 (payee rules), applying and undoing | `done` | [0009](specs/0009-bank-statement-import.md) | #86 | Part 3 of 5. Migration from 1 tested with data; backups version 2, version 1 still read. Released in `v0.4.0`. |
| Bank export: Settings → Import, review, apply and undo, user guide | `done` | [0009](specs/0009-bank-statement-import.md) | #88 | Part 4 of 5. Widget tests on synthetic exports; not yet tried on a phone with real files. Released in `v0.4.0`. |
| Bank export: quick start from a bank export | `done` | [0009](specs/0009-bank-statement-import.md) | #89 | Part 5 of 5. Amends spec 0003 (a button on Welcome). Spec 0009 `Implemented` when it merges. Released in `v0.4.0`. |
| Import: fewer lines to place, more envelopes (#98) | `done` | [0010](specs/0010-import-fewer-lines-more-envelopes.md) | #106 | After trying `v0.4.0` with real exports: envelopes sized from the last full period, the whole files for recurring payments and income; lines to check asked per payee, with "Put the rest in Misc"; Taxes, Loans and credits, Insurance and Bank fees envelopes created when lines go there; card payments to insurers and loans found as recurring. Amends spec 0009. Released in v0.5.0. |

## Distribution

Decided (2026-12-17): be listed in the F-Droid clients, where people look
for free Android apps, with one APK and one key everywhere. Design:
[ADR 0015](adr/0015-izzyondroid-and-f-droid.md), which builds on
[ADR 0006](adr/0006-distribution-and-updates.md).

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| IzzyOnDroid and F-Droid: ADR and fastlane metadata (#153) | `in progress` | – | #157 | ADR 0015 accepted with the maintainer's answers: option A, our signature, an exception asked to F-Droid, the universal APK kept. Fastlane metadata in English and French, icon and screenshots rendered by CI. |
| Update check: opt-in, off by default (#159) | `done` | [0020](specs/0020-opt-in-update-check.md) | #163, #166 | Spec accepted and [ADR 0016](adr/0016-update-check-with-consent.md) (supersedes the daily check of ADR 0006): the question on slide 4 of the intro, a switch in Settings, phones updated from v0.7.0 keep checking. Needed by both repositories. Ships in `v0.8.0`. |
| Ask IzzyOnDroid | – | – | – | For the maintainer, on Codeberg, saying that Envelo is written with an AI agent: their policy rejects that. Draft in [LAUNCH.md](LAUNCH.md#repository-requests). Their answer decides whether Envelo is submitted once #159 ships. |
| Reproducible release build (#160) | `done` | – | #165 | No spec: build only. `tool/build_release_apks.sh` builds in a fixed directory; the Reproducible build check builds twice, from two checkout paths, and compares the APKs without their signatures ([RELEASING.md](RELEASING.md#reproducible-build)). |
| Submit to F-Droid, with an exception to the six months (#161) | `blocked` | – | – | Waits for a release with #159 and #160 (`v0.8.0`), and for how `libsqlite3.so` is built (prebuilt today). The recipe calls `tool/build_release_apks.sh`. The merge request is the maintainer's. |

## Phase 2: sync and desktop

Design: [ADR 0005](adr/0005-sync-and-encryption.md). Order: encryption, then
change log and merge, then the backend; desktop is independent.

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Encryption: passphrase, data key, recovery key (#51) | `to spec` | – | – | Argon2id parameters, key wrapping, what happens when both are lost. |
| Per-device change logs and merge (#52) | `to spec` | – | – | Hybrid logical clocks, field-level last write wins, tombstones, snapshots. |
| Google Drive backend (#53) | `to spec` | – | – | `SyncBackend` interface, `drive.appdata` scope, OAuth client id, no Play Services requirement. |
| Linux, Windows and macOS builds (#54) | `to spec` | – | – | Packaging, signing, how desktop gets updates ([ADR 0006](adr/0006-distribution-and-updates.md) covers Android only). |

## Phase 3: comfort

| Item | Status | Spec | PR | Notes |
| --- | --- | --- | --- | --- |
| Web version (PWA) (#55) | `to spec` | – | – | Storage in the browser, sync. |
| Notifications: upcoming payment, envelope at 80 % (#57) | `done` | [0012](specs/0012-notifications.md) | #109, #110 | Local only ([ADR 0011](adr/0011-local-notifications.md)): the day before a recurring payment with its effect on the envelope, an envelope near the limit after an automatic posting, subscription reminders. Off until turned on in Settings. Released in v0.5.0. |
| Charts and reports (#56) | `done` | [0013](specs/0013-charts-and-reports.md) | #107, #108 | A Reports screen from Home (spending per period against income over 6 or 12 periods, by envelope, averages against allocations) and the last 6 periods on each envelope's screen. Drawn by Envelo, no chart package. Released in v0.5.0. |
| Notifications: invitation and pace (#115) | `done` | [0015](specs/0015-notifications-invitation-and-pace.md) | #125, #127 | Amends spec 0012: a card on Home and a Turn on button in Settings while notifications are off (the phone's settings when Android blocks them, after #113); a pace, every day (at most one a day, the default), a weekly summary on Monday, or only what matters. Released in v0.6.0. |
| App lock (PIN, biometrics), hide amounts (#58) | `to spec` | – | – | |
| Settings: Data and backup, Support, About, Reset everything (#114) | `done` | [0014](specs/0014-settings-data-support-about.md) | #123, #124 | Import and backups move to a Data and backup page, with Reset everything (two confirmations, a backup offered first, back to the intro slides); a Support page (user guide, bug report with the version filled in, feature request, star); About with the logo, version, what Envelo does, source code and license. Links open in the browser ([ADR 0012](adr/0012-opening-links.md)). Released in v0.6.0. |
| Bank import: ignore the rest, insurers, Car, Gifts, health refunds, yearly payments (#116) | `done` | [0016](specs/0016-import-ignore-insurers-car-gifts.md) | #126, #128 | After trying v0.5.0 with real exports: "Ignore the rest"; insurance, loans and taxes never created as subscriptions; keywords also found past the label's 32nd character (Crédit Mutuel tax label); more insurers, health mutual insurers in Health; new import envelopes Car, Home, Clothing, Children, Pets, Holidays, Gifts (Gifts at 0 €, its lines left out); Taxes, Insurance and Gifts in the quick start; health refunds lower Health; "Looks yearly" suggestions. No schema change. Released in v0.6.0. |
| Import: every envelope can be chosen, empty envelopes hidden, recurring payees leave To check (#131, #132) | `done` | [0017](specs/0017-import-every-envelope-empty-hidden.md) | #142, #143, #144 | After trying v0.6.0: the import's sheets offer every envelope, the ones the import can create included (fixes #131); no more switches in the quick start's step 3 nor checkboxes on the envelopes the import creates, every one used is created, 0 € included; Home shows only the envelopes with an amount, a transaction or a payment due in the period, and Misc; Envelopes lists the others under "No amount"; a recurring payee leaves To check and its envelope is chosen from its Recurring row (#132). Amends specs 0003, 0004, 0008, 0009, 0010 and 0016. No schema change. Released in v0.7.0. |
| Subscriptions: commitment end date, renewal, reminder (#100) | `done` | [0011](specs/0011-subscriptions.md) | #104, #105 | The reminders (R9) come with spec 0012's pull request, which sets the spec `Implemented`. Released in v0.5.0. |
| Recurring: direct debit, subscription or instalments (#133) | `done` | [0018](specs/0018-recurring-kinds-instalments.md) | #145, #146, #147 | Every recurring payment is a direct debit, a subscription or instalments; Recurring becomes one list in three groups instead of All · Subscriptions. Instalments: a total in 2 to 60 monthly payments, the extra cents on the first, "2/4" and "Last instalment" on the payments, what is left to pay in the list. Schema 4: the kind replaces the subscription flag (migration, backup 4). Amends specs 0008 and 0011. Released in v0.7.0. |
| Yearly spending: set money aside and carry it over (#117) | `to spec` | – | – | Design: [ADR 0013](adr/0013-yearly-spending.md): set-aside envelopes with a yearly target and due date (or a fixed amount per period), a balance carried from period to period, counted apart from the daily allowance. Everyday envelopes unchanged. Not in a milestone: no code until the maintainer schedules it. |
| Home and envelope cards: clearer amounts, no per-day on Home, planned payments not a warning (#134, #135, #136) | `done` | [0019](specs/0019-home-envelope-cards.md) | #140, #141 | After testing v0.6.0. PER DAY and TO ALLOCATE leave Home; its card says spent, to come, "in envelopes", and the income with what is left to allocate; envelope cards say "x left" / "x over", "x spent of y" or "x spent · y to come"; every bar shows what is left; each envelope's screen gives its amount per day. Near the limit counts spending by hand only, planned payments set aside ([ADR 0014](adr/0014-near-the-limit-from-spending.md)); notifications follow. Amends specs 0004, 0008, 0012, 0015. No schema change. Released in v0.7.0. |

## Later

Not planned yet. Moving one of these into a phase is the maintainer's call.

- Import bank lines as transactions (after spec 0009; the import key is in
  [ADR 0008](adr/0008-bank-statement-import.md))
- Keep the calculation details of an allocation set from a bank export
  with the envelope (spec 0009, C11)
- Smarter placement of imported lines: a small model on the phone, never
  in the cloud (raised with [spec 0010](specs/0010-import-fewer-lines-more-envelopes.md));
  a heavy dependency, so an ADR first
- Accounts and reconciliation, split transactions, QIF and PDF import
- Rollover of everyday envelopes (option 1 of
  [ADR 0013](adr/0013-yearly-spending.md), not chosen; yearly spending is
  the set-aside envelopes of Phase 3)
- WebDAV / Nextcloud / local folder sync
- Several budgets, more languages and currencies, home-screen widget
- Moving the period start off weekends and bank holidays
- Home: a ring "84 € left of 1,445 €", per-envelope bars "278 / 320 €",
  a strip of the days expenses were noted (ideas from the prototypes of
  spec 0004)
- "What's new" shown once on the first launch after an update, from a copy
  of the changelog in the app ([spec 0007](specs/0007-release-notes-changelog.md), Q5)
- Bank import: recognise payments in instalments ("PAIEMENT 3X") and
  propose them as a plan ([spec 0018](specs/0018-recurring-kinds-instalments.md),
  non-goals)
