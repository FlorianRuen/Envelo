# 0002. Money in integer minor units, dates without time

- Status: Accepted
- Date: 2026-12-07

## Context

Floating-point numbers cannot represent most decimal amounts exactly
(`0.1 + 0.2 != 0.3`). Budget data is about days (a payment on the 5th), not
instants, and `DateTime` brings time zones and daylight saving changes into
code that should not care.

## Decision

- `Money` holds an `int` number of **minor units** (cents) and a `Currency`.
  Adding two amounts in different currencies throws.
- Supported currencies: EUR and USD. Each currency knows its number of
  decimals (ISO 4217), so currencies without cents can be added later.
- **One currency per budget** in V1. No exchange rates.
- `Money.tryParse` reads what people type, in French or English style
  (`12,50`, `12.50`, `1 234,56`, `1,234.56`). Display formatting uses the
  person's locale in the app (`intl`), independently of the currency: French
  interface with dollars, or English interface with euros.
- `CalendarDate` is a year, month and day, without time. Arithmetic goes
  through UTC internally so that days are always 24 hours long.
- Ids are UUIDs (v7 for new records), never auto-increments, because records
  are created offline on several devices.

## Consequences

- No rounding errors in totals.
- Multi-currency with conversion can come later without changing the stored
  format.
