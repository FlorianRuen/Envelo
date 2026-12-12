# 0017. Import: every envelope can be chosen, empty envelopes hidden, recurring payees leave To check

- Status: Implemented
- Roadmap: Phase 3, "Import: every envelope can be chosen, empty envelopes hidden, recurring payees leave To check" (#131, #132)
- ADRs: [0003](../adr/0003-budget-model.md) (budget model: derived values are computed, never stored), [0004](../adr/0004-recurring-operations.md) (recurring operations), [0008](../adr/0008-bank-statement-import.md) (bank exports read on the device), [0009](../adr/0009-synthetic-bank-fixtures.md) (synthetic test data)
- Specs: [0003](0003-onboarding-quick-start.md) (amended here: R4), [0004](0004-modern-screens.md) (amended here: R11, R16), [0008](0008-envelopes-recurring-editors.md) (amended here: R7, R9, R26), [0009](0009-bank-statement-import.md) (amended here: R27, R30, R31, R33, R36), [0010](0010-import-fewer-lines-more-envelopes.md) (amended here: R5, R6, R10, R11), [0016](0016-import-ignore-insurers-car-gifts.md) (amended here: R2, R19, R25, R34, R35, R36)
- Date: 2026-12-12

## Problem

The maintainer tried `v0.6.0` with real exports and found two problems in
the bank import, and one in how envelopes are kept.

- **#131.** When placing a line or a payee, the sheet offers only the
  envelopes that already exist. The envelopes the import proposes to
  create (Car, Loans and credits, Home…) are never offered, even when
  they are switched on in the quick start or ticked in the import from
  Settings. A garage bill cannot go to Car.
- **#132.** A payee that is also a recurring payment shows twice: under
  To check, to place, and under Recurring, with its amount and day but
  no envelope. The person places it, sees it again under Recurring, and
  thinks it is counted twice. It is not, but nothing says so.
- **Switches.** Step 3 of the quick start and the import's new envelopes
  ask, one by one, whether to keep each envelope. The person cannot know
  yet which ones they will use, and an envelope switched off cannot
  receive a line (#131). The maintainer prefers to create them all and
  show on Home only the envelopes that are used.

## Goals

- A line or a payee can be placed in **any envelope**: the budget's, the
  quick start's suggestions, every envelope the import can create, and
  Misc (#131).
- **No more switches** in the quick start's step 3, and **no more
  checkboxes** on the envelopes the import creates: every suggested
  envelope is created; the person changes amounts, 0 included.
- **Home shows only the envelopes used** in the period (an amount, a
  transaction or a payment due), and Misc. The others stay available:
  in Envelopes, under "No amount", and in every envelope picker.
- **A recurring payee leaves To check** (#132): its envelope is shown and
  chosen from its Recurring row, and the screen says that a recurring
  payment is part of its envelope's amount.

## Non-goals

- Deleting an envelope: archiving stays the way to stop using one (spec
  0008, R9a).
- Showing or hiding an envelope by hand on Home (a "pin"): which
  envelopes Home shows is computed only (R16).
- Editing proposed amounts in the import from Settings: unchanged, they
  are changed after applying, in the envelope editor.
- Transactions' envelope filter pills (spec 0004, R26), Reports (spec
  0013) and notifications (spec 0012): unchanged.
- Spreading a yearly payment over the year: [ADR 0013](../adr/0013-yearly-spending.md),
  roadmap item #117.
- Everything else in specs 0009, 0010 and 0016 is unchanged.

## Behaviour

### Every envelope can be chosen (#131)

- **R1. What the sheets offer** (amends spec 0009, R31 and spec 0010,
  R6). The envelope tiles of the import's line sheet and payee sheet, in
  the review from Settings, in the quick start's step 3 and from a
  Recurring row (R10), offer:
  - in the import from Settings: the budget's envelopes that are not
    archived, Misc included;
  - in the quick start: the envelopes of step 3, the templates and those
    added by the person, and Misc;
  - in both: every envelope the import can create (spec 0016, R19 and
    R20; spec 0009, R15) whose icon no envelope above has: Taxes, Loans
    and credits, Insurance, Bank fees, Car, Home, Clothing, Children,
    Pets, Holidays, Gifts, Withdrawals, in that order. In the quick
    start, Taxes, Insurance and Gifts are templates and are offered as
    such.

  Archived envelopes are never offered, as today.
- **R2. In what order.** First the envelopes **used** (below), in the
  order of the envelope list (the budget's order, or step 3's), then,
  under the label **No amount**, the others in the same order, followed
  by the import's envelopes not proposed yet, in R1's order.
  - In the import from Settings, an envelope is used when it is used in
    the current period (R16), or, for one the import creates, when the
    import uses it (R6).
  - In the quick start, an envelope is used when it has an amount above
    0 or a line in the sizing period, and Misc always.
- **R3. Choosing one the import creates.** A line placed in an envelope
  the import creates makes that envelope used (R6): it is listed in step
  3, or in the review's Envelopes group (R7), with its proposed amount.
  A payee rule saved with "Always for" (spec 0009, R19) points to it and
  is saved once it is created.

### No more switches

- **R4. Step 3 of the quick start** (amends spec 0003, R4; spec 0016,
  R35). Each envelope has its icon, its name (tap to rename) and its
  amount, and **no switch**. Every envelope of the list is created by
  "Start", at its amount; an empty amount is 0. An envelope cannot be
  removed from the list; at 0, it is created and stays off Home until it
  is used (R17). "Add an envelope" and Misc are unchanged. The hint under
  the title says so (`onboardingEnvelopesHint`, changed). Without a bank
  export, the twelve templates of spec 0016, R35 are listed with their
  share of the income: Gifts at 0 €, the others above 0.
- **R5. From a bank export** (amends spec 0009, R36; spec 0010, R11;
  spec 0016, R25 and R36). The list holds every template, with its
  proposed amount, or empty (0) when no line goes there; then the
  envelopes the import creates while they are used (R6), after the
  templates, in the order of spec 0016, R20, Withdrawals last; then
  Misc. Amounts the person has not typed follow the review, as today.
- **R6. Used by the import.** An envelope the import creates is used, and
  therefore listed and created, while:
  1. a line of the sizing period is placed in it, by a rule, a keyword,
     a bank category or the person, counted or left out of the
     calculation (Gifts' lines are left out, spec 0016, R22); or
  2. a recurring payment that is ticked goes to it (R10); or
  3. in the quick start, the person typed an amount in its row.

  When none applies any more (its lines moved elsewhere, its recurring
  payment unticked, no amount typed), it leaves the list and is not
  created.
- **R7. The Envelopes group of the review from Settings** (amends spec
  0009, R30; spec 0010, R10; spec 0016, R19 and R25). An envelope of the
  budget keeps its checkbox: ticked, its proposed amount is applied (spec
  0009, R24). An envelope the import creates has **no checkbox**: its row
  reads "Create a {name} envelope" (`importCreateEnvelope`) and its
  proposed amount, or "0 €" with "No line counted" when its lines are all
  left out or it is used only by a recurring payment (R6, case 2).
  Tapping the row opens its breakdown, as today.
- **R8. Applying** (amends spec 0009, R33; spec 0016, R34). Every
  envelope the import uses (R6) is created, with its proposed amount, or
  at 0 € when nothing is proposed. The others are not created. A
  recurring payment going to an envelope that is created goes there; one
  going to no envelope goes to Misc (R13). The summary after applying is
  unchanged. To not create an envelope the import proposes, the person
  moves its lines to another envelope, or archives it afterwards.

### Recurring payees leave To check (#132)

- **R9. Which payees** (amends spec 0009, R31 and spec 0010, R5). A
  payee with no envelope that is found as a recurring payment over the
  files (spec 0009, R25; spec 0016, R30), ticked or not, is **not** in
  To check. Its lines (every line of that payee key) go:
  1. when it matches an existing recurring payment of the budget (spec
     0009, R26), with or without a new price: to that payment's
     envelope, sure when matched by payee key, a guess when matched by
     amount and date (then in Guesses to check, spec 0009, R18);
  2. otherwise: to **Misc for now**. They count in Misc's proposed
     amount, and the payee's Recurring row says its envelope is to choose
     (R10).

  A payee that already has an envelope (a rule, a keyword, a category,
  a guess) is placed as today.
- **R10. The Recurring row** (amends spec 0009, R27). A new recurring
  payment's row shows, under its amount and hint lines, its envelope:
  "In {envelope}" (`importRecurringIn`), or "Envelope to choose · in Misc
  for now" (`importRecurringToChoose`) for R9, case 2. The checkbox ticks
  or unticks it, as today; **tapping the rest of the row opens the
  payee's sheet** (spec 0010, R6) with every envelope (R1): its lines of
  the sizing period, or its latest line when none is in the period.
  Choosing an envelope places **every line of the payee** in the files
  (older ones too, so that the recurring payment follows), and "Always
  for" saves a rule as today. A new price row (spec 0009, R26) is
  unchanged.
- **R11. Counted once.** A recurring payment is paid from its envelope:
  its lines of the sizing period count in that envelope's proposed
  amount, and applying adds the recurring payment inside the envelope,
  never on top of its amount. Under the Recurring heading, one line says
  so (`importRecurringPartOfEnvelope`). The user guide says it too.
- **R12. Changing a placed one.** Tapping the Recurring row of a payment
  already placed (by a keyword, say Insurance) opens the same sheet, to
  move it.
- **R13. Not to check.** The payees of R9 are not counted by the "lines
  without an envelope" dialog (spec 0009, R32), and "Put the rest in
  Misc" and "Ignore the rest" (spec 0016, R1) do not touch them. One left
  in Misc for now is applied in Misc (amends spec 0016, R2: an ignored
  line no longer leaves a recurring payment without an envelope, since
  a recurring payee is not to check). Its lines can be left out of the
  calculation from its sheet.
- **R14. The quick start.** Step 3's To check does not hold them (R9).
  Step 4's rows follow R10: the envelope line, the tap that opens the
  sheet. A choice made in step 4 changes the amounts of step 3 that the
  person has not typed, as a choice in step 3 does, and those amounts
  are the ones created by "Start".
- **R15. Guesses.** A recurring payee placed by a guess (a TotalEnergies
  direct debit in Energy) stays in Guesses to check, as today; its
  Recurring row reads "In Energy".

### Which envelopes are shown

- **R16. Used in a period.** An envelope is **used** in a period when, in
  that period:
  - its allocation is above 0; or
  - at least one transaction is dated in it (an expense or a refund); or
  - a recurring payment is due in it and not posted yet (upcoming).

  Misc is always used. This is computed for each period from the budget,
  never stored or synced ([ADR 0003](../adr/0003-budget-model.md)).
  Example: Gifts at 0 € is not used in December until a 45 € gift is
  noted on 14 December; it is not used again in January if nothing is
  spent there.
- **R17. Home** (amends spec 0004, R11). The envelope grid shows only
  the envelopes used in the period shown, in their order. The totals
  (available, spent, allocated, left to allocate, per day) do not
  change: an envelope that is not used has nothing allocated, spent or
  upcoming. A past period shows the envelopes used in that period.
- **R18. Envelopes** (amends spec 0008, R7 and R9). The envelopes used in
  the current period are listed as today, reordered by a long press.
  Under them, when there are others, a group **No amount**
  (`envelopesNoAmount`, "Sans plafond") with the line "Not on Home until
  they get an amount or an expense." (`envelopesNoAmountHint`), open,
  then the envelopes not used, in their order, as rows: icon, name,
  "0 € per period", no amount on the right and no bar. Tapping one opens
  its screen, where "Edit" gives it an amount. These rows are not
  reordered; they keep their place in the envelope order: reordering the
  used envelopes moves them among the places they had, so that an
  envelope given an amount shows where it was. The Archived group
  follows, unchanged.
- **R19. Pickers** (amends spec 0004, R16 and spec 0008, R26). Add
  expense and the recurring payment editor offer every envelope not
  archived, as today, the **used ones first** (in the period of the
  expense's date, or the current period for the editor), then the
  others, each in their order. A tile of an envelope not used reads "No
  amount" instead of "0 € left". The effect line is unchanged: an
  expense in an envelope with no amount shows it over ("Gifts will be
  45 € over").
- **R20. Archived envelopes** keep their current behaviour everywhere:
  hidden from Home, pickers and sheets once archived, in the Archived
  group of Envelopes, never in No amount.
- **R21. Existing budgets.** Nothing is migrated. After the update, an
  envelope at 0 with no transaction and no payment due in the period
  leaves Home and goes to No amount.

### Examples

**Quick start from a bank export, one month.** Alex picks "Start from a
bank export" and gives a Crédit Mutuel CSV of November 2026; the period
starts on the 1st. Merchants, amounts, references and card digits are
invented:

```
02/11/2026;02/11/2026;-780,00;;PRLV SEPA FONCIA GESTION LOYER NOV;…
03/11/2026;03/11/2026;-24,10;;PRLV SEPA HABITAT PROTECT 0042;…
06/11/2026;06/11/2026;-42,60;;PRLV SEPA ALLIANZ IARD ECH/061126;…
12/11/2026;12/11/2026;-186,00;;GARAGE DUPONT 11/11 CARTE X482;…
20/11/2026;20/11/2026;-45,00;;INTERFLORA 19/11 CARTE X482;…
27/11/2026;27/11/2026;;2410,00;VIR ACME SAS SALAIRE NOVEMBRE;…
```

- Placement: Foncia → Rent; Allianz → Insurance (a template); Interflora
  → Gifts, left out; Habitat Protect is a direct debit with no keyword:
  a recurring payee, so not to check, in Misc for now (R9); Garage
  Dupont is to check.
- Step 3, To check: "Garage Dupont · 1 line · 186.00 €". Its sheet
  offers first Rent, Insurance, Gifts (a line, left out) and Misc, then,
  under No amount, Groceries, Transport, Outings, Energy, Internet &
  phone, Subscriptions, Health, Taxes, Savings, then Loans and credits,
  Bank fees, Car, Home, Clothing, Children, Pets, Holidays, Withdrawals
  (R1, R2). Alex chooses Car: Car is listed after the templates at
  190 € (R3, R5).
- Step 3's envelopes, with no switch: Rent 780 €, Groceries to Savings
  empty except Insurance 50 € (42.60 €) and Gifts 0 €, Car 190 €, Misc
  30 € (24.10 €). Left to allocate: 2,410 − 1,050 = 1,360 €. Alex types
  Groceries 350 €: 1,010 € left.
- Step 4, Recurring, under "A recurring payment is paid from its
  envelope…":
  - Allianz Iard, "42.60 € on the 6th of each month", "Seen once in the
    files", "In Insurance", unticked;
  - Habitat Protect, "24.10 € on the 3rd of each month", "Seen once in
    the files", "Envelope to choose · in Misc for now", unticked.

  Alex taps Habitat Protect's row and chooses Insurance: "In Insurance";
  Insurance becomes 70 € (66.70 €) and Misc empty (R14). Alex ticks both.
- Start creates the twelve templates, Car and Misc. Home shows Rent,
  Groceries, Insurance, Car and Misc; Envelopes lists Transport, Outings,
  Energy, Internet & phone, Subscriptions, Health, Taxes, Gifts and
  Savings under No amount.

**Import from Settings, three months.** Sam's budget starts on the 1st
and has Rent 800 €, Groceries 400 €, Transport 60 €, Energy 80 €,
Internet & phone 40 €, Subscriptions 20 € (a recurring Netflix at
15.99 € on the 5th), Health 30 € and Misc 50 €. Sam imports a CSV from 1
September to 30 November 2026: November sizes the envelopes. Among its
lines:

```
05/11/2026;05/11/2026;-15,99;;PRLV SEPA NETFLIX.COM;…
05/11/2026;05/11/2026;-1,99;;PRLV SEPA STREAMLY FR;…
12/11/2026;12/11/2026;-186,00;;GARAGE DUPONT 11/11 CARTE X482;…
20/11/2026;20/11/2026;-45,00;;INTERFLORA 19/11 CARTE X482;…
```

`PRLV SEPA STREAMLY FR` is also on 5 September and 5 October.

- Streamly Fr is monthly from three lines and has no keyword: not to
  check (R9); its Recurring row reads "1.99 € on the 5th of each month",
  "Envelope to choose · in Misc for now", ticked. Sam taps the row and
  chooses Subscriptions, "Always for" on: "In Subscriptions".
  Subscriptions' November is 15.99 + 1.99 = 17.98 €, proposed 20 €:
  "20 € → 20 €", unticked. The 1.99 € is inside those 20 €; applying adds
  the recurring payment in Subscriptions, not 1.99 € more (R11).
- To check: Garage Dupont only. Its sheet offers Sam's envelopes, Gifts
  (used by the Interflora line), then under No amount Taxes, Loans and
  credits, Insurance, Bank fees, Car, Home, Clothing, Children, Pets,
  Holidays, Withdrawals. Sam chooses Car.
- Envelopes group: Sam's envelopes with their checkboxes, as today; "Car
  · Create a Car envelope · 190 €" and "Gifts · Create a Gifts envelope
  · 0 € · No line counted", without checkboxes (R7).
- Apply: Car (190 €) and Gifts (0 €) created, Streamly Fr added in
  Subscriptions, rules saved for Garage Dupont (Car) and Streamly Fr
  (Subscriptions).
- On 1 December, Home shows Car and not Gifts; Envelopes lists Gifts
  under No amount. On 14 December Sam notes a 45 € gift in Gifts: Gifts
  shows on Home, "45 € over". In January, with nothing spent there, it
  is back under No amount.

**An envelope at 0 with a payment due.** Insurance at 0 € with a
recurring Allianz of 42.60 € due on 6 December: used in December (R16),
shown on Home with "42.60 € upcoming", over by 42.60 €, until the person
gives it an amount.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| Envelopes created by the quick start and the import, 0 € ones included | yes, as any envelope | yes | yes |
| Their allocations (0 € included) | yes, as today | yes | yes |
| Payee rules to an envelope the import creates | yes, as today, once it is created | yes | yes |
| Envelope order after a reorder (R18) | yes, `sortOrder`, as today | yes | yes |
| Whether an envelope is used in a period (R16) | no, computed | no | no |
| Recurring payees out of To check, "Misc for now" (R9) | no, computed during the review | no | no |

**No schema change, no migration, no backup format change.** The quick
start and the import already create envelopes at 0 € (spec 0016, R24,
R34). Which envelopes Home shows is derived from allocations,
transactions and recurring payments, like every balance
([ADR 0003](../adr/0003-budget-model.md)). Two devices with the same
data show the same envelopes.

## Screens and text

- **Import sheets** (line and payee): every envelope, the used ones
  first, then the label No amount (R1, R2).
- **Quick start, step 3**: no switches, the new hint (R4, R5).
- **Review from Settings**: no checkbox on the envelopes the import
  creates (R7); Recurring rows with their envelope line, a tap that
  opens the sheet, and the line under the heading (R10, R11).
- **Quick start, step 4**: the same rows and line (R14).
- **Home**: only the envelopes used (R17).
- **Envelopes**: the No amount group (R18).
- **Add expense, recurring editor**: the used envelopes first, "No
  amount" on the others (R19).

| Key | English | French |
| --- | --- | --- |
| `envelopesNoAmount` | No amount | Sans plafond |
| `envelopesNoAmountHint` | Not on Home until they get an amount or an expense. | Absentes de l’accueil tant qu’elles n’ont ni montant ni dépense. |
| `importRecurringIn` | In {envelope} | Dans {envelope} |
| `importRecurringToChoose` | Envelope to choose · in {misc} for now | Enveloppe à choisir · dans {misc} en attendant |
| `importRecurringPartOfEnvelope` | A recurring payment is paid from its envelope: its lines already count in that envelope's amount, nothing is added on top. | Un prélèvement est payé par son enveloppe : ses lignes comptent déjà dans le montant de celle-ci, rien ne s’y ajoute. |
| `onboardingEnvelopesHint` (changed) | Amounts are suggestions: change them. An envelope left at 0 stays off Home until you use it. | Les montants sont des suggestions : modifiez-les. Une enveloppe laissée à 0 n’apparaît pas sur l’accueil tant que vous ne l’utilisez pas. |

`{misc}` is the default envelope's name ("Misc", "Divers"), as in
`importPutRestInMisc`. `envelopesNoAmount` is the group's eyebrow in
Envelopes, the label in the import sheets and the line of a picker tile.
`onboardingKeepEnvelope` ("Keep {name}") is no longer used and is
removed. Existing strings are reused: `importCreateEnvelope`,
`importNoLineCounted`, `perPeriod`, `importAlwaysFor`.

## Edge cases

- **An expense in an envelope with no amount**: the envelope is used and
  shows on Home as over, as any envelope at 0 does today (R19). The
  person gives it an amount, or moves the expense.
- **An envelope whose allocation is set to 0** during a period: the new
  amount applies to the whole period, as today, so it leaves Home at
  once unless it has a transaction or a payment due.
- **Past periods**: R16 is worked out per period; an envelope with an
  amount in October shows in October's Home even if it is at 0 now.
- **Every envelope at 0** except Misc: Home shows Misc alone (spec 0004,
  edge cases).
- **Misc at 0**: always on Home and never under No amount.
- **A recurring payee whose lines are all before the sizing period**
  (a single AXA line in October): its envelope does not hold it in its
  amount (spec 0010, R2); once applied, its payment is upcoming in that
  envelope. Unchanged.
- **A recurring payee with a refund** of the same payee key: the refund
  goes with its lines (R9), to Misc for now or to the chosen envelope.
- **A line ticked back from Ignored** (spec 0009, R14): to check as
  today, even if it would make a recurring payment.
- **"Always for" off** in a sheet opened from a Recurring row: every line
  of the payee still moves (R10), so that the recurring payment follows;
  no rule is saved.
- **An envelope the import creates, chosen then left**: Sam places Garage
  Dupont in Car, then moves it to Transport: Car has no line, leaves the
  Envelopes group and is not created (R6).
- **The icon of an archived envelope** (an archived Car): a new Car is
  offered and created, as today (spec 0016, edge cases).
- **Renaming in step 3**: unchanged; a renamed import envelope keeps its
  place and is created with the new name.
- **Undo after applying** (spec 0009, R33): removes the envelopes created,
  0 € ones included, as today.
- **Many envelopes**: the sheets wrap their tiles; at 200 % text size
  they scroll, as today.
- **Several devices**: whether an envelope is used is computed on each
  device from the same synced data, so they agree.
- **Gifts with a rule from the person** to another envelope: unchanged
  (spec 0016); Gifts is then not used by the import and not created.

## Acceptance criteria

- [ ] **AC1.** In the quick start from a bank export, a payee's sheet
  offers the templates, every envelope the import can create whose icon
  no template has (Car, Loans and credits…), and Misc; choosing Car lists
  Car in step 3 with its amount (R1, R3, R5; #131).
- [ ] **AC2.** In the import from Settings, the line sheet and the payee
  sheet offer the budget's envelopes and every envelope the import can
  create that the budget lacks; archived envelopes are not offered (R1).
- [ ] **AC3.** The sheets list the used envelopes first, then the others
  under "No amount", in the order of R2.
- [ ] **AC4.** Step 3 has no switch; "Start" creates every envelope of
  the list, at its amount or 0; without a bank export, the twelve
  templates are created and Gifts is at 0 € (R4).
- [ ] **AC5.** An envelope the import creates is listed in step 3, or in
  the review's Envelopes group, exactly while R6 holds; it is created
  then, and not otherwise (R5 to R8).
- [ ] **AC6.** In the review from Settings, an envelope of the budget has
  a checkbox and an envelope the import creates has none; one used only
  by a ticked recurring payment reads "0 €" and "No line counted" and is
  created at 0 € (R7, R8).
- [ ] **AC7.** A payee to check found as a recurring payment is not in To
  check; its lines count in Misc's proposed amount; its row reads
  "Envelope to choose · in Misc for now"; applied without a choice, its
  recurring payment is in Misc (R9, R10, R13; #132).
- [ ] **AC8.** A payee with no envelope that matches an existing
  recurring payment by payee key is placed in that payment's envelope;
  matched by amount and date, it is a guess there (R9).
- [ ] **AC9.** Tapping a Recurring row opens the payee's sheet; choosing
  an envelope places every line of the payee, older ones included, and
  the row then reads "In {envelope}"; the checkbox still ticks and
  unticks (R10, R12).
- [ ] **AC10.** The Recurring group shows the line "A recurring payment
  is paid from its envelope…"; in the Settings example, Subscriptions is
  proposed at 20 € (15.99 + 1.99 = 17.98 €), and applying Streamly Fr
  changes no allocation (R11).
- [ ] **AC11.** The "lines without an envelope" dialog, "Put the rest in
  Misc" and "Ignore the rest" leave recurring payees alone (R13).
- [ ] **AC12.** In the quick start, choosing an envelope in step 4
  changes the amounts of step 3 the person has not typed, and Start
  creates those amounts (R14).
- [ ] **AC13.** A recurring payee placed by a guess stays in Guesses to
  check and its row reads "In {envelope}" (R15).
- [ ] **AC14.** In `envelo_core`, an envelope is used in a period exactly
  when R16 says: allocation above 0, a transaction, or an upcoming
  payment; Misc always; tested with an envelope at 0 with a refund only,
  with a payment due, and in a past period.
- [ ] **AC15.** Home shows only the used envelopes; its totals are the
  same as before this change for the same data (R17).
- [ ] **AC16.** Envelopes shows the used envelopes, then "No amount" with
  its line and the others, then Archived; reordering the used envelopes
  leaves the others in their places; the group is not shown when empty
  (R18).
- [ ] **AC17.** Add expense and the recurring editor list the used
  envelopes first; an envelope not used reads "No amount" (R19).
- [ ] **AC18.** Archived envelopes behave as before: never in No amount,
  pickers or sheets (R20).
- [ ] **AC19.** Both examples above give their rows, amounts and
  envelopes.
- [ ] **AC20.** Every new string exists in English and French;
  `onboardingKeepEnvelope` is removed; step 3, the review, Home and
  Envelopes pass at 200 % text size.
- [ ] **AC21.** The user guide, in English and French, says that every
  suggested envelope is created, that Home shows the envelopes used,
  what No amount is, and that a recurring payment is part of its
  envelope's amount.
- [ ] **AC22.** Every test uses invented labels, amounts and references
  ([ADR 0009](../adr/0009-synthetic-bank-fixtures.md)).

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, which envelopes the sheets offer (#131): the budget's envelopes not
  archived (or step 3's), every envelope the import can create whose
  icon none of them has, even when no line went there yet, and Misc;
  choosing one the import creates makes it used, so it is listed and
  created (R1, R3).
- Q2, their order: the used envelopes first, then the others under the
  label "No amount", in the envelope order, then the import's envelopes
  not proposed yet (R2).
- Q3, quick start step 3: no switch and no removal; every envelope of the
  list, templates and envelopes added by the person, is created at its
  amount, 0 included; the hint says an envelope at 0 stays off Home
  (R4).
- Q4, envelopes the import creates without lines: listed and created only
  while the import uses them, by a line of the sizing period (counted or
  left out), a ticked recurring payment, or, in the quick start, an
  amount typed; otherwise they leave the list and are not created (R5,
  R6, R8).
- Q5, the review from Settings: a checkbox only on the budget's
  envelopes, to apply the new amount; the envelopes the import creates
  have none and are created at their proposed amount or 0 €; one used
  only by a recurring payment reads "0 € · No line counted"; to avoid
  creating one, move its lines or archive it afterwards (R7, R8).
- Q6, recurring payees out of To check (#132): every payee with no
  envelope found as recurring, ticked or not; its lines go to the
  envelope of the existing recurring payment it matches (sure by payee
  key, a guess by amount and date), otherwise to Misc for now, counted
  in Misc's amount (R9, R13).
- Q7, the Recurring row: "In {envelope}" or "Envelope to choose · in Misc
  for now"; the checkbox ticks; the rest of the row opens the payee's
  sheet; a choice places every line of the payee so that the recurring
  payment follows; "Always for" saves the rule; new price rows unchanged
  (R10, R12).
- Q8, counted once: one line under the Recurring heading, and the user
  guide, say that a recurring payment is paid from its envelope and is
  already in its amount (R11).
- Q9, guesses: a recurring payee placed by a guess stays in Guesses to
  check; its Recurring row shows the guessed envelope (R15).
- Q10, quick start step 4: its rows follow R10, and a choice there
  updates the amounts of step 3 the person has not typed (R14).
- Q11, "used in a period": an allocation above 0, a transaction (expense
  or refund), or a recurring payment due and not posted; Misc always;
  computed in `envelo_core`, never stored (R16). A payment due counts so
  that an envelope about to go over is not hidden.
- Q12, Home: only the used envelopes, totals unchanged, past periods
  worked out per period (R17).
- Q13, Envelopes: a "No amount" group under the used envelopes, open,
  with a one-line explanation; its rows show the name and "0 € per
  period", no amount or bar, are not dragged, and keep their place in
  the order (R18).
- Q14, pickers: every envelope not archived, used first; a tile not used
  reads "No amount"; Transactions' filter pills unchanged (R19,
  Non-goals).
- Q15, existing budgets: no migration; envelopes at 0 with nothing in the
  period leave Home after the update (R21).
- Q16, data: no schema, migration or backup change (Data).
- Q17, screenshots: the demo budget gets a Gifts envelope at 0 €, so
  that `envelopes` shows the No amount group and `home` shows that it is
  hidden (Implementation notes).

## Implementation notes

- **Order and pull requests**, each with its tests and the changelog:
  1. `envelo_core`: "used in a period" on the period summary (R16), next
     to `PeriodSummary.envelopes`, which keeps every envelope visible in
     the period so that the totals do not change; the recurring payees
     out of To check in `ImportReview`, with the budget's recurring
     payments passed to the analysis for R9, case 1, and a placement
     source for "Misc for now" so that the row can say "Envelope to
     choose"; which envelopes the import uses (R6); placing every line
     of a payee from a Recurring row (R10). Pure functions, tested with
     the examples above and synthetic labels.
  2. `app/`, envelopes shown when used: Home (R17), Envelopes and its
     reorder that keeps the places of the envelopes not used (R18), the
     picker of add expense and of the recurring editor (R19), the
     strings `envelopesNoAmount` and `envelopesNoAmountHint`, the demo
     budget's Gifts at 0 €, the user guide.
  3. `app/`, import and quick start: the sheets' envelope list and order
     (R1 to R3), step 3 without switches (R4, R5), the review's Envelopes
     group without checkboxes on new envelopes and `planFor` creating
     every used one (R7, R8), the Recurring rows and line in the review
     and in step 4 (R10 to R14), the other strings, the user guide. Spec
     0017 `Implemented` when it merges.
- No `envelo_data` change: no schema, migration or backup change. The
  reorder of R18 passes the full order to the existing
  `reorderEnvelopes`.
- **Screenshots** (spec 0001) that change: `onboarding-envelopes` (no
  switches, the new hint), `import-review` (Withdrawals without a
  checkbox, the Recurring rows with their envelope and the line under
  the heading), `envelopes` (the No amount group with Gifts); maybe
  `add-expense` and `recurring-editor` if the Gifts tile is in view.
  `home` must not change: Gifts at 0 € is hidden. Commit CI's images and
  say what changed on screen.
- No new dependency, no network call.
