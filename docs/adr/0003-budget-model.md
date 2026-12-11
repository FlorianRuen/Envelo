# 0003. Envelope budget model

- Status: Accepted; its status line is superseded by [0010](0010-status-when-used-in-full.md)
- Date: 2026-12-07

## Context

People set their budget once ("2000 € salary: 800 rent, 100 TV
subscriptions, 200 groceries") and expect it to renew by itself. They should
not have to re-enter allocations every month, and they should see what is
left in each envelope at any time, on every device.

## Decision

### Periods

- A budget period starts on a **start day** chosen at setup: the 1st of the
  month, the pay day, or any day from 1 to 31. It ends the day before the
  next start. A start day that does not exist in a month (29 to 31) falls
  back to that month's last day.
- Moving the start when it falls on a weekend or a bank holiday is out of
  scope for now.

### Income

- At setup, the person describes the **household**: one or more members,
  each with a salary (and its usual pay day, for information).
- Each income has a **planned amount**. A raise adds a new amount from a
  date; earlier periods keep the old one.
- The amount actually received can be entered for one period. It is
  optional: by default the planned amount is used.
- "Left to allocate" = income of the period − total of allocations.

### Envelopes

- An envelope has an **allocation** that carries over to every following
  period. Nothing has to be done at the start of a period.
- What is **spent** in an envelope is the sum of the transactions dated in
  the period, so it starts again from zero every period. Nothing is reset or
  stored: it is always recomputed.
- **No rollover** in V1: unspent money and overspending do not move to the
  next period.
- Changing an allocation adds an entry dated from the current period. Past
  periods keep their own amounts, so the history stays correct. A change
  dated anywhere inside a period applies to the whole period.
- A default **Misc** envelope exists and cannot be deleted. Every
  transaction must name its envelope explicitly; Misc is the place for
  anything that fits nowhere else.
- Envelopes are archived, not deleted, so past transactions keep their
  envelope.
- Status: on track, near the limit (from 80 % spent or committed), overspent.

### Transactions

- V1 keeps it minimal: amount, envelope, optional description, date (today by
  default). A switch chooses **expense** (default) or **refund**; a refund
  gives money back to the envelope.
- No bank accounts, reconciliation, split transactions or bank import in V1.

### Derived values

- Spent, upcoming, available, left to allocate and the daily allowance are
  **computed, never stored or synced**. Every device that has the same
  transactions shows the same numbers. Syncing a balance instead would lose
  money when two devices add expenses at the same time.

## Consequences

- The engine (`BudgetEngine.summarize`) is a pure function of the data and the
  period, which makes it easy to test.
- Rollover, savings goals and accounts can come in V2 as additions to this
  model.
