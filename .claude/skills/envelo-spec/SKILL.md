---
name: envelo-spec
description: Write or update an Envelo feature specification in docs/specs, following the repository's template, numbering, statuses and writing rules, with open questions for the maintainer instead of guessed decisions. Use when a roadmap item is `to spec`, when the user asks to specify, design or describe a feature before building it, or to update a spec after answers to its open questions.
---

# Write an Envelo spec

The rules are in `docs/specs/README.md` and the shape in
`docs/specs/TEMPLATE.md`: read both first, every time. This skill is the
procedure around them.

## 1. Gather what is already decided

- The roadmap item and its notes (`docs/ROADMAP.md`).
- Every ADR it touches (`docs/adr/README.md` lists them). What an ADR
  settles is not reopened in the spec.
- Existing specs that overlap.
- The current code in the area, to describe the change from what exists:
  `packages/envelo_core` for the rules, `packages/envelo_data` for what is
  stored, `app/lib/src/features/` for the screens, `app/lib/l10n/` for the
  wording already in use.

If an ADR is missing or contradicts the need, stop and tell the
maintainer: the ADR comes first (`envelo-adr`).

## 2. Prepare the branch

```sh
git fetch origin && git switch -c docs/spec-NNNN-<topic> origin/main
```

Take the next free number in `docs/specs/` (specs are numbered apart from
ADRs). Copy `TEMPLATE.md` to `NNNN-<short-name>.md`.

## 3. Write it

Follow the template's sections, in order, none removed ("None" when it
does not apply). Check yourself against the README's "Do / Don't" list.
In particular:

- rules numbered R1…, acceptance criteria AC1…, questions Q1…;
- examples with real amounts and dates, in euros;
- stored / synced / computed said explicitly for every piece of data;
- every new string in English and French, consistent with the existing
  ARB files (same tone, same words for the same things: "envelope",
  "period", "left to allocate", "enveloppe", "période", "reste à
  allouer"; check `app_en.arb` and `app_fr.arb`);
- edge cases: several devices, offline, end of month, rounding, archived
  envelopes, past periods, errors.

**Never answer a product question yourself.** Anything a user would
notice and that the ADRs, the roadmap or the maintainer have not decided
goes in "Open questions", with the options you see and the one you would
recommend, and why. Keep each question answerable in a sentence.

## 4. Register it

- Add it to the index in `docs/specs/README.md`.
- In `docs/ROADMAP.md`: link the spec on its item, status `spec draft`,
  and update "Now" if the next action changes.

## 5. Open the pull request

Commit (`docs(specs): NNNN <topic>`), push, open the PR. Its description
starts with `Refs #n`, the roadmap item's issue (open one if it has
none), and the PR takes the issue's labels. List the open questions again
so that the maintainer can answer them there. Comment on the issue with a
link to the spec PR. Then ask them to the user directly, numbered.

## 6. When answers come back

- Move each answered question to "Decisions", dated, with the answer, and
  apply it to the rules, data, screens and criteria.
- New questions raised by the answers go back to "Open questions".
- When none are left: status `Accepted` in the spec, `ready` in the
  roadmap and in the index. Tell the maintainer the spec can be merged.
  Merging is theirs.
