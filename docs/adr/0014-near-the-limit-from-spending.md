# 0014. Near the limit is about spending, planned payments set aside

- Status: Accepted
- Date: 2026-12-12
- Issue: #136
- Supersedes the near-the-limit part of
  [ADR 0010](0010-status-when-used-in-full.md) ("near the limit from 80 %
  used, with money left", where used is spent + upcoming). The rest of
  ADR 0010 stands: overspent below zero, on track when used exactly in
  full.

## Context

[ADR 0010](0010-status-when-used-in-full.md) gives an envelope its status
from what is available (allocation − spent − upcoming) and the share
used, (spent + upcoming) ÷ allocation:

- overspent when less than nothing is available;
- on track when exactly nothing is available;
- near the limit from 80 % used, with money left;
- on track otherwise.

"Upcoming" is the recurring payments of the period not taken yet
([ADR 0004](0004-recurring-operations.md)). So a payment the envelope was
sized for is enough to show "Near the limit", in amber, all period long,
though nothing went wrong. The maintainer found it while testing
`v0.6.0` (#136):

- **Car**, 60 € a period, the car insurance (55.30 €) taken on the 20th,
  nothing spent: 92 % used, "Near the limit" from the 1st.
- **Subscriptions** in the demo budget, 45 € a period, 13.49 € taken on
  the 5th, 10.99 € and 15.99 € to come: 89.9 % used, "Near the limit",
  though every euro in it is for these three subscriptions.

ADR 0010 fixed the end of this case (a fixed payment taken in full is on
track) but not the time before it, nor an envelope that keeps a little
margin over its payments.

The forces:

- The warning is meant for the money the person spends by hand: the part
  of the envelope that is not already promised to a planned payment.
- The status must not jump on the day a planned payment is taken: it
  moves from "to come" to "spent", nothing else changes.
- An envelope whose planned payments do not fit must still say so.
- Everything is computed by `envelo_core` from the stored facts, never
  stored or synced ([ADR 0003](0003-budget-model.md)); every screen and
  the notifications read the same status.

## Options

1. **Keep ADR 0010.** Consistent, but an envelope sized for its planned
   payments is amber every period, and the warning stops meaning
   anything.
2. **Spent only, against the allocation**: leave upcoming payments out
   of the share. Car is on track before the 20th, but at 92 % spent the
   day the insurance is taken: the status still jumps on a payment that
   was planned, a day later.
3. **Spending other than planned payments, against what is left once the
   planned payments of the period are set aside**, taken or still to
   come. The status depends only on what the person spends by hand; a
   planned payment never moves it, before, on or after its day; a
   payment that does not fit still makes the envelope overspent.
4. **Mark envelopes "fixed"** so that they never warn: a stored field and
   a setting to explain (already set aside by ADR 0010), and it does not
   help an envelope that mixes a subscription and spending by hand.

## Decision

- **Option 3**, chosen by the maintainer on 2026-12-12 (#136, option 3).

### Terms, for one envelope and one period

All amounts in minor units (cents), computed by `envelo_core`.

- **Allocated**: the allocation in force for the period
  ([ADR 0003](0003-budget-model.md)). For a set-aside envelope, once they
  exist, carried + the amount set aside ([ADR 0013](0013-yearly-spending.md)).
- **Planned**: the recurring payments of the period in the envelope,
  whether taken or still to come:
  - **taken**: the transactions dated in the period that a recurring rule
    posted (they keep the rule's link, `recurringRuleId`, also when the
    person edits their amount), counted as they add to spent;
  - **to come**: the occurrences of the period not posted yet, what is
    called upcoming today.
- **Spent by hand**: spent − planned taken. Expenses minus refunds that
  no recurring rule posted.
- **Free**: allocated − planned. What the envelope has once its planned
  payments are set aside. It can be zero or negative.
- **Left**: allocated − spent − upcoming, as today (= free − spent by
  hand). What the screens call "left" or "available".

### The status

- **Overspent** when left is below zero: spent + upcoming > allocated.
- **On track** when left is exactly zero, as ADR 0010 says.
- **Near the limit** when left is above zero and spent by hand is at
  least 80 % of free. In minor units, without floating point:
  5 × spent by hand ≥ 4 × free.
- **On track** otherwise.

A planned payment, taken or to come, never makes an envelope near the
limit. It can make it overspent, when the planned payments do not fit in
the allocation.

### Edge cases

- **Planned payments take the whole allocation** (free = 0): on track
  while nothing else is spent (left = 0, ADR 0010); the first cent spent
  by hand makes it overspent. Streaming, 13.49 € a period, Netflix
  13.49 €: on track; a 2.99 € rental: overspent, 2.99 € over.
- **Planned payments above the allocation** (free < 0): overspent from
  the moment the payment counts in the period, before it is taken. Car,
  50 € a period, insurance 55.30 €: 5.30 € over.
- **Exactly nothing left**: on track, whatever the mix of planned and
  hand spending (ADR 0010).
- **Allocation 0 €**: nothing spent, on track; anything spent or planned,
  overspent; refunds only (spent below zero), on track. Never near the
  limit: free is 0 € or less.
- **Free above zero, refunds larger than spending by hand** (spent by
  hand below zero): on track.
- **Exactly 80 %**: near the limit. Groceries, 320 € a period, no planned
  payment: 256.00 € spent, near the limit; 255.99 €, on track.
- **A taken payment edited by the person** (the bill was 57.80 €, not
  55.30 €): still planned, with its new amount. Moved to another
  envelope: planned in the envelope it is in. Deleted: no longer
  planned, and not to come either (ADR 0004).
- **An expense entered by hand for a bill** that also has a recurring
  rule: spent by hand. Envelo does not guess links.
- **An allocation changed during the period**: it applies to the whole
  period (ADR 0003); free and the status follow.
- **Past and future periods**: the same rule. In a past period every due
  payment is taken; in a future one every payment is to come.

### Examples

Periods from the 1st, December 2026, seen on 12 December.

| Envelope | Allocated | Planned (taken + to come) | Spent by hand | Free | Left | ADR 0010 | This ADR |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Car | 60.00 € | 0 + 55.30 € | 0.00 € | 4.70 € | 4.70 € | near the limit (92 %) | on track |
| Car, 4.00 € of parking | 60.00 € | 0 + 55.30 € | 4.00 € | 4.70 € | 0.70 € | near the limit | near the limit (85 % of 4.70 €) |
| Car, 5.00 € of parking | 60.00 € | 0 + 55.30 € | 5.00 € | 4.70 € | −0.30 € | overspent | overspent, 0.30 € over |
| Car on the 21st, insurance taken | 60.00 € | 55.30 + 0 € | 0.00 € | 4.70 € | 4.70 € | near the limit (92 % spent) | on track |
| Subscriptions | 45.00 € | 13.49 + 26.98 € | 0.00 € | 4.53 € | 4.53 € | near the limit (89.9 %) | on track |
| Rent | 850.00 € | 850.00 + 0 € | 0.00 € | 0.00 € | 0.00 € | on track | on track |
| Groceries | 320.00 € | 0 € | 278.40 € | 320.00 € | 41.60 € | near the limit (87 %) | near the limit (87 %) |
| Outings | 150.00 € | 0 € | 172.50 € | 150.00 € | −22.50 € | overspent | overspent |

### The whole budget

- The status of the whole budget follows the same rule on the totals of
  the envelopes (ADR 0010): total spent by hand against total free. With
  set-aside envelopes, on everyday envelopes only (ADR 0013).

### Notifications

The envelope alerts of notifications follow this status
([spec 0012](../specs/0012-notifications.md), R5 and R6;
[spec 0015](../specs/0015-notifications-invitation-and-pace.md), R11,
R12 and R15):

- A recurring payment posted at start never sends "near the limit"; it
  sends "over by" when it leaves its envelope overspent (spec 0012, R6
  becomes "a payment would put it over").
- A payment announced in advance never ends with "at 88 %"; it ends with
  "over by" when it leaves its envelope overspent (spec 0012, R5).
- The envelopes to watch of the weekly summary are those near the limit
  or overspent by this rule.
- Only what matters is unchanged: overspent only.

[Spec 0019](../specs/0019-home-envelope-cards.md) gives the texts and the
screens.

## Consequences

- An envelope sized for its subscriptions or bills stays green all
  period; amber means that the person's own spending has used 80 % of
  what was free. The demo budget's Subscriptions becomes on track.
- The status no longer changes on the day a planned payment is taken.
- `envelo_core`: an envelope's summary also knows its planned payments
  already taken (transactions with a recurring rule, dated in the
  period); the status uses free and spent by hand; the share used,
  `usedRatio`, is no longer part of the status. Stored data does not
  change: the rule link of a posted payment is already stored and
  synced. No schema change.
- Every screen that shows a status follows, because they all read it
  from `envelo_core`: Home's cards and main bar, Envelopes, an
  envelope's screen, the effect line of add expense
  ([spec 0004](../specs/0004-modern-screens.md), R15), the
  notifications.
- [Spec 0002](../specs/0002-design-language.md), R9 ("amber, from 80 %")
  reads "from 80 % of what is free, spent by hand". Specs 0012 and 0015
  are amended by spec 0019 for the texts above.
- A change from another device (sync, phase 2) that adds spending by
  hand can still make an envelope near the limit and send spec 0012's
  R6 alert.
- Ruled out: a per-envelope "fixed" flag (option 4); guessing that an
  expense entered by hand pays a recurring bill.
