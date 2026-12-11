# 0008. Envelopes, recurring payments and editors in the new style

- Status: Accepted
- Roadmap: UI refresh, "Other screens redesigned: envelopes, recurring, editors" (#49)
- ADRs: [0003](../adr/0003-budget-model.md), [0004](../adr/0004-recurring-operations.md)
- Specs: [0002](0002-design-language.md) (design language), [0004](0004-modern-screens.md) (modern screens, whose style this applies), [0003](0003-onboarding-quick-start.md) (household asked at setup)
- Date: 2026-12-11

## Problem

Home, add expense, settings and transactions look the way spec 0004 says.
The other screens still look like plain Material lists: Envelopes and
Recurring are rows of `ListTile` with "⋮" menus and drag handles, the
envelope editor is a sheet of outlined-looking fields, the recurring
editor is a long form of drop-downs, and Household is a list with dividers
and a floating button that spec 0004 removed everywhere else. Going from
Home to Envelopes feels like going into another app. And an envelope has
no screen of its own: tapping one on Home opens Transactions with a
filter, where its allocation and its recurring payments are not shown.

## Goals

- Envelopes, Recurring, Household and the three editors (envelope,
  recurring payment, income) in the style of spec 0004: eyebrows, tiles
  and rounded rows, inverted pills, capsule selectors, one main action.
- One place to see an envelope: what is left, what was spent, its
  allocation, its recurring payments and its transactions.
- Editors that feel like add expense: the amount first and large.
- The same information as today, and the same budget rules.

## Non-goals

- New budget rules: rollover, savings envelopes, spreading yearly
  payments (roadmap "Later"). Everything shown is computed by
  `envelo_core` as today.
- Changing what an allocation change, an archive or a recurring rule
  means (ADR 0003, ADR 0004).
- The onboarding (spec 0003) and the screens of spec 0004.
- Charts of an envelope over time (roadmap phase 3, "Charts and reports").
- Skipping one occurrence of a recurring payment from the list: deleting
  the posted transaction already does it (ADR 0004).

## Behaviour

### Common to every screen of this spec

- **R1.** Headers follow spec 0004: large title, actions as round buttons
  at the top right ("+", search), a round back button on screens opened
  from another one. No floating action button, no "⋮" menu on a row: the
  actions of a row are on the screen it opens.
- **R2.** Groups start with an eyebrow (spec 0004, R1). A list of things
  is one card of rows (radius 22), rows separated by space, not dividers.
- **R3.** Choices between two or three options are capsule selectors with
  an inverted pill for the chosen one (spec 0004, R3); longer lists
  (envelope, day, month) are tiles or pills that scroll sideways, or a
  sheet, never a drop-down field.
- **R4.** Every screen keeps working at 200 % text size and with a screen
  reader (spec 0002, R22 and R23); the contrast check covers the new
  colours.

### Envelopes

- **R5.** Header: the title "Envelopes", a round "+" (new envelope).
- **R6.** First, a tile: the eyebrow TO ALLOCATE, the amount left to
  allocate as the hero amount (in the accent colour; OVER-ALLOCATED and
  the overspent colour when negative, as on Home), a bar of what is
  allocated out of the income, and under it "2,400 € income · 1,445 €
  allocated".
- **R7.** Then the envelopes of the current period, in their order, as
  one card of rows: the envelope's icon on its rounded square, its name,
  "320 € per period" under it, and on the right what is left this period
  with its status colour; a thin bar of what is spent and upcoming. Misc
  shows its amount like the others, and "For anything that fits nowhere
  else" under its name.
- **R8.** Tapping an envelope opens its screen (R10 to R14).
- **R9.** Reordering: a long press on a row lifts it, and it is dragged
  to its place; no drag handles. Screen readers get "Move up" and "Move
  down" actions on each row. Misc moves like the others.
- **R9a.** Under the list, when there are archived envelopes, an ARCHIVED
  section, folded by default ("Archived · 2" and a chevron). Unfolded:
  the archived envelopes as rows (icon, name, "Archived on 1 Nov"), each
  with a "Restore" pill. Restoring asks "Restore “Outings”?" with "It
  comes back from the current period, with the amount it had."; once
  confirmed, the envelope is in the list again from the start of the
  current period, at the end of the order, with the allocation it had
  when it was archived. The periods between its archive and its restore
  keep their amounts: nothing allocated to it, nothing spent.

### An envelope's screen (new)

- **R10.** Opened from Envelopes, from an envelope tile on Home, and from
  the envelope of a transaction. Header: back button, the envelope's icon
  and name as the title, an "Edit" pill.
- **R11.** The main tile: LEFT, the hero amount in the status colour, the
  status pill when not on track, a bar, "278 € spent of 320 €" (with
  upcoming: "251 € + 27 € upcoming of 320 €"), and the period ("December"
  or "28 Nov – 27 Dec"). The period can be changed with the capsule of
  Home (previous, next, "Back to today").
- **R12.** RECURRING: the envelope's recurring payments that have not
  ended, as rows (name, "Every month on the 5th", amount); tapping one
  opens its editor. Hidden when there are none.
- **R13.** THIS PERIOD: the envelope's transactions of the period, grouped
  by day as on Transactions (spec 0004, R27), newest first; tapping one
  opens it in the add-expense screen, in edit mode. When there are none:
  "Nothing spent from this envelope yet this period."
- **R14.** A round "+" in the header adds an expense with this envelope
  already chosen (spec 0004, R16).

### Envelope editor

- **R15.** Full height, like add expense (spec 0004, R13): close button,
  title "New envelope" or "Edit envelope", and "Save" / "Create" as the
  large button at the bottom.
- **R16.** At the top, the envelope as it will look: icon on its rounded
  square in its colour, the name field next to it.
- **R17.** The amount per period, large, under the eyebrow PER PERIOD,
  typed with the phone's number keyboard (a large amount field, not the
  in-app keypad of add expense). When editing: "A new amount applies from the
  current period; past periods keep theirs." (unchanged rule, ADR 0003).
- **R18.** ICON: the curated icons (spec 0002, R18) in a grid of rounded
  squares; the chosen one in its colour with an accent outline. COLOUR:
  the palette as discs, the chosen one with a check. Picking an icon
  still brings its suggested colour until a colour is picked by hand.
- **R19.** When editing an envelope other than Misc, an "Archive envelope"
  button at the bottom, in the overspent colour, with the confirmation of
  today ("Archive “Outings”?" and its explanation). Misc has none.

### Recurring

- **R20.** Header: the title "Recurring", a round "+".
- **R21.** First, two tiles side by side: PER MONTH (the average over the
  next 12 months) and OVER 12 MONTHS, as today, in the tile style of
  Home's PER DAY / TO ALLOCATE.
- **R22.** Then the payments in three groups, each a card of rows under
  its eyebrow: THIS PERIOD (due in the current period, posted or not, by
  due date), LATER (next due after the current period, by date), ENDED
  (end date passed, folded like ARCHIVED in Envelopes). An empty group is
  hidden. Each row: the envelope's icon on its rounded square, the name,
  "Every month on the 5th · Video streaming" (frequency and envelope),
  and on the right the amount with its due date under it ("Dec 20" in
  THIS PERIOD, "Jan 5" in LATER). A payment of the current period already
  posted shows "Paid · Dec 5" with a check.
- **R23.** Tapping a payment opens its editor. Deleting moves to the
  editor (R28), with today's confirmation.
- **R24.** Empty state as today (icon, sentence, "New recurring
  payment").

### Recurring payment editor

- **R25.** Full height, like the envelope editor (R15), title "New
  recurring payment" or "Edit recurring payment".
- **R26.** From top to bottom: the name (hint "Netflix, rent, gym…"); the
  price, large (phone's number keyboard), with a capsule Fixed / Per month above it; ENVELOPE
  as tiles that scroll sideways (spec 0004, R16); a capsule Monthly /
  Yearly; DUE DAY as pills 1 to 31 that scroll sideways (with the hint
  for short months when 29, 30 or 31 is chosen); for yearly, the month as
  pills; FIRST PAYMENT and END DATE as rows that open the date picker.
- **R27.** Fixed price when editing: "New price from" as today. Per month:
  one row per month with its amount and a remove button, and "Add a
  month"; the hint of today is kept.
- **R28.** When editing, a "Delete" button at the bottom, in the overspent
  colour, with today's confirmation ("No more payments will be added.
  Those already taken stay in their envelope.").

### Household and incomes

- **R29.** Header: back button, the title "Household and income", a round
  "+" that adds a person (the floating button goes, spec 0004, R7).
- **R30.** One card per person, as the household card of Settings: avatar
  with the first letter, the name, "Edit" pill (rename, remove), and
  under it the person's incomes as rows: label, "paid on the 25th", the
  amount planned this period, and "Received 2,550 €" when an actual
  amount was entered. An "Add income" pill closes the card. Incomes of no
  one in particular get their own card, titled "No one in particular".
- **R31.** First, a tile: INCOME THIS PERIOD and the total, the sum of
  the incomes counted in the current period (planned, or received when
  entered), as `envelo_core` computes it today for "left to allocate".

### Income editor

- **R32.** Full height like the other editors: the name; the planned
  amount, large (phone's number keyboard), under PER MONTH, with today's hint about raises;
  RECEIVED THIS PERIOD (optional), with today's hint; PAY DAY as pills
  ("Not set", 1 to 31). "Stop counting this income" at the bottom, when
  editing, in the overspent colour.

### Examples

Demo budget of the screenshots (spec 0001), Saturday 12 December 2026,
period from the 1st:

- Envelopes: TO ALLOCATE 955.00 €, "2,400.00 € income · 1,445.00 €
  allocated"; Groceries "320.00 € per period", 41.60 € left, near the
  limit; Rent "850.00 € per period", 0.00 € left, on track.
- Groceries' screen: LEFT 41.60 €, "Near the limit", "278.40 € spent of
  320.00 €", RECURRING hidden, THIS PERIOD with Friday 11 "Supermarket
  89.90 €", Wednesday 9 "Market 23.15 €"…
- Subscriptions' screen: RECURRING with Music 10.99 €, Phone plan
  15.99 €, Video streaming 13.49 €.
- Recurring: PER MONTH 890.47 €, OVER 12 MONTHS 10,685.64 €; THIS
  PERIOD: Rent "Paid · Dec 1" 850.00 €, Video streaming "Paid · Dec 5"
  13.49 €, Music "Dec 20" 10.99 €, Phone plan "Dec 25" 15.99 €; LATER and
  ENDED hidden (empty).
- Outings archived on 1 November 2026 at 150 €: Envelopes shows
  "Archived · 1", folded. Restored on 12 December: December and later
  allocate 150 € to it; November keeps nothing allocated to it.
- Editing Groceries' amount from 320 € to 350 € on 12 December: December
  and later use 350 €, November keeps 320 € (ADR 0003).

## Data

None new: no table, no field, no migration. Everything shown is read from
what is stored (envelopes, allocations, recurring rules and prices,
incomes, transactions) or computed by `envelo_core` (left, spent,
upcoming, status, income of the period, cost over 12 months).

Restoring an archived envelope (R9a) writes existing records only, all
synced like any other: `archivedOn` back to empty, the sort order at the
end, an allocation of 0 from its archive date and one of its last amount
from the start of the current period (allocations are effective-dated,
ADR 0003, so the periods in between keep their totals). Two devices
archiving and restoring at once: last write wins, as for archiving
today.

## Screens and text

Screens: Envelopes, an envelope's screen (new), envelope editor,
Recurring, recurring payment editor, Household and income, income editor.
Each has its empty, loading and 200 % states; none needs the network.

New strings (existing ones are reused for the rest: Edit, Save, Create,
Delete, Archive, the hints and confirmations quoted above, the status
words, `homeToAllocate`, `homeOverAllocated`, `homeSpent`,
`homeOfAllocated`, `perPeriod`, `perMonthAverage`, `perYear`,
`everyMonthOn`, `everyYearOn`, `noPerson`, `addPerson`, `addIncome`,
`stopIncome`, `newEnvelope`, `editEnvelope`, `newRecurring`,
`editRecurring`):

| Key | English | French |
| --- | --- | --- |
| `envelopesIncomeAllocated` | {income} income · {allocated} allocated | {income} de revenus · {allocated} alloués |
| `envelopeLeft` | Left | Reste |
| `envelopeSpentOf` | {spent} spent of {allocated} | {spent} dépensés sur {allocated} |
| `envelopeSpentUpcomingOf` | {spent} + {upcoming} upcoming of {allocated} | {spent} + {upcoming} à venir sur {allocated} |
| `envelopeRecurring` | Recurring | Récurrents |
| `envelopeThisPeriod` | This period | Cette période |
| `envelopeNothingSpent` | Nothing spent from this envelope yet this period. | Rien de dépensé dans cette enveloppe pour l’instant cette période. |
| `perPeriodEyebrow` | Per period | Par période |
| `iconEyebrow` | Icon | Icône |
| `colorEyebrow` | Colour | Couleur |
| `archiveEnvelopeButton` | Archive envelope | Archiver l’enveloppe |
| `recurringPaid` | Paid · {date} | Prélevé · {date} |
| `recurringWithEnvelope` | {schedule} · {envelope} | {schedule} · {envelope} |
| `priceEyebrow` | Price | Prix |
| `envelopeEyebrow` | Envelope | Enveloppe |
| `dueDayEyebrow` | Due day | Jour du prélèvement |
| `deleteRecurringButton` | Delete recurring payment | Supprimer le paiement récurrent |
| `incomeThisPeriod` | Income this period | Revenus de la période |
| `paidOnTheDay` | paid on the {day} | versé le {day} |
| `receivedAmount` | Received {amount} | Reçu {amount} |
| `payDayEyebrow` | Pay day | Jour de paie |
| `moveUp` | Move up | Monter |
| `moveDown` | Move down | Descendre |
| `recurringThisPeriod` | This period | Cette période |
| `recurringLater` | Later | Plus tard |
| `recurringEnded` | Ended | Terminés |
| `archivedEnvelopes` | Archived · {count} | Archivées · {count} |
| `archivedOnDate` | Archived on {date} | Archivée le {date} |
| `restoreEnvelope` | Restore | Restaurer |
| `restoreEnvelopeTitle` | Restore “{name}”? | Restaurer « {name} » ? |
| `restoreEnvelopeBody` | It comes back from the current period, with the amount it had. | Elle revient à partir de la période en cours, avec le montant qu’elle avait. |



Screenshots (spec 0001), light and dark, English and French:

| Image | Change |
| --- | --- |
| `envelopes` | Redrawn (R5 to R7). |
| `envelope` | Becomes Groceries' screen (R10 to R13) instead of Transactions filtered on Groceries. |
| `recurring` | Redrawn (R20 to R22). |
| `envelope-editor` | New: editing Groceries. |
| `recurring-editor` | New: editing Video streaming. |
| `household` | New: Alex with the 2,400 € salary. |

## Edge cases

- **Archived envelope**: not in Envelopes from its archive date; its
  screen can still be opened from a past transaction, and shows the
  periods where it was visible, with "Archived" under its name and no
  "Edit" or "+".
- **Past periods** on an envelope's screen: allocation, spent and
  transactions of that period; no "upcoming".
- **Over-allocated**: the TO ALLOCATE tile turns to OVER-ALLOCATED with
  the amount over, in the overspent colour, as on Home.
- **No income** (incomes all stopped): TO ALLOCATE is negative as soon as
  something is allocated; the bar of R6 is full and in the overspent
  colour.
- **An envelope with recurring payments is archived**: its payments keep
  being posted to it, as today (ADR 0004 does not change); its screen's
  RECURRING section still lists them.
- **A recurring payment whose envelope is archived**: in its editor the
  archived envelope is shown as the chosen tile, after the others, so the
  payment can be moved to another one.
- **Due day 31** in a 30-day month: the hint of today; nothing changes in
  the rule (ADR 0004).
- **Yearly payment**: "Every year on 3 March · Insurance"; under LATER
  eleven months of the year, under THIS PERIOD in March.
- **Restored envelope in a period between its archive and its restore**:
  it shows there with 0 € allocated and nothing spent; that period's
  income, allocated and left to allocate do not change.
- **Ended payment** (end date passed): no amount, "Ended".
- **Long names** (envelope, payment, person): two lines, then an
  ellipsis; screen readers read the whole name.
- **Large amounts**: hero amounts shrink to fit one line (spec 0002,
  R22).
- **One person, one income** (after the quick start): one card; removing
  the last person leaves the incomes under "No one in particular".
- **Several devices**: nothing new is stored, so nothing new to merge
  (restoring writes existing records: last write wins, as for
  archiving).

## Acceptance criteria

- [ ] **AC1.** No screen of this spec has a floating action button, a
  "⋮" row menu or a drop-down field (R1, R3).
- [ ] **AC2.** Envelopes shows the TO ALLOCATE tile and the rows of R6 and
  R7 with the demo budget's numbers; tapping a row opens its screen (R8).
- [ ] **AC3.** Envelopes are reordered by a long press and a drag,
  without handles, and with a screen reader through "Move up" / "Move
  down" (R9).
- [ ] **AC3a.** Archived envelopes are listed in a folded ARCHIVED
  section; restoring one brings it back from the current period with its
  last amount, and the totals of the periods in between do not change
  (R9a).
- [ ] **AC4.** An envelope's screen shows R11 to R14, opens from
  Envelopes, Home and a transaction, and follows the period capsule.
- [ ] **AC5.** The envelope editor creates, edits and archives an
  envelope as today (same stored records), with R15 to R19.
- [ ] **AC6.** Recurring shows the tiles of R21 and the THIS PERIOD /
  LATER / ENDED groups of R22, ENDED folded; a posted payment of the
  period shows "Paid".
- [ ] **AC7.** The recurring editor saves the same rule as today for each
  combination: fixed / per month, monthly / yearly, with and without end
  date (R25 to R28); the tests of the current form still pass after being
  moved to the new widgets.
- [ ] **AC8.** Household and the income editor do what they do today
  (add, rename, remove a person; add, edit, stop an income; received
  amount) with R29 to R32.
- [ ] **AC9.** Light and dark pass the contrast check; every screen of
  this spec passes the 200 % check.
- [ ] **AC10.** The screenshots of the table above are added or updated;
  the user guide (English and French) describes the envelope's screen,
  reordering and the new editors.

## Open questions

None.

## Decisions

- 2026-12-11, maintainer, all as recommended:
  - Q1: each envelope has its own screen (R10 to R14), opened from
    Envelopes, Home and a transaction.
  - Q2: envelopes are reordered by a long press and a drag, without
    handles; "Move up" / "Move down" for screen readers (R9).
  - Q3: the Envelopes list is made of rows, not a grid (R7).
  - Q4: amounts in the editors are typed with the phone's number
    keyboard in a large field, not the in-app keypad (R17, R26, R32).
  - Q5: Recurring is grouped THIS PERIOD / LATER / ENDED (R22).
  - Q6: a folded ARCHIVED section in Envelopes, with "Restore" (R9a).
  - Q7: the three editors are full screen (R15, R25, R32).
- 2026-12-11, applying Q6 (to confirm in the implementation's review):
  restoring brings the envelope back with the amount it had, at the end
  of the order; the periods between its archive and its restore keep
  their totals (0 € allocated to it there), through effective-dated
  allocations, without a schema change.

## Implementation notes

- `app/` for the screens. Restoring (R9a) is a repository method in
  `envelo_data`, with its test; no schema change.
- Reuse the shared widgets of specs 0002 and 0004 (envelope visuals,
  pills, row cards, eyebrows, section headers, the period capsule, the
  day groups of Transactions); a widget that two screens need moves to
  `app/lib/src/widgets/`.
- Suggested split, each with its screenshots: (1) Envelopes, an
  envelope's screen and the envelope editor; (2) Recurring and its
  editor; (3) Household and the income editor.
