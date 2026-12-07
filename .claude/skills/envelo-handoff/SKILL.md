---
name: envelo-handoff
description: End an Envelo work session so that the next session, or another agent, can continue with nothing lost, by pushing all work, updating the pull request descriptions and the roadmap's "Now" section, and stating the next action. Use before stopping work, when the user says they are done for now, when context is about to run out, or when handing the work to another agent or session.
---

# Hand off an Envelo session

The next session will know only what is in the repository and on GitHub.
Make sure everything that matters is there.

## 1. Nothing only on this machine

```sh
git status --short
git worktree list
git for-each-ref --format='%(refname:short) %(upstream:short) %(upstream:track)' refs/heads
```

- Uncommitted changes: commit them on their branch (a `wip:` commit is
  fine on a feature branch), or tell the user what is left uncommitted and
  why.
- Branches with no upstream or `[ahead N]`: push them. Unfinished work
  gets a draft PR (`gh pr create --draft`) so that it can be found.
- Worktrees: their branches too. Do not remove a worktree that holds
  unpushed work.
- Never push to `main`, never force-push without `--force-with-lease`.

## 2. Each open PR says where it stands

For every PR touched in this session, update its description
(`gh pr edit <n> --body-file …`) with:

- **Done**: what the PR contains now;
- **Left**: what remains, in order;
- **Not verified**: what was not tested and why;
- **Next step**: the very next action, and who does it (maintainer or
  agent);
- for a stack: the merge order and the reminder to run
  `envelo-rebase-stack` after each squash merge.

## 3. The roadmap's "Now" is right

If the state of the project changed (an item started, finished, got
blocked, a question is waiting for the maintainer), update "Now" and the
item rows in `docs/ROADMAP.md`, in the PR concerned. Date the update.

## 4. Questions waiting for the maintainer

Open questions live in the spec ("Open questions") or in the PR
description, never only in the conversation. Copy any that are only in
the conversation.

## 5. Tell the user

In their language, three lines at most: what was done, what is waiting
and for whom, and what the next session should start with (usually
`/envelo-resume`).
