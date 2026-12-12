# 0004. Modern screens: navigation, home, add expense, settings, transactions

- Status: Implemented; R9, R10, R11 and R15 amended by [0019](0019-home-envelope-cards.md); R11 and R16 amended by [0017](0017-import-every-envelope-empty-hidden.md)
- Roadmap: UI refresh, "Modern screens"
- ADRs: [0003](../adr/0003-budget-model.md)
- Specs: [0002](0002-design-language.md) (design language), [0003](0003-onboarding-quick-start.md) (onboarding, unchanged here)
- Date: 2026-12-08

## Problem

With the design language of spec 0002 applied, the screens still look like
plain Material lists: a flat bar of five tabs, a list of rows on every
screen, the system keyboard to type an amount. The maintainer finds the
result raw and dated. Prototypes inspired by GymMane (an open-source,
offline Android app) were approved on 2026-12-08: this spec writes down
what they show.

## Goals

- A floating navigation bar with the main action in its centre.
- A home made of tiles, with envelopes in a grid.
- An add-expense screen that is fast and shows the effect of the expense.
- Settings that start with the household, as a profile.
- A transactions screen grouped by day, with a day strip and a search.

## Non-goals

- The onboarding (spec 0003) and the editors of envelopes, recurring
  payments and incomes: they take the new tokens (spec 0002) but keep
  their layout. Their own redesign can follow.
- A ring chart on home, envelope "macro" bars, a consistency strip: ideas
  noted for later (roadmap "Later").
- New budget rules: everything shown is computed by `envelo_core` as today.
- Copying GymMane: ideas only, no assets, no look-alike.

## Behaviour

### Design language additions (spec 0002)

- **R1.** Small labels above a value ("eyebrows") are in capitals, 11,
  bold, letter-spaced: AVAILABLE, PER DAY, TO ALLOCATE, section groups.
- **R2.** Tiles and cards have a 26 radius; rows that stand alone (a
  setting, a transaction group) 22; pills and capsules are fully round.
- **R3.** A selected choice in a capsule selector or a chip is an inverted
  pill: text colour as background, background colour as text.
- **R4.** Dark backgrounds are near black (`#0D0F12`), cards a step lighter
  (`#181B20`); light backgrounds stay warm off-white (`#F2F1ED`), cards
  white. Contrast rules of spec 0002 (R11) still apply.
- **R5.** Amounts in tiles are extra bold; cents and the currency are half
  size, the currency in the muted colour.

### Navigation

- **R6.** A floating capsule at the bottom, above the content, with four
  destinations as icons (Home, Envelopes, Transactions, Recurring) and, in
  its centre, a round accent button that adds an expense. The current
  destination sits on a pill. Each icon has its name for screen readers
  and as a tooltip.
- **R7.** Settings open from a round button at the top right of home.
  The screens' own floating action buttons go: "+ envelope" and "+ recurring"
  move to a round "+" button in their screen's header.

### Home

- **R8.** Header: today's date as an eyebrow ("SATURDAY 12 DECEMBER"),
  the period as the title ("December" when the period is a calendar month,
  "28 Nov – 27 Dec" otherwise), a capsule with the previous and next
  period, and the settings button. Away from the current period, a "Back
  to today" pill appears under the title.
- **R9.** The main tile: AVAILABLE, the hero amount, a "days left" pill, a
  bar of what is spent and upcoming out of what is allocated, and under
  it "1,333 € spent" and "of 1,445 €".
- **R10.** Two tiles side by side: PER DAY (the daily allowance) and TO
  ALLOCATE (left to allocate, in the accent colour; OVER-ALLOCATED in the
  overspent colour when negative). Tapping TO ALLOCATE opens Envelopes.
- **R11.** "Envelopes" with a "See all" pill, then the envelopes in a grid
  of two: icon on a rounded square, status pill when not on track, name,
  what is left, a bar, "278 € of 320 €" (with upcoming: "13 € + 27 €
  upcoming"). Tapping one opens its transactions.
- **R12.** "Upcoming payments" under the grid, as one card of rows, when
  there are any.

### Add expense

- **R13.** Full height, opened by the centre button: a close button, the
  title, and a capsule Expense / Refund.
- **R14.** The amount, very large and centred, typed on an in-app keypad
  (digits, the language's decimal separator, delete). No system keyboard
  for the amount. At most 2 decimals and 9 digits before them.
- **R15.** Under the amount, once an envelope is chosen, its effect:
  "€18.20 left in Groceries" (on-track colour), in the near-limit colour
  from 80 % used, "Outings will be €45.90 over" in the overspent colour.
- **R16.** Envelopes as tiles in a row that scrolls sideways: icon, name,
  what is left. The chosen one has an accent outline. None is chosen when
  the screen opens (as today), unless opened from an envelope.
- **R17.** Date as pills: Today (chosen), Yesterday, Other date (opens the
  date picker and then shows the chosen date).
- **R18.** A note, optional, in a capsule field; the system keyboard opens
  for it and hides the keypad.
- **R19.** A large button "Add €23.40" with the amount; disabled while the
  amount is zero. Without an envelope, tapping it says "Choose an
  envelope" (as today).
- **R20.** Editing a transaction uses the same screen, titled "Edit", with
  "Save" and a delete button in the header.

### Settings

- **R21.** A back button, the title "Settings" in large type.
- **R22.** First, the household card: an avatar with the first letter of
  the first member's name, the members' names ("Alex", "Alex and Sam"),
  "1 member · since December 2026", an "Edit" pill that opens Household
  and incomes, and pills: income per month, number of envelopes, number of
  recurring payments.
- **R23.** Groups with eyebrows (APPEARANCE, BUDGET, DATA, ABOUT); every
  setting is its own rounded row: icon on a disc, label, value, chevron.
  Theme is a capsule selector.

### Transactions

- **R24.** Header: the title, a summary line ("9 expenses · €1,333 in
  December"), round search and "+" buttons.
- **R25.** A strip of the period's days that scrolls sideways, today
  chosen-looking, days with transactions marked by a filled disc. Tapping
  a day shows only that day; tapping it again shows the whole period.
- **R26.** Envelope filter pills (All, then each envelope with its icon).
- **R27.** Days as eyebrows with a fine line and the day's total on the
  right; each day's transactions in one card of rows: icon square, label,
  envelope (with the recurring icon for an automatic one), amount.
- **R28.** Search filters the period's transactions by note or envelope
  name, as one types; "No transaction matches" when none does.

### Examples

- Home on 12 December 2026, demo budget: AVAILABLE 84.73 €, "20 days
  left", 1,333 € spent of 1,445 €; PER DAY 4.23 €; TO ALLOCATE 955.00 €.
- Add expense: 23.40 € on Groceries (41.60 € left) shows "18.20 € left
  in Groceries" in the near-limit colour; on Outings (22.50 € over) "Outings
  will be 45.90 € over".

## Data

None stored. "Left after the expense" is computed by `envelo_core`.

## Screens and text

| Key | English | French |
| --- | --- | --- |
| `homeAvailable` | Available | Disponible |
| `homePerDay` | Per day | Par jour |
| `homeToAllocate` | To allocate | À allouer |
| `homeOverAllocated` | Over-allocated | Trop alloué |
| `homeSpent` | {amount} spent | {amount} dépensés |
| `homeOfAllocated` | of {amount} | sur {amount} |
| `seeAll` | See all | Tout voir |
| `backToToday` | Back to today | Revenir à aujourd’hui |
| `envelopeUpcoming` | {spent} + {upcoming} upcoming | {spent} + {upcoming} à venir |
| `addExpenseLeftAfter` | {amount} left in {envelope} | Il restera {amount} dans {envelope} |
| `addExpenseOverAfter` | {envelope} will be {amount} over | {envelope} dépassera de {amount} |
| `dateYesterday` | Yesterday | Hier |
| `dateOther` | Other date | Autre date |
| `noteHint` | Add a note (optional) | Ajouter une note (facultatif) |
| `addAmount` | Add {amount} | Ajouter {amount} |
| `keypadDelete` | Delete | Effacer |
| `householdMembersSince` | {count, plural, =1{1 member} other{{count} members}} · since {month} | {count, plural, =1{1 membre} other{{count} membres}} · depuis {month} |
| `householdNames` | {first} and {second} | {first} et {second} |
| `incomePerMonth` | {amount} / month | {amount} / mois |
| `envelopeCount` | {count, plural, =1{1 envelope} other{{count} envelopes}} | {count, plural, =1{1 enveloppe} other{{count} enveloppes}} |
| `recurringCount` | {count, plural, =1{1 recurring} other{{count} recurring}} | {count, plural, =1{1 récurrent} other{{count} récurrents}} |
| `transactionsSummary` | {count, plural, =1{1 expense} other{{count} expenses}} · {amount} in {period} | {count, plural, =1{1 dépense} other{{count} dépenses}} · {amount} en {period} |
| `searchHint` | Search a note or envelope | Rechercher une note ou une enveloppe |
| `searchNoMatch` | No transaction matches | Aucune transaction ne correspond |

Existing strings are reused for the rest (Edit, Today, Settings, the
navigation names, the group titles of Settings).

## Edge cases

- More than two members: "Alex, Sam and Lou" (names joined with commas,
  "and" before the last).
- No envelope yet besides Misc: the grid shows Misc alone.
- An amount at the 9-digit limit: further digits are ignored; the hero
  amount shrinks to stay on one line (spec 0002, R22).
- Refund: the effect line adds instead ("€53.80 left in Groceries").
- A period that is not a calendar month: its dates as the title.
- 200 % text size: tiles grow in height, the grid keeps two columns; the
  floating bar keeps its icons; the keypad keys keep at least 48 high.
- Screen readers: the keypad keys read their digit, delete reads
  "Delete"; the day strip reads full dates.

## Acceptance criteria

- [x] **AC1.** The floating bar of R6 replaces the bottom tabs; settings
  open from home (R7).
- [x] **AC2.** Home shows R8 to R12 with the demo budget's numbers.
- [x] **AC3.** Add expense works with the keypad only, shows the effect of
  R15 in its three colours, the quick dates, and adds the transaction.
- [x] **AC4.** Editing a transaction uses the same screen (R20).
- [x] **AC5.** Settings start with the household card of R22.
- [x] **AC6.** Transactions: day strip, filter pills, grouped days with
  totals, search (R24 to R28).
- [x] **AC7.** Light and dark pass the contrast check of spec 0002; every
  screen passes the 200 % check.
- [x] **AC8.** Screenshots updated; the user guide describes the new
  navigation, keypad and search, in English and French.

## Open questions

None.

## Decisions

- 2026-12-08, maintainer: the prototypes of home, add expense, settings
  and transactions are approved as shown ("j'aime bien tout"). Choices
  they settle:
  - light and dark, following the system (as today);
  - navigation icons without visible labels (screen readers and tooltips
    keep them);
  - the green-teal accent is kept;
  - add-expense keypad in the app, effect line, quick dates;
  - settings start with a household card, without gamification.
- 2026-12-08, part 1 (#42), choices the spec did not make, to confirm by
  the maintainer:
  - outside the current period there is no daily allowance: the PER DAY
    tile is hidden and TO ALLOCATE takes the whole width;
  - "Back to today" is a neutral pill: in the accent on its tint, it fell
    below 4.5:1 in light;
  - TO ALLOCATE shows 0.00 when everything is allocated (the old banner
    was hidden then);
  - the colour of the main bar is the status of the whole budget, by the
    rule of one envelope (`PeriodSummary.status` in `envelo_core`);
  - bottom sheets open above the floating bar, which hid their buttons;
  - at 200 % text, the period title, the section titles and the status
    pills shrink on one line rather than breaking a word.
- 2026-12-08, part 2 (#43), choices the spec did not make, to confirm by
  the maintainer:
  - deleting from the edit screen is at once, with "Undo" in a message,
    as when swiping a transaction aside (no confirmation);
  - a hardware keyboard types the amount too (digits, "." or ",",
    backspace), except while the note is typed;
  - the effect line shows as soon as an envelope is chosen, with what is
    left before anything is typed;
  - the edit screen keeps the title "Edit transaction" and the button
    "Save", without the amount;
  - the amount field of spec 0002 (`AmountInput`) is removed: nothing
    uses it any more.
- 2026-12-08, part 3 (#44), choices the spec did not make, to confirm by
  the maintainer:
  - "since" on the household card is the month the budget's first period
    started (the earliest allocation or income amount): nothing stores
    when the budget was created;
  - the recurring count leaves out the payments that have ended;
  - the "Household and income" row of Settings goes: the card's "Edit"
    opens it; at 200 % text, "Edit" goes under the pills;
  - the theme selector loses its icons, as in the prototype;
  - Transactions keep the arrows to change period, above the day strip;
    for a period that is not a calendar month, the summary line uses its
    dates ("in 28 Nov – 27 Dec");
  - the day strip opens on today, or on the last day of a past period;
  - search, the day and the envelope filter combine;
  - string keys: `recurringShortCount` (as `recurringCount` was taken),
    and `edit` and `search`, which the table missed.
- 2026-12-09, maintainer (#59): the choices of parts 1, 2 and 3 above,
  "to confirm by the maintainer", are confirmed as built.

## Implementation notes

- After #40 (spec 0002 applied), stacked on it.
- Split: (1) tokens of R1 to R5, the floating bar and home; (2) add
  expense; (3) settings and transactions. Each with its screenshots.
- "Left after" is a method of the envelope summary in `envelo_core`, with
  its tests.
