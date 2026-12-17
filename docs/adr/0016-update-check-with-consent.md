# 0016. Envelo looks for updates only once the person has said yes

- Status: Accepted (2026-12-17)
- Date: 2026-12-17
- Supersedes: the "at most once a day" part of
  [ADR 0006](0006-distribution-and-updates.md), step 1 of the in-app
  updater. The rest of ADR 0006 stays.
- Follows: [ADR 0015](0015-izzyondroid-and-f-droid.md), option A.

## Context

ADR 0006 made the GitHub build look for a new version at most once a day,
from the first launch, without asking. It is the only network call Envelo
makes ([AGENTS.md](../../AGENTS.md#rules-for-the-code)).

ADR 0015 decided to be listed on IzzyOnDroid and F-Droid with the same
signed APK as GitHub. Both repositories accept a self-updater only when it
is opt-in and off by default, and says that its APKs come from GitHub and
bypass the repository's checks. F-Droid lists an app that checks for
updates "without your knowledge or permission" with the Tracking
anti-feature.

A build without the updater would not help: IzzyOnDroid publishes our APK
as it is, and F-Droid's reproducible build must be identical to ours.

## Options

**A. One build, the check off until the person says yes.** Every GitHub
build has the updater; it does nothing on the network until the person
turns automatic checks on, or taps Check.

**B. Two builds: GitHub with the check on, repositories without the
updater.** Keeps today's behaviour on GitHub, but two APKs from one tag,
two signatures for the same app, and F-Droid's build can no longer be
identical to ours. Ruled out by ADR 0015.

## Decision

Option A.

- The updater stays in every GitHub build (`ENVELO_UPDATER=true`), and the
  F-Droid recipe builds with the same flag, so that its APK is identical.
- **No network call before consent.** Envelo contacts GitHub only:
  - when automatic checks are on, at most once a day when the app starts
    (ADR 0006's pace, kept);
  - or when the person asks for one check, in Settings.
- **Automatic checks are off by default** on a new install. A phone that
  already checked under ADR 0006 (an update from v0.7.0 or earlier) keeps
  them on: those installs came from GitHub, where the check was the
  documented behaviour. How and when Envelo asks is in
  [spec 0020](../specs/0020-opt-in-update-check.md).
- **What the question says**: that Envelo would contact GitHub, once a
  day, to look for a new version; that the versions come from GitHub
  Releases and do not go through the store or repository the app may have
  been installed from; and that nothing else is sent.
- The answer is a setting of this phone: not in backups, not synced, and
  erased by Reset everything (spec 0014).
- Steps 2 to 4 of ADR 0006 (release notes, download for the device's
  architecture, SHA-256 check, Android installer) do not change.

## Consequences

- People who never say yes stay on the version they installed, unless they
  check by hand or follow releases with Obtainium or a store. ADR 0006's
  aim (people not left on old versions) now depends on the question being
  clear and well placed: spec 0020's job.
- The intro slide "Free and up to date" can no longer say that Envelo
  tells you about new versions as a fact.
- The user guide, the READMEs and LAUNCH.md's IzzyOnDroid request describe
  the opt-in.
- F-Droid's Tracking anti-feature does not apply; IzzyOnDroid's
  self-updater rule is met. IzzyOnDroid's rule on AI-written apps is a
  separate question (ADR 0015).
- A new network call still needs its own ADR.
