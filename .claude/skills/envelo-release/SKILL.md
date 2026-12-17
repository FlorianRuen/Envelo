---
name: envelo-release
description: Prepare, cut and verify an Envelo release (signed Android APKs on GitHub Releases built by the release workflow from a vX.Y.Z tag), stopping for the maintainer's approval before the tag is pushed. Use when the user asks to release, publish, tag a version, ship a new version, or check that a release went well.
---

# Release Envelo

The procedure and its reasons are in `docs/RELEASING.md`: read it first.
A release is public and its signing key is irreplaceable, so this skill
checks everything, then **asks before pushing the tag**.

## 1. Preconditions

```sh
git fetch --prune --tags origin
git log --oneline -1 origin/main
gh api 'repos/FlorianRuen/Envelo/actions/runs?branch=main&per_page=3' \
  -q '.workflow_runs[] | "\(.head_sha[0:7]) \(.name) \(.status)/\(.conclusion)"'   # CI on main's last commit: success
gh secret list                                  # ENVELO_KEYSTORE_BASE64, ENVELO_KEYSTORE_PASSWORD, ENVELO_KEY_ALIAS, ENVELO_KEY_PASSWORD
gh release list -L 3 && git tag --sort=-v:refname | head -3
gh pr list --state open
```

Stop and report if: CI on `main`'s last commit is not green, a secret is
missing, or the maintainer expects an open PR to be in the release.

## 2. Choose the version

- `vMAJOR.MINOR.PATCH`, higher than the last tag. No prerelease suffix:
  the workflow refuses it. Major ≤ 20, minor and patch ≤ 99.
- While in `0.x`: a new feature bumps MINOR, fixes only bump PATCH.
- List what goes in: `git log --oneline <last-tag>..origin/main` (or the
  whole history for the first release).

## 3. The release pull request (notes)

The notes come from `CHANGELOG.md` and `CHANGELOG.fr.md` (spec 0007).
On a `docs/release-notes-vX.Y.Z` branch, as `docs/RELEASING.md` says:
move the `Unreleased` / `Pas encore publié` bullets into
`## X.Y.Z (YYYY-MM-DD)`, write the headline (lower case, one line) and,
if needed, the paragraph for people already using Envelo, in both files.
Preview them:

```sh
dart run tool/bin/release_notes.dart --version X.Y.Z
```

If the release changes what Envelo does, update the fastlane descriptions
too, in both languages; once IzzyOnDroid or F-Droid publishes Envelo, add
the fastlane changelogs (`docs/RELEASING.md`, "Fastlane metadata",
ADR 0015).

Open the PR with the preview in its description. The maintainer reviews
the notes there; merging it is theirs (or yours if they said so for this
release).

## 4. Ask for approval

Show the maintainer: the version, the commit to tag (the merge of the
release pull request, short SHA and title), the PRs included, the notes,
and the exact commands. Wait for an explicit yes for this version.

## 5. Tag

```sh
git switch main && git pull --ff-only
git tag -a vX.Y.Z -m "Envelo X.Y.Z" origin/main
git push origin vX.Y.Z
```

## 6. Follow the workflow

```sh
gh run list --workflow release.yml -L 1
gh run watch <run-id> --exit-status
```

The secret `ENVELO_KEY_ALIAS` is `envelo`, so GitHub masks that word in
the logs: `***-0.1.0-arm64-v8a.apk` is `envelo-0.1.0-arm64-v8a.apk`.

The "Check signatures" step prints, for each APK, its signer and
certificate. If it refuses APKs whose certificate is the release one, the
output of `apksigner` changed format (it did with build-tools 37): fix the
parsing in `release.yml`, not the key.

If the "Release notes" job fails, the changelogs are incomplete for this
version: fix them in a pull request, then rerun for the same tag only if
the tag's commit already has them; otherwise ask the maintainer how to
proceed (a new patch version, or moving the tag).

On failure, read the failing step (`gh run view <run-id> --log-failed`),
fix the cause in a PR if it is in the repository, then rerun for the same
tag with **Actions > Release > Run workflow** (`gh workflow run
release.yml -f tag=vX.Y.Z`) after asking. Do not move or recreate a pushed
tag without the maintainer's approval.

## 7. Verify the release

```sh
gh release view vX.Y.Z --json name,isDraft,isPrerelease,assets -q '.assets[].name'
```

Expected: `envelo-X.Y.Z-arm64-v8a.apk`, `-armeabi-v7a.apk`,
`-x86_64.apk`, `-universal.apk` and `SHA256SUMS`, not draft, not
prerelease. Optionally download into a scratch folder and check:

```sh
sha256sum -c SHA256SUMS
apksigner verify --print-certs envelo-X.Y.Z-arm64-v8a.apk   # same certificate as previous releases
```

Check the published notes match the preview of step 3 (plus the
`## Screens` part when screenshots changed). Ask the maintainer to install
the APK on a phone.

## 8. Record it

In a `docs/release-vX.Y.Z` PR: in `docs/ROADMAP.md`, note the release on
the items it ships (`done`, "released in vX.Y.Z") and update "Now". The
maintainer merges it.

On GitHub: the release's milestone (`vX.Y.Z`) should have no open issue
left; move what did not make it to the next milestone, and ask the
maintainer before closing the milestone.
