# 0011. Subscriptions: commitment, renewal, reminder

- Status: Implemented; R10, AC8 and decision Q6 replaced by [0016](0016-import-ignore-insurers-car-gifts.md); R1's switch, R2, R6 to R8, AC1, AC5, AC6 and decisions Q1 and Q4 replaced by [0018](0018-recurring-kinds-instalments.md)
- Roadmap: Phase 3, "Subscriptions: commitment end date, renewal, reminder" (#100)
- ADRs: [0004](../adr/0004-recurring-operations.md) (recurring operations), [0003](../adr/0003-budget-model.md) (derived values computed), [0002](../adr/0002-money-and-dates.md) (dates), [0005](../adr/0005-sync-and-encryption.md) (synced rows), [0011](../adr/0011-local-notifications.md) (the reminder)
- Specs: [0008](0008-envelopes-recurring-editors.md) (Recurring and its editor, amended here), [0010](0010-import-fewer-lines-more-envelopes.md) (import), [0012](0012-notifications.md) (notifications)
- Date: 2026-12-12

## Problem

A phone plan, a box, a gym or a car insurance is not only a monthly
price: it has a commitment until a date, it often renews by itself for
another year, and the moment to cancel or renegotiate is easy to miss.
Envelo knows the price and, if the person enters it, the last payment;
it does not know the commitment, so it cannot say what can be cancelled
now nor warn before a renewal.

## Goals

- Mark a recurring payment as a **subscription or contract**.
- Record its **commitment end**, distinct from the last payment, and
  whether it **renews automatically** and for how long.
- Stop the payments at the commitment end when the person says so.
- Show a **Subscriptions** view in Recurring: what they cost per month
  and per year, which can be cancelled now, which renew soon.
- **Remind** before a commitment ends or renews, with the notifications
  of [spec 0012](0012-notifications.md).

## Non-goals

- Notice periods counted in working days, cancellation letters, links to
  the provider: not planned.
- Price increases announced in advance: the price schedule (ADR 0004)
  already handles a new price from a date.
- Free trials: a subscription whose first payment is later is entered
  with its first payment date, as today.

## Behaviour

### A subscription

- **R1.** The recurring payment editor (spec 0008, R26) gets a switch
  **"Subscription or contract"** under the envelope. When on, a
  CONTRACT section appears under it:
  - **Commitment until**: a date row (date picker), optional;
  - **Renews automatically**: a switch, shown when a commitment date is
    set; when on, the renewal term as pills: 1, 3, 6, 12 or 24 months
    (12 preselected);
  - **Stop the payments at the end**: a switch, shown when a commitment
    date is set and it does not renew. On sets the last payment (spec
    0008's END DATE, "Last payment (cancellation)") to the commitment
    date; turning it off clears it. The END DATE row stays editable.
- **R2.** Turning the switch off keeps the contract fields hidden and
  not used; they are cleared when saving.
- **R3. Current commitment end** (computed, never stored): with no
  renewal, the commitment date. With a renewal, the first date of the
  series commitment date, + term, + 2 × term… that is today or later.
  Example: commitment until 15 March 2026, renews every 12 months, today
  12 December 2026: the current end is 15 March 2027.
- **R4. State** of a subscription, computed, in this order:
  - **Ended**: its last payment date is past (spec 0008, R22);
  - **Committed until {date}**: a commitment end today or later and no
    renewal;
  - **Renews on {date}**: a renewal; the date is the current end (R3);
  - **No commitment**: no commitment date, or one that is past without
    renewal.
  "Can be cancelled now" means No commitment. A subscription that renews
  can be cancelled before its renewal date: it is shown as "Renews on
  {date}", and in the "Renews soon" group within 60 days (R6).
- **R5.** When the commitment date passes without renewal and the
  payments were not stopped, the payments go on, as a contract with no
  commitment does: nothing changes but the state.

### The Subscriptions view

- **R6.** Recurring (spec 0008, R20) gets a capsule under its title:
  **All · Subscriptions**, All selected. Subscriptions shows:
  - two tiles: PER MONTH and PER YEAR, over the subscriptions only
    (PER MONTH is the average over the next 12 months, as spec 0008,
    R21; PER YEAR the total of the next 12 months);
  - **RENEWS SOON**: subscriptions that renew or whose commitment ends
    within 60 days, by date;
  - **COMMITTED**: committed until a later date, by date;
  - **NO COMMITMENT**: the rest, by price, highest first;
  - **ENDED**, folded, as in All.
  Each row as in All (spec 0008, R22), with the state of R4 as its second
  line ("Renews on 15 Mar · Internet & phone"), and the monthly cost on
  the right ("29.99 € / month"; a yearly one shows its yearly price and
  "/ year"). Tapping opens the editor.
- **R7.** Empty Subscriptions view: "No subscriptions yet. Open a
  recurring payment and switch on “Subscription or contract”."
- **R8.** In All, a subscription's row is unchanged, except a small
  "Subscription" tag after its name when its commitment ends or renews
  within 60 days ("Renews soon").

### Reminder

- **R9.** When notifications are on ([spec 0012](0012-notifications.md)),
  a reminder is sent **30 days** before the current commitment end of
  each subscription (R3), at the notification time: "{name}: commitment
  ends on {date}" or "{name} renews on {date}", with "Cancel or
  renegotiate before then if you want to." Then **7 days** before, the
  same. A subscription with no commitment date has no reminder.

### From the import

- **R10.** A recurring suggestion of the bank import (spec 0009, R27;
  spec 0010) is created as a subscription when it is "Looks like a
  subscription", or when its envelope has the icon `subscriptions`,
  `internet`, `phone` or `insurance`. No commitment date is set: the
  bank does not know it.

### Examples

**Phone plan.** Alex adds "Phone plan", 19.99 € on the 12th, envelope
Internet & phone, subscription on, commitment until 12 June 2027, no
renewal, "Stop the payments at the end" off. On 12 December 2026:
Subscriptions shows it in COMMITTED, "Committed until 12 Jun 2027". On
13 May 2027 (30 days before), and on 5 June, a reminder "Phone plan:
commitment ends on 12 June". After 12 June, it is in NO COMMITMENT and
the payments go on.

**Car insurance, yearly, tacit renewal.** "Car insurance", 480 € yearly
on 1 March, envelope Insurance, commitment until 1 March 2026, renews
every 12 months. On 12 December 2026: current end 1 March 2027 (R3),
"Renews on 1 Mar". Not in RENEWS SOON yet (79 days). On 31 December
2026 it moves to RENEWS SOON; a reminder on 30 January 2027 ("Car
insurance renews on 1 March") and on 22 February.

**Gym, stop at the end.** "Gym", 35 € on the 3rd, commitment until 3
September 2027, no renewal, "Stop the payments at the end" on: the last
payment is 3 September 2027; the last payment posted is that one; after
it, the gym is ENDED.

**Totals.** Subscriptions: phone 19.99 €/month, Netflix 13.49 €/month,
car insurance 480 €/year. PER MONTH: 19.99 + 13.49 + 40.00 = 73.48 €;
PER YEAR: 881.76 €.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| Subscription flag, commitment date, renewal term | yes, new columns of `recurring_rules` | yes | yes |
| Last payment set by "Stop the payments at the end" | yes, the existing end date | yes | yes |
| Current commitment end, state, groups, totals | no, computed | no | no |
| Reminders scheduled | on the device only (spec 0012) | no | no |

Schema version 3, with a migration from 2 and a schema dump, following
CONTRIBUTING.md:

- `recurring_rules.is_subscription` (boolean, default false);
- `recurring_rules.commitment_end` (nullable date, like `end_date`);
- `recurring_rules.renewal_months` (nullable integer: 1, 3, 6, 12 or 24).

The migration sets `is_subscription` to true for the rules whose
envelope has the icon `subscriptions`; other rules keep false. Backup
format version 3; versions 1 and 2 are still read (no subscription).
In `envelo_core`, `RecurringRule` gets `isSubscription`,
`commitmentEnd` and `renewalMonths`, and the computed current end and
state (R3, R4), tested with dates passed in.

## Screens and text

- **Recurring**: the All · Subscriptions capsule; the Subscriptions view
  (R6, R7); the tag in All (R8).
- **Recurring payment editor**: the switch and the CONTRACT section
  (R1).

| Key | English | French |
| --- | --- | --- |
| `recurringAll` | All | Tous |
| `recurringSubscriptions` | Subscriptions | Abonnements |
| `subscriptionSwitch` | Subscription or contract | Abonnement ou contrat |
| `contractEyebrow` | Contract | Contrat |
| `commitmentUntil` | Commitment until | Engagé jusqu’au |
| `commitmentNone` | None | Aucun |
| `renewsAutomatically` | Renews automatically | Se renouvelle automatiquement |
| `renewalTerm` | {months, plural, =1{1 month} other{{months} months}} | {months, plural, =1{1 mois} other{{months} mois}} |
| `stopAtCommitmentEnd` | Stop the payments at the end | Arrêter les prélèvements à la fin |
| `subscriptionsPerYear` | Per year | Par an |
| `subscriptionsRenewsSoon` | Renews soon | Bientôt renouvelés |
| `subscriptionsCommitted` | Committed | Engagés |
| `subscriptionsNoCommitment` | No commitment | Sans engagement |
| `subscriptionCommittedUntil` | Committed until {date} | Engagé jusqu’au {date} |
| `subscriptionRenewsOn` | Renews on {date} | Renouvelé le {date} |
| `subscriptionNoCommitment` | No commitment | Sans engagement |
| `subscriptionPerMonth` | {amount} / month | {amount} / mois |
| `subscriptionPerYear` | {amount} / year | {amount} / an |
| `subscriptionTag` | Subscription | Abonnement |
| `subscriptionsEmpty` | No subscriptions yet. Open a recurring payment and switch on “Subscription or contract”. | Aucun abonnement pour l’instant. Ouvrez un prélèvement et activez « Abonnement ou contrat ». |
| `reminderCommitmentEnds` | {name}: commitment ends on {date} | {name} : fin d’engagement le {date} |
| `reminderRenews` | {name} renews on {date} | {name} est renouvelé le {date} |
| `reminderRenewBody` | Cancel or renegotiate before then if you want to. | Résiliez ou renégociez d’ici là si vous le souhaitez. |

Existing strings are reused for PER MONTH, ENDED, the date picker and
"Last payment (cancellation)".

## Edge cases

- **Commitment date before the first payment**: allowed (a contract
  signed earlier); the state follows R4.
- **Commitment date after the last payment**: the subscription ends at
  its last payment; it is ENDED once past, whatever the commitment.
- **"Stop the payments at the end" then the commitment date changes**:
  the last payment follows the new date while the switch is on.
- **Renewal on 31 January every month**: the series clamps to the end of
  shorter months (28 February), like due dates (ADR 0004).
- **Yearly payment and monthly renewal term**: allowed; the term is the
  commitment's, not the payment's.
- **Several devices**: the three columns sync with the row (phase 2);
  reminders are scheduled on each device where notifications are on.
- **Old backup (version 1 or 2)**: restored with no subscription flag.
- **Archived envelope**: its subscriptions stay listed, as recurring
  payments do today.

## Acceptance criteria

- [ ] **AC1.** The editor shows the switch; on, the CONTRACT section with
  the three controls of R1, each shown only when it applies.
- [ ] **AC2.** "Stop the payments at the end" sets and clears the last
  payment; with it on, no payment is posted after the commitment date.
- [ ] **AC3.** The current end follows R3 for the car insurance example
  (1 March 2027 on 12 December 2026), including the end of short months.
- [ ] **AC4.** The states of R4 for the four examples, with dates passed
  in (`envelo_core`).
- [ ] **AC5.** Subscriptions shows the tiles and the groups of R6 with
  the totals of the example (73.48 € per month, 881.76 € per year).
- [ ] **AC6.** The empty state of R7; the tag of R8.
- [ ] **AC7.** Reminders 30 and 7 days before the current end, only when
  notifications are on (R9, spec 0012).
- [ ] **AC8.** An import suggestion that looks like a subscription, or
  in an Internet & phone envelope, is created as a subscription (R10).
- [ ] **AC9.** The migration from 2 keeps every row and flags the rules
  of a Subscriptions envelope; a version 2 backup restores; a version 3
  backup holds the three fields.
- [ ] **AC10.** Every new string in English and French; the screens pass
  at 200 % text size; the user guide, in English and French, explains
  subscriptions; screenshots of the Subscriptions view (light and dark).

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, what makes a subscription: a switch on the recurring payment, not
  a separate kind of object; the migration flags those of a
  Subscriptions envelope (R1, Data).
- Q2, commitment and last payment: two fields; "Stop the payments at
  the end" links them on request (R1, R5).
- Q3, renewal: tacit renewal with a term of 1, 3, 6, 12 or 24 months,
  the current end computed (R3).
- Q4, where: a capsule All · Subscriptions in Recurring, not a new tab
  of the navigation bar (R6).
- Q5, "soon": 60 days for the RENEWS SOON group; reminders 30 and 7
  days before (R6, R9).
- Q6, import: suggestions that look like subscriptions, or whose
  envelope is Subscriptions, Internet & phone, Phone or Insurance, are
  created as subscriptions (R10).

## Implementation notes

- Order: `envelo_core` (fields, current end, state, totals), then
  `envelo_data` (schema 3, migration with data, backup 3), then `app/`
  (editor, Subscriptions view, import flag, strings, guide, screenshots).
  The reminders come with spec 0012's PR.
- One PR for core and data, one for the app, each with the changelog.
