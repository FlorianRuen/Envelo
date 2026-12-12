# 0018. Recurring: direct debit, subscription or instalments

- Status: Implemented
- Roadmap: Phase 3, "Recurring: direct debit, subscription or instalments" (#133)
- ADRs: [0004](../adr/0004-recurring-operations.md) (recurring operations, price history, posting, deterministic ids), [0003](../adr/0003-budget-model.md) (derived values computed), [0002](../adr/0002-money-and-dates.md) (money in minor units, dates), [0005](../adr/0005-sync-and-encryption.md) (synced rows, tombstones), [0011](../adr/0011-local-notifications.md) (reminders)
- Specs: [0008](0008-envelopes-recurring-editors.md) (Recurring, its editor and an envelope's RECURRING, amended here: R12, R22, R26), [0011](0011-subscriptions.md) (amended here: R1, R2, R6 to R8, AC1, AC5, AC6, decisions Q1 and Q4), [0012](0012-notifications.md) and [0015](0015-notifications-invitation-and-pace.md) (where a reminder opens, amended here: 0012 R10, 0015 R16), [0016](0016-import-ignore-insurers-car-gifts.md) (what the import creates as a subscription), [0004](0004-modern-screens.md) (a transaction's row)
- Date: 2026-12-12

## Problem

Recurring has an **All · Subscriptions** switch, and a recurring payment
is either plain or a "Subscription or contract". People ask "if it is
recurring, isn't it a subscription?": rent, energy, a loan or a monthly
tax recur but have nothing to cancel or renew. And a purchase paid in
several times ("400 € in 4 times") has no support: it must be entered as
a monthly payment with an end date, the amount divided by hand.

## Goals

- Give every recurring payment a **kind**: **Direct debit**,
  **Subscription** or **Instalments**, chosen when adding or editing it.
- Show Recurring as **one list in three groups** instead of the All ·
  Subscriptions switch, keeping what spec 0011 shows about subscriptions.
- **Instalments**: enter a total and a number of payments; Envelo divides
  the total, takes one payment a month, and stops after the last one.
- Show **which instalment** each payment is ("2/4", "Last instalment"),
  and **what is left to pay** on a plan.
- Replace the subscription flag by the kind in the database and the
  backup, without losing anything.

## Non-goals

- The bank import recognising instalment lines ("PAIEMENT 3X"): later,
  roadmap "Later". The import creates direct debits and subscriptions
  only (R26).
- Instalments at another rhythm than monthly (every two weeks, yearly):
  not planned; Envelo's recurring payments are monthly or yearly
  (ADR 0004), and payments in several times in France are monthly.
- Paying a plan off early in one go, fees or interest of a credit: not
  planned. A loan with interest is a direct debit with its monthly
  amount.
- A notification for the last instalment (decision Q10).
- A separate total per kind in Reports: Reports stay by envelope (spec
  0013), decision Q11.

## Behaviour

### The three kinds

- **R1.** Every recurring payment has exactly one kind:
  - **Direct debit**: an amount on a given day, with nothing to cancel
    or renew: rent, energy, a loan, a tax. What a plain recurring
    payment is today (spec 0008).
  - **Subscription**: what spec 0011 calls a "subscription or
    contract": a phone plan, streaming, a gym, with its commitment,
    renewal and reminders (spec 0011, R1, R3 to R5, R9).
  - **Instalments**: a purchase paid in a number of monthly payments of
    a total (R11 to R20).
- **R2.** The recurring payment editor (spec 0008, R26) starts with
  **KIND**: a capsule **Direct debit · Subscription · Instalments**, and
  one line under it that says what the selected kind is for (strings
  `recurringKind…Hint`). A new payment starts on **Direct debit**.
- **R3.** **Direct debit**: the editor of today without the "Subscription
  or contract" switch: name, PRICE (Fixed / Per month), ENVELOPE, Monthly
  / Yearly, DUE DAY, FIRST PAYMENT, LAST PAYMENT (spec 0008, R26, R27).
- **R4.** **Subscription**: the same, and the CONTRACT section of spec
  0011, R1 always shown under ENVELOPE (no switch any more): Commitment
  until, Renews automatically and its term, Stop the payments at the
  end, with the same rules. This replaces spec 0011, R1's switch.
- **R5.** **Instalments**: the editor of R11.
- **R6. Changing the kind** of a payment being edited, before saving:
  - between Direct debit and Subscription, at any time: every field is
    kept; the CONTRACT fields are hidden for a direct debit and cleared
    when saving (as spec 0011, R2 did for the switch);
  - to or from Instalments: only while none of its payments has been
    posted, that is while its first payment date is after today. Once
    one is posted, Instalments is disabled for a direct debit or a
    subscription, and Direct debit and Subscription are disabled for an
    instalment plan; a line under the capsule says "Already started: to
    change it to or from instalments, delete it and add a new one." In
    the editor, switching to Instalments keeps the name and the
    envelope; switching back keeps them too, and the other fields start
    empty as for a new payment.

### Recurring: one list, three groups

- **R7.** Recurring (spec 0008, R20 to R24) loses the All ·
  Subscriptions capsule (spec 0011, R6). Under the title:
  - the two tiles PER MONTH (average) and OVER 12 MONTHS, over every
    payment that has not ended, as today (spec 0008, R21);
  - **DIRECT DEBITS**, **SUBSCRIPTIONS**, **IN INSTALMENTS**: three
    groups in that order, each an eyebrow, a summary line under it, and
    a card of rows; an empty group is hidden;
  - **ENDED**, folded, for every kind, as today (spec 0008, R22), the
    most recently ended first.

  The groups:
  - **DIRECT DEBITS**: summary "{amount} per month" (the average over
    the next 12 months, as the tile). Rows by the date of their payment
    of this period, or their next one: as spec 0008, R22 ("Every month on
    the 1st · Rent", the amount with "Dec 20" under it, or "Paid · Dec 1"
    with a check once posted).
  - **SUBSCRIPTIONS**: summary "{perMonth} per month · {perYear} per
    year" over the subscriptions only (spec 0011, R6's two tiles, now one
    line). Rows in spec 0011, R6's order: those that end or renew within
    60 days, by date; then those committed until a later date, by date;
    then the others (no commitment, or a renewal more than 60 days away),
    by monthly price, highest first, a yearly price counting for a
    twelfth. Each
    row as spec 0011, R6: the state as its second line ("Renews on 15 Mar
    · Internet & phone", "Committed until 25 Jun 2027 · Subscriptions",
    "No commitment · Subscriptions") and the price on the right
    ("29.99 € / month", "480.00 € / year"). A row within 60 days carries
    a tag after its name: **Renews soon** or **Ends soon** (replaces the
    "Subscription" tag of spec 0011, R8, and its RENEWS SOON, COMMITTED
    and NO COMMITMENT eyebrows).
  - **IN INSTALMENTS**: summary "{amount} left to pay", the total of R18
    over the plans of the group. Rows by the date of their payment of
    this period, or their next one; the second line is what is left
    (R18) and the envelope, "2 payments left · 200.00 € · Misc"; on the
    right, as a direct debit, the payment's amount and date, or "Paid ·
    Dec 8". On the day of the last payment, "Paid off · Misc".
- **R8.** Spec 0011, R7's empty Subscriptions view goes: with no
  subscription the group is hidden. The empty state of Recurring with no
  recurring payment at all stays (spec 0008, R24).
- **R9.** A subscription reminder (spec 0011, R9) opens Recurring
  scrolled to the SUBSCRIPTIONS group, where it opened the Subscriptions
  view (spec 0012, R10; spec 0015, R16). A notification about upcoming
  payments still opens Recurring at the top.
- **R10.** An ended row shows, as today, its schedule and envelope and
  "Ended" on the right; for an instalment plan the schedule is replaced
  by "4 payments · 400.00 €".

### Instalments: the editor

- **R11.** The editor of an instalment plan, from top to bottom: KIND
  (R2); the name (hint "Washing machine, sofa, phone…"); **TOTAL**, large,
  with the phone's number keyboard, as the price today; **NUMBER OF
  PAYMENTS**: pills **2**, **3**, **4**, **10**, **12** and **Other**;
  **FIRST PAYMENT**, a date row (date picker), **today** at first; a
  summary line (R14); ENVELOPE as today. No frequency, due day, price
  mode or last payment: an instalment plan is monthly, its day is the
  first payment's day, and its last payment follows from the number.
- **R12.** No number is selected at first. **Other** opens a number
  field under the pills, "Number of payments", **2 to 60**. Saving with
  no number says "Choose the number of payments"; outside 2 to 60, "From
  2 to 60 payments". When editing a plan whose number is not a pill
  (6), Other is selected with 6 in its field.
- **R13. The split.** The total, in cents, is divided by the number:
  every payment is the quotient rounded down, and the cents left over go
  on the **first** payment. 100.00 € in 3: 33.34 €, then 33.33 € and
  33.33 €. 400.00 € in 4: four payments of 100.00 €. The total must be
  at least 0.01 € per payment: 0.02 € in 3 says "The total is too small
  for 3 payments".
- **R14.** The summary line under FIRST PAYMENT, as soon as the total and
  the number are set: "4 payments of 100.00 €, the last on 8 Feb 2027";
  with left-over cents, "33.34 €, then 2 payments of 33.33 €, the last on
  12 Feb 2027".
- **R15. The dates.** The payments are monthly from the first payment,
  on its day; a day missing in a shorter month falls on its last day,
  like every due date (ADR 0004): from 31 January 2027, 31 Jan, 28 Feb,
  31 Mar. The plan stops after the last payment: nothing is posted after
  it, and the day after it the plan moves to ENDED.
- **R16. Posting.** The payments are posted like any recurring payment
  (ADR 0004): a first payment today is posted when the plan is saved; a
  first payment in the past posts every payment due since, at their own
  dates (a plan already under way); a later one waits for its date.
  Upcoming payments count in their envelope as today.

### Instalments: what is shown

- **R17. Which instalment.** On Transactions and on an envelope's screen
  (spec 0004, R27; spec 0008, R13), a posted payment of an instalment
  plan shows its number after the envelope on its second line: "⟳ Misc ·
  2/4". The last one shows "⟳ Misc · Last instalment" instead of "4/4".
  The number is the position of its due date in the plan, found from the
  transaction's id (ADR 0004), so it stays right when the person edits
  the payment's amount or date. Read aloud: "Instalment 2 of 4".
- **R18. What is left.** For a plan, the payments due **after today**:
  their number and their total at the plan's amounts. "2 payments left ·
  200.00 €"; "1 payment left · 100.00 €"; none left (the last payment is
  today), "Paid off". A payment the person deleted or changed by hand
  does not change it: what is left is the plan's.
- **R19.** On an envelope's screen, RECURRING (spec 0008, R12) shows an
  instalment plan with what is left (R18) where other rows show "Every
  month on the 5th".

### Instalments: editing a plan

- **R20.** A plan whose first payment is after today is edited like a new
  one: every field.
- **R21.** A plan with payments already posted:
  - the name and the envelope can be changed; as for every recurring
    payment, the payments already posted keep their envelope;
  - the **total** and the **number** can be changed. The plan is divided
    again from its first payment as in R13, and the payments already
    posted that still have the plan's amount get their new amount; a
    payment the person changed by hand keeps its amount, a deleted one
    stays deleted. The number cannot go below the payments already
    posted;
  - **FIRST PAYMENT** is shown but cannot be changed;
  - a line under NUMBER OF PAYMENTS says "2 payments already taken: a
    new total or number also changes the payments taken, except those
    you changed yourself. The first payment date stays."
- **R22.** Deleting a plan works as for every recurring payment (spec
  0008, R28): no more payments; those taken stay in their envelope. They
  no longer show their number (R17): the plan is gone.

### Notifications and the rest

- **R23.** The payments of an instalment plan are recurring payments for
  the notifications (spec 0012, R5; spec 0015): in the day's and the
  week's payments, with their name and amount as today. Nothing more is
  sent for the last one.
- **R24.** Subscription reminders (spec 0011, R9) concern the
  subscriptions only, as today; the **Subscriptions** switch of the
  Notifications page keeps its name.
- **R25.** Home, the envelopes, Reports, the daily allowance and the
  invitation to turn notifications on (spec 0015, R1: "at least one
  recurring payment that is not ended") count every kind alike.

### From the bank import

- **R26.** A recurring payment the import or the quick start creates
  (spec 0009, R27; spec 0016, R8) is a **Subscription** when spec 0016,
  R8 makes it one today, and a **Direct debit** otherwise. The import
  never creates an instalment plan.
- **R27.** A bank line that matches an instalment plan (same day and
  amount, ADR 0004, spec 0009) is recognised as that plan, so that it is
  not suggested again, but the import never proposes a new price for an
  instalment plan: that would change its total.

### Examples

**Washing machine, 400 € in 4.** On 8 November 2026 Alex adds
"Washing machine", Instalments, total 400.00 €, 4 payments, first
payment 8 November 2026, envelope Misc. The summary line reads "4
payments of 100.00 €, the last on 8 Feb 2027". 100.00 € is posted on 8
November and on 8 December. On 12 December 2026:
- Recurring, IN INSTALMENTS: "Washing machine", "2 payments left ·
  200.00 € · Misc", on the right "100.00 €" and "Paid · Dec 8"; the
  group's summary "200.00 € left to pay";
- Transactions, 8 December: "Washing machine", "⟳ Misc · 2/4",
  −100.00 €.
On 8 February 2027 the last payment shows "⟳ Misc · Last instalment";
the row reads "Paid off · Misc"; on 9 February the plan is in ENDED,
"4 payments · 400.00 €".

**Cents: 100.00 € in 3.** First payment 12 December 2026 (today): 33.34
€ is posted on save, 33.33 € on 12 January and 12 February 2027. Stored:
first payment 12 December 2026, last payment 12 February 2027, prices
33.34 € from 12 December 2026 and 33.33 € from 12 January 2027 (Data).

**End of the month: 299.00 € in 3 from 31 January 2027.** 29,900 cents
÷ 3 = 9,966 rounded down: 99.68 € on 31 January, 99.66 € on 28 February
and 31 March 2027.

**A typo fixed after saving.** On 12 December 2026 Alex enters "Sofa",
1,200.00 € in 4 from today: 300.00 € is posted at once. It was 1,000.00
€: Alex changes the total. The plan becomes 4 × 250.00 €, and the 12
December payment, still at the plan's 300.00 €, becomes 250.00 € (R21).
Had Alex changed it by hand to 310.00 € before, it would stay 310.00 €,
and the row would say "3 payments left · 750.00 €".

**The groups.** The budget of the screenshots (12 December 2026): Rent
850.00 € on the 1st (direct debit); Video streaming 13.49 €, Music 10.99
€ (renews 20 January 2027), Phone plan 15.99 € (committed until 25 June
2027), Car insurance 480.00 € a year (renews 1 March 2027)
(subscriptions); the washing machine above. Recurring shows:
- DIRECT DEBITS, "850.00 € per month": Rent, "Paid · Dec 1";
- SUBSCRIPTIONS, "80.47 € per month · 965.64 € per year": Music
  ("Renews soon" tag, "Renews on 20 Jan"), Phone plan ("Committed until
  25 Jun 2027"), Car insurance ("Renews on 1 Mar"), Video streaming ("No
  commitment");
- IN INSTALMENTS, "200.00 € left to pay": Washing machine.

  The subscriptions' totals: 13.49 + 10.99 + 15.99 = 40.47 € a month and
  480.00 € a year: 40.47 × 12 + 480.00 = 965.64 € over 12 months, 80.47 €
  a month on average.

**Migration.** A version 3 database with Netflix (subscription, no
commitment), Phone plan (subscription, committed until 25 June 2027)
and Rent (not a subscription): after the migration, Netflix and Phone
plan are subscriptions, the phone plan still committed until 25 June
2027, Rent a direct debit; prices, transactions and every other field
unchanged.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| Kind of a recurring payment | yes, `recurring_rules.kind`, replacing `is_subscription` | yes, with the row | yes |
| Commitment, renewal of a subscription | yes, unchanged (spec 0011); empty for the other kinds | yes | yes |
| An instalment plan: first payment, last payment, day | yes, the existing `start_date`, `end_date`, `day_of_month`, frequency `monthly` | yes | yes |
| An instalment plan's payments | yes, the existing price history: the first payment's amount from the first payment, the others' from the second payment (one price when the total divides exactly) | yes | yes |
| Total and number of payments of a plan | no, computed from the dates and the prices | no | no |
| Which instalment a payment is, "Last instalment" | no, computed from the transaction id and the plan | no | no |
| What is left to pay, the groups and their summaries | no, computed | no | no |
| Posted payments | transactions, as today, ids from the plan and the due date (ADR 0004) | yes | yes |

- **Kind**: text `directDebit`, `subscription` or `instalments`, like
  `frequency` and `pricing_mode`. In `envelo_core`, `RecurringRule` gets
  `kind` in place of `isSubscription`; `RecurringRule` refuses an
  instalment plan that is not monthly, has no last payment, or has fewer
  than 2 payments. The contract fields are read for subscriptions only.
- **Total and number are derived**, not stored (decision Q3): the number
  is the count of due dates from the first payment to the last; the
  total is the sum of their prices. Posting, upcoming payments, the
  notifications and the costs need no change, and there is one truth
  instead of two that could disagree.
- **Schema version 4**, with a migration from 3 and a schema dump,
  following CONTRIBUTING.md. The migration adds `kind` (text, not null,
  default `directDebit`), sets it to `subscription` where
  `is_subscription` is true and `directDebit` elsewhere, and removes
  `is_subscription` (the table is rebuilt; every row and column is
  kept). No migration already released is touched. No rule becomes an
  instalment plan.
- **Backup format version 4**: recurring rules carry `kind`, no longer
  `isSubscription`. Versions 1 to 3 are still read: a version 3 rule is
  a subscription when its `isSubscription` is true, a direct debit
  otherwise; versions 1 and 2 have only direct debits (they had no
  subscription, spec 0011). An older Envelo refuses a version 4 file
  with its message of today ("newer than this app").
- **Saving an instalment plan** keeps its first payment date. The rule
  of today that moves a changed payment's start after its last posted
  one (so that moving the day does not charge a month twice) does not
  apply: the day of a started plan cannot change (R21). Saving a total
  or number for a started plan (R21) writes the new prices and updates
  the posted payments still at their old plan amount, in one database
  transaction.
- **Ids**: no new id. A posted payment's id stays derived from the plan's
  id and its due date (ADR 0004): two devices posting the same instalment
  create the same transaction, and R21's update changes that row. The
  number of R17 is found by deriving the ids of the plan's due dates and
  finding the transaction's.

## Screens and text

- **Recurring**: the tiles, the three groups with their summaries, the
  tags, ENDED (R7, R8 to R10, R18).
- **Recurring payment editor**: KIND and its line (R2, R6); the Direct
  debit and Subscription forms (R3, R4); the Instalments form (R11 to
  R14, R21).
- **Transactions** and an **envelope's screen**: the number of an
  instalment (R17); an envelope's RECURRING (R19).

| Key | English | French |
| --- | --- | --- |
| `recurringKindEyebrow` | Kind | Type |
| `recurringKindDirectDebit` | Direct debit | Prélèvement |
| `recurringKindSubscription` | Subscription | Abonnement |
| `recurringKindInstalments` | Instalments | En plusieurs fois |
| `recurringKindDirectDebitHint` | Rent, energy, a loan, a tax: an amount on a given day. | Loyer, énergie, crédit, impôt : un montant à date fixe. |
| `recurringKindSubscriptionHint` | Something you can cancel: a phone plan, streaming, a gym, with its commitment and renewal. | Ce qui se résilie : forfait, streaming, salle de sport, avec son engagement et son renouvellement. |
| `recurringKindInstalmentsHint` | A purchase paid in several times: Envelo divides the total and stops after the last payment. | Un achat payé en plusieurs fois : Envelo divise le total et s’arrête après la dernière échéance. |
| `recurringKindLocked` | Already started: to change it to or from instalments, delete it and add a new one. | Déjà commencé : pour le passer en plusieurs fois ou l’inverse, supprimez-le et ajoutez-en un nouveau. |
| `recurringGroupDirectDebits` | Direct debits | Prélèvements |
| `recurringGroupInstalments` | In instalments | En plusieurs fois |
| `recurringGroupPerMonth` | {amount} per month | {amount} par mois |
| `recurringGroupPerMonthPerYear` | {perMonth} per month · {perYear} per year | {perMonth} par mois · {perYear} par an |
| `recurringGroupLeftToPay` | {amount} left to pay | {amount} restant à payer |
| `subscriptionTagRenewsSoon` | Renews soon | Renouvelé bientôt |
| `subscriptionTagEndsSoon` | Ends soon | Fin d’engagement proche |
| `instalmentsNameHint` | Washing machine, sofa, phone… | Lave-linge, canapé, téléphone… |
| `instalmentsTotal` | Total | Total |
| `instalmentsCountEyebrow` | Number of payments | Nombre d’échéances |
| `instalmentsOther` | Other | Autre |
| `instalmentsCountRequired` | Choose the number of payments | Choisissez le nombre d’échéances |
| `instalmentsCountRange` | From 2 to 60 payments | De 2 à 60 échéances |
| `instalmentsTotalTooSmall` | The total is too small for {count} payments | Le total est trop faible pour {count} échéances |
| `instalmentsFirst` | First payment | Première échéance |
| `instalmentsSummaryEven` | {count} payments of {amount}, the last on {date} | {count} échéances de {amount}, la dernière le {date} |
| `instalmentsSummaryUneven` | {first}, then {count, plural, =1{1 payment} other{{count} payments}} of {amount}, the last on {date} | {first}, puis {count, plural, =1{1 échéance} other{{count} échéances}} de {amount}, la dernière le {date} |
| `instalmentsTaken` | {count, plural, =1{1 payment already taken} other{{count} payments already taken}}: a new total or number also changes the payments taken, except those you changed yourself. The first payment date stays. | {count, plural, =1{1 échéance déjà passée} other{{count} échéances déjà passées}} : un nouveau total ou nombre modifie aussi les échéances passées, sauf celles que vous avez changées vous-même. La date de la première reste. |
| `instalmentsLeft` | {count, plural, =1{1 payment left} other{{count} payments left}} · {amount} | {count, plural, =1{1 échéance restante} other{{count} échéances restantes}} · {amount} |
| `instalmentsPaidOff` | Paid off | Soldé |
| `instalmentsPlan` | {count} payments · {total} | {count} échéances · {total} |
| `instalmentNumber` | {number}/{count} | {number}/{count} |
| `instalmentNumberSemantics` | Instalment {number} of {count} | Échéance {number} sur {count} |
| `instalmentLast` | Last instalment | Dernière échéance |

The SUBSCRIPTIONS eyebrow reuses `recurringSubscriptions`
("Subscriptions", "Abonnements"); the subscription rows reuse spec
0011's state and price strings; the envelope line of R7 and R17 joins
with " · " as `recurringWithEnvelope` does. No longer used, and removed:
`recurringAll`, `subscriptionSwitch`, `subscriptionsEmpty`,
`subscriptionTag`, `subscriptionsPerYear`, `subscriptionsRenewsSoon`,
`subscriptionsCommitted`, `subscriptionsNoCommitment`.

In French, "prélèvement" stays the general word for a recurring payment
elsewhere ("Nouveau prélèvement", "Prélèvements à venir"); the kind and
the group use it in its narrower sense, which reads naturally next to
"Abonnement" and "En plusieurs fois".

## Edge cases

- **Total that does not divide**: R13, the cents on the first payment;
  never a payment of 0.00 € (the total is at least 0.01 € per payment).
- **Very large total**: up to what the amount field accepts today; 60
  payments at most.
- **First payment on the 29th to 31st**: R15; the last payment's date is
  computed the same way and stored.
- **First payment far in the past** (a plan entered late): every payment
  due since is posted at its date (R16), in past periods too; R18 counts
  only what is after today.
- **A payment of a plan edited by hand** (amount or date): it keeps its
  number (R17) and its amount, even when the plan changes (R21).
- **A payment of a plan deleted by hand**: it is not posted again (ADR
  0004); the plan's total and what is left do not change (R18).
- **Changing a started plan changes past periods**: R21 updates payments
  already posted, possibly in earlier periods; their spending changes
  accordingly. This is what a correction needs.
- **The last payment is today**: posted today; the row says "Paid off"
  until tomorrow, when the plan is ENDED.
- **Archived envelope**: its plans stay listed and posted, as every
  recurring payment today.
- **Contract fields on a direct debit** (left by an older version or a
  backup): ignored, and cleared at the next save.
- **Old backup** (version 1, 2 or 3): restored with direct debits and
  subscriptions as Data says; never an instalment plan.
- **Several devices** (phase 2): the kind syncs with the row; the
  plan's prices with their rows; a payment posted on two devices is one
  transaction (ADR 0004). Two devices changing the same plan at once are
  merged as any recurring payment is.
- **Text at 200 %**: the KIND capsule shrinks its labels to fit, as the
  capsules of today ("En plusieurs fois" is the longest); the group
  summaries wrap under their eyebrow.

## Acceptance criteria

- [ ] **AC1.** The editor shows KIND with its line; a new payment is a
  direct debit; each kind shows its form (R2 to R5, R11).
- [ ] **AC2.** Changing the kind follows R6: contract fields cleared for
  a direct debit; Instalments disabled, with its line, once a payment is
  posted.
- [ ] **AC3.** The split of R13 for 100.00 € in 3 (33.34, 33.33,
  33.33), 400.00 € in 4 and 299.00 € in 3 from 31 January 2027 (99.68,
  99.66, 99.66 on 31 Jan, 28 Feb, 31 Mar), with the stored dates and
  prices of Data (`envelo_core`).
- [ ] **AC4.** The number field accepts 2 to 60 only; the messages of
  R12 and R13; the summary line of R14 in both forms.
- [ ] **AC5.** A plan's payments are posted as R16 and none after its
  last; it is ENDED the day after.
- [ ] **AC6.** "2/4" and "Last instalment" on Transactions and on an
  envelope's screen, also after the payment's amount and date are edited
  (R17); read aloud "Instalment 2 of 4".
- [ ] **AC7.** What is left (R18) for the washing machine example on 12
  December 2026: "2 payments left · 200.00 €"; "Paid off" on the last
  day.
- [ ] **AC8.** Recurring shows the tiles, the three groups with their
  summaries and orders, the tags and ENDED of R7, with the totals of the
  example (850.00 € per month; 80.47 € per month · 965.64 € per year;
  200.00 € left to pay); no All · Subscriptions capsule.
- [ ] **AC9.** A subscription reminder opens Recurring at SUBSCRIPTIONS
  (R9).
- [ ] **AC10.** Editing a started plan follows R21, with the sofa
  example: the 300.00 € payment becomes 250.00 €; one changed by hand
  keeps its amount; FIRST PAYMENT cannot change; the number cannot go
  below the payments posted.
- [ ] **AC11.** The import and the quick start create subscriptions and
  direct debits as R26, never instalments, and propose no new price for
  an instalment plan (R27).
- [ ] **AC12.** The migration from 3, tested with data: the example's
  rules keep every field, Netflix and Phone plan are subscriptions, Rent
  a direct debit, `is_subscription` is gone, prices and transactions are
  unchanged. Backups of versions 1, 2 and 3 restore as Data says; a
  version 4 backup holds `kind`.
- [ ] **AC13.** Every new string in English and French; the removed
  ones gone from both files; the screens pass at 200 % text size; the
  user guide, in English and French, explains the three kinds and
  instalments; the screenshots of the implementation notes, light and
  dark.

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, the kinds: Direct debit, Subscription, Instalments, stored as one
  `kind`; a new payment starts on Direct debit; a capsule at the top of
  the editor with one explaining line (R1, R2; maintainer's decision 1).
- Q2, the list: one list in three groups with a summary line each, the
  tiles kept on top, ENDED shared; SUBSCRIPTIONS keeps spec 0011's
  order, states and totals, its sub-headings replaced by "Renews soon" /
  "Ends soon" tags (R7; maintainer's decision 2).
- Q3, total and number: derived from the first and last payment dates
  and the price history, not stored (Data; maintainer's decision 4).
- Q4, the split: rounded down, the left-over cents on the first payment;
  monthly only; 2 to 60 payments, pills 2, 3, 4, 10, 12 and Other, none
  preselected; at least 0.01 € a payment (R11 to R13; maintainer's
  decision 3).
- Q5, the first payment: today at first; a past date posts the payments
  due since (R11, R16).
- Q6, the number on a payment: "2/4", "Last instalment" for the last,
  after the envelope on Transactions and an envelope's screen, found
  from the transaction id; gone if the plan is deleted (R17, R22).
- Q7, what is left: the plan's payments due after today, at the plan's
  amounts; "Paid off" when none (R18, R19).
- Q8, editing a started plan: name and envelope free; a new total or
  number divides the plan again and updates the posted payments still at
  the plan's amount; the first payment date is locked; the number cannot
  go below the payments posted (R20, R21).
- Q9, changing the kind: Direct debit and Subscription at any time;
  to or from Instalments only before the first payment is posted (R6).
- Q10, notifications: instalments are ordinary payments in the
  notifications; no notice for the last one; reminders stay for
  subscriptions; a reminder opens the SUBSCRIPTIONS group (R9, R23,
  R24).
- Q11, reports and the budget: no change; every kind counts alike (R25).
- Q12, schema and backup: schema 4, `kind` replaces `is_subscription`
  (table rebuilt), subscriptions stay subscriptions and the rest become
  direct debits; backup 4, versions 1 to 3 still read (Data; maintainer's
  decision 4).
- Q13, the import: subscriptions and direct debits from today's flags,
  never instalments; an instalment plan is matched but never gets a new
  price (R26, R27; maintainer's decision 5).
- Q14, screenshots: `subscriptions` removed, `recurring-instalments`
  added, the demo budget gets a washing machine in 4 (Implementation
  notes).
- Q15, French wording: "Prélèvement" for the kind and the group, while
  "prélèvement" stays the general word elsewhere (Screens and text).

## Implementation notes

- After specs 0019 and 0017 (the order of v0.7.0). If one of them
  changes the schema first, this one takes the next version and the
  backup the next format version.
- **Core** (`envelo_core`): the kind on `RecurringRule` with its checks;
  the split (R13) and the plan's dates (R15) as a pure function returning
  the start, end, day and prices to store; the number and count of a
  payment from its transaction id (R17); what is left on a date (R18);
  the costs per group; the notifications' reminders filtered on the kind;
  the import's price proposals skipping instalment plans (R27). Tested
  with dates passed in.
- **Data** (`envelo_data`): schema 4 and its migration, generated with
  `make-migrations`, tested with the example's rows and prices; backup
  format 4 reading 1 to 3; `RecurringRuleDraft` with the kind; saving an
  instalment plan keeps its start and updates the posted payments of R21
  in the same transaction.
- **App**: the editor (KIND, the three forms, R6, R21); Recurring's
  groups (R7 to R10); the transaction row (R17) and an envelope's
  RECURRING (R19); the reminder's target (R9); the import and quick
  start mapping (R26); strings in English and French; the user guide in
  English and French; the screenshots; one changelog bullet in each
  language.
- **Screenshots**, light and dark, English and French:
  - `recurring`: the three groups of the example and ENDED folded
    (replaces "Recurring payments of this period, paid and to come").
  - `subscriptions`: **removed**; its content is the SUBSCRIPTIONS group of
    `recurring`. Its images and its row in
    [docs/screenshots/README.md](../screenshots/README.md) go.
  - `recurring-editor`: editing Video streaming, now with KIND on
    Subscription and the CONTRACT section.
  - `recurring-instalments` (new): a new plan, Instalments, "Washing
    machine", 400.00 €, 4 selected, first payment 12 December 2026, the
    summary line, envelope Misc.
  - `transactions`: the 8 December payment of the washing machine with
    "Misc · 2/4".

  The demo budget gets the washing machine plan of the example (400.00 €
  in 4 from 8 November 2026, Misc). It adds 100.00 € to Misc in December:
  Home, Envelopes and the envelope screenshots may change with it; the
  pull request says what changed on screen.
- Pull requests: one for core and data, one for the app, each with its
  changelog lines (or `no changelog` for the first if nothing is seen).
  The app's sets this spec `Implemented`.
