---
name: envelo-rebase-stack
description: Rebase the next pull request of an Envelo stack after the one below it was squash-merged into main, so it no longer carries the merged commits and conflicts. Use when a stacked PR shows conflicts after its base was merged, when the user says they merged a PR of a stack ("j'ai mergé la N, rebase la suivante"), or when envelo-resume reports a stacked PR on a merged base.
---

# Rebase a stacked PR after a squash merge

`main` only accepts squash merges. When PR A (branch `a`) is merged, its
commits land on `main` as one new commit. PR B, stacked on `a`, still
carries A's original commits: GitHub retargets it to `main` and shows
conflicts. The fix is to replay only B's own commits on top of `main`.

## 1. Find the old tip of the merged branch

The commit B was built on: the last commit of PR A before the merge.

```sh
git fetch --prune origin
gh pr view <A> --json commits -q '.commits[-1].oid'          # old tip of a
git merge-base --is-ancestor <old-tip> origin/<b> && echo "b is built on it"
```

If `b` is not built on that commit (A was changed after B was branched),
find the commit of `a` that `b` contains (`git log --oneline origin/<b>`)
and use it instead. If unsure, stop and ask.

## 2. Check that the squash holds the same content

```sh
git log --oneline -3 origin/main                  # the squash commit of A
git diff --stat <old-tip> <squash-commit>         # should print nothing
```

If it prints something, `main` differs from what B was built on (A was
edited during review, or another PR merged in between). The rebase can
still work, but expect conflicts and look at them.

## 3. Rebase and verify

If `b` is checked out in another worktree (`git worktree list`), run the
commands from that worktree.

```sh
before=$(git rev-parse origin/<b>)
git rebase --onto origin/main <old-tip> <b>
git log --oneline -5                               # only B's commits on top of main
git diff --stat <before> HEAD                      # B's content: should match (empty if main = old tip)
```

On conflicts, resolve them keeping both sides' intent, then
`git rebase --continue`. In `docs/ROADMAP.md`, where every PR edits the
same rows, keep the most advanced status of each item and merge the
"Now" sections by hand. If a conflict is in code and the right resolution
is not obvious, `git rebase --abort` and ask.

Commits stay signed: never `--no-gpg-sign`.

## 4. Push

```sh
git push --force-with-lease=<b>:$before origin <b>
gh pr view <B> --json baseRefName,mergeable,mergeStateStatus,commits
```

Base `main`, `MERGEABLE`, and only B's commits. CI starts again: report
its result (`gh pr checks <B>`, or `gh run watch <run-id>`).

## Order

Rebase one level at a time, after each merge. Rebasing the whole stack in
advance is wasted work: every squash merge breaks it again. Report to the
user the next PR to merge and that it will need this skill again.
