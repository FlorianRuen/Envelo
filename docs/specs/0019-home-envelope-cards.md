# 0019. Home and envelope cards: clearer amounts, no per-day on Home, planned payments not a warning

- Status: Implemented
- Roadmap: Phase 3, "Home and envelope cards: clearer amounts, no per-day on Home, planned payments not a warning (#134, #135, #136)"
- ADRs: [0014](../adr/0014-near-the-limit-from-spending.md) (near the limit, planned payments set aside), [0010](../adr/0010-status-when-used-in-full.md) (used in full is on track), [0003](../adr/0003-budget-model.md) (allocated, spent, available, left to allocate), [0004](../adr/0004-recurring-operations.md) (recurring payments, upcoming), [0002](../adr/0002-money-and-dates.md) (money, dates)
- Specs: [0004](0004-modern-screens.md) (amended here: R9, R10, R11, R15), [0008](0008-envelopes-recurring-editors.md) (amended here: R7, R11), [0002](0002-design-language.md) (R9 read with ADR 0014), [0012](0012-notifications.md) (amended here: R5, R6), [0015](0015-notifications-invitation-and-pace.md) (amended here: R10, R11, R12), [0001](0001-generated-screenshots.md) (screenshots)
- Issues: #134, #135, #136
- Date: 2026-12-12

## Problem

The maintainer tested `v0.6.0` and could not read Home's numbers:

- **PER DAY** (#134) divides what is left in **every** envelope by the
  days left: money for Savings, Insurance or Gifts counts as money to
  spend each day, and a weekly shop or a full tank makes it jump though
  nothing went wrong.
- The **AVAILABLE** card (#135) says "Available 2,789.70 €", "25.00 €
  spent", "of 2,870.00 €", with a salary of 3,847.98 €. "of 2,870.00 €"
  is the total of the envelopes, not the income; the 55.30 € of
  recurring payments still to come are taken off but said nowhere; the
  977.98 € not given to any envelope are in another tile.
- The **envelope cards** (#136) show a large amount with no word: Bank
  fees, 20 € and nothing spent, shows "20.00 €" and reads as "20 € spent
  of 20 €". The bar fills with what is used while the amount is what is
  left. Car, 60 € with a 55.30 € insurance still to come, shows "Near the
  limit" though nothing went wrong.

## Goals

- Every amount on Home says what it is: spent, to come, in envelopes,
  income, to allocate, left, over.
- Nothing shown twice on Home: PER DAY and TO ALLOCATE leave it.
- One bar in the whole app, showing what is left: a gauge that empties
  as money goes.
- An amount per day where it is exact: on each envelope's screen.
- A planned payment never makes an envelope "Near the limit"
  ([ADR 0014](../adr/0014-near-the-limit-from-spending.md)), on every
  screen and in the notifications.

## Non-goals

- A new tile in place of PER DAY and TO ALLOCATE (the next payment, what
  is still to come): the maintainer chose none (#135). Upcoming payments
  stay listed lower on Home.
- "Day-to-day" envelopes and a per-week amount (#134, options 2 and 4):
  not chosen.
- Changing what Available means (#135, option 3): unallocated money is
  not available until it is given to an envelope (ADR 0003).
- Set-aside envelopes ([ADR 0013](../adr/0013-yearly-spending.md)): not
  built yet. Their spec says how their cards, their bar and their
  amount per day look.
- The intro slides' pictures (spec 0006): drawings, not live amounts;
  unchanged.
- Reports (spec 0013): its bars are spending against allocation or
  income, not what is left; unchanged.

## Behaviour

### Home's main card (amends spec 0004, R9 and R10)

- **R1. The card.** Eyebrow AVAILABLE, the days pill ("20 days left",
  "Period ended", "Starts on 1 Jan"), the hero amount (allocated − spent
  − upcoming, of all envelopes; below zero, with its minus sign in the
  overspent colour, as today), then the bar of R8 on the totals, then
  one line under the bar:
  - on the left, "1,333.29 € spent · 26.98 € to come"; "1,333.29 €
    spent" alone when nothing is to come;
  - on the right, "of 1,445.00 € in envelopes".
  When they do not fit side by side (large text), the right part goes
  under the left one, as today.
- **R2. The income line.** Under the amounts, a thin divider, then one
  row: "Income 2,400.00 € · 955.00 € to allocate", the part after "·"
  in the accent colour, and a chevron. When more is allocated than
  earned: "Income 2,400.00 € · 45.00 € over-allocated", that part in the
  overspent colour. When everything is allocated: "… · 0.00 € to
  allocate". Income is the period's (received where entered, planned
  otherwise, ADR 0003). Tapping the row opens Envelopes, as the TO
  ALLOCATE tile did. The row is at least 48 high.
- **R3. No more small tiles.** The PER DAY and TO ALLOCATE tiles leave
  Home; nothing takes their place. Under the card come "Finish setting
  up" or the notifications invitation (spec 0015) when they show, then
  Envelopes, then Upcoming payments. The TO ALLOCATE tile of the
  Envelopes tab (spec 0008, R6) stays as it is.
- **R4. Other periods.** The card is the same for a past or a future
  period, with that period's amounts and income. A past period usually
  has nothing to come; a future one has all its recurring payments to
  come ("0.00 € spent · 900.00 € to come").

### Envelope cards on Home (amends spec 0004, R11)

- **R5. What is left, said.** The large amount comes with its word:
  "41.60 € left" (EN), "Reste 41,60 €" (FR). Exactly nothing left: "0.00 €
  left". Overspent: the amount over, without a minus sign, "22.50 € over"
  / "22,50 € de trop", in the overspent colour. The amount keeps its
  large type; the word is small, in the muted colour, on the same line,
  before or after the amount as the language puts it. Both shrink
  together to stay on one line.
- **R6. Under the bar.** "278.40 € spent of 320.00 €"; when recurring
  payments are still to come in the period, "13.49 € spent · 26.98 € to
  come". Overspent: the same, "172.50 € spent of 150.00 €".
- **R7. Status.** The pill shows "Near the limit" or "Overspent" by
  [ADR 0014](../adr/0014-near-the-limit-from-spending.md): planned
  payments, taken or to come, are set aside, and only what is spent by
  hand counts towards 80 %. Nothing else on the card changes: icon,
  name, tap to open the envelope's screen.

### The bar (amends spec 0004, R9 and R11, spec 0008, R7 and R11)

- **R8. A gauge of what is left.** Every budget bar shows what is left,
  on the length of the allocation (the total of the envelopes on Home's
  card), from the start of the bar:
  1. **left** (allocated − spent − upcoming), solid, in the status
     colour;
  2. **to come** (upcoming recurring payments), the same colour in its
     lighter shade;
  3. the rest, the neutral track: what is spent.
  As money is spent the solid part shrinks from its end; when a planned
  payment is taken, its lighter part becomes track and the solid part
  does not move. Overspent, or an allocation of 0 €: the bar is empty
  (track only). Refunds that bring left above the allocation: full. It
  moves to its new length as today (spec 0002, R19 and R20). It applies
  to Home's card, the envelope cards, the rows of Envelopes and an
  envelope's screen.

### Envelopes tab (amends spec 0008, R7)

- **R9. Rows.** On the right, the amount with its word, as R5 ("41.60 €
  left", "22.50 € over"), in the status colour, with the status word
  under it when not on track; the bar of R8 under the row. The rest of
  the row ("320.00 € per period", Misc's line, reordering) is unchanged.

### An envelope's screen (amends spec 0008, R11; #134)

- **R10. The main tile.** Eyebrow LEFT and the hero amount, in the
  status colour, as today. Overspent: eyebrow OVER and the amount over,
  without a minus sign, in the overspent colour. The status pill, the
  bar of R8, then under it "278.40 € spent of 320.00 €", or with
  payments to come "13.49 € spent · 26.98 € to come, of 45.00 €".
- **R11. The amount per day.** Under that line, for the current period:
  "41.60 € left for 20 days, about 2.08 € a day". Per day = left ÷ the
  days left in the period, today included, rounded down to the cent
  (as Home's PER DAY was). On the last day: "41.60 € left for today".
  The line is hidden:
  - for a past or a future period, and so for an archived envelope;
  - when nothing is left, or the envelope is overspent;
  - when the amount per day rounds down to 0.00 € (0.15 € left for 20
    days).
  It shows for every envelope, Misc included, with the left of R10:
  planned payments to come are already taken off (Car, 4.70 € left once
  its insurance is set aside: "4.70 € left for 20 days, about 0.23 € a
  day").

### Status everywhere (ADR 0014)

- **R12.** Every status Envelo shows follows ADR 0014: the cards and
  rows, the envelope's screen, the colour of Home's bar (the rule on the
  totals), and the effect line of add expense (amends spec 0004, R15:
  the near-limit colour from 80 % of what is free, spent by hand).
  Spec 0002, R9 ("amber, from 80 %") reads the same way.

### Notifications (amends spec 0012, R5 and R6, spec 0015, R10 to R12)

- **R13. Payments announced.** A payment's line no longer ends with
  "Subscriptions at 88 %": a planned payment never makes its envelope
  near the limit. It still ends with "Internet & phone over by 0.99 €"
  when it leaves its envelope overspent (what is left after it, and
  after the payments of the period before it, is below zero). This
  applies to the daily notifications (spec 0012, R5) and the Monday
  summary's lines (spec 0015, R11 and R12).
- **R14. Alerts after posting.** When Envelo posts the recurring
  payments due at start (spec 0012, R6; spec 0015, R10), it alerts only
  for an envelope that a posted payment leaves **overspent**: "Internet &
  phone is over by 0.99 €". It never sends "near the limit" for a
  posting. Grouping (spec 0015, R10) and "once per envelope, status and
  period" are unchanged. A later change from another device (sync) can
  still send either alert, by ADR 0014.
- **R15. Envelopes to watch** in the Monday summary (spec 0015, R11):
  those near the limit or overspent by ADR 0014, as Home shows them
  when Envelo schedules it. The payments due by the Monday are planned:
  counting them as taken changes nothing. Texts unchanged ("Groceries
  is near the limit: 41.60 € left", "Outings is over by 22.50 €").
- **R16.** Only what matters (spec 0015, R15) is unchanged.

### Accessibility and large text

- **R17. Screen readers.**
  - An envelope card and a row of Envelopes read as one sentence:
    "Groceries, 41.60 € left of 320.00 €, near the limit"; with payments
    to come, "Subscriptions, 4.53 € left of 45.00 €, 26.98 € to come, on
    track"; overspent, "Outings, 22.50 € over its 150.00 €, overspent".
  - A bar reads "13 % left": left ÷ allocated, rounded down; "1 % left"
    when something under 1 % is left; "0 % left" when nothing is left,
    when overspent, or with an allocation of 0 €.
  - Home's income line reads its text and is a button.
- **R18. 200 % text** (spec 0002, R22): Home's two amounts under the bar
  go one under the other; the income line wraps, its chevron stays at
  the end; on a card, the large amount and its word shrink on one line,
  "x spent · y to come" wraps on as many lines as it needs and the cards
  of a row keep the same height; the amount per day wraps.

### Examples

The demo budget (spec 0001) on Saturday 12 December 2026, period from
the 1st, income 2,400 €. Rent 850 € (850 € taken on the 1st), Groceries
320 € (278.40 € spent), Outings 150 € (172.50 € spent), Subscriptions
45 € (video streaming 13.49 € taken on the 5th; music 10.99 € on the
20th and phone plan 15.99 € on the 25th to come), Misc 80 € (18.90 €
spent).

**Home.**

- AVAILABLE, "20 days left", **84.73 €**; under the bar "1,333.29 €
  spent · 26.98 € to come" and "of 1,445.00 € in envelopes"; then
  "Income 2,400.00 € · 955.00 € to allocate". The bar: 5.9 % solid,
  1.9 % lighter, the rest track; amber (the totals: 469.80 € spent by
  hand of 554.53 € free, 84.7 %); "5 % left" for screen readers.
- No PER DAY (it said 4.23 €), no TO ALLOCATE tile. Envelopes come
  right after the card.
- Rent: "0.00 € left", empty bar, "850.00 € spent of 850.00 €", on
  track.
- Groceries: "Near the limit", "41.60 € left", a short amber bar (13 %),
  "278.40 € spent of 320.00 €".
- Outings: "Overspent", "22.50 € over" in red, empty bar, "172.50 €
  spent of 150.00 €".
- Subscriptions: **on track** (it was "Near the limit": 89.9 % used),
  "4.53 € left", a green bar 10 % solid then 60 % lighter, "13.49 €
  spent · 26.98 € to come".
- Misc: "61.10 € left", "18.90 € spent of 80.00 €".

**The maintainer's budget (#135).** Envelopes 2,870.00 €, 25.00 € spent,
55.30 € to come, salary 3,847.98 €: AVAILABLE 2,789.70 €, "25.00 € spent ·
55.30 € to come", "of 2,870.00 € in envelopes", "Income 3,847.98 € ·
977.98 € to allocate". Every number on the card adds up from what it
shows.

**Car through December (#136).** 60 € a period, insurance 55.30 € on
the 20th.

| Date | What happened | Card | Under the bar | Status |
| --- | --- | --- | --- | --- |
| 1 Dec | nothing | 4.70 € left | 0.00 € spent · 55.30 € to come | on track |
| 12 Dec | 4.00 € parking | 0.70 € left | 4.00 € spent · 55.30 € to come | near the limit |
| 21 Dec | insurance taken | 0.70 € left | 59.30 € spent of 60.00 € | near the limit |
| 21 Dec, instead | 5.00 € parking on the 12th | 0.30 € over | 60.30 € spent of 60.00 € | overspent |

Without the parking, Car stays on track all month, on the 21st
included. Bank fees, 20 € a period, nothing spent: "20.00 € left", a
full green bar, "0.00 € spent of 20.00 €".

**Groceries' screen** on 12 December: LEFT, "Near the limit", 41.60 €,
the bar, "278.40 € spent of 320.00 €", "41.60 € left for 20 days, about
2.08 € a day". On 31 December with 12.30 € left: "12.30 € left for
today". In November (a past period): no amount per day. Outings: OVER,
22.50 €, no amount per day.

**Over-allocated.** Income 2,400 €, envelopes 2,445 €: "Income 2,400.00 €
· 45.00 € over-allocated", in red.

**Notifications.** Spec 0012's example: on 1 December the phone plan
(19.99 €) is posted in Internet & phone (25.00 €, 6.00 € spent):
"Internet & phone is over by 0.99 €", as before. Spec 0015's grouped
alert: the newspaper (9.90 €) posted in Subscriptions sends nothing now;
the notification is the Internet & phone alert alone. Spec 0015's
9 December payments: "Gym 29.90 € · Sport" and "Spotify 11.12 € ·
Subscriptions", without "at 99 %" and "at 88 %".

## Data

| Data | Stored | Synced | In the backup |
| --- | --- | --- | --- |
| A posted payment's recurring rule (`recurringRuleId`) | yes, already | yes, already | yes, already |
| Planned payments taken, spent by hand, free, status (ADR 0014) | no, computed | no | no |
| Left, to come, in envelopes, income, to allocate | no, computed (as today) | no | no |
| Amount per day of an envelope | no, computed | no | no |

No schema change, no migration. Everything is computed by `envelo_core`
from the facts already stored (ADR 0003).

## Screens and text

- **Home**: the AVAILABLE card with its two lines (R1, R2); no small
  tiles (R3); the envelope cards (R5 to R7).
- **Envelopes**: the rows (R9).
- **An envelope's screen**: the main tile and the amount per day (R10,
  R11).
- **Every bar**: R8.
- **Notifications**: R13 to R15, with existing strings.

New strings:

| Key | English | French |
| --- | --- | --- |
| `spentToCome` | {spent} spent · {upcoming} to come | {spent} dépensés · {upcoming} à venir |
| `homeOfEnvelopes` | of {amount} in envelopes | sur {amount} dans les enveloppes |
| `homeIncomeToAllocate` | Income {income} · {amount} to allocate | Revenus {income} · {amount} à allouer |
| `homeIncomeOverAllocated` | Income {income} · {amount} over-allocated | Revenus {income} · {amount} alloués en trop |
| `envelopeCardLeft` | {amount} left | Reste {amount} |
| `envelopeCardOver` | {amount} over | {amount} de trop |
| `envelopeOver` | Over | Dépassement |
| `envelopePerDay` | {days, plural, =1{{left} left for today} other{{left} left for {days} days, about {perDay} a day}} | {days, plural, =1{Reste {left} pour aujourd’hui} other{Reste {left} pour {days} jours, soit environ {perDay} par jour}} |
| `a11yEnvelopeCardToCome` | {name}, {left} left of {allocation}, {upcoming} to come, {status} | {name}, il reste {left} sur {allocation}, {upcoming} à venir, {status} |
| `a11yEnvelopeCardOver` | {name}, {over} over its {allocation}, {status} | {name}, {over} de trop sur {allocation}, {status} |
| `a11yProgressLeft` | {percent} % left | {percent} % restant |

Changed:

| Key | English | French |
| --- | --- | --- |
| `envelopeSpentUpcomingOf` | {spent} spent · {upcoming} to come, of {allocated} | {spent} dépensés · {upcoming} à venir, sur {allocated} |

Kept and reused: `homeAvailable`, `homeSpent` (R1, nothing to come),
`envelopeSpentOf` (R6, R10), `envelopeLeft` (R10), `a11yEnvelopeCard`
(R17), `daysLeft`, `periodEnded`, `periodStartsOn`, the status words,
`homeToAllocate` and `homeOverAllocated` (Envelopes tab), the
notification texts.

Removed, as nothing uses them any more: `homePerDay`,
`homeOfAllocated`, `envelopeUpcoming`, `spentOf`, `a11yProgress`,
`notifyEnvelopeAt`. The descriptions of `statusOnTrack` and
`statusNearLimit` say ADR 0014's rule; `notifyNearLimit`'s says when it
is sent now (Monday summary, changes from another device).

In `envelopeCardLeft` and `envelopeCardOver`, `{amount}` is drawn in
the large type and the rest of the message in the small one (R5).

## Edge cases

- **Several devices, offline**: everything is computed from the same
  facts; every device shows the same cards and statuses.
- **First launch, quick start just done**: no spending; every card
  "x left", full bars, lighter parts for the recurring payments to come;
  "0.00 € spent · … to come" on Home.
- **No income entered**: "Income 0.00 € · 1,445.00 € over-allocated", as
  the Envelopes tile already says.
- **Only Misc, at 0 €**: Home "of 0.00 € in envelopes", the card "0.00 €
  left" with an empty bar.
- **Allocation 0 € with spending** (Gifts at 0 €, spec 0016): "12.00 €
  over", empty bar, overspent, as today.
- **Planned payments above the allocation**: overspent from the start
  of the period (ADR 0014), "5.30 € over", "0.00 € spent · 55.30 € to
  come".
- **Planned payments equal to the allocation**: "0.00 € left", on track,
  a bar all in the lighter shade until they are taken, then empty.
- **Refunds**: they lower spent; left can exceed the allocation (the bar
  is full); a refund never makes an envelope near the limit.
- **Last day of the period**: "Last day" on Home; "x left for today" on
  the envelope's screen.
- **A period that is not a calendar month** (25th to 24th): days left
  and the amount per day count to its last day.
- **Very large amounts**: the large amount and its word shrink on one
  line (spec 0002, R22).
- **Archived envelopes**: not on Home; their screen shows a past period,
  so no amount per day; their bar follows R8.
- **Away from the current period on Home** (the arrows): R4; the cards
  follow the period shown; the envelope's screen shows no amount per day.
- **Rounding**: amounts in cents; per day rounded down to the cent; the
  bar's percentage for screen readers rounded down (R17).
- **Notifications already scheduled** before the update: scheduled again
  at the next start (spec 0012, R4), with the new texts.

## Acceptance criteria

- [ ] **AC1.** `envelo_core`: the statuses of ADR 0014's table, the
  edge cases of ADR 0014 (free 0 €, free below 0 €, allocation 0 €,
  exactly 80 %, a taken payment edited, moved, deleted), and the whole
  budget on the totals.
- [ ] **AC2.** `envelo_core`: Car through December as in the examples,
  on track on the 1st and the 21st without parking; the status is the
  same the day before and the day after a planned payment is taken.
- [ ] **AC3.** `envelo_core`: an envelope's amount per day: 2.08 € for
  Groceries on 12 December; on the last day the whole left; none
  outside the current period, with nothing left, overspent, or below
  0.01 € (R11).
- [ ] **AC4.** Home, demo budget: the card shows R1 and R2 with the
  examples' numbers; no PER DAY or TO ALLOCATE tile; tapping the income
  line opens Envelopes; over-allocated shows its wording in red.
- [ ] **AC5.** Home's envelope cards show "x left" / "x over", the line
  of R6, the gauge of R8; Subscriptions is on track.
- [ ] **AC6.** Envelopes rows (R9) and an envelope's screen (R10, R11)
  as written, Groceries with "41.60 € left for 20 days, about 2.08 € a
  day"; Outings with OVER and no amount per day.
- [ ] **AC7.** Every bar is a gauge of R8: shorter after an expense, the
  same length after a planned payment is taken, empty when overspent.
- [ ] **AC8.** Notifications (`envelo_core`): no "at x %" ending; a
  posting alerts for overspent only; the Monday summary's envelopes by
  ADR 0014; spec 0012's phone plan example unchanged; spec 0015's
  grouped example sends Internet & phone alone.
- [ ] **AC9.** Screen readers read the sentences of R17; every screen
  above passes at 200 % text size (R18) and the contrast check of spec
  0002 in light and dark.
- [ ] **AC10.** Every string in English and French; the user guide, in
  English and French, describes Home's card, the cards, the gauge, the
  amount per day and when an envelope is near the limit; screenshots
  updated (implementation notes).

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, near the limit: [ADR 0014](../adr/0014-near-the-limit-from-spending.md):
  spending by hand against what is free once the period's planned
  payments, taken or to come, are set aside; overspent and "exactly
  nothing left" as ADR 0010 (R7, R12).
- Q2, the bar's direction: every budget bar in the app shows what is
  left, Home's card included, so that no two bars on one screen go
  opposite ways (#135's "as today" was about showing spent and to come,
  which the line under the bar now says) (R8).
- Q3, an overspent bar: empty, no lighter part; the amount "x over" and
  the pill say it (R8).
- Q4, the large amount's word: "x left" / "Reste x"; overspent "x over" /
  "x de trop", without a minus sign; the word small and muted on the
  same line (R5, R9).
- Q5, Home's hero when the whole budget is over: unchanged, AVAILABLE
  with a minus sign in red; the envelope's screen says OVER with the
  amount over, like its card (R1, R10).
- Q6, the income line: one tappable row under the card's amounts, with
  a divider and a chevron, opening Envelopes; the amount to allocate in
  the accent colour, over-allocated in the overspent colour with its
  word; "0.00 € to allocate" when everything is allocated (R2).
- Q7, nothing to come: Home "x spent" alone; a card "x spent of y"
  (R1, R6).
- Q8, the envelope's screen with payments to come: "x spent · y to come,
  of z", keeping the allocation that a card leaves out (R10).
- Q9, the amount per day: on the envelope's screen, in the main tile
  under the spent line; current period only; hidden with nothing left,
  overspent, or under 0.01 € a day; "x left for today" on the last day;
  rounded down; for every envelope, Misc included (R11).
- Q10, the Envelopes tab: same words, bar and screen reader sentences as
  the cards; no line under the bar, the row keeps "320.00 € per period"
  (R9, R17).
- Q11, payments announced: no "at x %" ending any more, only "over by"
  (R13).
- Q12, alerts after posting: overspent only; near the limit is never
  sent for a posting (R14).
- Q13, the Monday summary's envelopes: by ADR 0014, as Home shows them
  when scheduled (R15).
- Q14, screen readers: the three card sentences and "x % left" for the
  bars, rounded down, 1 % when under 1 % is left (R17).
- Q15, the budget-wide daily allowance: removed from `envelo_core`, as
  nothing shows it any more; the envelope's amount per day replaces it
  (implementation notes).
- Q16, the intro slides' pictures: unchanged (non-goals).

The maintainer's answers on the issues (2026-12-12):

- #134: options 1 and 3. PER DAY leaves Home; each envelope's screen
  shows its own amount per day for the days left.
- #135: options 1 and 2, without showing anything twice: the card says
  spent, to come and "in envelopes", and the income with what is left
  to allocate; the TO ALLOCATE tile leaves Home. Nothing replaces the
  two tiles; the envelopes move up.
- #136: options 1, 2 and 3: "x left", "x spent of y" or "x spent · y to
  come", a bar of what is left with the part to come lighter, and
  planned payments that do not make an envelope near the limit (ADR
  0014).

## Implementation notes

- **`envelo_core`** (first PR): ADR 0014. An envelope's summary also
  knows its planned payments taken (transactions of the period posted by
  a recurring rule); the status uses free and spent by hand, in integer
  minor units (5 × spent by hand ≥ 4 × free); the same on the totals;
  `withSpending` adds to spending by hand. An envelope's amount per day
  for a period and a day (R11). The notifications: no near-the-limit
  ending for payments, alerts after posting for overspent only, the
  Monday summary's envelopes by the new status (the summaries the
  planner builds for "after a payment" and "as of Monday" keep the
  planned payments as planned). `PeriodSummary.dailyAllowance` and
  `usedRatio` go if nothing else uses them. Tests: AC1 to AC3, AC8,
  with ADR 0014's and this spec's numbers; update the tests of specs
  0012 and 0015 whose expected texts change.
- **`app/`** (second PR): Home's card and income line, the small tiles
  removed, the envelope card, the gauge in `BudgetProgressBar` (shared
  by Home, the cards, Envelopes and the envelope's screen), the
  Envelopes rows, the envelope's main tile and amount per day, the
  strings (EN, FR, the removed keys deleted), the screen reader labels,
  widget tests (AC4 to AC7, AC9), the user guide (EN, FR: Home,
  Envelopes, an envelope's screen, Notifications), one bullet in each
  changelog. It sets this spec `Implemented`.
- **Screenshots** (spec 0001): `home`, `home-notifications`,
  `envelopes` and `envelope` change (light and dark, English and
  French); commit CI's images. `add-expense` should not change; if CI
  shows another screen changed, say why in the pull request.
- No schema change, no new dependency, no network call.
