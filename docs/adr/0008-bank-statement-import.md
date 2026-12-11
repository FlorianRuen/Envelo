# 0008. Bank exports read from a file, on the device

- Status: Accepted; its sentence on test files is superseded by [0009](0009-synthetic-bank-fixtures.md)
- Date: 2026-12-11

## Context

Setting up a budget means guessing: how much goes on groceries, which
subscriptions come out each month, how much really comes in. The quick
start ([spec 0003](../specs/0003-onboarding-quick-start.md)) fills the
envelopes with a fixed share of the income, which is right for nobody in
particular. The person's bank already knows the answers: every French
bank lets its customers download their account history, for a month or
any date range, as CSV and usually also as OFX ("Money / Quicken").

Reading that file could set up the budget from what really happens: each
envelope's allocation from what was spent in it, the recurring payments,
the household's incomes. Later, the same reading could also bring the
bank lines in as transactions, so that nothing has to be noted by hand.

What makes the choice hard:

- **Privacy.** Envelo makes no network call except the release check
  ([ADR 0006](0006-distribution-and-updates.md)), and has no account and
  no server. Bank data is the most sensitive data a budget holds.
- **Formats.** There is no common CSV: each bank has its own columns,
  separator, decimal mark, date format, encoding and lines before the
  table, and they change without notice. OFX is a standard, but 1.x files
  are SGML (closing tags left out), 2.x files are XML, and banks fill
  `NAME` and `MEMO` differently.
- **Duplicates**, once lines become transactions: people export
  overlapping ranges, already noted some expenses by hand, recurring
  operations already posted others ([ADR 0004](0004-recurring-operations.md)),
  and, with sync ([ADR 0005](0005-sync-and-encryption.md)), two devices
  can import the same file.
- **Layers.** `envelo_core` holds every budget rule in pure Dart;
  `envelo_data` stores; `app/` displays. File formats are none of these.

## Options

### Where the data comes from

1. **A file the person downloads from the bank** (or its text, pasted).
   Works with every bank, offline, nothing leaves the phone. The person has
   to download the file.
2. **A bank connection through an aggregator** (open banking, DSP2
   providers). Automatic, but needs a server, a contract, fees, an account
   per person, and sends their bank data to a third party. Against
   Envelo's privacy rules; ruled out.
3. **PDF statements.** Every bank sends them, but each layout is
   different, changes over time, and reading them needs a heavy parser and
   guesswork on columns. Ruled out for now.

### What the first version does with the lines

1. **Set up the budget from them**: allocations, recurring operations and
   incomes worked out from the file; the lines themselves are not kept.
   Solves the hardest moment (the start) with no new kind of stored data
   and no duplicate problem.
2. **Import them as transactions.** Saves noting expenses by hand, but
   needs the whole duplicate machinery (re-imports, hand-noted
   transactions, posted occurrences, two devices) before it is safe.
3. **Both at once.** The largest first step.

### Formats

- **CSV**: offered by every bank, as a file or a table to copy. Needs
  detection of the dialect, and a column mapping when detection fails.
- **OFX**: offered by most banks, structured, and each line carries the
  bank's own id (`FITID`). 1.x (SGML) and 2.x (XML) are both in use.
- **QIF**: older, no line ids, ambiguous dates; offered by fewer banks.
- **CAMT.053, CFONB 120**: for businesses; not offered to most personal
  accounts.

### Where the parsing lives

1. **In `envelo_core`.** One package less, but core would carry file
   formats, encodings and many test fixtures, none of which are budget
   rules.
2. **A new pure-Dart package, `packages/envelo_import`, for the whole
   import** (parsers and the budget it proposes). Keeps core small, but
   working out an envelope's allocation from spending is a budget rule,
   and AGENTS.md puts every budget rule in core.
3. **Parsers in `packages/envelo_import`, what the lines mean in
   `envelo_core`.** The package turns bytes into neutral statement lines
   and knows nothing about envelopes; core decides what those lines
   become. Each side is tested where it belongs.

### Parsing libraries

The CSV packages on pub.dev handle quoting but not the French specifics
(decimal comma, preamble lines, Latin-1); the OFX packages found are thin,
little maintained, and do not all accept SGML. Both formats are small: a
quoted-field splitter and a tag tokenizer that accepts missing closing
tags are a few hundred lines each, fully tested. `dart:convert` has
UTF-8 and Latin-1; Windows-1252 (what most French banks write) differs
from Latin-1 only in 27 characters of the 0x80–0x9F range, among them
`€` and `’`, which fit in a table.

## Decision

- **Read a file only**, picked on the device or pasted as text. No bank
  connection, no aggregator, no PDF, no network call, no online or AI
  categorisation. Everything happens on the device; the file is read and
  not kept.
- **The first version sets up the budget** (option 1): from the lines it
  proposes each envelope's allocation, the recurring operations and the
  household's income amounts; the person checks and applies them. It
  writes envelopes, allocations, recurring operations, incomes and payee
  rules, and **no transaction**. Importing the lines as transactions is a
  later step (roadmap "Later"), prepared below.
- **Formats: CSV and OFX (1.x SGML and 2.x XML)** first. QIF only if
  people ask for it.
- **Parsing in a new pure-Dart package, `packages/envelo_import`**
  (option 3): no Flutter, no I/O, no clock; bytes in, statement lines out
  (date as `CalendarDate`, amount as signed `Money`, raw label, the bank's
  id and category when there are some, the account id and currency when
  the file gives them). It depends only on `envelo_core` (for `Money` and
  `CalendarDate`). Test files are anonymised real exports, kept in the
  package.
- **What the lines mean is decided in `envelo_core`**: cleaning the label
  into a payee, choosing the envelope, adding up each envelope per period,
  finding recurring payments and salaries, matching them with the
  existing recurring operations and incomes. Pure functions, like the
  rest of the engine.
- **No new runtime dependency**: CSV, OFX and Windows-1252 decoding are
  written in the package. `file_picker`, already used for backups, picks
  the file.
- **Payee rules are user data** ("lines whose payee is CARREFOUR go to
  Groceries"), stored, in the backup and synced like envelopes: the next
  import, and the later transaction import, reuse them. A recurring
  operation and an income created from the file remember their payee, so
  the next import recognises them.
- **Not built now, for the transaction import**: each bank line will get
  an import key, a UUID v5 in a fixed namespace that never changes (like
  [ADR 0004](0004-recurring-operations.md)), derived from
  `fitid/<account id or empty>/<FITID>` when the bank gives an id, and
  otherwise from `line/<account id or empty>/<date>/<signed amount in
  minor units>/<raw label, trimmed, spaces collapsed, upper case>/<rank
  among identical lines of the file>`. A transaction created from a line
  would take an id derived from that key, so two devices importing the
  same file create the same record; a key already known, even on a
  deleted transaction, would never be imported again. The spec of that
  step settles the rest (hand-noted transactions, posted occurrences,
  undo).
- **Derived values stay computed** ([ADR 0003](0003-budget-model.md)):
  the amounts worked out from the file are suggestions; only what the
  person applies is stored, as ordinary allocations, recurring operations
  and incomes. The bank's balance is not read: Envelo still has no
  accounts.

## Consequences

- Works with every bank that offers CSV or OFX, without asking anyone's
  permission and without a server.
- The first version cannot create duplicates: it writes no transaction.
- People still have to download the file: no automatic link with the
  bank.
- Each new CSV dialect may need a fixture and a detection fix; a column
  mapping screen covers the dialects detection misses.
- Schema change: a table of payee rules, and a payee on recurring
  operations and incomes ([spec 0009](../specs/0009-bank-statement-import.md)).
  The backup format gains the table.
- When the transaction import comes, the import key's namespace and
  inputs above must not change once released.
- PDF import, bank connections and online categorisation stay out unless
  a new ADR supersedes this one.
