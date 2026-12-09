# 0006. Intro slides on the Welcome screen

- Status: Draft
- Roadmap: UI refresh, "Intro slides on the Welcome screen" (#69)
- ADRs: [0006](../adr/0006-distribution-and-updates.md) (updates from GitHub)
- Specs: [0003](0003-onboarding-quick-start.md) (Welcome and the steps), [0002](0002-design-language.md) (look), [0005](0005-logo-and-app-icon.md) (the mark), [0001](0001-generated-screenshots.md) (screenshots)
- Date: 2026-12-09

## Problem

The Welcome screen of the onboarding (spec 0003) says what Envelo does in
one sentence. Someone who installed it from a GitHub link does not know
yet what makes it different: envelopes rather than a list of expenses,
recurring payments that post themselves, nothing leaving the phone, no
account, updates from the app itself. Today they find out only by using
it.

## Goals

- Show what Envelo is, in a few short slides, before the setup steps.
- Never slow down someone who wants to start: "Get started" stays one
  tap away from the first screen, as in spec 0003 (a usable budget in
  under a minute).
- Built with the design language and the mark (specs 0002, 0005).

## Non-goals

- A guided tour of the screens once the budget exists (tooltips,
  coach marks): not planned.
- A demo budget to explore (spec 0003, non-goals).
- Sync and the desktop apps (phase 2): not presented before they exist.
- Changing the three setup steps (spec 0003).

## Behaviour

- **R1. Where.** The Welcome screen becomes a set of pages the person
  swipes through (see Q1). The first page is today's Welcome: the mark
  (spec 0005), the app's name, its sentence. The following pages present
  the app, one idea each.
- **R2. Always able to start.** "Get started" and "Restore a backup", and
  the language and currency line, stay at the bottom of every page: the
  person never has to see the slides. Swiping, or "Next" on a page,
  goes to the following one; on the last page, only "Get started" is
  left.
- **R3. The pages.** In this order (see Q2):
  1. **Welcome**: as today (spec 0003, R1).
  2. **Envelopes**: every euro of income goes into an envelope; each one
     shows what is left, and Home shows how much can be spent per day.
  3. **Recurring**: rent, subscriptions and loans are entered once and
     taken from their envelope on their date, every period.
  4. **Yours alone**: no account, no ads, no tracking; the budget stays on
     the phone, and a backup is a file the person keeps.
  5. **Up to date**: Envelo is free and open source; it tells you when a
     new version is out and installs it, without a store.
- **R4. What a page shows.** A picture at the top, a short title, one or
  two sentences (see Q3 for the picture). No amount the person has not
  entered is presented as theirs: examples are labelled as examples.
- **R5. Position.** A row of dots shows the current page and how many
  there are. A screen reader reads "Page 2 of 5".
- **R6. No auto-advance.** Pages change only when the person swipes or
  taps. With animations turned off on the phone, pages change without
  sliding.
- **R7. Only once.** The slides are part of Welcome: they are seen before
  the budget exists, and not after (see Q4).
- **R8. Language.** Changing the language on any page updates every page
  at once; the person stays on the same page.

### Examples

- Léa installs Envelo, taps "Get started" on the first page: step 1 of
  the setup, as today. She never saw pages 2 to 5.
- Karim swipes through the five pages, then taps "Get started" on the
  last one: step 1 of the setup.
- On page 3, Karim changes the language to French: page 3 is now in
  French, the dots still show 3 of 5.

## Data

None. Nothing stored: the slides belong to Welcome, which is shown only
while no budget exists.

## Screens and text

- **Welcome** (spec 0003, R1) with the pages of R3 and the dots of R5.
  The bottom (buttons, language line) does not move when the page
  changes.

The texts below are proposals, to be confirmed with Q2.

| Key | English | French |
| --- | --- | --- |
| `introEnvelopesTitle` | Every euro has a job | Chaque euro a sa place |
| `introEnvelopesBody` | Split your income into envelopes. Each one shows what is left, and Home how much you can spend today. | Répartissez vos revenus en enveloppes. Chacune montre ce qu’il reste, et l’accueil ce que vous pouvez dépenser aujourd’hui. |
| `introRecurringTitle` | Enter it once | Saisi une seule fois |
| `introRecurringBody` | Rent, subscriptions, loans: they are taken from their envelope on their date, every month. | Loyer, abonnements, crédits : ils sont déduits de leur enveloppe à leur date, chaque mois. |
| `introPrivateTitle` | Yours alone | Rien qu’à vous |
| `introPrivateBody` | No account, no ads, no tracking. Your budget stays on your phone, and your backups are files you keep. | Pas de compte, pas de pub, aucun pistage. Votre budget reste sur votre téléphone, et vos sauvegardes sont des fichiers que vous gardez. |
| `introUpdatesTitle` | Free and up to date | Libre et à jour |
| `introUpdatesBody` | Envelo is free and open source. It tells you when a new version is out and installs it, no store needed. | Envelo est gratuit et open source. Il vous prévient quand une nouvelle version sort et l’installe, sans passer par un store. |
| `introNext` | Next | Suivant |
| `introPageLabel` | Page {page} of {count} | Page {page} sur {count} |

"Euro" and "month" in the texts assume the common case, as the Welcome
sentence of spec 0003 already does; see Q2.

## Edge cases

- **Large text (200 %)**: the page's text scrolls inside the page; the
  buttons at the bottom stay visible.
- **Small screens**: the picture shrinks before the text does.
- **Restore a backup** from any page: as spec 0003; after a restore, Home.
- **Closing the app on page 4**: the next launch starts on page 1, as
  spec 0003 starts over at Welcome.
- **Right-to-left languages**: none today; the pages would follow the
  reading direction.
- **A dollar budget**: the title "Every euro has a job" is wrong for
  dollars; see Q2.

## Acceptance criteria

- [ ] **AC1.** From the first page, "Get started" leads to step 1 in one
  tap (R2).
- [ ] **AC2.** Swiping and "Next" go through the pages of R3 in order;
  the last page has no "Next" (R2, R3).
- [ ] **AC3.** The dots show the current page; a screen reader reads
  "Page n of 5" (R5).
- [ ] **AC4.** Nothing changes page by itself; with animations off, no
  slide (R6).
- [ ] **AC5.** Changing the language keeps the current page (R8).
- [ ] **AC6.** At 200 % text, no overflow and the buttons stay visible.
- [ ] **AC7.** Screenshots (spec 0001) show each page, light and dark,
  English and French.

## Open questions

- **Q1. Where the slides go.** (a) Inside Welcome: page 1 is today's
  Welcome, "Get started" is on every page, nothing is added for someone
  in a hurry; (b) before Welcome, as separate slides with "Skip", then
  Welcome. Recommended: **(a)**. It keeps spec 0003's promise (setup in
  three steps after Welcome) and adds no tap; (b) puts a "Skip" in front
  of everyone.
- **Q2. Which pages, and their words.** The five of R3 (Welcome,
  envelopes, recurring, private, up to date) with the texts of the table,
  or fewer? Recommended: **the five**, with "Every euro has a job"
  replaced by a title without a currency ("Every amount has its place")
  since the budget may be in dollars. Say which texts to change.
- **Q3. The picture of each page.** (a) A large rounded icon of the app
  (spec 0002) in a tinted circle; (b) a small piece of the real app drawn
  with its own widgets: an envelope card with "Groceries, 180 € left of
  400 €" for envelopes, a recurring row "Rent, 800 €, on the 5th"; the
  mark for Welcome. Examples are labelled as such (R4). Recommended:
  **(b)**. It shows the app as it is, follows the theme and the
  language, and needs no image file; (a) is quicker to build.
- **Q4. See them again later.** Should Settings, About, have a "Discover
  Envelo" entry that shows the pages again? Recommended: **no** for now:
  the user guide already explains the app, and it can be added later
  without changing anything else.

## Decisions

None yet.

## Implementation notes

- In `onboarding_screen.dart` (from #67): the Welcome page becomes a
  `PageView` above a fixed bottom area; no new package.
- The pictures of Q3 (b) reuse the envelope card and the recurring row
  of spec 0002 with fixed example values, outside any provider.
- Lands after #67 (onboarding part 1) and after the logo (spec 0005),
  whose mark is on page 1.
- Screenshots: one image per page in the onboarding set (spec 0001).
