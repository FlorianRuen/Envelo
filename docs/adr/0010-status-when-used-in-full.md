# 0010. An envelope used exactly in full is on track

- Status: Accepted; its near-the-limit threshold superseded by [0014](0014-near-the-limit-from-spending.md)
- Date: 2026-12-11

## Context

[ADR 0003](0003-budget-model.md) defines an envelope's status: "on track,
near the limit (from 80 % spent or committed), overspent". By that rule an
envelope used exactly in full is near the limit: 800 € rent paid against
an 800 € allocation shows "Near the limit" in amber, all period long.

That is the normal case of every fixed payment: rent, loan, insurance,
subscriptions in their own envelope. The warning then says nothing: the
money went where it was meant to, and nothing more can be taken from the
envelope without overspending, which has its own status. Spec 0008's
example also says the demo's Rent, at 0.00 € left, is "on track".

The rest of ADR 0003 stands; this record replaces its status line only.

## Options

1. **Keep the rule**: exactly 100 % is near the limit. Consistent with
   the threshold, but every fully paid fixed envelope stays amber.
2. **Exactly in full is on track**: near the limit from 80 % used while
   some money is left; on track again when nothing is left and nothing is
   over; overspent below zero, as today.
3. **Mark fixed envelopes**: a flag on an envelope to never warn. A new
   stored field and a setting to explain, for what option 2 covers.

## Decision

- **Option 2**, decided by the maintainer on 2026-12-11. An envelope's
  status, from what is available (allocation − spent − upcoming) and the
  share used ((spent + upcoming) / allocation):
  - **overspent** when less than nothing is available;
  - **on track** when exactly nothing is available (used in full);
  - **near the limit** from 80 % used, with money left;
  - **on track** otherwise.
- The status of the whole budget follows the same rule, on the totals.
- This supersedes the line "Status: on track, near the limit (from 80 %
  spent or committed), overspent." of ADR 0003, and nothing else in it.

## Consequences

- A fixed payment paid in full shows green; the amber warning is kept for
  an envelope that still has a little money left.
- One more cent spent turns the envelope from on track to overspent
  directly, without an amber step; the overspent status says it.
- Spec 0002's R9 ("near the limit, from 80 %") reads with this exception;
  the change is in `envelo_core`, so every screen follows.
