# 0005. Logo and app icon

- Status: Draft
- Roadmap: UI refresh, "Logo and app icon" (#50)
- ADRs: [0006](../adr/0006-distribution-and-updates.md), [0007](../adr/0007-license.md)
- Date: 2026-12-09

## Problem

Envelo still has Flutter's default icon: on the home screen of a phone it
looks like any unfinished app, and nothing says it is a budget. The
READMEs and the release page have no logo either, so the project has no
face of its own.

## Goals

- A mark that says "money goes into envelopes", and cannot be taken for a
  mail or bank app.
- The Android icon in every form the system asks for: adaptive (round,
  squircle, square masks), themed (monochrome, Android 13+), and the launch
  screen.
- The same mark in the READMEs and in the app where the brand is shown.
- Images produced from one drawing, without a new dependency, so that a
  change of the mark is one change.

## Non-goals

- Icons for Linux, Windows, macOS and the web: with their builds (#54,
  #55), from the same drawing.
- A store listing (Google Play, F-Droid): not a channel today (ADR 0006).
- Envelope icons inside the app: spec 0002, unchanged.

## Behaviour

![Draft E: rounded square, round, and on a dark background at 160, 96 and 48 px](assets/0005-draft-e.png)

- **R1. The mark.** An open envelope seen from the front, its flap open
  upwards, and a coin going in. Draft **E** chosen by the maintainer
  (2026-12-09, #50). Flat shapes, rounded corners, no gradient, no text,
  no currency sign (Envelo works in several currencies).
- **R2. Colours.** The app's tokens (spec 0002, spec 0004):
  - background: the accent, `#0B7560`;
  - envelope: white; its open flap: the light accent `#D3EFE6`; the fold
    of the pocket: a line in `#D7E1DD`;
  - coin: gold `#F4BE50` with a ring in `#D6962A` (see Q1).
- **R3. Legible small.** At 48 px (an icon in the app drawer), the
  envelope and the coin stay apart and recognisable. At 24 px (the
  monochrome notification size, not used today) only the envelope needs
  to read.
- **R4. Adaptive icon.** A background layer (the accent, full) and a
  foreground layer (envelope and coin) whose drawing stays inside the
  central circle of 66 × 66 dp out of 108 × 108 dp, so that no launcher
  mask cuts it.
- **R5. Themed icon.** A monochrome layer: the envelope and the coin as
  one flat shape, the fold and the coin's ring cut out, for Android 13
  and later when the person turns on themed icons. Same proportions as
  R4.
- **R6. Launch screen.** While the app starts, the screen shows the mark
  in the middle, on a background that follows the system theme (see Q2).
  No text, no animation.
- **R7. Wordmark.** For the READMEs: the mark followed by "Envelo" in
  Manrope ExtraBold (800), in `#15171A` on light and `#F1F2F4` on dark
  (GitHub's light and dark modes). Without the wordmark, the mark alone.
- **R8. In the app.** The mark is shown where the app speaks of itself
  (see Q3): it is a picture with the label "Envelo" for screen readers,
  never a button.
- **R9. One drawing.** Every image of R4 to R8 comes from the same
  drawing. Changing the mark is a change of that drawing and a
  regeneration, checked by CI like the screenshots (spec 0001).

### Examples

- A phone with a round icon mask (Pixel): a green disc, the white
  envelope and the gold coin in the middle, nothing cut.
- The same phone with themed icons on and a blue wallpaper: the icon
  takes the system's blue tones, the envelope and coin as one shape.
- A Samsung phone (squircle mask), dark mode: a green rounded square on
  the dark home screen; at launch, the mark on the dark background of
  Envelo (`#0D0F12`) if Q2 is answered "follows the theme".

## Data

None. Images only: nothing stored or synced.

## Screens and text

- **Home screen of the phone**: the icon (R4, R5), labelled "Envelo" as
  today.
- **Launch screen**: R6.
- **READMEs** (English and French): the wordmark (R7) at the top,
  replacing the "Envelo" title, with a light and a dark version.
- **In the app**: per Q3.

| Key | English | French |
| --- | --- | --- |
| `appLogoLabel` | Envelo | Envelo |

`appLogoLabel` is the screen reader label of the mark (R8), only if Q3
puts it in the app.

## Edge cases

- **Older launchers** (Android 8 to 12 without themed icons): the
  adaptive icon of R4; the monochrome layer is ignored.
- **Launchers that ignore adaptive icons**: the legacy square icon,
  rendered from the same drawing with the accent background.
- **Dark mode**: the icon does not change (launchers do not switch it);
  only the launch screen follows the theme (Q2).
- **Updating from `v0.2.0`**: the new icon appears after the update; the
  app's data and its signing key do not change (ADR 0006).

## Acceptance criteria

- [ ] **AC1.** On Android, the icon shows the mark of R1 in the colours
  of R2, under round, squircle and square masks, nothing cut (R4).
- [ ] **AC2.** With themed icons on (Android 13+), the icon is the
  monochrome layer (R5).
- [ ] **AC3.** The launch screen follows R6 and Q2's answer.
- [ ] **AC4.** At 48 px, envelope and coin are distinct (R3): checked on
  the rendered images in the pull request.
- [ ] **AC5.** The READMEs show the wordmark, readable in GitHub's light
  and dark modes (R7).
- [ ] **AC6.** Every image comes from one drawing; CI fails when a
  committed image no longer matches it (R9).
- [ ] **AC7.** No new dependency.

## Open questions

- **Q1. The coin's gold.** Keep a touch of gold (`#F4BE50`), the only
  colour outside the green family, or a white coin like the envelope?
  Recommended: **gold**. It is what makes the mark read as money at a
  glance; white would make it a plain envelope again.
- **Q2. Launch screen background.** The accent green with the white mark,
  or the app's background following the theme (`#F2F1ED` light,
  `#0D0F12` dark) with the mark in its green circle? Recommended:
  **follow the theme**. Starting on a full green screen, then switching
  to an off-white app, flashes; the theme background does not.
- **Q3. Where the app shows the mark.** Options: (a) nowhere; (b) the
  About section of Settings, small, next to the version; (c) the Welcome
  screen of the onboarding (spec 0003), large, above the app name; (d)
  both. Recommended: **(d) both**. Welcome is the first thing people
  see, and About is where they look for what the app is.
- **Q4. Refinements of draft E.** The draft was drawn quickly. May the
  implementation adjust proportions and line weights (coin a little
  smaller, flap a little lower) as long as it stays draft E, with the
  before and after shown in the pull request? Recommended: **yes**.

## Decisions

- 2026-12-09, maintainer (#50): draft E, among six drafts (a ticked
  envelope, stacked envelopes, a filled envelope, an "e", E, and E on a
  light background).

## Implementation notes

- **One drawing, in Dart.** A `CustomPainter` (`app/lib/src/brand/`)
  draws the mark from a few constants (R9). A test in
  `app/test_screenshots/` renders the PNGs: the legacy icons
  (`mipmap-*/ic_launcher.png`), the adaptive layers
  (`ic_launcher_foreground`, `ic_launcher_background`,
  `ic_launcher_monochrome` at every density), the README images. Like
  the screenshots, CI renders them and fails on a difference; the images
  of CI are the ones committed.
- **Android resources.** `mipmap-anydpi-v26/ic_launcher.xml` with
  `<adaptive-icon>` (background, foreground, monochrome). The launch
  screen: `launch_background.xml` (light) and `values-night` (dark), and
  the Android 12+ splash attributes (`windowSplashScreenBackground`,
  `windowSplashScreenAnimatedIcon`) in `styles.xml`, no package
  (`flutter_launcher_icons` and `flutter_native_splash` are not needed).
- **No SVG renderer in the app.** The in-app mark (Q3) uses the same
  painter, not an image.
- One pull request: the painter, the rendering test, the Android
  resources, the READMEs, and the in-app mark if Q3 asks for it.
