# 0013. Charts and reports

- Status: Implemented
- Roadmap: Phase 3, "Charts and reports" (#56)
- ADRs: [0003](../adr/0003-budget-model.md) (spent, allocated, computed values), [0002](../adr/0002-money-and-dates.md) (money, dates)
- Specs: [0008](0008-envelopes-recurring-editors.md) (an envelope's screen, amended here), [0004](0004-modern-screens.md) (Home header), [0002](0002-design-language.md) (colours, type)
- Date: 2026-12-12

## Problem

Envelo shows one period at a time. To know whether groceries cost more
this winter, whether the budget is regularly over, or which envelopes
take most of the income, people have to step through the periods and
remember the numbers.

## Goals

- See the **spending per period** over the last 6 or 12 periods, against
  the income.
- See **where the money went** in a period, envelope by envelope.
- See, for **one envelope**, its spending per period against its
  allocation, from its own screen.
- Everything computed by `envelo_core` from what is stored, drawn by
  Envelo without a chart dependency.

## Non-goals

- Exports (CSV, PDF) of reports: later.
- Custom date ranges, comparisons with the same month last year: later.
- Charts of balances or net worth: Envelo has no accounts.
- Pie or donut charts: bars are easier to read and to compare.

## Behaviour

### Where

- **R1.** Home's header gets a round **Reports** button (bar chart icon)
  before the settings button. It opens the Reports screen.
- **R2.** An envelope's screen (spec 0008, R10 to R14) gets a section
  **LAST 6 PERIODS** between the main tile and RECURRING (R9).

### The Reports screen

- **R3.** Header: back button, the title "Reports", and a capsule
  **6 periods · 12 periods**, 6 selected. The range ends with the
  current period, which is counted with what is spent so far.
- **R4. SPENT PER PERIOD**: a tile with one vertical bar per period,
  oldest on the left, labelled under it with the period's short name
  ("Dec", or "25 Nov" for periods not starting on the 1st). The bar is
  the spending of the period (expenses minus refunds, ADR 0003); a
  horizontal line marks the income of each period. A bar above its
  income is in the overspent colour, otherwise in the accent colour; the
  current period's bar is lighter (not finished). Above the chart: the
  average spending of the finished periods of the range ("Average
  1,402 € a period") and the average income.
- **R5.** Tapping a bar selects that period: it is outlined, and the
  section below follows it. The current period is selected at first.
- **R6. BY ENVELOPE** for the selected period: one row per envelope that
  spent something, sorted by spending, largest first: the envelope's
  icon, its name, a horizontal bar whose length is its share of the
  period's spending, the amount and the share ("412.10 € · 29 %"). Under
  the bar, small: its allocation ("of 420 €"), in the overspent colour
  when over. Tapping a row opens the envelope's screen on that period.
- **R7. AVERAGES** for the range: one row per active envelope, its
  average spending over the finished periods of the range and its
  current allocation ("Groceries · 405.20 € on average · 420.00 € allocated"),
  sorted by the difference, the most under-allocated first. An envelope
  whose average is above its allocation shows the difference in the
  overspent colour ("+35 €"). With no finished period in the range, the
  section is hidden.
- **R8.** When the budget has fewer periods than the range (it started 3
  periods ago), the chart shows only those; with only the current
  period: "Reports fill in as your periods go by." and the BY ENVELOPE
  section for the current period.

### An envelope's chart

- **R9.** LAST 6 PERIODS on an envelope's screen: the same bars as R4 for
  this envelope only, with its allocation of each period as the line.
  Tapping a bar moves the screen to that period (spec 0008, R11). Hidden
  when the envelope has only the current period.

### Drawing and reading

- **R10.** Bars, lines and labels are drawn by Envelo (a `CustomPainter`)
  in the design language's colours (spec 0002), in light and dark.
- **R11.** For screen readers, each chart is one element whose label
  reads the values: "Spent per period. Jul 1,380 €, income 2,400 €. Aug
  …". Each bar is also a button with its own label ("December, 1,210 €
  spent so far of 2,400 € income") when the screen reader moves inside.
- **R12.** At 200 % text, the labels under the bars show every second
  period; the values stay readable in the rows below.

### Examples

**Six periods.** Periods from the 1st; on 12 December 2026, July to
November are finished and December has 1,210.00 € spent. Spending: July
1,380 €, August 1,650 €, September 1,320 €, October 1,410 €, November
1,250 €; income 2,400 € each month. The chart shows six bars, none over
the income line; "Average 1,402 € a period" ((1,380 + 1,650 + 1,320 +
1,410 + 1,250) ÷ 5 = 1,402 €); "Average income 2,400 €". December is
selected: BY ENVELOPE lists Rent 850 € · 70 %, Groceries 278.40 € ·
23 %, Outings 81.60 € · 6 % (of 1,210 €; shares are rounded down).

**Averages.** Groceries spent 380.20, 445.60, 412.10, 398.00 and
390.10 € over July to November: average 405.20 €, allocation 420 €:
"Groceries · 405.20 € on average · 420.00 € allocated". Outings spent 160,
190, 175, 182 and 168 €, average 175 €, allocation 150 €: "+25 €" in
the overspent colour, listed first.

**One envelope.** Groceries' screen: six bars July to December against
its allocation line (400 € until October, 420 € from November, ADR
0003).

## Data

| Data | Stored | Synced | In the backup |
| --- | --- | --- | --- |
| Spending per period and per envelope, income per period, averages, shares | no, computed | no | no |
| The 6 / 12 choice | device preferences | no | no |

No schema change. `envelo_core` gets a function that summarises a list
of periods (spending, income, per envelope spending and allocation),
built on `BudgetEngine.summarize`, tested with dates passed in. Amounts
are `Money`; shares and averages are computed from minor units, the
average rounded to the cent (half up), the shares rounded down to the
whole percent.

## Screens and text

- **Home**: the Reports button.
- **Reports** screen (R3 to R8).
- **An envelope's screen**: LAST 6 PERIODS (R9).

| Key | English | French |
| --- | --- | --- |
| `reportsTitle` | Reports | Rapports |
| `reportsSixPeriods` | 6 periods | 6 périodes |
| `reportsTwelvePeriods` | 12 periods | 12 périodes |
| `reportsSpentPerPeriod` | Spent per period | Dépensé par période |
| `reportsAverageSpent` | Average {amount} a period | En moyenne {amount} par période |
| `reportsAverageIncome` | Average income {amount} | Revenus moyens {amount} |
| `reportsByEnvelope` | By envelope | Par enveloppe |
| `reportsShare` | {amount} · {percent} % | {amount} · {percent} % |
| `reportsOfAllocation` | of {amount} | sur {amount} |
| `reportsAverages` | Averages | Moyennes |
| `reportsAverageRow` | {average} on average · {allocated} allocated | {average} en moyenne · {allocated} alloués |
| `reportsOverBy` | +{amount} | +{amount} |
| `reportsNotYet` | Reports fill in as your periods go by. | Les rapports se remplissent au fil des périodes. |
| `reportsLastSix` | Last 6 periods | 6 dernières périodes |
| `reportsChartLabel` | Spent per period. {values} | Dépensé par période. {values} |
| `reportsBarLabel` | {period}, {spent} spent of {income} income | {period}, {spent} dépensés pour {income} de revenus |
| `reportsBarLabelCurrent` | {period}, {spent} spent so far of {income} income | {period}, {spent} dépensés jusqu’ici pour {income} de revenus |
| `reportsEnvelopeBarLabel` | {period}, {spent} spent of {allocated} | {period}, {spent} dépensés sur {allocated} |

## Edge cases

- **Archived envelope**: in BY ENVELOPE for the periods it spent in, not
  in AVERAGES.
- **Refunds larger than the spending** of an envelope in a period: its
  spending is 0 for the chart (no negative bar); the period's total
  counts the refund.
- **No income in a period**: no line for it; a bar with spending is in
  the accent colour.
- **Change of the period start** (a new start day): periods are those of
  the rule for each date, as everywhere (ADR 0003).
- **Huge amounts** (a 12,000 € month): the scale fits the largest bar or
  line; labels use the compact form ("12k €") only on the axis.
- **Envelope created mid-range**: its chart starts at its first period.

## Acceptance criteria

- [ ] **AC1.** Home has the Reports button; Reports opens with 6 periods
  and the current one selected (R1, R3, R5).
- [ ] **AC2.** The first example: six bars, the averages 1,402 € and
  2,400 €, BY ENVELOPE with the shares 70, 23 and 6 % (`envelo_core`
  and a widget test).
- [ ] **AC3.** Over-income bars in the overspent colour; the current bar
  lighter (R4).
- [ ] **AC4.** Tapping a bar changes BY ENVELOPE; tapping a row opens the
  envelope on that period (R5, R6).
- [ ] **AC5.** AVERAGES of the second example, Outings first with
  "+25 €" (R7).
- [ ] **AC6.** A budget with only the current period shows R8's text.
- [ ] **AC7.** An envelope's screen shows LAST 6 PERIODS with its
  allocation line; tapping a bar changes the period (R9).
- [ ] **AC8.** The screen reader labels of R11.
- [ ] **AC9.** No new dependency; light and dark; 200 % text (R10, R12).
- [ ] **AC10.** Every string in English and French; the user guide, in
  English and French, explains Reports; screenshots of Reports (light
  and dark).

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, where: a Reports button on Home and a chart on each envelope's
  screen; no new tab in the navigation bar (R1, R2).
- Q2, range: 6 or 12 periods, ending with the current one (R3).
- Q3, chart kind: bars with an income or allocation line, no pie (R4,
  R9, Non-goals).
- Q4, averages: over the finished periods only (R4, R7).
- Q5, drawing: Envelo's own painter, no chart package (R10).

## Implementation notes

- `envelo_core`: the period history (pure), with the examples as tests.
- `app/`: Reports screen, the painter, the envelope's chart, strings,
  guide, screenshots (`reports`, light and dark).
- One PR for core, one for the app.
