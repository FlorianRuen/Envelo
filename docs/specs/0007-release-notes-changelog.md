# 0007. Release notes from a changelog, in English and French

- Status: Draft
- Roadmap: Phase 1 follow-ups, "Release notes from a changelog, in English
  and French (#46)"; also UI refresh, "Screenshots: 'Screens' section of the
  release notes (#47)"
- ADRs: [0006](../adr/0006-distribution-and-updates.md)
- Specs: [0001](0001-generated-screenshots.md) (R9, AC7)
- Date: 2026-12-11

## Problem

Before updating, the app shows the release notes under "What's new"
([ADR 0006](../adr/0006-distribution-and-updates.md)). `v0.1.0` showed
GitHub's generated list of pull requests: written for developers, in
English, as raw Markdown. `v0.2.0` and `v0.3.0` had notes written by hand at
release time, in English then French, which works but is easy to forget,
and is written from memory weeks after the change. Someone who reads French
still scrolls past the English part, and someone updating from `v0.2.0` to
`v0.4.0` only sees what changed in `v0.4.0`.

## Goals

- One user-facing changelog in the repository, filled in by each pull
  request that changes something people see, in English and French.
- The release workflow publishes the version's notes from it, in the shape
  of the `v0.2.0` and `v0.3.0` notes, and fails rather than publish empty
  notes.
- The app shows the notes in its language, readable (a title and a list,
  not raw Markdown).
- The "Screens" section of [spec 0001](0001-generated-screenshots.md) (R9)
  added by the same workflow (#47).

## Non-goals

- Notes for developers (the list of pull requests): GitHub's compare view
  and the merged pull requests already give it.
- Other languages than English and French: when the app gets one, a
  changelog in that language comes with it.
- Screenshots or links inside the app's "What's new": the app shows text
  only ([spec 0001](0001-generated-screenshots.md), non-goals).
- Store listings' "What's new" (F-Droid, fastlane): roadmap "Later", with
  the F-Droid build.

## Behaviour

### The changelog

- **R1.** Two files at the root of the repository, like the READMEs and the
  user guide: `CHANGELOG.md` in English and `CHANGELOG.fr.md` in French.
  They have the same sections, in the same order, and say the same things.
- **R2.** Each file starts with an `Unreleased` section (`Pas encore
  publié` in French), then one section per released version, newest first:
  `## 0.4.0 (2026-12-20)`.
- **R3.** A version's section has three parts, the shape of the `v0.2.0`
  and `v0.3.0` notes:
  1. a headline, one line: "a logo, and a quicker start". It is written
     when the release is prepared (R7), not by each pull request;
  2. the changes, one bullet each, written for the people who use Envelo:
     what they can now do or see, in their words, with an example where it
     helps ("before saving you see what will be left in the envelope:
     '€18.20 left in Groceries'"). Fixes are bullets that start with
     "Fix:" / "Correction :";
  3. optionally, a short paragraph for people already using Envelo, when
     the update changes something for them ("Your budget and its data do
     not change.").
- **R4.** A pull request that changes something people see or do in the
  app (a feature, a visible fix, a change of wording that matters, a new
  permission) adds its bullet under `Unreleased`, in both files, in the
  same pull request. Refactors, tests, CI, dependency updates and
  documentation add nothing.
- **R5.** Bullets contain plain text, `**bold**` and nothing else: no
  links, no images, no headings, no line made only of `---`. The app shows
  exactly this subset (R11).
- **R6.** When R4 is not followed, CI tells: see Q3 for how strict.

### Publishing a release

- **R7.** Before the tag is pushed, a release pull request moves the
  `Unreleased` bullets of both files into a new `## X.Y.Z (date)` section,
  adds the headline and, if needed, the paragraph of R3.3, and leaves an
  empty `Unreleased`. The maintainer reviews the notes in that pull request,
  before anything is published. The tag is pushed on the commit that
  contains it.
- **R8.** The release workflow reads the section of the tag's version in
  both files and publishes the notes in this shape (the same as `v0.3.0`'s,
  so that versions up to `v0.3.0`, which show the notes as raw text, still
  show them well):

  ```
  Envelo 0.4.0: <English headline>

  - <English bullets>

  <English paragraph, if any>

  ---

  Envelo 0.4.0 : <French headline>

  - <French bullets>

  <French paragraph, if any>
  ```

- **R9.** The workflow refuses to publish, before building anything, when:
  the version has no section in one of the files, a section has no bullet
  or no headline, or the two files do not have the same number of bullets
  for that version. The error names the file and what is missing.
- **R10.** When screenshots changed since the previous tag, the notes end
  with a third part, after another `---` line: `## Screens` and the images
  of [spec 0001](0001-generated-screenshots.md) R9, in English, linked at
  the tag (Q4 for which themes). No part when no screenshot changed. The
  app never shows this part (it is after the second `---`).

### In the app

- **R11.** "What's new" (the dialog under Settings, Updates, and the
  preview in the update tile) shows only the part in the app's language:
  the first part for English, the second for French; the English part
  when the notes have no French part (releases up to `v0.1.0`) (Q1). The
  headline is shown as a title, the bullets as a list, `**bold**` as bold,
  and anything else as plain text, never as raw Markdown symbols (Q6).
- **R12.** When the update skips versions (installed `v0.2.0`, latest
  `v0.4.0`), "What's new" shows the notes of every version after the
  installed one, newest first, each under its version number (Q2). The
  tile's preview shows the latest version's headline.
- **R13.** Notes edited on GitHub after publishing are what the app shows:
  the changelog is the source, but a correction made on GitHub (and in the
  changelog in a pull request) is not undone by the app.

### Examples

- PR "feat(app): import a bank statement" adds under `Unreleased`:
  "Import a bank statement (CSV or OFX): each line goes to its envelope,
  and subscriptions are suggested as recurring payments." in
  `CHANGELOG.md`, and its French version in `CHANGELOG.fr.md`.
- PR "fix(app): the period total ignored refunds" adds "Fix: refunds are
  taken off the period total again (a 30 € refund on 120 € of groceries
  shows 90 €)." / "Correction : …".
- PR "chore(deps): update drift" adds nothing.
- Release `0.4.0`: the release PR turns the 7 bullets of `Unreleased` into
  `## 0.4.0 (2026-12-20)` with the headline "import your bank statement";
  the tag `v0.4.0` is pushed on it; the workflow publishes the notes of R8,
  then `## Screens` with the envelopes and import screens that changed.
- A phone in French on `0.2.0` checks for updates: "What's new" shows
  "Version 0.4.0" with its French notes, then "Version 0.3.0" with its
  French notes. The tile shows "Envelo 0.4.0 : importez votre relevé
  bancaire".
- A phone on `0.3.0` (before this spec) updating to `0.4.0` shows the raw
  notes, as for `v0.3.0`: both languages, readable.
- Someone tags `v0.4.1` without a `0.4.1` section: the workflow fails at
  its first step with "CHANGELOG.md has no section for 0.4.1", nothing is
  built or published.

## Data

- In the app: nothing stored, nothing synced. The notes are read from
  GitHub at each check, as today.
- For R12 the app reads the list of releases
  (`GET /repos/FlorianRuen/Envelo/releases`) instead of the latest one
  (`/releases/latest`): the same service, the same single call, at the same
  times (at most once a day, or from Settings), as
  [ADR 0006](../adr/0006-distribution-and-updates.md) describes. No new
  network call.
- In the repository: `CHANGELOG.md` and `CHANGELOG.fr.md`. They start with
  the sections of `0.3.0` and `0.2.0`, from their published notes, and of
  `0.1.0`, written for people ("the first version: envelopes, recurring
  payments, backup, updates from GitHub").

## Screens and text

**Settings, Updates (update tile).** Unchanged, except that the preview
under "Version {version} is available" shows the headline of R11 in the
app's language instead of the first three lines of the raw notes.

**"What's new" dialog.** Title unchanged ("What's new · 0.4.0"). Content:
for each version of R12, newest first, "Version 0.4.0" as a small heading
(only when there is more than one version), the headline in bold, the
bullets as a list, the paragraph. Scrolls when long. When the notes of a
version are empty: "No release notes for this version." (existing string)
under its heading.

| Key | English | French |
| --- | --- | --- |
| `updateNotesVersion` | Version {version} | Version {version} |

Changelog section titles (in the files, not in the app):

| | English | French |
| --- | --- | --- |
| Unreleased section | `## Unreleased` | `## Pas encore publié` |
| Fix bullet prefix | `Fix:` | `Correction :` |

## Edge cases

- **Old app versions** (up to `0.3.0`) show the notes as raw text: R8
  keeps the shape they already showed well. The `## Screens` part appears
  in them as Markdown image lines at the end, only when screenshots
  changed: the update to `0.4.0` is the last one where this happens.
- **Notes edited by hand on GitHub** with another shape (no `---`): the app
  shows the whole text formatted as in R11, in whatever language it is.
- **Empty notes** (an old release): "No release notes for this version."
- **Many skipped versions**: at most the 10 newest versions after the
  installed one are shown (one page of the GitHub API); older ones are not
  listed.
- **A pull request reverted before the release**: its bullet is removed
  with it (the revert removes the lines).
- **Hotfix `0.4.1` from `main` while `Unreleased` has bullets for `0.5.0`**:
  the release PR moves only the bullets that ship (the maintainer says
  which); the others stay under `Unreleased`.
- **Rerunning the workflow for an existing tag** (RELEASING.md) reads the
  changelog at that tag, so it publishes the same notes.
- **English and French out of step** (same count of bullets but different
  content): not detectable by CI; caught in the release PR's review.

## Acceptance criteria

- [ ] **AC1.** `CHANGELOG.md` and `CHANGELOG.fr.md` exist with
  `Unreleased` and the sections of `0.1.0`, `0.2.0` and `0.3.0` (R1, R2,
  Data).
- [ ] **AC2.** The pull request template and `CONTRIBUTING.md` say when and
  how to add a changelog bullet (R4, R5); the agent workflow (`AGENTS.md`,
  the implement and fix skills) does too.
- [ ] **AC3.** CI behaves as decided in Q3 (R6).
- [ ] **AC4.** For a tag with a complete section, the published notes are
  exactly the text of R8, built from both files (a test of the script with
  a sample changelog).
- [ ] **AC5.** For a tag with no section, an empty section, no headline, or
  different bullet counts, the workflow fails before the build with an
  error naming the problem (R9).
- [ ] **AC6.** The notes end with `## Screens` and the changed images
  linked at the tag when screenshots changed since the previous tag, and
  have no such part otherwise ([spec 0001](0001-generated-screenshots.md)
  AC7, R10).
- [ ] **AC7.** In French, "What's new" shows only the French part of notes
  in the shape of R8; in English only the English part; notes without
  `---` are shown whole (R11).
- [ ] **AC8.** No `#`, `**`, `- ` or `---` from the Markdown is visible in
  "What's new"; bold, the headline and the list are formatted (R11).
- [ ] **AC9.** From `0.2.0` with `0.3.0` and `0.4.0` published, "What's new"
  shows both versions, newest first, each with its heading (R12); with only
  one version after the installed one, no heading.
- [ ] **AC10.** Still one request to GitHub per check (Data).
- [ ] **AC11.** `docs/RELEASING.md` and the `envelo-release` skill describe
  the release pull request of R7, and the user guide (English and French)
  says that "What's new" shows the notes in the app's language.

## Open questions

- **Q1. Language in the app.** Show only the part in the app's language
  (R11), or both languages as today? Recommendation: only the app's
  language, English when there is no French part: the notes halve in
  length, and the other language stays on GitHub.
- **Q2. Skipped versions.** When updating from `0.2.0` to `0.4.0`, show the
  notes of `0.3.0` and `0.4.0` (R12), or only `0.4.0`'s? Recommendation:
  every version since the installed one, newest first, at most 10: people
  who update rarely are the ones who most need to know what changed; it
  costs no extra request.
- **Q3. How strict is CI about the changelog?** (a) a check that fails when
  a pull request changes `app/lib/` or a package's `lib/` without changing
  both changelog files, skipped with a `no changelog` label; (b) only a
  check that the two files change together, and a checkbox in the pull
  request template; (c) only the checkbox. Recommendation: (a), because
  release notes are only as good as what each pull request wrote, and
  refactors are rare enough that adding the label is cheap.
- **Q4. Themes in the "Screens" section.** Light only (and dark only when
  only dark changed), or light and dark side by side? Recommendation:
  light only: a screen changed in both themes would otherwise show twice,
  and the section stays short.
- **Q5. "What's new" after updating.** Once the new version is installed,
  show its notes once on the first launch (a card on Home, from a copy of
  the changelog inside the app), or leave it to the notes shown before
  updating? Recommendation: not in this spec: the notes are already read
  before updating; add it to the roadmap's "Later" if wanted.
- **Q6. Formatting in the app.** Format the subset of R5 (title, list,
  bold) with a few lines of code, or add a Markdown package
  (`flutter_markdown_plus`)? Recommendation: no package: the changelog
  controls what appears (R5), so the subset is enough, and the project
  prefers no dependency.

## Decisions

- 2026-12-07 (maintainer): notes in English and French.
- 2026-12-08 (maintainer): `v0.2.0`'s notes written by hand, in English
  then French; `v0.3.0` did the same. Their shape is kept (R3, R8).
- 2026-12-11: two files, `CHANGELOG.md` and `CHANGELOG.fr.md`, following
  the READMEs and the user guide (R1).

## Implementation notes

- Split into pull requests:
  1. the changelog files with the past versions, the pull request
     template, `CONTRIBUTING.md`, `AGENTS.md` and the skills, and the CI
     check of Q3 (AC1 to AC3). Merged first, so that every later pull
     request of `v0.4.0` fills the changelog;
  2. the release workflow: notes from the changelog (R8, R9) and the
     "Screens" part (#47, R10), with the script tested on sample files;
     `RELEASING.md` and the release skill (AC4 to AC6, part of AC11);
  3. the app: language part, formatting, skipped versions (R11 to R13,
     AC7 to AC10), widget tests, the user guide.
- Building the notes is a small script in the repository (run by the
  workflow and by its tests), not inline shell in the workflow, so it can
  be tested.
- Picking the language part and the subset formatting is pure logic: test
  it without widgets; the dialog gets a widget test.
- The release workflow keeps `contents: write` only in the job that
  publishes; reading the changelog needs nothing more.
