---
name: envelo-resume
description: Rebuild the current state of the Envelo project at the start of a session, or after a lost one, from the roadmap, open pull requests, branches, worktrees, CI runs and releases, then propose the next action. Use when starting work on Envelo, when the user asks where things stand, what is done or left, what to do next ("on en est où", "reprends", "qu'est-ce qui reste"), or to continue work from a previous session.
---

# Resume work on Envelo

Goal: in a few minutes, know what is done, what is in flight and what is
next, without changing anything. This skill only reads.

## 1. Read the written state

- `docs/ROADMAP.md`: the "Now" section first, then the items that are
  `spec draft`, `ready`, `in progress` or `blocked`.
- `AGENTS.md` if it is not already in context.

## 2. Collect the live state

Run these from the repository root; they change nothing on the remote:

```sh
git fetch --prune origin
git status --short --branch
git branch -vv
git worktree list
git log --oneline -8 origin/main
gh pr list --state open --json number,title,headRefName,baseRefName,isDraft,mergeable,mergeStateStatus
gh pr list --state merged -L 5 --json number,title,mergedAt
gh api 'repos/FlorianRuen/Envelo/issues?state=open&per_page=30' -q '.[] | select(.pull_request | not) | "#\(.number) [\([.labels[].name] | join(","))] \(.title)"'
gh run list -L 8
gh release list -L 3
git tag --sort=-v:refname | head -3
```

For each open pull request, read its description
(`gh pr view <n> --json body -q .body`; plain `gh pr view` can fail on old
`gh` versions): the
"done / left / not verified" parts are the handoff of the session that
opened it. Note stacked PRs (base is not `main`).

If CI runs fail to start (`startup_failure`) with no change to the
workflows, check https://www.githubstatus.com before suspecting the code.

## 3. Compare

Look for disagreements and list them:

- a PR merged but its roadmap item is not `done`, or the other way round;
- a roadmap item `in progress` with no open PR;
- local branches or worktrees with commits that are on no remote branch
  (`git log origin/<branch>..<branch>`, or no upstream at all): work that
  exists only on this machine;
- a stacked PR whose base was squash-merged (it needs
  `envelo-rebase-stack`);
- a red CI on `main`;
- open `bug` issues with no PR: candidates for `envelo-fix`. A
  `Dependency Dashboard` issue is Renovate's, not a bug;
- a roadmap item not `done` without an issue, or an open PR that links
  no issue (`Closes #n` / `Refs #n`);
- `needs decision` issues: questions waiting for the maintainer;
- "Now" out of date compared with the merged PRs and releases.

## 4. Report

Answer in the user's language, short:

1. **State**: one or two sentences.
2. **In flight**: each open PR with its status (CI, conflicts, what is
   left), each unpushed branch.
3. **Open bugs and decisions**: each `bug` issue, one line, and whether a
   PR covers it; each `needs decision` issue the maintainer has to answer.
4. **Disagreements** found in step 3, if any.
5. **Next actions**, split into "for the maintainer" (merge, tag, answer a
   question) and "for an agent", with the one you recommend first.

Then stop and wait: do not start the next action without the user's go.
