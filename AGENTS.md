# Working on Envelo: guide for agents

This file is for coding agents (Claude Code, Codex and others), and for
anyone picking the work up in a new session. It adds the workflow on top of
[CONTRIBUTING.md](CONTRIBUTING.md), which still applies: read both.

Envelo is an open-source envelope budgeting app: Flutter, offline-first, no
account, French and English, GPL-3.0-only. The maintainer makes the product
decisions; agents prepare them, implement them and keep the project's state
written down so that the next session can continue.

## The project's memory is in the repository

Nothing survives a session except what is in the repository and on GitHub.
Before ending, write down what the next session needs. These files are the
source of truth, in this order:

| File | What it holds |
| --- | --- |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Section "Now": state, next actions, what is waiting. Then every item with its issue, status, spec and PR. |
| [docs/adr/](docs/adr/README.md) | Decisions already made, and why. Do not ask again what they settle. |
| [docs/specs/](docs/specs/README.md) | What a feature does, exactly, before it is built. |
| [Issues](https://github.com/FlorianRuen/Envelo/issues) | One per roadmap item not done, bug and improvement, with labels and a milestone. Where each is discussed and followed. |
| Open pull requests | Work in flight: each PR description says what is done, what is left and what is not verified, and links its issues. |
| [docs/RELEASING.md](docs/RELEASING.md) | Signing key, secrets, cutting a release. |
| [docs/LAUNCH.md](docs/LAUNCH.md) | Where Envelo is presented to find testers: channels, what was posted, drafts. |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Layout, setup, checks, schema changes, translations, commits. |

## Starting a session

1. Read the "Now" section of the roadmap.
2. See what is in flight:

   ```sh
   git fetch --prune origin
   git status && git branch -vv && git worktree list
   gh pr list --state open
   gh issue list --state open
   gh run list -L 5
   gh release list -L 3
   ```

3. If the roadmap and GitHub disagree (a PR merged but its item is not
   marked done, a branch with no PR), say so before doing anything else.
   New bug reports are open issues labelled `bug`: list them too.
4. Read the ADRs and the spec that cover the area you will touch.
5. Tell the maintainer what you found and what you plan to do, then start.

In Claude Code, `/envelo-resume` does steps 1 to 3 and reports.

## How work flows

```
idea ──> to spec ──> spec draft ──> ready ──> in progress ──> done
          (roadmap)   (spec PR,       (spec     (code PR)       (merged,
                       open questions  merged,                   released in vX.Y.Z)
                       answered)       Accepted)
```

The statuses are defined in the [roadmap](docs/ROADMAP.md#statuses).

- **Do not implement an item that is not `ready`.** If it is `to spec`, write
  the spec first. If its spec has open questions, ask them and wait.
- **Write a spec** for any feature that changes behaviour people see, data
  that is stored or synced, or the budget rules. See
  [docs/specs/README.md](docs/specs/README.md).
- **Write an ADR** for a decision that is costly to reverse or that shapes
  several features: a storage or file format, cryptography, the sync
  protocol, a platform, a heavy dependency, a distribution channel. An
  accepted ADR is never rewritten: a new one supersedes it.
- **No spec needed** for bug fixes, refactors without behaviour change,
  tests, CI, dependency updates and documentation. See
  [Fixing bugs](#fixing-bugs).
- **Product questions belong to the maintainer.** When the spec, the ADRs
  and the code do not answer a question, write it down as an open question
  and ask. Do not choose silently, and do not pick "a sensible default"
  for anything a user would notice.

## Issues and labels

Every piece of work has an issue, and every pull request links at least
one: `Closes #n` when the PR finishes it, `Refs #n` when it is one step
(a spec, one part of a split). Issues are in English; the maintainer may
comment in French.

- **When to open one**: a roadmap item that has none, a bug or an
  improvement found while working on something else (do not fix it in the
  same PR), a question for the maintainer. Search the open issues first.
- **Labels**: `bug`, `enhancement`, `documentation`, `accessibility` for
  the kind; `feedback` for what testers report with the feedback form
  (read it, then open a `bug` or `enhancement` issue for each point
  to act on); `design` for how the app looks; `release` for releases;
  `spec` when the work starts with a spec; `needs decision` when the
  maintainer must answer before work starts; `no changelog` for a pull
  request that changes code but nothing people see (see
  [CONTRIBUTING.md](CONTRIBUTING.md#changelog)); `good first issue` for small,
  well-described ones. Renovate's labels (`dependencies`…) are its own.
- **Milestones**: the next release (`v0.3.0`) and the phases
  (`Phase 2: sync and desktop`). An issue with no milestone is not planned
  yet.
- **The roadmap** stays the overview: each item links its issue. When an
  item changes status, the roadmap and the issue say the same thing.
- Agents open issues and comment on them; they do not close them by hand
  (merged PRs close theirs). See [Ask the maintainer first](#ask-the-maintainer-first).

## Fixing bugs

Bugs are reported as GitHub issues, with the
[bug report form](.github/ISSUE_TEMPLATE/bug_report.yml). The maintainer
may write them in French or English; answer in the issue's language.

1. **Understand it.** Read the issue, the code involved, and the spec or ADR
   that says what should happen. If the report lacks something needed to
   reproduce it, ask in the issue (`gh issue comment`) and wait.
2. **Is it a bug?** It is when the app contradicts an ADR, a spec, the user
   guide or an obvious expectation (a crash, a wrong total, lost data). When
   nothing written says what should happen and a person would notice the
   choice, it is a product question: ask in the issue, with the options and
   your recommendation, and do not code it before the answer.
3. **Reproduce it with a test first**, in the lowest layer where it shows
   (`envelo_core` for a wrong amount, `envelo_data` for storage, a widget
   test for the screen). The test fails before the fix and passes after.
   Use the issue's example amounts and dates.
4. **Fix it** on `fix/<issue number>-<topic>`, nothing else in the same PR.
5. **Open the PR** with `Closes #<n>` and the cause in one or two sentences.
   Update the user guide if the documented behaviour changes. The roadmap
   changes only if the bug blocks an item.

Several bugs with the same cause: one PR closing all of them. In Claude
Code: `/envelo-fix <issue number>`.

## Rules for the code

These are the rules that are easy to break without noticing. The full
context is in the ADRs.

- **Layers.** `packages/envelo_core` holds every budget rule, in pure Dart:
  no Flutter, no I/O, no clock (dates are passed in). `packages/envelo_data`
  stores and loads; it does not compute budgets. `app/` displays, edits and
  wires things together (Riverpod for state, go_router for navigation); it
  does not compute budgets either.
- **Money is `Money`** (integer minor units) and **dates are
  `CalendarDate`**. Never `double` for an amount, never `DateTime` for a
  budget date ([ADR 0002](docs/adr/0002-money-and-dates.md)).
- **Derived values are computed, never stored or synced**: spent, upcoming,
  available, left to allocate, daily allowance
  ([ADR 0003](docs/adr/0003-budget-model.md)).
- **IDs are deterministic** where two devices could create the same thing,
  such as a recurring posting for a given date
  ([ADR 0004](docs/adr/0004-recurring-operations.md)).
- **Schema changes** follow CONTRIBUTING.md: bump `schemaVersion`, write
  the migration, regenerate, commit the generated files. **Never edit a
  migration that has been released.**
- **No hard-coded user-facing text.** Add strings to `app_en.arb` (with a
  `@description`), then `app_fr.arb`, in the same change.
- **Privacy.** No analytics, no telemetry, no crash reporting, no ads, ever.
  The only network calls are the ones an ADR names (today: the GitHub
  release check). A new one needs an ADR.
- **Dependencies.** Prefer none. A new package must have a GPL-3.0
  compatible license, be maintained, and not require Google Play Services.
  Say why it is needed in the PR.
- **Tests.** New behaviour comes with tests. Budget rules are tested in
  `envelo_core`, storage in `envelo_data`, screens with widget tests in
  `app/test` (shared helpers in `app/test/helpers.dart`).

## Checks

Run what CI runs before pushing:

```sh
flutter pub get
(cd app && flutter gen-l10n)
dart format .
(cd packages/envelo_data && dart run build_runner build)   # then: git diff --exit-code
flutter analyze app packages/envelo_core packages/envelo_data packages/envelo_import tool
(cd packages/envelo_core && dart test)
(cd packages/envelo_data && dart test)
(cd packages/envelo_import && dart test)
(cd app && flutter test)
(cd tool && dart test)
```

CI also runs the **Screenshots** check (spec 0001). When it fails, the
screens changed: commit the images of its `screenshots` artifact, as
[docs/screenshots/README.md](docs/screenshots/README.md) explains, and say
in the pull request what changed on screen. Locally,
`(cd app && flutter test test_screenshots --update-goldens)` renders them
to look at a change, but commit CI's images.

Do not report a change as done if a check fails or was not run: say which
one and why.

## Git and pull requests

- **Branches**: never commit to `main`. Name branches `<type>/<topic>`,
  with the types of
  [Conventional Commits](https://www.conventionalcommits.org/): `feat/`,
  `fix/`, `docs/`, `refactor/`, `test/`, `ci/`, `build/`, `chore/`.
- **Commits** follow Conventional Commits and are signed: `main` refuses
  unsigned commits. Never pass `--no-gpg-sign`.
- **`main` is protected**: pull request required, squash merge only, linear
  history, CI checks `Format, analyze, test` and `Build Android` green, and
  the branch up to date with `main`.
- **One PR per roadmap item**, or smaller. The description follows the
  [template](.github/PULL_REQUEST_TEMPLATE.md), links its issues
  (`Closes #n` or `Refs #n`, see [Issues and labels](#issues-and-labels))
  and says what was tested and what was not. The PR takes the labels of
  its issue.
- **The PR updates the project's memory**, in the same PR:
  - the roadmap: item status, PR link, and the "Now" section as it will be
    once merged;
  - the spec's status (`Implemented` when its last PR merges);
  - the user guide, in English and French, for anything people see;
  - the READMEs, in English and French, if what they say changes;
  - one bullet in `CHANGELOG.md` and `CHANGELOG.fr.md` for anything people
    see or do differently, or the `no changelog` label when code changes
    without that (see [CONTRIBUTING.md](CONTRIBUTING.md#changelog)).
- **Stacked PRs**: a PR may target another PR's branch. Because `main` is
  squash-merged, after the lower PR merges the next one must be rebased with
  `git rebase --onto origin/main <old tip of the merged branch> <branch>`,
  then pushed with `--force-with-lease`. In Claude Code:
  `/envelo-rebase-stack`.
- **Force-push** only PR branches, only with `--force-with-lease`, and
  never `main`.

## Ask the maintainer first

Agents never do these without an explicit go-ahead for that specific
action:

- merge a pull request, push to `main`, push or delete a tag;
- start a release, or anything touching the signing key or the secrets;
- change repository settings, rulesets, secrets or workflows' permissions;
- close issues or pull requests, delete remote branches others may use;
- mark a spec `Accepted` while it still has open questions;
- supersede an ADR.

## Ending a session

Leave nothing that only exists in this session:

1. Commit and push the work, even unfinished, on its branch, with a draft PR
   if needed. Nothing should live only in a local worktree.
2. Update the PR description: done, left to do, not verified, next step.
3. If the state of the project changed, update the roadmap's "Now" section
   in that PR.
4. Tell the maintainer, in one or two sentences, what the next action is
   and who it is for.

In Claude Code, `/envelo-handoff` walks through this.

## Writing documentation

- Repository documentation is in **English**. The READMEs and the user
  guide exist in **English and French** and are changed together.
- Short sentences, plain words, present tense for what exists. Concrete
  examples, with amounts in euros ("800 € rent").
- Say what something does and why; no marketing, no filler.
- Relative links between documents.

## Claude Code skills

Project skills live in [.claude/skills/](.claude/skills/). They follow the
documents above and do not replace them; other agents can read them as
checklists.

| Skill | Use it to |
| --- | --- |
| `envelo-resume` | rebuild the state at the start of a session |
| `envelo-spec` | write or update a feature spec |
| `envelo-adr` | record an architecture decision |
| `envelo-implement` | build a `ready` roadmap item, up to the pull request |
| `envelo-fix` | fix a bug reported in an issue, test first |
| `envelo-rebase-stack` | rebase stacked PRs after a squash merge |
| `envelo-release` | cut a release, with the maintainer's approval |
| `envelo-handoff` | end a session cleanly |
