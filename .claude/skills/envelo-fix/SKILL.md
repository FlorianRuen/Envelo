---
name: envelo-fix
description: Fix a bug reported in an Envelo GitHub issue - understand it, check that it is a bug and not an open product question, reproduce it with a failing test, fix it, and open a pull request that closes the issue. Use when the user gives an issue number to fix, asks to handle the open bugs, or reports a bug from testing the app ("j'ai un bug", "corrige l'issue 16").
argument-hint: <issue number>
---

# Fix an Envelo bug

The rules are in `AGENTS.md`, section "Fixing bugs". This is the
procedure.

## 1. Read the report

```sh
gh issue view <n>
gh api repos/FlorianRuen/Envelo/issues/<n>/comments -q '.[].body'
```

With an old `gh` (2.4), `gh issue view` can fail on a GraphQL deprecation:
read it with `gh api repos/FlorianRuen/Envelo/issues/<n> -q .body`.

Note the version, device, budget context (period start day, currency,
language, date), steps, expected and actual results, example amounts.
Check whether the bug is already fixed on `main` since that version
(`git log <tag>..origin/main`), or already has an open PR.

## 2. Decide what it is

- **Bug**: the app contradicts an ADR, a spec, the user guide, or an
  obvious expectation (crash, wrong total, lost or duplicated data, text
  cut off, wrong language). Go on.
- **Missing information**: ask in the issue, precisely ("Which day does
  your period start on?"), with `gh issue comment <n> --body …`, tell the
  user, and stop.
- **Product question or feature**: nothing written says what should
  happen, and a person would notice the choice. Comment in the issue with
  the options and your recommendation, and stop until the maintainer
  answers. If it is really a new feature, suggest moving it to the roadmap
  (`to spec`).

Reply in the issue's language.

## 3. Reproduce with a test

```sh
git fetch origin && git switch -c fix/<n>-<topic> origin/main
```

Write the test in the lowest layer where the bug shows:

| Symptom | Test in |
| --- | --- |
| wrong amount, period, date, recurring posting | `packages/envelo_core/test/` |
| data lost, duplicated, not saved, backup or restore | `packages/envelo_data/test/` |
| screen, navigation, text, layout | `app/test/` (helpers in `app/test/helpers.dart`) |

Use the issue's amounts and dates. Name the test after the issue
(`'#16: refund on the last day of the period counts in that period'`).
Run it and **see it fail for the reported reason** before fixing. If it
cannot be reproduced, say so in the issue with what was tried, and stop.

## 4. Fix

- Fix the cause, not the symptom: if the screen shows a wrong total, the
  computation is in `envelo_core`, not in the widget.
- Keep the PR to this bug. Other problems found on the way: new issues
  (`gh issue create`), or mention them to the user.
- Respect `AGENTS.md` "Rules for the code" (`Money`, `CalendarDate`,
  layers, strings in both ARB files, migrations).
- Run every command of `AGENTS.md` "Checks".

## 5. Pull request

```sh
git push -u origin fix/<n>-<topic>
gh pr create --base main --title "fix: <what was wrong>" --body-file …
```

The description follows the PR template, with `Closes #<n>`, the cause
in one or two sentences, the test that reproduces it, and what could not
be verified (a real device, for instance). Update the user guide if the
documented behaviour changed. Add a `Fix:` bullet to `CHANGELOG.md` and a
`Correction :` bullet to `CHANGELOG.fr.md` when people could see the bug;
otherwise give the PR the `no changelog` label (CONTRIBUTING.md,
"Changelog").

Then tell the user: the cause, the PR link, and that the fix ships with
the next release. Merging is theirs.
