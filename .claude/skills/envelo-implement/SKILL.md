---
name: envelo-implement
description: Implement a `ready` Envelo roadmap item from its accepted spec, up to a reviewed pull request that also updates the roadmap, the spec status and the user documentation. Use when the user asks to build, implement, code or continue a feature of Envelo, or to work on the next roadmap item.
---

# Implement an Envelo roadmap item

## 1. Check the item can be built

- Its status in `docs/ROADMAP.md` is `ready`, and its spec is `Accepted`
  with no open questions. Otherwise stop: run `envelo-spec`, or ask the
  maintainer. Bug fixes and items marked "no spec needed" skip this.
- No open PR already covers it (`gh pr list`).
- Its issue exists (the roadmap row links it); open one if not.
- Read the spec in full, the ADRs it links, and `AGENTS.md` "Rules for the
  code".

## 2. Plan the pull requests

One PR per roadmap item, or smaller. Follow the spec's "Implementation
notes". A usual split, bottom-up:

1. `envelo_core`: rules and their tests;
2. `envelo_data`: schema, migration, repository, tests;
3. `app`: screens, strings, widget tests, user guide.

Later PRs can be stacked on earlier ones (base = the previous branch);
say so in their description. Tell the user the plan before writing code.

## 3. Build

```sh
git fetch origin && git switch -c feat/<topic> origin/main   # or on top of the previous branch
```

- Every rule R… of the spec ends up in code, and every acceptance
  criterion AC… in a test where it can be tested. Name tests after them
  when it helps (`'R3: refund gives money back to the envelope'`).
- Respect the layers, `Money`, `CalendarDate`, computed-not-stored values,
  deterministic IDs, migrations and strings, as listed in `AGENTS.md`.
- Strings: the keys and texts of the spec's "Screens and text" table, in
  `app_en.arb` then `app_fr.arb`.
- When the spec is wrong or silent on something a user would notice, stop
  and ask; record the answer in the spec's "Decisions" in this PR. Do not
  diverge silently.
- Commit in logical steps, Conventional Commits, signed.

## 4. Check

Run every command of `AGENTS.md` "Checks". All must pass. If something
cannot be run here (a device, a release build with the real key), say so
in the PR under "Not verified".

## 5. Update the project's memory, in the same PR

- `docs/ROADMAP.md`: item `in progress` with the PR link (`done` is set by
  the PR that completes it, with its link), and "Now" as it will be after
  the merge.
- The spec: `Implemented` in the PR that completes it, plus its index row.
- `docs/USER_GUIDE.md` and `docs/USER_GUIDE.fr.md` for anything people see.
- READMEs (English and French) if what they say changes.
- `CHANGELOG.md` and `CHANGELOG.fr.md`: one bullet each under
  "Unreleased" / "Pas encore publié", for the people who use Envelo, when
  they see or do something new (CONTRIBUTING.md, "Changelog"). A part of
  a split that changes nothing people see gets the `no changelog` label
  instead; the part that makes the feature visible adds the bullet.

## 6. Review and open the PR

- Review your own diff before pushing (in Claude Code: `/code-review`).
- Push, open the PR with the template: `Closes #n` (the item's issue) in
  the PR that finishes it, `Refs #n` in the earlier parts of a split;
  what and why, the spec and rules covered, tests run, not verified, and
  for a stack, the order to merge. Give the PR the issue's labels.
- Problems found on the way that are not this item: new issues, not
  changes in this PR.
- Watch CI (`gh pr checks <n>`, or `gh run watch <run-id>`) and fix
  failures.
- Do not merge: tell the maintainer it is ready for review.
