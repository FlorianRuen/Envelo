# 0004. Recurring operations, posted automatically

- Status: Accepted
- Date: 2026-12-07

## Context

Subscriptions, rent and loans come out of the account on known dates, almost
always for the same amount. People should not have to enter them by hand,
and envelopes should show money already committed to them.

## Decision

- A **recurring rule** has a name, an envelope, a frequency (monthly or
  yearly), a due day (29 to 31 fall back to the last day of short months),
  a due month for yearly rules, a start date and an optional end date.
- **Price** is a history of amounts, each valid from a date. The editing
  screen offers two modes that are stored the same way:
  - *fixed*: one price, with "new price from" when it changes;
  - *per month*: a price for each month; a month without a price uses the
    last one entered before it.
- Occurrences are **posted automatically** as transactions on their due
  date. When the app was not opened for a while, missed occurrences are
  posted on the next launch at their own dates.
- A posted occurrence is a normal transaction: it can be edited (a one-off
  different amount) or deleted. A deleted occurrence is remembered and never
  posted again.
- A yearly occurrence is posted in one go in its month. Spreading it over
  twelve months is left for V2 (savings envelopes).
- Occurrences of the current period not posted yet are shown as
  **upcoming** in their envelope and reduce what is available.
- The transaction id of an occurrence is **derived** from the rule id and the
  due date (UUID v5). Two devices posting the same occurrence create the same
  record, and sync keeps one.

## Consequences

- Posting is idempotent and safe to run at every launch.
- The derivation namespace in `EnveloIds` must never change.
