# Feature specifications

A spec says exactly what a feature does before anyone builds it: the
behaviour people see, the data it stores or syncs, the edge cases, and how
we will know it works. It is written for the maintainer, who decides, and
for whoever implements it, possibly another agent in another session.

## Spec or ADR?

| | ADR ([docs/adr](../adr/README.md)) | Spec (here) |
| --- | --- | --- |
| Answers | *Why* this approach, among others | *What* the feature does, precisely |
| Scope | A decision that shapes several features | One roadmap item |
| Example | "Sync through per-device change logs" | "Setting up sync: passphrase, recovery key, screens, errors" |
| Changes | Never rewritten; superseded by a new ADR | Updated while `Draft`; after that, a new spec or a dated amendment |

A spec follows the ADRs. If writing it shows that an ADR is wrong or
missing, stop and raise it: the ADR comes first.

## When a spec is needed

For any feature that changes what people see, what is stored or synced, or
the budget rules. Not for bug fixes, refactors without behaviour change,
tests, CI, dependency updates or documentation.

## Lifecycle

| Status | Meaning |
| --- | --- |
| `Draft` | Being written, or waiting for answers. Cannot be implemented. |
| `Accepted` | No open questions left, merged by the maintainer. Can be implemented. |
| `Implemented` | Its last implementation pull request is merged. |
| `Superseded by NNNN` | Replaced by another spec. Kept for history. |

- A spec goes in with its own pull request (`docs/spec-NNNN-<topic>`),
  before the code. The roadmap item moves to `spec draft`.
- Open questions are listed in the spec and asked to the maintainer. Their
  answers move to "Decisions", dated. A spec with open questions stays
  `Draft`.
- When the last question is answered, the spec becomes `Accepted` in the
  same pull request; the maintainer's merge confirms it. The roadmap item
  becomes `ready`.
- The implementation pull request that completes the spec sets it to
  `Implemented`. A deviation found while implementing is written in the
  spec, in "Decisions", with the maintainer's agreement, in that pull
  request.

## Files

- One file per spec: `NNNN-short-name.md`, numbered from `0001`, separate
  from ADR numbers. Take the next free number.
- Start from [TEMPLATE.md](TEMPLATE.md) and keep its sections in that
  order. A section that does not apply says "None" rather than
  disappearing, so that it is clear it was considered.
- Add the spec to the index below and link it from its roadmap item.

## Writing a good spec

Do:

- Describe behaviour from the person's side first: what they do, what they
  see, what happens to their money.
- Number the rules (R1, R2…) and the acceptance criteria (AC1, AC2…) so
  pull requests, tests and reviews can refer to them.
- Give concrete examples with real numbers: "Rent 800 €, period starting on
  the 25th: on 2 March, 300 € spent, 500 € available".
- Cover the edge cases: empty states, first launch, offline, errors,
  several devices, dates at the end of the month, rounding, very large
  amounts, archived envelopes, past periods.
- Say what is stored, what is synced and what is computed, and the
  migration if the schema changes.
- List every new user-facing string in English and French.
- Write acceptance criteria that a test or a person can check, one by one.
- Link the ADRs it relies on.

Don't:

- Decide a product question yourself: write it as an open question.
- Re-open what an ADR or an accepted spec already settles.
- Describe the implementation in detail: class names and file layout
  belong in the pull request. "Implementation notes" only records
  constraints and how to split the work.
- Grow the scope: what is left out goes in "Non-goals", or in the roadmap's
  "Later".
- Use vague words ("fast", "simple", "intuitive") without saying what they
  mean in that case.

## Index

| # | Spec | Status | Roadmap item |
| --- | --- | --- | --- |
| [0001](0001-generated-screenshots.md) | Screenshots generated from the app | Accepted | UI refresh |
| [0002](0002-design-language.md) | Design language: calm fintech | Implemented | UI refresh |
| [0003](0003-onboarding-quick-start.md) | Onboarding: quick start | Implemented | UI refresh |
| [0004](0004-modern-screens.md) | Modern screens: navigation, home, add expense, settings, transactions | Implemented | UI refresh |
| [0005](0005-logo-and-app-icon.md) | Logo and app icon | Implemented | UI refresh |
| [0006](0006-intro-slides.md) | Intro slides on first launch | Implemented | UI refresh |
| [0007](0007-release-notes-changelog.md) | Release notes from a changelog, in English and French | Implemented | Phase 1 follow-ups |
| [0008](0008-envelopes-recurring-editors.md) | Envelopes, recurring payments and editors in the new style | Implemented | UI refresh |
| [0009](0009-bank-statement-import.md) | Set up the budget from a bank export | Implemented | Bank import |
| [0010](0010-import-fewer-lines-more-envelopes.md) | Bank import: fewer lines to place, more envelopes | Implemented | Bank import |
| [0011](0011-subscriptions.md) | Subscriptions: commitment, renewal, reminder | Implemented | Phase 3 |
| [0012](0012-notifications.md) | Notifications: upcoming payments, envelopes, subscriptions | Implemented | Phase 3 |
| [0013](0013-charts-and-reports.md) | Charts and reports | Implemented | Phase 3 |
| [0014](0014-settings-data-support-about.md) | Settings: Data and backup, Support, About, Reset everything | Implemented | Phase 3 |
| [0015](0015-notifications-invitation-and-pace.md) | Notifications: an invitation to turn them on, and their pace | Implemented | Phase 3 |
| [0016](0016-import-ignore-insurers-car-gifts.md) | Bank import: ignore the rest, insurers, Car, Gifts, health refunds, yearly payments | Implemented | Phase 3 |
| [0017](0017-import-every-envelope-empty-hidden.md) | Import: every envelope can be chosen, empty envelopes hidden, recurring payees leave To check | Implemented | Phase 3 |
| [0018](0018-recurring-kinds-instalments.md) | Recurring: direct debit, subscription or instalments | Accepted | Phase 3 |
| [0019](0019-home-envelope-cards.md) | Home and envelope cards: clearer amounts, no per-day on Home, planned payments not a warning | Implemented | Phase 3 |
| [0020](0020-opt-in-update-check.md) | Update check: opt-in, off by default | Implemented | Distribution |
