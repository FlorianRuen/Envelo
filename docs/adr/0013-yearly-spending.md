# 0013. Yearly and irregular spending: setting money aside and carrying it over

- Status: Accepted
- Date: 2026-12-12
- Issue: #117
- Supersedes nothing. It extends [ADR 0003](0003-budget-model.md) ("Rollover,
  savings goals and accounts can come in V2 as additions to this model")
  and answers [ADR 0004](0004-recurring-operations.md)'s "Spreading it over
  twelve months is left for V2 (savings envelopes)". Both stay Accepted and
  unchanged.

## Context

[ADR 0003](0003-budget-model.md) gives each envelope an allocation per
period and **no rollover**: what is left at the end of a period, or
overspent, does not move to the next one. That fits monthly spending
(groceries, fuel, rent). It does not fit spending that comes once or twice
a year:

- Christmas gifts: about 600 € in December;
- holidays: 1,800 € in July;
- yearly car insurance: 480 € on 15 September;
- property tax: 1,150 € on 15 October;
- car maintenance: some hundreds of euros, any month, no date.

Today a person can put this spending in an envelope with a small monthly
allocation, but every month's unspent money disappears from Envelo, and in
December 560 € of gifts against a 50 € allocation shows the envelope, and
the whole budget, as overspent. Or they leave the envelope at 0 € and the
December budget breaks anyway. The maintainer asked, after testing
`v0.5.0`, that such spending be prepared by **setting money aside every
period and carrying it over**, so that December's gifts do not break
December's budget. As a stop-gap, the v0.6.0 import spec (spec 0016,
import categories) adds a "Gifts" envelope at 0 € that the import keeps
out of its proposals.

The forces:

- **Derived values are computed, never stored or synced**
  ([ADR 0003](0003-budget-model.md), [ADR 0005](0005-sync-and-encryption.md)).
  A balance carried from period to period is a derived value: it must be
  recomputed from the transactions, never stored.
- **Past periods must not change when a setting changes.** Allocations are
  already a history dated from a period; a new rule must be too.
- **Sync** (phase 2, [ADR 0005](0005-sync-and-encryption.md)): per-device
  change logs, field-level last write wins, tombstones. Two devices may
  change the same envelope offline. Only facts are synced.
- **The numbers people read every day**: "left to allocate", each envelope's
  "available", the budget's status and the **daily allowance**
  (`PeriodSummary.dailyAllowance`, what is available in all envelopes ÷ the
  days left). Money kept for December must not show up as something to
  spend on groceries in March.
- **Reports** ([spec 0013](../specs/0013-charts-and-reports.md)) compare
  each period's spending with its income and each envelope's spending with
  its allocation.
- **Existing budgets** must keep working, unchanged, after the update.
- People are not accountants: one new idea at most, explained in one
  sentence.

## Options

### 1. Rollover per envelope

An envelope gets a "carry over" flag (dated from a period, like an
allocation). What is left at the end of a period is added to the next one;
overspending is carried as well, or not (a second choice).

- **Derived values**: an envelope's available becomes carried +
  allocation − spent − upcoming. Left to allocate is unchanged
  (income − allocations). If the carried money counts in the budget's
  available and in the daily allowance, the 550 € kept for gifts in
  November raises November's daily allowance by about 18 € a day: the
  person is told to spend their gift money. If it does not count, the
  flagged envelope is in practice a separate kind (option 2) without saying
  so.
- **Stored and synced**: one flag per envelope, as a history. Simple.
- **Past periods**: unchanged if the flag is dated; balances are computed.
- **Reports**: the allocation line of an envelope (R9) no longer says what
  was available; a balance line is needed.
- **Import**: nothing to propose; the person works out "600 € ÷ 12 = 50 €"
  alone.
- **People**: the simplest switch, but it says nothing of the goal (how
  much, by when), and carrying overspending of everyday envelopes
  (groceries 30 € over in March, still red in June) is confusing.
- **Migration**: one column or one small table.

### 2. A set-aside envelope (provision, sinking fund)

An envelope can be turned into a **set-aside envelope**, from a period.
It has a goal: a **target** (600 €) and a **due date** (1 December, every
year), or simply a **fixed amount per period** with no date (car
maintenance, 40 €). Each period gives it its share of the target; its
**balance** is carried from period to period; its spending is taken from the
balance. It is counted apart from the everyday budget.

- **Derived values**: the amount set aside in a period counts in
  allocations, so left to allocate goes down by 50 € each month, as the
  person expects. The envelope's balance (carried + set aside − spent −
  upcoming) is its available. The budget's available, its status and the
  daily allowance count **everyday envelopes only**: December's gifts are
  paid from the balance and do not turn the budget red; March's daily
  allowance does not include the gift money.
- **Stored and synced**: one new history of facts per envelope (kind,
  target, due date, fixed amount, amount already set aside at the start).
  The amount per period and the balance are computed. Merges field by
  field like any synced row.
- **Past periods**: every setting is dated from a period; the amount of a
  period is computed from the setting in force in that period and never
  from spending, so a change today leaves earlier periods as they were.
- **Reports**: spending stays real (December's bar includes the gifts);
  the set-aside part can be shown apart, and the envelope's own chart can
  draw its balance.
- **Import**: Gifts, and yearly lines found in the files (car insurance
  480 € in September), can be proposed as set-aside envelopes with a target
  and a date taken from the lines.
- **People**: one new idea, "set money aside for a yearly expense", in the
  envelope editor; a separate SET ASIDE section on Home. The goal is
  visible ("410 € of 600 € by 1 December").
- **Migration**: one new table, no change to existing rows; every existing
  envelope stays an everyday envelope.

### 3. A yearly target on any envelope

Any envelope can get a yearly target; its allocation is then computed as
target ÷ periods left until the date, and only these envelopes roll over.
They stay ordinary envelopes everywhere else.

- **Derived values**: if the allocation is computed from what is left to
  reach the target (target − balance), every expense entered in the
  envelope changes the next periods' allocations, and so "left to
  allocate", which then moves when someone buys a gift. As ordinary
  envelopes, their balances count in the budget's available and the daily
  allowance: the same problem as option 1. Excluding them makes it option 2
  under another name.
- **Stored and synced**: a target and a date on the envelope, dated; the
  allocation history is ignored while a target is set.
- **Past periods**: safe only if the computed allocation does not depend on
  spending; otherwise editing a September expense changes October's
  allocation.
- **Reports and import**: as option 2.
- **People**: no new section, but envelopes that look the same behave
  differently (one keeps its unspent money, the next does not), with no
  sign of it on Home.
- **Migration**: as option 2.

## Decision

- **Option 2: set-aside envelopes.** Recommended by the agent, accepted in
  advance by the maintainer, to review after testing (2026-12-12).
- **An addition to [ADR 0003](0003-budget-model.md), not a change.** An
  everyday envelope behaves exactly as today: allocation per period, no
  rollover. Only an envelope the person turns into a set-aside envelope
  carries its balance over. No existing envelope changes.

### The model

- A **set-aside envelope** is an `Envelope` (same id, same transactions,
  same icon and colour, archived the same way) with a **set-aside setting**
  in force for the period. The setting is a history, like allocations: each
  entry applies from the period that contains its date, to the whole
  period, until the next entry. An entry can switch the setting off.
- A setting has one of two **modes**:
  - **target**: an amount (600 €) and a due date as a day and a month
    (1 December), every year. Day 29 to 31 falls back to the last day of a
    short month, as recurring rules do ([ADR 0004](0004-recurring-operations.md));
  - **fixed**: an amount per period, no date. The amount is the envelope's
    allocation, from the existing allocation history.
- The **opening amount**: when an envelope becomes a set-aside envelope,
  the person may say how much is already set aside (200 € saved before
  using Envelo). It is part of the balance and is not counted in left to
  allocate. Default 0 €.
- **Misc** (the default envelope) cannot become a set-aside envelope: it
  must stay the everyday place for anything.

### Computed values

All computed by `envelo_core` from stored facts and the period; nothing
below is stored or synced.

- **Cycle** (target mode): the periods that end with the period containing
  the due date (the **due period**), starting after the previous due
  period. With periods from the 1st and a due date on 1 December, a cycle
  is January to December. With pay-day periods (25th to 24th), the due
  period is 25 November to 24 December. The period in which a setting
  starts never ends a cycle: an envelope made a set-aside envelope on
  12 December 2026 for 1 December runs its first cycle from December 2026
  to December 2027 (13 periods).
- **Amount set aside in a period** (target mode): what is still to give in
  the cycle ÷ the periods left in the cycle, that period included, rounded
  down to the cent. What is still to give = target − the amounts given in
  the earlier periods of the cycle − the opening amount (first cycle only),
  never below 0 €. The last period of a cycle takes what is left, so a
  cycle adds up exactly to the target. It depends on the settings and the
  periods only, **never on spending**: entering a gift never changes left
  to allocate.
- **Amount set aside in a period** (fixed mode): the allocation in force,
  as today.
- **Carried**: the balance at the start of a period = opening amount + the
  amounts set aside in the earlier periods since the setting started −
  their spending (expenses minus refunds). Overspending is carried too: a
  balance can be negative. Unspent money at the end of a cycle stays in the
  balance; it does not lower the next cycle's amounts.
- **Envelope available** = carried + amount set aside − spent − upcoming.
  For an everyday envelope, carried is 0 €, which is ADR 0003's formula.
- **Envelope status**: [ADR 0010](0010-status-when-used-in-full.md)'s rule,
  with carried + amount set aside in place of the allocation.
- **Left to allocate** = income − allocations of everyday envelopes −
  amounts set aside in the period.
- **The budget's available, status and daily allowance** count everyday
  envelopes only. A set-aside envelope's spending, and its negative
  balance, are not taken from them.
- **Spending totals** (reports, [spec 0013](../specs/0013-charts-and-reports.md))
  count every envelope, so the reports show what was really spent; the
  set-aside part is available apart for the screens that show it.

### Example

Periods from the 1st, income 2,400 € a month. On 5 January 2027 the
person makes "Gifts" a set-aside envelope: 600 € by 1 December, nothing
set aside yet.

- January to December 2027 is one cycle of 12 periods: 50 € set aside
  each month. Left to allocate goes down by 50 €.
- In March, a 35 € birthday present: the balance goes from 150 € to 115 €;
  March's everyday envelopes and daily allowance do not move.
- December 2027 starts with 515 € carried, plus 50 €: 565 € available. The
  person spends 525 € on gifts: 40 € left, carried to January 2028; the
  budget's status is the one of the everyday envelopes, on track.
- 2028 sets aside 50 € a month again; in December 2028, 640 € are
  available. The person can lower the target if they want less.

"Car insurance", 480 € by 15 September, made a set-aside envelope in
January 2027: the first cycle is January to September (9 periods).
480 € ÷ 9 = 53.33 € from January to June; the cents left over make it
53.34 € from July to September (160.02 € ÷ 3), 480 € in all. Then 40 € a
month from October 2027 to September 2028.

"Car maintenance", fixed mode, 40 € a period from January: in May,
200 € are available; a 900 € repair leaves −700 €. The envelope is
overspent and the balance recovers by 40 € a period; the budget's daily
allowance is not affected.

### Stored and synced

- A new synced table of set-aside settings (one row per change, the
  `SyncedRow` columns of `envelo_data`): envelope id, effective from (a
  date), on or off, mode (`target` or `fixed`), target amount in minor
  units, due day, due month, opening amount in minor units. Fixed mode
  reads the amount from the existing allocations.
- The id of a row is **derived** (UUID v5) from the envelope id and the
  start of the period it applies from, so two devices changing the same
  envelope in the same period write the same row and
  [ADR 0005](0005-sync-and-encryption.md) merges it field by field.
- Balances, amounts per period, cycles and statuses are computed, never
  stored or synced.
- Changes are dated from the current period, as allocations
  ([ADR 0003](0003-budget-model.md)): past periods keep their own setting.
  Turning the setting off makes the envelope an everyday one from that
  period; its balance is no longer counted in later periods.

### Details decided by the agent

All recommended by the agent, accepted in advance by the maintainer, to review after testing (2026-12-12):

- Q1, option: a set-aside envelope (option 2), dated like allocations; everyday envelopes unchanged.
- Q2, modes: a yearly target with a due day and month, or a fixed amount per period with no date (car maintenance).
- Q3, amount per period (target): from the target, the cycle and the amounts already given, rounded down to the cent, the last period takes the rest; never from spending.
- Q4, unspent money at the end of a cycle: stays in the balance; the next cycle's amounts do not go down.
- Q5, overspending: carried as a negative balance, status overspent; not taken from everyday envelopes or the daily allowance; amounts do not rise by themselves.
- Q6, totals: left to allocate counts the amounts set aside; the budget's available, status and daily allowance count everyday envelopes only; spending totals count all.
- Q7, opening amount: optional, part of the balance, not counted in left to allocate.
- Q8, first cycle: the period a setting starts in never ends a cycle.
- Q9, turning it off: an everyday envelope from that period; the balance is no longer counted after it.
- Q10, Misc: cannot become a set-aside envelope.
- Q11, storage: a new synced history table, ids derived from envelope and period; fixed mode reuses allocations.
- Q12, rollover of everyday envelopes (option 1): not done; stays an idea under "Later".

## Consequences

- **No code is planned yet.** Issue #117 is in no milestone. A spec comes
  when the maintainer schedules it: the screens (the envelope editor's
  switch, the SET ASIDE section on Home and Envelopes, the envelope's
  screen with its goal and balance), the strings in English and French, the
  user guide, and the changes below.
- **`envelo_core`**: `BudgetData` gains the set-aside settings;
  `EnvelopeSummary` gains `carried`; `PeriodSummary` separates everyday and
  set-aside envelopes for available, status and daily allowance. Computing
  a balance walks the periods since the setting started: a few dozen
  periods, pure and testable.
- **`envelo_data`**: a schema version bump (the next free one when it is
  built), a new table and its migration; no existing row changes; the
  backup format gets a new version and older backups are still read.
  Released migrations are not touched.
- **Reports** ([spec 0013](../specs/0013-charts-and-reports.md)): the spec
  says whether SPENT PER PERIOD shows set-aside spending in another shade,
  whether AVERAGES compares a set-aside envelope with its amount per period
  or shows its balance, and whether its LAST 6 PERIODS draws the balance.
- **Import** (spec 0016's "Gifts" at 0 € and
  [spec 0010](../specs/0010-import-fewer-lines-more-envelopes.md)'s yearly
  payments left out of the envelopes): the stop-gap stays until set-aside
  envelopes exist; then the import can propose Gifts, and yearly lines, as
  set-aside envelopes with a target and a due date. That is a change to the
  import spec.
- **Recurring** ([ADR 0004](0004-recurring-operations.md)): a yearly rule
  in a set-aside envelope is paid from its balance, which is the spreading
  over twelve months ADR 0004 left for later. The spec may suggest the
  target from the yearly rules of the envelope.
- **Notifications** ([spec 0012](../specs/0012-notifications.md)): "near
  the limit" for a set-aside envelope follows its status above.
- **Sync** (phase 2): one more synced table; nothing else changes in
  [ADR 0005](0005-sync-and-encryption.md).
- **Ruled out for now**: carrying over everyday envelopes (option 1),
  savings goals with no spending (a savings account), accounts and
  transfers between envelopes. Each would need its own decision.
- Editing a transaction of a past period changes the balance of the later
  periods of its set-aside envelope. That is a fact changing, not a
  setting: the amounts set aside, and left to allocate, do not move.
