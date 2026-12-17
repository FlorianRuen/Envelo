# Architecture Decision Records

Each file records one decision: the context, what was decided and what it
implies. When a decision changes, add a new record that supersedes the old
one instead of rewriting history.

| # | Decision | Status |
|---|---|---|
| [0001](0001-flutter-monorepo.md) | Flutter, one codebase, pub workspace | Accepted |
| [0002](0002-money-and-dates.md) | Money in integer minor units, dates without time | Accepted |
| [0003](0003-budget-model.md) | Envelope budget model | Accepted; status line superseded by 0010 |
| [0004](0004-recurring-operations.md) | Recurring operations, posted automatically | Accepted |
| [0005](0005-sync-and-encryption.md) | Encrypted sync through per-device change logs | Accepted, phase 2 |
| [0006](0006-distribution-and-updates.md) | GitHub Releases and in-app updates | Accepted; daily check superseded by 0016 |
| [0007](0007-license.md) | GPL-3.0-only | Accepted |
| [0008](0008-bank-statement-import.md) | Bank exports read from a file, on the device | Accepted; test files superseded by 0009 |
| [0009](0009-synthetic-bank-fixtures.md) | Bank export test files are synthetic, in the layouts of real exports | Accepted |
| [0010](0010-status-when-used-in-full.md) | An envelope used exactly in full is on track | Accepted; near-the-limit threshold superseded by 0014 |
| [0011](0011-local-notifications.md) | Local notifications with flutter_local_notifications | Accepted |
| [0012](0012-opening-links.md) | Web links open in another app, with url_launcher | Accepted |
| [0013](0013-yearly-spending.md) | Yearly and irregular spending: set-aside envelopes that carry their balance over | Accepted |
| [0014](0014-near-the-limit-from-spending.md) | Near the limit is about spending, planned payments set aside | Accepted |
| [0015](0015-izzyondroid-and-f-droid.md) | IzzyOnDroid and F-Droid, after an update check that is off by default | Accepted |
| [0016](0016-update-check-with-consent.md) | Envelo looks for updates only once the person has said yes | Accepted |


To add one, copy [TEMPLATE.md](TEMPLATE.md) and take the next number. What
a single feature does goes in a [spec](../specs/README.md) instead.
