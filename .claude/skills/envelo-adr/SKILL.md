---
name: envelo-adr
description: Record an architecture decision for Envelo in docs/adr, with the repository's template, numbering and status rules, superseding instead of rewriting. Use when a choice is costly to reverse or shapes several features (storage or file format, cryptography, sync protocol, platform, heavy dependency, distribution, a new network call), when a spec shows an ADR is missing or wrong, or when the user asks to write an ADR.
---

# Record an Envelo ADR

## 1. Check it is an ADR

An ADR answers "why this approach, among others" for a decision that
several features depend on, or that is costly to undo. What one feature
does goes in a spec (`envelo-spec`). Read `docs/adr/README.md` and the
existing ADRs: the decision may already be made, possibly in passing.

## 2. Prepare the options with the maintainer

An ADR records a decision; the maintainer makes it. Before writing:

- list the serious options, with what each gives and costs for Envelo's
  constraints: offline-first, no account, privacy (no telemetry, no
  network call without an ADR), GPL-3.0 compatible dependencies, no
  Google Play Services requirement, Android first then desktop and web;
- recommend one and say why;
- ask the maintainer to choose. Do not write it as decided before they
  have.

## 3. Write it

```sh
git fetch origin && git switch -c docs/adr-NNNN-<topic> origin/main
```

- Next free number in `docs/adr/`, file `NNNN-short-name.md`, from
  `docs/adr/TEMPLATE.md`: Context, Options, Decision, Consequences.
- Status `Proposed` while in review; `Accepted` in the same PR once the
  maintainer has agreed (their merge confirms it).
- Precise enough to build from: names, formats, parameters, limits.
- Add the row to the table in `docs/adr/README.md`.

## 4. Changing a past decision

An accepted ADR is never rewritten. Write a new ADR that explains what
changed and why. In the old one, change only the status line to
`Superseded by NNNN`, and update its row in the README table. Then find
the specs, roadmap notes and documentation that relied on the old
decision and list them in the PR.

## 5. Open the pull request

Commit (`docs(adr): NNNN <decision>`), push, open the PR, and update the
roadmap notes that refer to the decision. Merging is the maintainer's.
