# 0009. Bank export test files are synthetic, in the layouts of real exports

- Status: Accepted
- Date: 2026-12-11

## Context

[ADR 0008](0008-bank-statement-import.md) decided how bank exports are
read, and said in passing that the test files of `packages/envelo_import`
are "anonymised real exports, kept in the package". The rest of ADR 0008
stands; this record replaces that sentence only.

When the import was built (spec 0009), the maintainer's real Crédit
Mutuel and BoursoBank exports were needed to learn their layouts:
headers, encodings, line endings, OFX shapes, label shapes. They hold a
full name, account numbers, bank and branch ids, transaction ids and every
purchase of several months. Anonymising them line by line is error-prone:
one forgotten merchant, id or amount pattern can identify a person, and
the repository is public and keeps its history forever.

## Options

1. **Anonymised real exports** (ADR 0008 as written): the closest to
   reality, but every line must be checked by hand, and a mistake cannot
   be taken back once pushed.
2. **Synthetic files in the real layouts**: the same headers, encoding,
   line endings, OFX structure and label shapes, with invented merchants,
   amounts, account numbers and ids. Nothing personal can leak; the
   layouts are still tested. Real files are read only on the
   maintainer's machine, to check the layouts, and never committed.
3. **No real layout at all**, hand-made minimal files: simplest, but the
   quirks that make bank files hard (Windows-1252, `NAME` cut at 32
   characters, two `Solde` columns, OFX on one line) would go untested.

## Decision

- **Option 2.** The test files of `packages/envelo_import` are synthetic:
  same headers, encodings, line endings, OFX versions and structure, and
  label shapes as the real exports, with invented merchants, amounts,
  account numbers, bank ids and transaction ids. No line of a real export
  is copied, edited or kept.
- Real exports are read only outside the repository, to check a layout.
  Neither their content, nor their file names (which can hold an account
  number), nor numbers derived from them appear in the repository, a pull
  request or an issue. A check against them reports counts only ("70
  lines read, 70 after merging").
- Each fixture's layout is described in
  `packages/envelo_import/test/fixtures/README.md`, and a new bank's
  layout in the "Known layouts" table of spec 0009.
- This supersedes the sentence "Test files are anonymised real exports,
  kept in the package" of ADR 0008, and nothing else in it.

## Consequences

- A contributor can add a bank by describing its layout and writing a
  synthetic file, without ever sharing their own export.
- A layout detail that the person who wrote the fixture did not notice
  is not tested; when someone reports a file that does not read, the fix
  comes with a synthetic file reproducing that detail.
- Before each push of import work, the diff is checked for the real
  account numbers and merchants of the exports that were looked at.
