# 0003. Onboarding: quick start

- Status: Implemented; R4 amended by [0016](0016-import-ignore-insurers-car-gifts.md) and [0017](0017-import-every-envelope-empty-hidden.md)
- Roadmap: UI refresh, "Onboarding"
- ADRs: [0003](../adr/0003-budget-model.md), [0004](../adr/0004-recurring-operations.md)
- Specs: [0002](0002-design-language.md) (look), [0001](0001-generated-screenshots.md) (screenshots)
- Date: 2026-12-07

## Problem

On first launch, Envelo asks for everything before showing anything: six
screens of forms (welcome with language and currency, household members
and their incomes, period start, envelopes, recurring payments, summary).
It is thorough but long, and someone curious gives up before seeing their
budget. Most of it can wait until the person has seen what Envelo does.

## Goals

- A usable budget in under a minute, in three short steps after the
  welcome screen.
- Every answer has a sensible starting value, so that "Next" is often
  enough.
- What is left out (household members, recurring payments, fine-tuning)
  is suggested from the home screen afterwards, never lost.
- Built with the design language (spec 0002).

## Non-goals

- The home screen's own redesign: its spec. This spec only adds the
  "finish setting up" card to it.
- A demo or sample budget to explore before setup.
- Where the first name is shown (a greeting on Home, for example): the
  home screen's spec decides. This spec only asks for it and stores it.
- Importing data from another app or a bank.
- Sync setup (phase 2): it will be offered later, from settings.

## Behaviour

### Flow

```
Welcome ──> 1. You ──────> 2. Period ──> 3. Envelopes ──> Home
   │                                                    (+ "Finish setting up" card)
   └──> Restore a backup ──> Home
```

- **R1. Welcome.** One screen: the app name, one sentence about what it
  does, a big "Get started" button, and a "Restore a backup" link. The
  language and currency are taken from the phone (French phone → French
  and euro; English, United States → English and dollar; otherwise English
  and euro) and shown on one line ("English · €"), tappable to change.
- **R2. Step 1, you.** "Let's start with you". Two fields:
  - the person's first name, required (Q1): not empty once spaces are
    trimmed, up to 50 characters;
  - "How much comes in each month, after tax?": one large amount field,
    the household's total. A hint says that the household's members can
    be detailed later. Required, and more than zero (Q2).

  "Next" stays disabled until both are valid.
- **R3. Step 2, period.** "When does your budget start again?" Two
  choices: "On the 1st of the month" (default) and "On payday", which asks
  for the day (1 to 31). The next start date is shown live ("Next period
  starts on Thursday 1 January").
- **R4. Step 3, envelopes.** A list of suggested envelopes, each with its
  icon, name and an amount already filled in from the income (Q3), and a
  switch to keep or drop it. Amounts can be edited in place; envelopes can
  be renamed, and one can be added. A live counter shows what is left to
  allocate, in the status colour when it goes negative ("150 € too much").
  The default "Misc" envelope is always there and cannot be removed.

  Suggested amounts are a fixed share of the income, rounded to the
  nearest 10 (10 €, 10 $) (Q3):

  | Envelope | Share |
  | --- | --- |
  | Rent | 30 % |
  | Groceries | 12 % |
  | Transport | 8 % |
  | Outings | 6 % |
  | Energy | 4 % |
  | Internet & phone | 3 % |
  | Subscriptions | 2 % |
  | Health | 2 % |
  | Savings | 10 % |

  The rest (23 %) is left to allocate, and Misc starts at 0.
- **R5. Finishing.** "Start" creates the budget and opens Home. A budget
  where allocations exceed the income can still be created; Home then
  shows it as over-allocated, as today.
- **R6. Moving around.** A progress indicator shows the step (1 of 3).
  Back goes to the previous step and keeps every answer. Nothing is saved
  until "Start": closing the app during setup starts over at Welcome.
- **R7. Finish setting up.** After setup, Home shows a "Finish setting up"
  card with up to three items, each opening the right screen:
  - "Add the people in your household" (to split the income per person
    and payday);
  - "Add your subscriptions and regular bills" (recurring payments);
  - "Review your envelopes".
  An item is ticked when done; the card disappears when all are done, or
  when dismissed (Q5).
- **R8. Restore a backup** imports the file as today and goes straight to
  Home, with no setup steps and no "Finish setting up" card.

### Examples

- English phone in France, income 2,400 €, period on the 1st (default),
  suggested envelopes kept as they are: three taps on "Next" and one on
  "Start" after typing the first name ("Alex") and the income.
- Paid on the 25th: in step 2, "On payday", day 25; the period shown on
  Home runs from 25 December to 24 January.
- Income 2,400 €: Rent 720 €, Groceries 290 € (12 % is 288 €), Transport
  190 €, Outings 140 €, Energy 100 €, Internet & phone 70 €,
  Subscriptions 50 €, Health 50 €, Savings 240 €: 1,850 € allocated,
  550 € left to allocate.
- In step 3, the person drops "Outings" and raises "Groceries" from 290 €
  to 350 €: the counter updates at each change (630 € left).

## Data

- Same data as today's setup creates: settings (language, currency,
  period start day), household, envelopes with their allocations, the
  default Misc envelope. No schema change.
- The household is created with **one member**, named with the first
  name, carrying the whole income (Q4). Adding people later splits it.
- The suggested envelopes and the share of income of each are constants
  in the app (templates), translated. They are not stored as such: only
  the envelopes the person keeps are created.
- "Finish setting up" items are derived from the data where possible
  (more than one member, at least one recurring payment). "Review your
  envelopes" is ticked when the envelopes screen has been opened once.
  Ticked items and the card's dismissal are device settings, not synced
  (Q5).

## Screens and text

| Key | English | French |
| --- | --- | --- |
| `onboardingWelcomeTitle` | Your budget, one envelope at a time | Votre budget, une enveloppe à la fois |
| `onboardingWelcomeBody` | Set it once, Envelo renews it every month. Everything stays on your phone. | Réglez-le une fois, Envelo le renouvelle chaque mois. Tout reste sur votre téléphone. |
| `onboardingGetStarted` | Get started | Commencer |
| `onboardingRestore` | Restore a backup | Restaurer une sauvegarde |
| `onboardingStep` | Step {current} of {total} | Étape {current} sur {total} |
| `onboardingYouTitle` | Let's start with you | Commençons par vous |
| `onboardingNameLabel` | Your first name | Votre prénom |
| `onboardingNameRequired` | Enter your first name | Indiquez votre prénom |
| `onboardingIncomeTitle` | How much comes in each month, after tax? | Combien entre chaque mois, après impôts ? |
| `onboardingIncomeHint` | For the whole household. You can detail it per person later. | Pour tout le foyer. Vous pourrez le détailler par personne plus tard. |
| `onboardingPeriodTitle` | When does your budget start again? | Quand votre budget repart-il ? |
| `onboardingPeriodFirst` | On the 1st of the month | Le 1er du mois |
| `onboardingPeriodPayday` | On payday | Le jour de la paie |
| `onboardingPeriodNext` | Next period starts on {date} | Prochaine période le {date} |
| `onboardingEnvelopesTitle` | Split it into envelopes | Répartissez-le en enveloppes |
| `onboardingEnvelopesHint` | Amounts are suggestions: change them, drop what you don't need. | Les montants sont des suggestions : modifiez-les, retirez ce dont vous n'avez pas besoin. |
| `onboardingLeftToAllocate` | {amount} left to allocate | Reste à allouer : {amount} |
| `onboardingOverAllocated` | {amount} too much | {amount} de trop |
| `onboardingStart` | Start | C'est parti |
| `finishSetupTitle` | Finish setting up | Terminez la configuration |
| `finishSetupHousehold` | Add the people in your household | Ajoutez les personnes de votre foyer |
| `finishSetupRecurring` | Add your subscriptions and regular bills | Ajoutez vos abonnements et factures régulières |
| `finishSetupEnvelopes` | Review your envelopes | Vérifiez vos enveloppes |

"Month" in the welcome text assumes the usual monthly period; every
period in Envelo is about a month long.

## Edge cases

- Income with cents, very large income (1 000 000 €): accepted; suggested
  amounts rounded (Q3) and shown without overflow.
- Payday on the 29th to 31st: shown and handled as ADR 0003 says (last day
  of shorter months); the "next period" line shows the real date.
- Every suggested envelope dropped: only Misc remains, with the whole
  income left to allocate; allowed.
- Language changed on Welcome: the following steps and the envelope names
  appear in that language.
- Phone language neither French nor English: English, euro, changeable on
  Welcome.
- Text at 200 %: each step scrolls; the main button stays reachable.
- Restoring a backup that fails: error message on Welcome, nothing created.
- Restoring a backup: no first name is asked; the members are the
  backup's.
- First name with accents, hyphens or non-Latin letters ("Zoé",
  "Jean-Luc", "Анна"): accepted as typed. Only spaces at the ends are
  removed.

## Acceptance criteria

- [x] **AC1.** From Welcome to Home takes 3 steps; with the defaults, only
  the first name and the income have to be typed.
- [x] **AC2.** Language and currency follow R1, and can be changed on
  Welcome.
- [x] **AC3.** Step 2 shows the correct next start date for every choice,
  including days 29 to 31.
- [x] **AC4.** Suggested amounts follow the agreed rule (Q3); the counter
  is right after every change; Misc cannot be removed.
- [x] **AC5.** Back keeps answers; closing the app before "Start" saves
  nothing.
- [x] **AC6.** The budget created is the same as today's setup would create
  for the same answers, with one household member named with the first
  name.
- [x] **AC7.** The "Finish setting up" card follows R7: items ticked from
  the data, card gone when done or dismissed, never shown after a restore.
- [x] **AC8.** "Next" on step 1 stays disabled while the first name is
  empty or only spaces, or the income is zero.
- [x] **AC9.** Every new string exists in English and French.
- [x] **AC10.** Screenshots (spec 0001) cover Welcome and each step, light
  and dark, English and French.

## Open questions

None.

## Decisions

- 2026-12-07: quick start, the rest suggested later from Home
  (maintainer). This replaces the phase 1 setup that asked for household
  members and recurring payments up front.
- 2026-12-08, answers of the maintainer:
  - Q1, asking for a name: yes, the first name, required; useful later
    (household members, sync). Where it is shown is decided by the home
    screen's spec.
  - Q2, income: required; no budget without an income.
  - Q3, suggested amounts: pre-filled from the shares of R4, rounded to
    the nearest 10, with the hint that they are suggestions.
  - Q4, the single member's name: the first name, since it is required.
  - Q5, "Finish setting up" card: dismissible; dismissal not synced, each
    device shows it once.
  - Q6, recurring payments: out of the setup; the card brings them back.
- 2026-12-09, part 1 (#67), choices the spec did not make, to confirm by
  the maintainer:
  - the look follows spec 0004: titles in large type, "Step 1 of 3" as a
    capital label over a bar of three segments, a round back button, the
    main button at the bottom of each step;
  - on Welcome, the "English · €" line is a pill at the top; it opens a
    sheet with the language and the currency;
  - the income is a large text field with the number keyboard, not the
    in-app keypad of spec 0004: step 1 also has the first name to type;
  - "On payday" shows the days 1 to 31; none is chosen at first, and
    "Next" waits for one (the next start line appears then);
  - the suggested amounts are filled in when step 3 opens; going back and
    changing the income updates the ones not typed by hand;
  - a renamed suggestion keeps its new name in any language; an added
    envelope has the "misc" icon and starts empty (0);
  - the counter of step 3 sits above "Start", always visible;
  - "Sport", a suggestion of the old setup, is not in the spec's table:
    it is gone;
  - two strings the table missed: `onboardingLanguageCurrency` ("Language
    and currency", title of the sheet), `onboardingPaydayDay` ("Which day
    are you paid?"), and `onboardingKeepEnvelope` ("Keep Rent", the
    screen reader label of a switch);
  - the titles grow up to 150 % with the system text size, so that a word
    fits on a line at 200 %.
- 2026-12-09, parts 2 and 3 (#48), choices the spec did not make,
  confirmed by the maintainer the same day:
  - the card sits on Home under the "per day" and "to allocate" tiles,
    above the envelopes;
  - it is closed with a "×" button (`finishSetupDismiss`, "Hide",
    "Masquer", its screen reader label);
  - a ticked item stays in the list, with a check mark and its text
    crossed out, and still opens its screen;
  - once all three are ticked, the card is gone for good on the device,
    even if a member or the last recurring payment is removed later;
  - a budget made before the quick start (an update from `v0.2.0`) never
    shows the card, like a restored backup; restoring a backup from
    Settings also removes it;
  - the screenshots of the steps (AC10) show the first name "Alex", an
    income of 2,400 € and the other defaults.
- 2026-12-11, amended by [spec 0009](0009-bank-statement-import.md): Welcome
  gets a second button, "Start from a bank export", which leads to a
  four-step variant of the quick start filled in from a bank export
  (spec 0009, R2 and R34 to R37). The steps described here are unchanged.

## Implementation notes

- Replaces `app/lib/src/features/setup/setup_screen.dart` (one screen with
  six pages) by the welcome screen and three steps. The data side
  (`SetupPlan` and the repository) stays; the quick start builds the same
  plan with one member and no recurring rules.
- The suggestion rule (R4, Q3) is a pure function, in `envelo_core` if it is
  budget logic or next to the templates in `app/`, with tests.
- Depends on spec 0002 for the look; can start with the flow on the
  current theme if 0002 takes longer.
- Suggested split: (1) flow and steps; (2) "Finish setting up" card on
  Home; (3) screenshots of every step.
