# 0015. IzzyOnDroid and F-Droid, after an update check that is off by default

- Status: Accepted (2026-12-17)
- Date: 2026-12-14
- Issue: #153
- Builds on [ADR 0006](0006-distribution-and-updates.md), which stays:
  GitHub Releases is the main channel, F-Droid is kept possible.

## Context

People who look for free Android apps look in F-Droid clients (F-Droid,
Neo Store, Droid-ify), not on GitHub. Envelo is only on
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases), with
Obtainium as the way to follow releases. To find testers, being listed in
those clients matters more than any post.

Two repositories can list Envelo. What they require, from their policies
read on 2026-12-14:

**IzzyOnDroid** ([inclusion policy](https://izzyondroid.org/docs/general/AppInclusionPolicy/),
[requesting inclusion](https://izzyondroid.org/contributing/NewAppInclusions/),
[fastlane](https://izzyondroid.org/docs/general/Fastlane/),
[repository info](https://apt.izzysoft.de/fdroid/index/info)):

- It publishes the developer's own APKs, taken from GitHub releases or tags
  by a script that runs regularly. Tags must match the versionName or the
  versionCode. The signing key is pinned at the first inclusion.
- Descriptions, icon and screenshots come from fastlane metadata in the
  repository, at the tag of the release. A changelog is
  `changelogs/<versionCode>.txt`, 500 bytes at most, plain text.
- An APK of up to about 30 MB per app.
- A self-updater is tolerated only when it is opt-in, off by default, and
  says where the APKs come from and that they bypass the repository's
  checks.
- Its policy says: "We are strongly opposed to apps which are fully or in
  part created by generative AI tools", and "Vibe-coded apps will be
  rejected."
- Requests are issues on
  [Codeberg](https://codeberg.org/IzzyOnDroid/repodata/issues).

**F-Droid** ([inclusion policy](https://f-droid.org/docs/Inclusion_Policy/),
[quick start](https://f-droid.org/docs/Submitting_to_F-Droid_Quick_Start_Guide/),
[descriptions and graphics](https://f-droid.org/docs/All_About_Descriptions_Graphics_and_Screenshots/),
[anti-features](https://f-droid.org/docs/Anti-Features/),
[reproducible builds](https://f-droid.org/docs/Reproducible_Builds/)):

- F-Droid builds the app from source, from a merge request to
  `fdroiddata` with a `metadata/io.github.florianruen.envelo.yml`. The
  Flutter SDK is allowed as a prebuilt binary.
- The same fastlane metadata, read from the latest release.
- No download of executables "without explicit user consent": a
  self-updater must be opt-in and say that it bypasses F-Droid. Checking
  for updates "without your knowledge or permission" is listed as
  Tracking, an anti-feature shown on the app's page.
- An app is expected to have been developed in public for about six
  months, with exceptions.
- By default F-Droid signs the APK with its own key. With a reproducible
  build, it can publish the developer-signed APK instead (`Binaries` and
  `AllowedAPKSigningKeys`): its build must then be identical to ours.
  Flutter builds need care for that (same build path, pinned tools).
- ABI splits need one build block each, with version codes that keep the
  ABI in the lowest digits. Envelo's scheme already does
  ([release workflow](../../.github/workflows/release.yml): ABI × 1000).

What stands in the way today:

1. **The update check is on by default.** The GitHub APK looks for a new
   version once a day from the first launch (ADR 0006, user guide,
   "Updates"). Neither repository accepts that as it is. IzzyOnDroid
   publishes that very APK, so a build without the updater does not help
   there.
2. **Envelo is written in large part with an AI coding agent** (Claude):
   most commits say so in a `Co-Authored-By` line. IzzyOnDroid's policy
   rejects that. Envelo must say it plainly in any request, never hide it.
   F-Droid's pages read here state no such rule; that is not confirmed.
3. **The repository is from 2026-12-07.** F-Droid's six months fall in
   June 2027, unless they grant an exception.
4. **The universal APK is 70 MB.** The per-ABI APKs are about 25 MB, under
   IzzyOnDroid's limit; which APK it takes when there are several is not
   confirmed.

## Options

**A. The update check becomes opt-in, off by default; then IzzyOnDroid.**
The first launch, or Settings → Updates, asks whether to look for new
versions on GitHub, and says where they come from. Off until the person
says yes.

- One APK can then go everywhere: GitHub, Obtainium, IzzyOnDroid, and
  F-Droid with a reproducible build. Same key, so people can move from one
  source to another without losing their data.
- People who install from GitHub and never turn it on stay on old
  versions: the problem ADR 0006 set out to solve. The first-launch
  question limits that.
- It changes what people see: it needs a spec, and it supersedes the
  "at most once a day" part of ADR 0006.
- IzzyOnDroid may still refuse because of the AI rule. Asking them first,
  plainly, costs little.

**B. An F-Droid build without the updater.** F-Droid builds without
`ENVELO_UPDATER`, so the app has no update check at all.

- Nothing changes for the GitHub APK.
- The F-Droid build differs from ours, so it cannot be reproducible with
  our signature: F-Droid signs it with its own key. An Envelo installed
  from GitHub cannot be updated from F-Droid, and the reverse: moving
  means a backup, uninstalling, installing, restoring.
- Does nothing for IzzyOnDroid.
- Not before about June 2027, unless F-Droid makes an exception.

**C. Wait.** Stay on GitHub and Obtainium, and come back to this after
more months of public development.

- No change now; testers come from posts only.

## Decision

Option A, decided by the maintainer on 2026-12-17:

1. **The update check becomes opt-in, off by default.** The first launch
   asks whether to look for new versions on GitHub and says where they
   come from; Settings → Updates changes the answer. This needs a spec,
   and an ADR that supersedes the "once a day from the first launch" part
   of ADR 0006.
2. **IzzyOnDroid is asked now**, on Codeberg, before the opt-in update
   check is built. The request says plainly that Envelo is written in
   large part with an AI coding agent, and how the work is checked
   (specs, ADRs, tests, every pull request reviewed and the app tested by
   the maintainer). Their answer decides whether Envelo is submitted once
   option A ships. The draft is in [LAUNCH.md](../LAUNCH.md#repository-requests).
3. **F-Droid publishes our signed APK**, from a reproducible build
   (`Binaries` and `AllowedAPKSigningKeys`): one key everywhere, so
   people move between GitHub, IzzyOnDroid and F-Droid without losing
   their data. This needs option A, and Flutter builds that are identical
   to ours.
4. **F-Droid is asked for an exception to the six months** when Envelo is
   submitted, once option A ships, instead of waiting for June 2027.
5. **The universal APK stays** on GitHub Releases, for people who do not
   know their phone's architecture. Repositories take the per-ABI ones.
6. The fastlane metadata stays in the repository (done with this ADR).

### Not confirmed

- Which APK IzzyOnDroid takes when a release has several, and the asset
  name pattern it expects.
- The fields of IzzyOnDroid's request template on Codeberg.
- Whether F-Droid has a rule on code written with AI tools.
- A working `fdroiddata` file for a Flutter app; F-Droid says its templates
  cover Flutter.
- Which versionCode the changelogs should be named after for IzzyOnDroid:
  the universal APK has the base code (7000000 for 0.7.0), the per-ABI
  ones add 1000, 2000 or 4000. So no changelog is committed yet.

## Consequences

- `fastlane/metadata/android/en-US/` and `fr-FR/` hold the title, the
  short and full descriptions, the icon and seven screenshots. The icon
  and screenshots are rendered by the Screenshots check, like the brand
  images ([docs/screenshots/README.md](../screenshots/README.md)); the
  texts are updated by hand when what Envelo does changes.
- Once the changelog question is settled, each release adds
  `changelogs/<versionCode>.txt` in both languages before the tag
  ([docs/RELEASING.md](../RELEASING.md)).
- A spec for the opt-in update check, and an ADR that supersedes the
  update-check part of ADR 0006, before any code.
- A reproducible release build is a task of its own, verified by
  building twice and comparing the APKs, before the F-Droid submission.
- Every request to a repository that asks says that Envelo is written
  with an AI agent. Posts to communities do not need to
  ([LAUNCH.md](../LAUNCH.md#decisions)).
