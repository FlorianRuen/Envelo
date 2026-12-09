# 0001. Screenshots generated from the app

- Status: Accepted
- Roadmap: UI refresh, "Screenshots generated from the app"
- ADRs: [0003](../adr/0003-budget-model.md), [0006](../adr/0006-distribution-and-updates.md)
- Date: 2026-12-07

## Problem

Nobody can see what Envelo looks like without installing it: the README has
no picture, the release page lists pull requests, and a pull request that
changes a screen can only be reviewed by building the app. Agents working on
the app cannot run it either. Screenshots taken by hand would go stale at the
first change.

## Goals

- Screenshots of the main screens, rendered from the real app code with a
  made-up budget, in light and dark themes, in English and French.
- They are regenerated whenever a screen changes, and a stale screenshot is
  caught before merging.
- They are shown in the READMEs, in the GitHub release of the version that
  changed them, and in pull requests as before/after.

## Non-goals

- Store listings (fastlane metadata for F-Droid and others): later, from the
  same images. Roadmap "Later", with the F-Droid build.
- Device frames, marketing captions, promotional graphics.
- Tablet, desktop and web sizes: when those platforms ship.
- Screenshots inside the app's "What's new" dialog: the app shows the notes
  as plain text (see the changelog item in the roadmap).
- Visual regression testing as a goal in itself: the screenshots catch
  changes, they do not decide whether a change is right.

## Behaviour

- **R1.** The 8 screens listed in "Screens and text" are rendered, each in
  light and dark, in English and French, at one phone size: 1080 × 2400
  pixels at a 2.625 pixel ratio (about 411 × 914 logical pixels), close to
  a recent Android phone such as the Galaxy S26.
- **R2.** The data shown is a made-up demo budget, the same in every
  screenshot, with no real name or amount. Example: household "Alex",
  income 2,400 €, period starting on the 1st, envelopes Rent 850 €,
  Groceries 320 €, Outings 150 €, Subscriptions 45 €, Misc 80 €, a few
  expenses so that one envelope is on track, one near its limit, one
  overspent. In French the envelope names and amounts are the French ones
  (Loyer, Courses…), with French number formatting (1 245,30 €).
- **R3.** "Today" is fixed (for example 2026-12-12), so that dates,
  "days left" and the daily allowance never change between runs.
- **R4.** Rendering is deterministic: the same code gives the same pixels.
  Real fonts and icons are used, not the test placeholder font.
- **R5.** The screenshots are committed in the repository, under
  `docs/screenshots/<language>/<theme>/<screen>.png`, with stable names
  (`home.png`, `envelopes.png`…).
- **R6.** On every pull request, CI renders the screenshots and compares
  them with the committed ones. If any differs, the check fails, names the
  screens that changed, and offers the new images as a downloadable
  artifact. The author (person or agent) commits them in the pull request.
- **R7.** Because the images are committed in the pull request, GitHub's
  "Files changed" view shows each changed screen before and after (side by
  side, swipe, onion skin). No other before/after mechanism is needed.
- **R8.** The READMEs show a gallery near the top: the English README with
  the English screenshots, the French one with the French screenshots:
  home, envelopes, add expense and recurring in light, then home in dark to
  show the theme. The gallery points to the committed files, so it is
  always current.
- **R9.** When a release is published, its notes end with a "Screens"
  section showing, in English, the screenshots that changed since the
  previous release, linked at the release tag so they never change
  afterwards. No section when no screen changed.

### Examples

- A pull request changes the colour of the progress bars. CI fails:
  "Screenshots out of date: home, envelopes (en/fr, light/dark)". The
  author downloads the artifact, commits the 8 images, CI passes, and the
  reviewer sees the old and new bars in "Files changed".
- `v0.2.0` changes the home screen and the onboarding. Its release notes
  end with "Screens" and the new home and onboarding images. `v0.2.1` only
  fixes a computation: no "Screens" section.

## Data

None in the app: no table, no setting, nothing synced. The demo budget only
exists in the code that renders the screenshots.

The images are files in the repository. Estimate: about 8 screens × 2
languages × 2 themes = 32 images, around 100 to 200 KB each once optimised,
so 3 to 6 MB, plus the history of each change. Images are compressed
losslessly before they are committed.

## Screens and text

Screens rendered:

| File | Screen | State shown |
| --- | --- | --- |
| `onboarding.png` | First screen of the setup | Fresh install |
| `home.png` | Home | Mid-period, mixed envelope statuses |
| `envelopes.png` | Envelopes list | Same budget |
| `envelope.png` | One envelope | Near its limit, with its transactions |
| `add-expense.png` | Adding an expense | Amount typed, envelope chosen |
| `transactions.png` | Transactions of the period | About ten entries |
| `recurring.png` | Recurring payments | Upcoming and posted |
| `settings.png` | Settings | Default settings |
| `onboarding-you.png` | Step 1 of the quick start (spec 0003) | First name and income typed |
| `onboarding-period.png` | Step 2 of the quick start | The 1st of the month |
| `onboarding-envelopes.png` | Step 3 of the quick start | Suggestions for 2,400 € |
| `intro-1.png` to `intro-4.png` | The intro slides (spec 0006) | First launch, each picture at its last frame |
| `about-features.png` | "What Envelo does" in About (spec 0006) | Same budget |

README gallery captions, English and French:

| Key | English | French |
| --- | --- | --- |
| `home` | Home: what is left, per envelope and per day | Accueil : ce qui reste, par enveloppe et par jour |
| `envelopes` | Envelopes that renew every period | Des enveloppes qui se renouvellent à chaque période |
| `add-expense` | An expense in a few seconds | Une dépense en quelques secondes |
| `recurring` | Subscriptions taken automatically | Les abonnements prélevés automatiquement |

These captions are in the READMEs, not in the app's ARB files.

## Edge cases

- A change that affects every screen (theme, font): all images change. The
  pull request is large in images but the check works the same.
- Text that depends on the date (period name, "12 days left"): fixed by R3.
- A screen that needs the network (update check): rendered in its "up to
  date" state, without network access.
- Animations: captured once settled, never mid-animation.
- Images that differ only by invisible pixels from one run to the next would
  make the check fail at random: R4 forbids it; if it happens, the check is
  fixed before it becomes required.
- A pull request from a fork cannot receive anything from CI: same rule,
  the author commits the artifact's images.
- Rendering only on CI's Linux runners: images rendered on another system
  could differ slightly. The committed images always come from CI's
  artifact.

## Acceptance criteria

- [ ] **AC1.** The 8 screens are rendered in English and French,
  light and dark, from the app's code, with the demo budget of R2 and the
  fixed date of R3.
- [ ] **AC2.** Real fonts and icons appear; no placeholder boxes.
- [ ] **AC3.** Two runs on the same commit give identical files.
- [ ] **AC4.** A pull request that changes a screen without updating its
  images fails CI, names the screens, and provides the new images as an
  artifact.
- [ ] **AC5.** A pull request that changes no screen passes the check.
- [ ] **AC6.** Both READMEs show the gallery of R8, with the captions above.
- [ ] **AC7.** The release workflow adds the "Screens" section of R9 when
  screenshots changed since the previous tag, and none otherwise.
- [ ] **AC8.** No real name, amount or personal data appears in any image.
- [ ] **AC9.** `docs/screenshots/README.md` explains how the images are made
  and how to update them.
- [ ] **AC10.** Once the check has run on a few pull requests without a
  random failure, it is proposed to the maintainer as a required check of
  the `main` ruleset (a settings change, made by the maintainer).

## Open questions

None.

## Decisions

- 2026-12-07: screenshots are used in the READMEs, the release notes and
  pull requests (maintainer). Store metadata is left for later.
- 2026-12-08, answers of the maintainer, all as recommended:
  - Q1: the 8 screens listed; onboarding gets more images once redesigned.
  - Q2: README gallery with home, envelopes, add expense and recurring in
    light, plus home in dark.
  - Q3: a phone close to the Galaxy S26: 1080 × 2400 pixels at 2.625×
    (whole pixels, rather than the 412 × 915 logical size first proposed,
    which does not give whole pixels at 2.625×).
  - Q4: all images committed, compressed losslessly.
  - Q5: the check becomes required on `main` once stable.

## Implementation notes

- Rendered by widget tests (`flutter test`), which work headless on CI and
  in a few seconds, rather than an emulator. Fonts: load real font files
  in the test (the app's font once the design language picks one, and the
  Material icons from the Flutter SDK), otherwise Flutter draws boxes.
- The fixed date goes through the existing clock (`TodayController.clock`
  in `app/lib/src/data/providers.dart`). The demo budget can reuse the
  shape of `samplePlan()` in `app/test/helpers.dart`, with made-up names.
- Keep the screenshot tests apart from the normal tests (own folder or
  tag), so `flutter test` stays fast and the screenshot job can run alone.
- The comparison job only needs to run when `app/`, `packages/` or the
  fonts change.
- Do this before the redesign: every redesign pull request then shows its
  screens before and after.
- Suggested split: (1) rendering and the CI check, (2) README galleries,
  (3) the "Screens" section of the release notes, together with the
  changelog spec if it is ready.
