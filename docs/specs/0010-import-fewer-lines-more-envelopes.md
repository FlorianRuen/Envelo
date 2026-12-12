# 0010. Bank import: fewer lines to place, more envelopes

- Status: Implemented; R7, R10, R11, R13 and decision Q2 amended by [0016](0016-import-ignore-insurers-car-gifts.md); R5, R6, R10 and R11 amended by [0017](0017-import-every-envelope-empty-hidden.md)
- Roadmap: Bank import, "Import: fewer lines to place, more envelopes" (#98)
- ADRs: [0008](../adr/0008-bank-statement-import.md) (bank exports read on the device), [0003](../adr/0003-budget-model.md) (budget model), [0004](../adr/0004-recurring-operations.md) (recurring operations)
- Specs: [0009](0009-bank-statement-import.md) (amended here: R15, R17, R21, R23, R25, R31, R36), [0003](0003-onboarding-quick-start.md) (quick start, unchanged)
- Date: 2026-12-11

## Problem

The maintainer tried `v0.4.0` with two to three months of real exports.
The review asked to place every line of an unknown payee, over the three
months: dozens of lines, many from the same shop, for amounts that only
need to be a first estimate. Taxes, bank fees, loans and insurance had
no envelope to go to, so all their lines were to place by hand too.

## Goals

- Size the day-to-day envelopes from the **last full period** of the
  files only; keep the whole files for what needs several months: the
  recurring payments and the salaries.
- Ask **once per payee**, not once per line, biggest first, and let the
  person put the rest in Misc in one tap.
- Place taxes, bank fees, loans and insurance without help, in envelopes
  the import creates when it finds such lines.
- Find more recurring payments made by card: insurance and loans.

## Non-goals

- A setting to choose how many periods size the envelopes: the last
  full period is the rule; the breakdown shows it.
- Adding the four new envelopes to the quick start's suggested envelopes
  when there is no bank export (spec 0003, R4): unchanged.
- Learning placement from the person's past transactions, or a model on
  the phone: see the roadmap's "Later" ("Smarter placement").
- Everything else in spec 0009 is unchanged.

## Behaviour

### Which lines size the envelopes

- **R1. The sizing period** (replaces spec 0009, R21 for envelopes). The
  envelopes are sized from the **last covered period**: the most recent
  budget period the files cover entirely (spec 0009, R21's definition of
  covered, give or take 3 days). When no period is covered, from the
  **last 30 days** of the files (or all of them if they hold fewer),
  brought to one period (spending × days in the current period ÷ days
  used) and marked "Estimated from {days} days", as today.
  Example: period from the 1st, files from 2 September to 28 November:
  November is the sizing period.
- **R2. Older lines.** Expenses and refunds dated before the sizing
  period are **not placed and not shown** in Guesses to check, To check
  or the breakdowns. They still count for:
  - the recurring payments (spec 0009, R25 to R27): a payee is recurring
    from all the files' lines, as today;
  - the salaries and incomes (spec 0009, R28, R29): the average over all
    covered periods, as today.
  Lines dated after the sizing period (the start of a period not yet
  over) are treated the same way.
- **R3. Summary.** Under the review's summary line, a second line says
  which period sizes the envelopes: "Envelopes are worked out from
  November; the other lines find recurring payments and income." When
  the amounts are estimated, it says "from the last {days} days" instead.
  With one covered period and nothing outside it, the line is not shown.
- **R4. Amounts** follow spec 0009, R22 (rounded up to 10) and R24
  (existing budget: current → proposed, ticked from 10 € apart). The
  breakdown (spec 0009, R23) lists the sizing period's lines and reads
  "… in 1 period → …".

### Asking per payee

- **R5. Payee rows** (amends spec 0009, R31). Guesses to check and To
  check show **one row per payee** (payee key, spec 0009, R12): the
  payee, the number of lines and their total, and for a guess its
  envelope. Rows are ordered by total, largest first.
  Example: "La Table De Zoe · 2 lines · 76.00 €".
- **R6. Payee sheet.** Tapping a row opens the payee's sheet: the bank
  label of its latest line as written, its lines (date and amount, newest
  first), the envelope tiles, "Always for {payee}" (on by default) and
  "Leave out of the calculation". Choosing an envelope places **every
  line** of the payee in the sizing period; "Always for" saves the rule
  on apply (spec 0009, R19). "Looks right" on a guess confirms the
  payee's lines and saves the rule, as today.
- **R7. Put the rest in Misc.** Under the To check rows, a button
  "Put the rest in Misc" places every payee still to check in Misc,
  without a rule (as "Put them in Misc" does in spec 0009, R32). Each
  can still be moved afterwards from the breakdown of Misc.
- **R8.** A line can still be moved alone from an envelope's breakdown
  (spec 0009, R23); its payee row then counts the lines still to check.
- **R9.** Spec 0009, R32's dialogs before applying are unchanged; they
  count the lines left in the sizing period.

### More envelopes

- **R10. Four new envelopes** (amends spec 0009, R15 and R17). Like
  Withdrawals, each is found in the budget by its icon, whatever its
  name; when the budget has none (or only archived ones) and lines go
  there, the import proposes to create it, ticked, with its name. They
  are added to R17's table, after Savings, in this order:

  | Envelope (icon) | English | French | Keywords in the payee key | Bank categories |
  | --- | --- | --- | --- | --- |
  | `taxes` (exists) | Taxes | Impôts | DGFIP, IMPOT, IMPOTS, TRESOR PUBLIC, TAXE FONCIERE, TAXE HABITATION | Impôts, Taxes |
  | `loans` (exists) | Loans and credits | Emprunts et crédits | ECH PRET, PRET IMMO, CREDIT IMMO, COFIDIS, CETELEM, SOFINCO, FLOA, ONEY, FRANFINANCE | Crédits, Emprunts, Prêts |
  | `insurance` (exists) | Insurance | Assurances | MAIF, MACIF, MATMUT, AXA, ALLIANZ, GROUPAMA, GMF, MAAF, DIRECT ASSURANCE; *guess*: ASSURANCE | Assurance |
  | `bankFees` (new) | Bank fees | Frais bancaires | F COTIS, COTIS CARTE, FRAIS TENUE, FRAIS BANCAIRES, COMMISSION INTERVENTION, AGIOS, INTERETS DEBITEURS | Frais bancaires |

  The keywords follow spec 0009, R17: whole words of the payee key, the
  longest rule first, two envelopes matching make a guess for the first
  row ("ASSURANCE VIE" stays a Savings guess). The implementation checks
  them against the label shapes of the real exports (counts only, spec
  0009, C3) and the PR lists any change.
- **R11. In the quick start** (amends spec 0009, R36): the step 3 list
  gets each of the four envelopes **only when lines go there**, switched
  on, with its proposed amount, after the template envelopes and before
  Withdrawals and Misc.
- **R12. The new icon** `bankFees` is added to the envelope icons (spec
  0002), so the envelope the import creates shows it and the person can
  choose it.

### More recurring payments found

- **R13.** Spec 0009, R25's second case ("looks like a subscription")
  also applies to a card payment whose payee key holds a keyword of
  Insurance or Loans and credits (R10). The Subscriptions keywords get
  PRIME VIDEO and AMZN PRIME. AMAZON alone stays out: it is mostly
  purchases. Direct debits stay recurring whatever the payee, as today.

### Examples

**Existing budget, three months.** Sam's budget starts on the 1st. Sam
imports a CSV from 2 September to 28 November 2026. Merchants and
amounts are invented.

- Covered periods: September, October, November. Sizing period:
  November. The summary reads "212 lines · 2 Sep – 28 Nov · 3 periods",
  then "Envelopes are worked out from November; the other lines find
  recurring payments and income."
- Groceries in November: 412.10 € → proposed 420 €, "400 € → 420 €",
  ticked. September (380.20 €) and October (445.60 €) are not used.
- To check, November only, largest first:
  - "La Table De Zoe · 2 lines · 76.00 €"
  - "Fnac · 1 line · 49.99 €"
  - "Boulangerie Martin · 4 lines · 27.40 €"

  Boulangerie Martin's 8 lines of September and October are not shown.
  Sam taps La Table De Zoe, chooses Outings ("Always for" on), then
  "Put the rest in Misc": Fnac and Boulangerie Martin go to Misc, 77.39 €,
  proposed 80 €.
- New envelopes, none in the budget yet, each ticked:
  - Taxes 210 € ("PRLV SEPA DGFIP IMPOT", 210.00 € in November);
  - Loans and credits 650 € ("ECH PRET 0012345", 650.00 €);
  - Insurance 40 € ("PRLV SEPA MATMUT", 38.20 €);
  - Bank fees 10 € ("F COTIS EUROCOMPTE", 9.50 €).
- Recurring, from the three months: DGFIP 210 € on the 15th, Echeance
  pret 650 € on the 5th, Matmut 38.20 € on the 10th, cotisation 9.50 € on
  the 3rd, each from three lines, ticked; a card payment "AXA" of 32.00 €
  in October only (before the sizing period, so not in Insurance's amount): "Looks like a subscription", unticked.
- Income: the salary's average over the three periods, as today.
- Apply: 4 envelopes created, allocations changed, 4 recurring payments
  added (5 if Sam ticks AXA), the rule for La Table De Zoe saved.

**Quick start, one month.** Alex's file covers 2 to 28 November and the
period starts on the 1st: November is the sizing period, and the result
is the one of spec 0009's first example, except that its lines to check
are asked per payee.

**No covered period.** A period from the 25th and a file from 1 to 30
November: no covered period; the envelopes are estimated from the last
30 days (1 to 30 November), as spec 0009 already did for this file. A
file from 1 September to 30 November with a period from the 25th
covers 25 September – 24 October and 25 October – 24 November: the
sizing period is 25 October – 24 November.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| The new envelopes the person applies | yes, as any envelope | yes | yes |
| Payee rules saved from a payee row | yes, as today | yes | yes |
| The sizing period, payee rows, totals | no, computed | no | no |

No schema change. `bankFees` is a new icon key, which needs no schema
change (spec 0009 did the same for `cash`).

## Screens and text

- **Review** (spec 0009, R31): the second summary line (R3); Guesses to
  check and To check as payee rows (R5); "Put the rest in Misc" under
  To check (R7); the payee sheet (R6) replaces the line sheet for these
  two groups. The line sheet stays in the breakdowns.
- **Quick start**, step 3: the same groups, and the new envelopes (R11).
- The proposals to create the four envelopes use the same row as
  Withdrawals.

| Key | English | French |
| --- | --- | --- |
| `importSizedFrom` | Envelopes are worked out from {period}; the other lines find recurring payments and income. | Les enveloppes sont calculées sur {period} ; les autres lignes servent à trouver les prélèvements et les revenus. |
| `importSizedFromDays` | Envelopes are worked out from the last {days} days; the other lines find recurring payments and income. | Les enveloppes sont calculées sur les {days} derniers jours ; les autres lignes servent à trouver les prélèvements et les revenus. |
| `importPayeeRow` | {count, plural, =1{1 line} other{{count} lines}} · {total} | {count, plural, =1{1 ligne} other{{count} lignes}} · {total} |
| `importPutRestInMisc` | Put the rest in Misc | Mettre le reste dans Divers |
| `importCreateEnvelope` | Create a {name} envelope | Créer une enveloppe {name} |
| `templateTaxes` | Taxes | Impôts |
| `templateLoans` | Loans and credits | Emprunts et crédits |
| `templateInsurance` | Insurance | Assurances |
| `templateBankFees` | Bank fees | Frais bancaires |

`{period}` is the period's name as Home shows it ("November", or "25
Oct – 24 Nov"). "Misc" in `importPutRestInMisc` follows the default
envelope's name, as `importPutInMisc` does. `importCreateWithdrawals`
becomes `importCreateEnvelope` with "Withdrawals" / "Retraits". Existing
strings are reused for "Always for", "Leave out of the calculation",
"Looks right" and the envelope tiles.

## Edge cases

- **One covered period only**: nothing changes from spec 0009, except
  the payee rows; no second summary line (R3).
- **A payee with lines in and out of the sizing period**: only its lines
  in the period are counted and shown; a rule saved from its row applies
  to every later import.
- **An unusual last month** (holidays, a big purchase): the person
  adjusts the amount, or leaves the line out from the breakdown; older
  months are not averaged in (decided, R1).
- **A yearly payment** in an older month (car insurance 480 € in
  September): not in the envelopes (R2); still a recurring candidate if
  it is a direct debit (spec 0009, R25), with a monthly frequency as
  today.
- **A recurring payee whose latest line is outside the sizing period**
  (it stopped in October): the suggestion keeps its envelope from the
  line's placement by rules and keywords; when it has none, its envelope
  is to choose in the suggestion, as today.
- **Archived Taxes, Loans, Insurance or Bank fees envelope**: a new one
  is proposed, as for Withdrawals (spec 0009, R15, R20).
- **A user envelope with one of these icons** ("Car" with the shield
  icon): it is found as Insurance; this is how template envelopes work
  (spec 0009, R17).
- **Grand Frais** (groceries) holds FRAIS: keywords of Bank fees are
  multi-word (FRAIS TENUE, FRAIS BANCAIRES), so it is not matched.
- **Refunds** in the sizing period lower its spending, as today; a
  refund dated earlier is not counted.

## Acceptance criteria

- [ ] **AC1.** With files covering September to November and a period
  from the 1st, envelope amounts come from November only; the breakdown
  lists November's lines and "in 1 period" (R1, R4).
- [ ] **AC2.** With no covered period, amounts are estimated from the
  last 30 days of the files (R1).
- [ ] **AC3.** Lines before the sizing period are in no group and no
  breakdown, and still make a payee recurring from three monthly lines
  and still feed the salary's average (R2).
- [ ] **AC4.** The review shows the second summary line with the
  period's name, or the days when estimated, and not with one covered
  period (R3).
- [ ] **AC5.** Guesses to check and To check show one row per payee,
  with the count and total, largest first (R5).
- [ ] **AC6.** Choosing an envelope in a payee's sheet places all its
  lines of the sizing period and, with "Always for" on, saves one rule on
  apply (R6).
- [ ] **AC7.** "Put the rest in Misc" places every payee left to check
  in Misc without saving rules (R7).
- [ ] **AC8.** The keywords and bank categories of R10 place lines in
  Taxes, Loans and credits, Insurance and Bank fees; when the budget has
  none, each is proposed for creation with its name and icon, ticked;
  Grand Frais stays in Groceries; "ASSURANCE VIE" stays a Savings guess
  (R10).
- [ ] **AC9.** In the quick start, step 3 lists a new envelope only when
  lines go to it (R11).
- [ ] **AC10.** A single card payment to an insurer or a loan company is
  suggested as "Looks like a subscription", unticked; a single "AMAZON"
  card payment is not (R13).
- [ ] **AC11.** The `bankFees` icon can be chosen in the envelope
  editor (R12).
- [ ] **AC12.** The example above gives the amounts, rows and
  suggestions written there.
- [ ] **AC13.** Every new string exists in English and French; the
  review passes at 200 % text size; the user guide, in English and
  French, says which lines size the envelopes and how to place a payee.

## Open questions

None.

## Decisions

- 2026-12-11, after trying `v0.4.0` with real exports (#98), Q1: both
  (option C): the envelopes are sized from the last covered period (or
  the last 30 days), the whole files find the recurring payments and the
  incomes; and the lines to check are asked per payee, largest first,
  with "put the rest in Misc" in one tap (R1 to R9).
- 2026-12-11, Q2: four new envelopes, Taxes, Bank fees, Loans and
  credits, Insurance, created by the import only when lines go there,
  not added to the quick start's suggestions without a bank export
  (R10 to R12).
- 2026-12-11, Q3: card payments to insurers and loan companies count as
  "looks like a subscription"; AMAZON alone does not (R13).
- 2026-12-11, also raised: a small model running on the phone, never in
  the cloud, to place lines better. Not in this spec; noted in the
  roadmap's "Later" as "Smarter placement", to be weighed in an ADR
  (it would be a heavy dependency, ADR rules).
- 2026-12-12, checked on the real BoursoBank export: the insurance
  category is matched as Assurance.

## Implementation notes

- `envelo_core` (`bank_import`): the sizing period and the filtered
  entries for placement, review and proposals; salaries and recurring
  keep all lines; the four rows of R10 and their "new envelope" ids
  (like `newWithdrawalsEnvelopeId`); R13's keywords. Tests with the
  example above, synthetic data only.
- `app/`: payee rows and sheet in `review_screen.dart` and the quick
  start's step 3, "Put the rest in Misc", the summary line, the create
  rows, the `bankFees` icon in `envelope_visuals.dart`, strings, user
  guide (EN and FR), screenshots of the review if they change.
- One PR for the core and one for the app, or one PR if small enough;
  each with the changelog.
- No new dependency; no schema change.
