# 0006. Intro slides on first launch

- Status: Implemented; R2 and R3 (slide 4) amended by [0020](0020-opt-in-update-check.md)
- Roadmap: UI refresh, "Intro slides on first launch" (#69)
- ADRs: [0006](../adr/0006-distribution-and-updates.md) (updates from GitHub)
- Specs: [0003](0003-onboarding-quick-start.md) (Welcome and the steps), [0002](0002-design-language.md) (look, motion), [0005](0005-logo-and-app-icon.md) (the mark), [0001](0001-generated-screenshots.md) (screenshots)
- Date: 2026-12-09

## Problem

The Welcome screen of the onboarding (spec 0003) says what Envelo does in
one sentence. Someone who installed it from a GitHub link does not know
yet what makes it different: envelopes rather than a list of expenses,
recurring payments that post themselves, nothing leaving the phone, no
account, updates from the app itself. Today they find out only by using
it.

## Goals

- On the very first launch, show what Envelo does in four short slides
  with moving pictures, before Welcome.
- Keep it short: four slides, a few seconds each, then the quick start
  of spec 0003 as it is.
- Keep the same points available afterwards, as a plain page in About.
- Built with the design language and the mark (specs 0002, 0005), with no
  new dependency.

## Non-goals

- A guided tour of the screens once the budget exists (tooltips,
  coach marks): not planned.
- A demo budget to explore (spec 0003, non-goals).
- Sync and the desktop apps (phase 2): not presented before they exist.
- Changing Welcome or the three setup steps (spec 0003).

## Behaviour

### The slides

```
Slides 1 ─> 2 ─> 3 ─> 4 ──> Welcome ──> 1. You ──> 2. Period ──> 3. Envelopes ──> Home
(first launch only)          (spec 0003)
```

- **R1. When.** The first time the app opens on a device, before Welcome.
  Once the last slide is passed, they are never shown again on that
  device, even if the setup is not finished: the next launch opens on
  Welcome. A device where a budget already exists (an update from an
  earlier version) never shows them.
- **R2. No skipping.** There is no "Skip" button: the person goes through
  the four slides. Each slide moves to the next by swiping from right to
  left (left to right goes back), or with the "Next" button at the bottom.
  The button is there because a swipe is not possible for everyone
  (screen readers, switch access: WCAG 2.5.1). On the last slide, the
  button reads "Continue" and opens Welcome.
- **R3. The slides.** In this order, one idea each:
  1. **Envelopes**: every amount of income goes into an envelope; each
     shows what is left, and Home how much can be spent today.
  2. **Recurring**: rent, subscriptions and loans are entered once and
     taken from their envelope on their date, every period.
  3. **Yours alone**: no account, no ads, no tracking; the budget stays on
     the phone, and a backup is a file the person keeps.
  4. **Free and up to date**: Envelo is free and open source; it says when
     a new version is out and installs it, without a store.
- **R4. What a slide shows.** At the top, a picture that moves (R5); then
  a short title and one or two sentences. The picture is drawn by the
  app, in its colours, in light and dark, with its rounded icons (spec
  0002) and the widgets of the app. Amounts in the pictures are
  examples, in the phone's currency, never presented as the person's.
- **R5. The moving pictures.** When a slide appears, its picture plays a
  short animation once, at most 1.5 seconds, then stays still: nothing
  loops. Proposed pictures:
  1. Envelopes: a gold coin drops into an envelope; three envelope cards
     fill their bars ("Groceries, 180 € left of 400 €").
  2. Recurring: a calendar page turns to the 5th; a "Rent, 800 €" row
     slides in and its envelope's bar goes down.
  3. Yours alone: the phone outline closes over a lock; a cloud and a
     user silhouette fade out, crossed.
  4. Free and up to date: the mark (spec 0005) with an arrow that turns
     into a check mark, next to "GPL v3".

  The pictures may be refined while building, as long as each shows its
  slide's idea; the pull request shows them.
- **R6. Animations off.** With Android's "remove animations" setting
  (spec 0002, R20), each picture shows its last frame at once, and slides
  change without sliding.
- **R7. Position.** A row of four dots shows the current slide. A screen
  reader reads "Slide 2 of 4" and the slide's title and text; the
  pictures are decorative and not read.
- **R8. Language.** The slides are in the phone's language (spec 0003,
  R1): French on a French phone, English otherwise. The language can be
  changed on Welcome, after the slides.

### In About

- **R9. "What Envelo does".** In the About section of Settings, a row
  "What Envelo does" opens a page with the same four points: for each,
  its icon, title and text, one under the other. No slider and no
  animation. The page is reachable at any time.

### Examples

- Léa installs Envelo and opens it: slide 1, "Every amount has its
  place". She swipes three times, taps "Continue": Welcome, then the
  quick start as in spec 0003.
- Karim reads slide 1, taps "Next" three times, then "Continue": Welcome.
  He closes the app on step 2 of the setup. The next time he opens it:
  Welcome, without the slides.
- Sam updates from `v0.2.0` with a budget: Home, as before, no slides.
  In Settings, About, "What Envelo does" shows the four points.
- With animations turned off, slide 1 shows the coin already in the
  envelope and the bars already filled.

## Data

- One device setting, not synced: the slides have been seen (R1). Not
  part of the budget, not in backups.
- Nothing else is stored. The example amounts of the pictures are
  constants of the app.

## Screens and text

- **Slides**: full screen, before Welcome. The picture at the top, the
  title and text below, the dots and the button at the bottom. The
  bottom does not move when the slide changes.
- **About**: a "What Envelo does" row above the version, opening the
  page of R9 (back arrow to return).

| Key | English | French |
| --- | --- | --- |
| `introEnvelopesTitle` | Every amount has its place | Chaque montant a sa place |
| `introEnvelopesBody` | Split your income into envelopes. Each one shows what is left, and Home how much you can spend today. | Répartissez vos revenus en enveloppes. Chacune montre ce qu’il reste, et l’accueil ce que vous pouvez dépenser aujourd’hui. |
| `introRecurringTitle` | Enter it once | Saisi une seule fois |
| `introRecurringBody` | Rent, subscriptions, loans: they are taken from their envelope on their date, every month. | Loyer, abonnements, crédits : ils sont déduits de leur enveloppe à leur date, chaque mois. |
| `introPrivateTitle` | Yours alone | Rien qu’à vous |
| `introPrivateBody` | No account, no ads, no tracking. Your budget stays on your phone, and your backups are files you keep. | Pas de compte, pas de pub, aucun pistage. Votre budget reste sur votre téléphone, et vos sauvegardes sont des fichiers que vous gardez. |
| `introUpdatesTitle` | Free and up to date | Libre et à jour |
| `introUpdatesBody` | Envelo is free and open source. It tells you when a new version is out and installs it, no store needed. | Envelo est gratuit et open source. Il vous prévient quand une nouvelle version sort et l’installe, sans passer par un store. |
| `introNext` | Next | Suivant |
| `introContinue` | Continue | Continuer |
| `introSlideLabel` | Slide {current} of {count} | Diapositive {current} sur {count} |
| `aboutFeatures` | What Envelo does | Ce que fait Envelo |

"Month" in the recurring text assumes the common case, as the Welcome
sentence of spec 0003 already does.

## Edge cases

- **Large text (200 %)**: the title and text scroll inside the slide; the
  picture shrinks first; the dots and the button stay visible.
- **Small screens**: the picture shrinks before the text does.
- **Closing the app on slide 3**: the next launch starts again on slide 1
  (R1: the slides count as seen only once the last one is passed).
- **Back button of the phone on a slide**: goes to the previous slide; on
  slide 1, it closes the app as usual.
- **A dollar phone**: the example amounts of the pictures are in dollars
  ("$180 left of $400").
- **Restore a backup**: it is on Welcome, after the slides (spec 0003,
  R8); a restored budget never shows the slides afterwards.
- **Right-to-left languages**: none today; the slides would follow the
  reading direction.

## Acceptance criteria

- [x] **AC1.** On a fresh install, the four slides come before Welcome,
  in the order of R3, with no "Skip" (R1, R2).
- [x] **AC2.** Swiping and "Next" go forward, swiping back and the
  phone's back button go back; "Continue" on slide 4 opens Welcome (R2).
- [x] **AC3.** Once slide 4 is passed, the next launch opens on Welcome;
  closing before that starts the slides again (R1).
- [x] **AC4.** With a budget already on the device, no slides (R1).
- [x] **AC5.** Each picture animates once, at most 1.5 s, and stays
  still; with animations off, the last frame at once (R5, R6).
- [x] **AC6.** A screen reader reads "Slide n of 4", the title and the
  text, and not the pictures (R7).
- [x] **AC7.** At 200 % text, no overflow, the button stays visible.
- [x] **AC8.** "What Envelo does" in About shows the four points (R9).
- [x] **AC9.** Every string exists in English and French.
- [x] **AC10.** Screenshots (spec 0001) show each slide, light and dark,
  English and French, on the last frame of its animation.

## Open questions

None.

## Decisions

- 2026-12-09, maintainer (#69), answers to the questions of the draft:
  - Q1, where: **before Welcome**, as slides swiped from right to left,
    shown on the first launch only, with **no way to skip** them; four
    or five slides. Welcome and the steps of spec 0003 do not change.
    (The draft recommended putting them inside Welcome, with "Get
    started" on each page.)
  - Q2, which slides and words: the four feature slides of R3 with the
    texts of the table, the first title without a currency.
  - Q3, pictures: **not plain text**: pictures, icons and animations
    (R4, R5).
  - Q4, seeing them again: **no slider** afterwards; a plain text page in
    About with the same features (R9).
- 2026-12-09, from those answers, not asked: a "Next" button besides the
  swipe, since a swipe alone excludes people who use a screen reader or
  switch access (WCAG 2.5.1); it does not skip anything. The animations
  play once and stop (WCAG 2.2.2: nothing moves for more than five
  seconds), and follow spec 0002's "remove animations" rule.
- 2026-12-09, implementation (#69), choices the spec did not make, to
  confirm by the maintainer:
  - the pictures, refined from R5: slide 1, the mark on the green disc of
    the brand, its coin bouncing in, then two envelopes ("Groceries, 180 €
    left", "Outings, 20 € left", near its limit) filling their bars;
    slide 2, a calendar counting from 1 to 5, the "Rent, 800 €, every
    month on the 5" row sliding in, the Rent envelope going from 850 € to
    50 € left; slide 3, the phone drawing itself, the lock popping in,
    and four things crossed out around it: the cloud, the account, the
    ads, the tracking; slide 4, the app's tile, an arrow turning that
    becomes a check mark, and two pills, "GPL v3" and a price of "0 €";
  - each picture plays in 1.4 s; the slides slide in 350 ms;
  - the current dot is a longer capsule;
  - the text inside the pictures does not grow with the system text
    size: the pictures are drawings, skipped by screen readers;
  - in About, the row has a "sparkles" icon and comes first, above the
    version; on its page, each point has the icon of its slide's idea
    (an envelope, a calendar, a lock, an update arrow).

## Implementation notes

- A new route before Welcome, shown while the "seen" setting is not set
  and no budget exists. The slides are a `PageView`; no new package (no
  Lottie or Rive): the pictures are widgets and `CustomPainter`s
  animated with Flutter's own animation classes, reusing the mark of
  spec 0005, the envelope card and the progress bar of spec 0002.
- The animation of a slide starts when it becomes the current page.
  `MediaQuery.disableAnimations` gives the last frame (R6).
- The "seen" setting sits with the device settings in
  `shared_preferences`, like the "Finish setting up" card (spec 0003).
- About: a row in Settings, and a page reusing the slides' icons and
  strings (R9).
- Screenshots: `intro-1` to `intro-4`, after the animation, and the About
  page if it fits the list of spec 0001.
