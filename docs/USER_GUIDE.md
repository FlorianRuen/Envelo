# Envelo user guide

[Version française](USER_GUIDE.fr.md)

Envelo is an envelope budget. You split your income into envelopes once (rent,
groceries, outings…). Every period, each envelope starts again from the same
amount, and every expense is taken from one of them. At a glance you know how
much you can still spend, and on what.

Everything stays on your phone. There is no account, and the app works
offline.

- [Getting started](#getting-started)
- [Home](#home)
- [Adding an expense](#adding-an-expense)
- [Envelopes](#envelopes)
- [Recurring payments](#recurring-payments)
- [Transactions and past periods](#transactions-and-past-periods)
- [Reports](#reports)
- [Household and income](#household-and-income)
- [Importing a bank export](#importing-a-bank-export)
- [Notifications](#notifications)
- [Backup and restore](#backup-and-restore)
- [Starting again](#starting-again)
- [Updates](#updates)
- [Support and About](#support-and-about)
- [Questions](#questions)

## Getting started

The very first time you open Envelo, four slides show what it does:
envelopes, recurring payments, a budget that stays on your phone, and
updates without a store. Swipe them or tap **Next**; **Continue** on the
last one opens Welcome. In the version from GitHub Releases, the last
slide asks instead whether to look for new versions: **Not now** or
**Turn on** opens Welcome (see [Updates](#updates)). They are shown once: the next time, the app opens
on Welcome. The same points are in **Settings → About**.

Then, the first launch asks three short questions, then opens your budget.
Every answer has a starting value: often, **Next** is enough. You can
change everything afterwards, except the currency. Nothing is saved before
the last step: if you close the app on the way, it starts again at Welcome.

- **Welcome**: the language and the currency come from your phone (a
  French phone: French and euro; in the United States: English and
  dollar; otherwise English and euro). Tap the line "English · €" at the
  top to change them. If you already have an Envelo backup, tap **Restore
  a backup**: your budget opens as it was, with no questions.
- **Step 1, you**: your first name, and how much comes in each month after
  tax, for the whole household (2,400 €, for example). You add the other
  people of the household later, in Settings.
- **Step 2, period**: when your budget starts again: on the 1st of the
  month, or on payday (pick the day). The line below shows when the next
  period starts. In months that are too short (the 31st in February…), the
  last day of the month is used.
- **Step 3, envelopes**: suggested envelopes, each with an amount taken
  from your income (30 % for rent, 12 % for groceries, 3 % for insurance,
  2 % for taxes…, rounded to 10 €). **Gifts** starts at 0 €: fill it
  before a birthday or Christmas. Change an amount, tap a name to rename
  it, or add your own. Every envelope of the list is created: one you do
  not need yet, leave it at 0 (or empty); it stays off Home until you use
  it, under **No amount** in Envelopes. The line above **Start** shows
  what is left to allocate, or how much too much. **Misc** is always
  there, for what fits nowhere else.

The back arrow goes to the previous step and keeps your answers.

**Start from a bank export**, on Welcome, does the same from two or three
months of your bank account (see
[Importing a bank export](#importing-a-bank-export) for how to download
them). After the files are read, four steps:

- **Step 1, you**: the salaries found, one line each with its switch
  ("Acme SAS · 2,410 € a month · around the 26th"), and their total as
  your income. Typing another amount replaces them with one income.
- **Step 2, period**: as above, with the day your salary arrives.
- **Step 3, envelopes**: the suggested envelopes, then Loans and credits,
  Bank fees, Car, Home, Clothing, Children, Pets and Holidays when lines
  go there, Withdrawals if you take cash, and Misc, each with the amount
  worked out from what you spent. A suggested envelope with no line is
  empty, at 0. All are created. The payees to check come first, as in the
  import's review, with **Put the rest in Misc** and **Ignore the rest**.
  A payee can go to any envelope, Car or Home included even when none of
  your lines went there yet: it is then listed, with its amount.
- **Step 4, recurring payments**: the payments that come back every
  month, and the yearly ones seen once, each with its envelope ("In
  Insurance"). Tap one to change its envelope: the amounts of step 3
  follow. **Start** creates the budget with the ones ticked.

Nothing is saved before **Start**, and the bank lines do not become
transactions.

Home then shows a **Finish setting up** card with what the questions left
out: add the people in your household, add your subscriptions and regular
bills, review your envelopes. Each line opens the right screen and is
ticked once done. The card goes away when all three are ticked, or when
you close it with its **×**; it does not come back. A restored backup
does not show it.

## Home

The bar at the bottom of the screen goes to Home, Envelopes, Transactions and
Recurring. The round **+** in its middle adds an expense, from any of them.
**Reports** open from the bar chart button at the top of Home, **Settings**
from the gear at the top right.

Home shows the current period, titled by its month ("December") or by its
dates ("28 Nov – 27 Dec") when it does not start on the 1st:

- **Available**: what you can still spend this period in all envelopes,
  once the recurring payments still to come are set aside, and the days
  left. Under the bar, what is spent and what is still to come ("€1,333.29
  spent · €26.98 to come"), and what the envelopes add up to ("of
  €1,445.00 in envelopes").
- Under it, your **income** and what no envelope has yet: "Income
  €2,400.00 · €955.00 to allocate". It says **over-allocated**, in red, when
  the envelopes add up to more than your income ("· €45.00
  over-allocated"). Tap it to open Envelopes.
- Your envelopes, two by two: what is left ("€41.60 left", or "€22.50 over"
  in red when it is overspent), the bar, and what is spent of the amount
  ("€278.40 spent of €320.00"), or what is spent and still to come ("€13.49
  spent · €26.98 to come"). A label says when an envelope is near its limit
  or overspent. Tap one to open its screen; **See all** opens Envelopes.
  Home shows only the envelopes **used** in the period: those with an
  amount, an expense or a refund in the period, or a recurring payment
  still to come, and Misc always. An envelope at €0 with nothing in the
  period is under **No amount** in Envelopes. Gifts at €0 shows on Home
  the day you note a €45 present, "€45.00 over", and leaves it the next
  period if nothing is spent there. A past period shows the envelopes used
  in that period.
- **Upcoming payments** for the rest of the period.

Every bar shows what is left, on the length of the amount: the solid part is
what is left, the lighter part after it the recurring payments still to
come, the grey rest what is spent. It gets shorter as you spend; when a
recurring payment is taken, its lighter part turns grey and the solid part
does not move. An overspent envelope has an empty bar.

An envelope is **near the limit** (orange) when what you spend yourself
reaches 80 % of what it has once its recurring payments of the period are
set aside. Car, €60 a period with a €55.30 insurance on the 20th, has
€4.70 for the rest: it stays on track until you spend €3.76 on parking.
A recurring payment never makes an envelope near the limit, before, on or
after its day; it makes it **overspent** (red) when it does not fit. An
envelope used exactly in full, like a rent paid, is on track.

## Adding an expense

Tap the round **+** at the bottom of the screen, or the **+** at the top of
Transactions.

1. Type the amount on the keypad of the screen. A keyboard, on a tablet or a
   computer, works too.
2. Choose the envelope among the tiles, which show what is left in each.
   The envelopes used in the period come first, then those with no amount,
   which read "No amount". Nothing is chosen for you: every expense goes
   into an envelope on purpose, Misc included. Once it is chosen, a line says what will be left in it
   ("€18.20 left in Groceries"), in orange when it gets near its limit and in
   red when it will be overspent.
3. The date is today; tap **Yesterday**, or **Other date** for the calendar.
4. Optionally, add a note.
5. Switch to **Refund** if money came back (a returned item, a refund from a
   friend): the amount is given back to the envelope.
6. Tap **Add**, which shows the amount.

Tap a transaction in Transactions to change it on the same screen, or to
delete it with the bin at the top (**Undo** brings it back).

## Envelopes

The Envelopes tab starts with **To allocate**: your income not in any
envelope yet, a bar of what is allocated out of the income, and both amounts
("€2,400.00 income · €1,445.00 allocated"). It becomes **Over-allocated**, in
red, when the envelopes add up to more than your income.

Under it, your envelopes in their order: the amount per period, what is left
this period in the colour of its status ("€41.60 left", "€22.50 over"), its
status when it is not on track, and the bar of what is left. Misc says what
it is for instead of its amount.

Under them, **No amount** lists the envelopes not used this period: at €0,
with no expense, no refund and no recurring payment to come ("Not on Home
until they get an amount or an expense."). Each shows "€0.00 per period";
tap one, then **Edit**, to give it an amount, and it goes back to its place
in the list and on Home. They are still offered when you add an expense or
a recurring payment.

- **Create**, with the **+** at the top.
- **Open** an envelope: tap it (see below).
- **Reorder**: press an envelope for a moment until it lifts, then drag it to
  its place. With a screen reader, use the **Move up** and **Move down**
  actions. The order is the same on Home and when adding an expense. The
  envelopes with no amount keep their places: an envelope given an amount
  shows where it was.
- **Archived** envelopes are under the list, folded ("Archived · 2"). Tap to
  unfold them, then tap one to see its past periods. An archived envelope
  cannot be changed or brought back: to use it again, create a new one.

### An envelope's screen

Open it from Envelopes, from an envelope on Home, or from the icon of a
transaction in Transactions. It shows one period, the current one at first:

- **Left**: what is left, in the colour of its status (**Over** and the
  amount over when it is overspent), a label when it is near its limit or
  overspent, the bar, and what is spent of the amount ("€278.40 spent of
  €320.00", or "€13.49 spent · €26.98 to come, of €45.00" when recurring
  payments have not been taken yet). In the current period, what is left
  for each day, today included: "€41.60 left for 20 days, about €2.08 a
  day", or "€12.30 left for today" on the last day. It is not shown when
  nothing is left.
- The arrows go to the previous and next periods; **Back to today** returns
  to the current one.
- **Last 6 periods**: what the envelope spent in each of the last 6 periods,
  as bars, with a line at its amount of each period. A bar above its line is
  red. Tap a bar to show its period. It appears once the envelope has a past
  period.
- **Recurring**: the envelope's recurring payments that have not ended,
  with what is left to pay on an instalment plan ("2 payments left ·
  €200.00"). Tap one to change it.
- **This period**: its transactions, day by day. Tap one to change or delete
  it.
- **+** at the top adds an expense with this envelope already chosen;
  **Edit** opens the editor.

An archived envelope opens on its last period, with no **Edit** and no **+**.

### The envelope editor

It opens full screen, from **+** on Envelopes or **Edit** on an envelope's
screen:

- The icon as it will look, and the name next to it.
- **Per period**: the amount, typed with the phone's keyboard. A new amount
  applies from the current period onwards; past periods keep the amount
  they had.
- **Icon** and **Colour**. Each icon comes with a colour (green for
  groceries, purple for outings…) until you pick one yourself.
- **Archive envelope**, at the bottom, when editing an envelope: after you
  confirm, it disappears from the current and next periods, and its past
  transactions stay in the history. The Misc envelope cannot be archived.

**Create** or **Save**, at the bottom, closes the editor.

Amounts do not roll over in this version: an envelope starts again from its
amount at every period, whatever was left or overspent.

## Recurring payments

Every recurring payment has a **kind**:

- **Direct debit**: an amount on a given day, with nothing to cancel or
  renew: the rent, energy, a loan, a tax.
- **Subscription**: something you can cancel, such as a phone plan,
  streaming or a gym, with its commitment and renewal.
- **Instalments**: a purchase paid in several times, such as a washing
  machine at 400 € in 4: Envelo divides the total, takes one payment a
  month, and stops after the last one.

The Recurring tab starts with what your recurring payments cost: **Per month
(average)** and **Over 12 months**. Under it, one group per kind, each with
a summary line:

- **Direct debits**, "€850.00 per month": by the date of their payment of
  this period, or their next one. Those already taken say so ("Paid ·
  Dec 1", with a check).
- **Subscriptions**, "€80.47 per month · €965.64 per year": first those
  that renew or whose commitment ends within 60 days, by date, with a
  **Renews soon** or **Ends soon** tag: now is the time to cancel or
  renegotiate. Then those committed until a later date ("Committed until
  25 Jun 2027"), then the others, highest price first ("No commitment",
  or "Renews on 1 Mar"). Each shows its price per month ("€15.99 /
  month") or, for a yearly one, per year ("€480.00 / year").
- **In instalments**, "€200.00 left to pay": each plan with what is left
  ("2 payments left · €200.00 · Misc") and its payment of this period or
  its next one. On the day of the last payment it says "Paid off".
- **Ended**, folded: the payments whose last payment has passed, of every
  kind. An ended plan shows its number of payments and total ("4 payments
  · €400.00"). Tap to unfold them.

A group with nothing in it is hidden. Tap a payment to change or delete
it; the **+** at the top adds one.

### The recurring payment editor

It opens full screen. At the top, **Kind**: **Direct debit**,
**Subscription** or **Instalments**, with a line that says what it is for.
A new payment starts as a direct debit.

For a **direct debit** or a **subscription**, from top to bottom:

- The **name** ("Netflix, rent, gym…").
- **Price**: **Same every time**, typed in large type, or **Month by month**
  for bills that change: one line per month with its amount, and **Add a
  month**. A month without an amount reuses the last one entered before it.
  To change a fixed price, type the new one: a **New price from** line lets
  you choose from which date.
- **Envelope**: the tiles, which scroll sideways.
- For a subscription, the **Contract** section:
  - **Commitment until**: the date your commitment ends, if you have one.
  - **Renews automatically**, once that date is set: the contract renews
    by itself for 1, 3, 6, 12 or 24 months (12 at first). Envelo then
    shows the next renewal date: committed until 1 March 2026 and renewed
    every 12 months, it renews on 1 March 2027.
  - **Stop the payments at the end**, when it does not renew: the last
    payment becomes the commitment date, and moves with it. Turn it off to
    clear the last payment. Without it, the payments go on after the
    commitment, which simply ends.

  Changing a subscription to a direct debit forgets the contract when you
  save.
- **Monthly** or **Yearly** (a yearly payment is taken once, on its day and
  month).
- **Due day**: pills from 1 to 31, which scroll sideways. On the 29th, 30th
  or 31st, shorter months use their last day. For a yearly payment, the
  **month** too.
- **First payment** and **Last payment (cancellation)**: tap to choose the
  date. Set the last payment when you cancel a subscription.

For **instalments**:

- The **name** ("Washing machine, sofa, phone…").
- **Total**: what the purchase costs, 400 €.
- **Number of payments**: **2**, **3**, **4**, **10**, **12**, or
  **Other** for any number from 2 to 60.
- **First payment**: today at first. A date in the past adds every payment
  due since, at its own date, for a plan already under way.
- A line sums it up: "4 payments of €100.00, the last on Feb 8, 2027". When
  the total does not divide exactly, the extra cents go on the first
  payment: 100 € in 3 is "€33.34, then 2 payments of €33.33".
- **Envelope**, as for the other kinds.

The payments come every month on the first payment's day (on the last day
of a shorter month: from 31 January, 28 February then 31 March), and stop
after the last one.

Once a payment has been taken, a payment cannot change to or from
instalments: delete it and add a new one. A plan already started keeps its
first payment date, and its number cannot go below the payments taken. A
new total or number divides the plan again and changes the payments already
taken too, except those you changed yourself: entered 1,200 € in 4 instead
of 1,000 €, the 300 € already taken becomes 250 €.

**Delete recurring payment**, at the bottom, when editing: no more payments
are added, and those already taken stay in their envelope.

**Create** or **Save**, at the bottom, closes the editor.

On its date, the payment is added to its envelope as a transaction, on its own.
If the app was not opened for a while, the missed payments are added the next
time you open it.

To change only one month (a bill higher than usual), edit the transaction it
created. If you delete that transaction, that one payment is skipped and not
added again.

A payment of an instalment plan shows which one it is after its envelope,
in Transactions and on the envelope's screen: "Misc · 2/4", and "Misc ·
Last instalment" for the last one. It keeps its number if you change its
amount or date.

## Transactions and past periods

The Transactions tab lists the period's transactions by day, with what was
spent each day. At the top, how many there are and what they add up to.

- The strip of the period's days: today has a ring, the days with
  transactions a disc. Tap a day to see only that day, and tap it again to
  see the whole period.
- The pills under it filter by envelope.
- The magnifier searches the period's transactions by note or envelope name.

Tap a transaction to edit it, or swipe it aside to delete it (**Undo** brings
it back). Tap its icon to open its envelope's screen.

The arrows at the top of Home, Transactions and an envelope's screen move to
the previous or next period. These screens follow the same period. Tap **Back
to today** on Home or on an envelope's screen, or the period name above the
days in Transactions, to come back to the current one.

## Reports

Open Reports with the bar chart button at the top of Home. They show your
last **6 periods**, or **12 periods** with the choice at the top (Envelo
remembers it on this phone). The range ends with the current period, counted
with what is spent so far.

- **Spent per period**: one bar per period, the oldest on the left, with a
  line at the period's income. A bar above its income is red; the current
  period's bar is lighter, as the period is not over. Above the chart, the
  average spending and the average income of the finished periods ("Average
  €1,402.00 a period"). Refunds count: they lower the period's spending.
- Tap a bar to choose a period; the current one is chosen at first.
- **By envelope**: where the money went in the chosen period, the largest
  first: each envelope's spending, its share of the period ("€412.10 · 29 %")
  and, under its bar, its amount ("of €420.00"), in red when it is over. Tap
  an envelope to open its screen on that period.
- **Averages**: each envelope's average spending over the finished periods
  against its current amount ("€405.20 on average · €420.00 allocated"). The
  envelopes that spend more than their amount come first, with the
  difference in red ("+€25.00"): their amount may be too small.

A new budget has only its current period: Reports then say "Reports fill in
as your periods go by." and show where the money went this period.

Reports are computed on your phone from your transactions, and nothing of
them is stored.

## Household and income

Settings start with your household: who is in it, since when you use
Envelo, your income per month, and how many envelopes and recurring payments
you have. Tap **Edit** to open **Household and income**.

It starts with **Income this period**: what the budget counts for the
current period, the usual amounts or what was received when you entered it.
Under it, one card per person: their initial, their name, and their incomes
("Salary · paid on the 25th", €2,400.00). An income received with another
amount says so ("Received €2,550.00"). Incomes of no one in particular have
their own card, **No one in particular**.

- The **+** at the top adds a person.
- **Edit**, on a person's card, renames or removes them. Their incomes stay,
  under **No one in particular**.
- **Add an income**, at the bottom of a card, adds one to that person. Tap an
  income to change it.

### The income editor

It opens full screen, from top to bottom:

- The **name** ("Salary").
- **Per month**: the usual amount, in large type. A new usual amount (a
  raise) applies from the current period onwards; past periods keep the old
  one.
- **Received this period (optional)**: fill it in only when the amount
  differs from the usual one (a bonus, overtime). Otherwise the usual amount is
  used.
- **Pay day**: **Not set**, or pills from 1 to 31, which scroll sideways.
- **Stop counting this income**, at the bottom, when editing, for an income
  that ends: it no longer counts from the current period, and past periods
  keep it.

**Create** or **Save**, at the bottom, closes the editor.

**Settings → Period start** changes the day the budget starts again. All
periods are recalculated from that day, past ones included. Amounts and
transactions are kept.

## Importing a bank export

Envelo can read what really happened on your bank account and propose
amounts for your envelopes, the recurring payments it finds and your income.
Nothing goes online: the file is read on your phone.

1. On your bank's website, download two or three full months of your
   current account, as **OFX** or **CSV**. Several files are read together;
   a line that is in two of them counts once.
2. In **Settings → Data and backup → Import → From a bank export**,
   choose the files, or paste their content.
3. If Envelo does not know the columns of a CSV file, it asks which one is
   the date, the label and the amount, once. It remembers them for the next
   import from the same bank.

**Downloading the file.** On **Crédit Mutuel** (and CIC), open the export
page of your accounts and choose:

- the format **OFX**, variant "Money 2003 et suivants" (or **CSV**, with
  any of its options);
- "only the operations of the selected accounts";
- your current account;
- two or three full months, from the first day of a month to the last day
  of another.

Excel, QIF and CMI files are not read. On **BoursoBank**, open the
operations of your current account and export them as **CSV** or **OFX**,
for two or three full months. The CSV keeps BoursoBank's merchant names
and categories, which helps Envelo place the lines.

**Which lines size the envelopes.** The envelopes are worked out from the
**last full period** of the files only: with files from 2 September to 28
November and a budget from the 1st, from November. The older lines still
find the recurring payments and your income. When the files hold no full
period, the amounts are estimated from their last 30 days. The review says
which, under its first line: "Envelopes are worked out from November; the
other lines find recurring payments and income."

The review then shows:

- **Guesses to check**: payees placed in an envelope from their label
  ("CARREFOUR" in Groceries), one row each with the number of lines and
  their total. Tap **Looks right**, or tap the row to choose another
  envelope.
- **To check**: payees Envelo could not place, one row each, the largest
  total first ("La Table De Zoe · 2 lines · 76.00 €"). Tap one to see its
  lines and choose its envelope: all its lines go there. Every envelope is
  offered: yours, and those the import can create (Car, Home, Loans and
  credits…). The ones used come first; the others follow under **No
  amount**. Choosing one the import creates, Car say, adds it to the
  Envelopes group with its amount. With **Always
  for…** on, the next imports place this payee too. **Leave out of the
  calculation** keeps a one-off purchase out of the proposed amount. **Put
  the rest in Misc** places every payee left in your default envelope.
  **Ignore the rest** counts them in no envelope: often small one-off
  purchases ("2 lines not counted", with **Undo**). They move to
  **Ignored** and still help find recurring payments; the next import
  asks about them again.
- **Envelopes**: the current amount and the one proposed, worked out from
  what you spent in the last full period, rounded up to 10 €. Tap an
  envelope to see the lines behind it, and move one of them alone. A tick
  means the new amount is used. Envelo looks for known names in the whole
  bank label, so "PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT" goes to
  Taxes. Taxes, Loans and credits, Insurance and Bank fees are placed
  without help ("DGFIP", "ECH PRET", "MATMUT", "F COTIS"), and so are
  **Car** (fuel, tolls, parking, the garage: "TOTALENERGIES" by card,
  "APRR", "INDIGO"), **Home** ("LEROY MERLIN", "IKEA"), **Clothing**
  ("KIABI"), **Children** ("CRECHE"), **Pets** ("VETERINAIRE"),
  **Holidays** ("AIRBNB", "EASYJET") and **Gifts** ("INTERFLORA"): when
  your budget has no such envelope, the review creates it ("Create a Car
  envelope · 190 €"), without a checkbox. An envelope of yours with the
  same icon is used instead, whatever its name. To not create one, move
  its lines to another envelope, or archive it afterwards. Transport keeps trains, metro, buses and
  ride-hailing; its icon is now a train.
- **Gifts** are one-off spending: their lines start left out of the
  calculation, and a new Gifts envelope is created at 0 €. Set an amount
  before a birthday or Christmas. In its lines, tick one to count it.
- **Health refunds** from the health insurance (CPAM, ameli) or a mutual
  insurer lower what Health spent ("−17.50 € · Refund"): 46.40 € at the
  pharmacy and 29.50 € refunded propose 20 €. They are never taken for a
  salary; sick-leave allowances ("INDEMNITES JOURNALIERES") are.
- An envelope whose lines are all left out stays in the list: yours keeps
  its amount ("No line counted"), a new one is created at 0 € ("0 € · No
  line counted"), and so is a new one a ticked recurring payment goes to.
- **Recurring payments**: payments that come back every month, with their
  day, and new prices for the ones you already have. Each new one says its
  envelope: "In Insurance", or "Envelope to choose · in Misc for now" when
  nothing placed its payee. Such a payee is not under To check: its lines
  count in Misc until you choose. Tap the row to choose its envelope: all
  the payee's lines go there, older ones too, and **Always for…** places
  it in the next imports; the checkbox ticks or unticks it. A payee that
  matches one of your recurring payments goes to its envelope. A recurring
  payment is paid from its envelope: its lines already count in the
  envelope's amount, and applying adds nothing on top. Streamly at 1.99 €
  and Netflix at 15.99 € in Subscriptions make 17.98 €: Subscriptions
  stays at 20 €. A single direct debit
  or card payment to a subscription, an insurer or a loan company is
  proposed too, not ticked: "Looks like a subscription" when it will be
  one, "Seen once in the files" otherwise. A yearly payment seen once is
  proposed as yearly, not ticked: "482.30 € every year on Oct 2", "Looks
  yearly". That is a payment with a yearly word in its label (TAXE
  FONCIERE, ANNUEL…), an insurance of 150 € or more, or a subscription of
  50 € or more. Its line is left out of the monthly amount, so a 480 € car
  insurance does not make Insurance 480 € a month; it is taken in one go
  in its month.
  Recurring payments with a subscription's name (Netflix, Spotify, Amazon
  Prime…), or that go to an envelope with the icon of subscriptions,
  internet or phone, are created as subscriptions, without a commitment
  date: add it in their editor. Insurance, loans, taxes and bank fees are
  never created as subscriptions; choose the **Subscription** kind in the
  editor for a contract you want to follow. The others are direct debits;
  the import never creates instalments, and never proposes a new price for
  an instalment plan.
- **Income**: salaries found, and new amounts for the incomes you have.
- **Ignored**: deferred card totals and transfers between your own
  accounts, and the payees of **Ignore the rest** ("Not counted in any
  envelope"). Tick a card total or a transfer to count it after all; tap
  a payee to choose its envelope.

**Apply** changes the budget in one go. Lines still unchecked are asked
about first: you can place them, ignore them, or put them in your default
envelope. Recurring payees are not among them; one left in Misc for now is
applied in Misc.
Then **Undo** on the last screen puts everything back as it was.

Envelo does not add the bank lines to your transactions: the import only
sets up the budget. If a payment is in "Recurring payments", 800 € rent for
example, its envelope amount includes it.

## Notifications

Envelo can tell you about your budget while the app is closed. Notifications
are off until you turn them on. Envelo asks nothing when you install it, but
it tells you they exist:

- **On Home**, once your budget has a recurring payment, a card says
  **Notifications are off**, with **Turn on** and **Not now**. It shows
  after "Finish setting up", never with it. **Not now** hides it for good on
  this phone. Once you have turned notifications on, it never comes back.
- **In Settings**, the **Notifications** row says "Off" with a **Turn on**
  button, as long as they are off. When they are on, it says "On" and the
  pace: "On · Every day".

**Turn on** works like the switch of **Settings → Notifications**: Android
asks whether Envelo may send notifications. If you allow it, they are on
with the defaults: every day, the day before each payment, at 9:00. If you
refuse, they stay off and Envelo says that Android blocks them. After two
refusals, Android no longer asks: tap **Open the phone's settings** (on the
card, on the Settings row, or under the line of the Notifications page),
allow notifications for Envelo, and come back. They are then on. The same
button helps if you turned notifications off for Envelo in the phone's
settings; the Settings row then says "Off · blocked by the phone".

When they are on, the **Pace** chooses how often they come:

- **Every day**, at first: at most one notification a day, only on the days
  with something to say. A day with two payments and a subscription
  reminder gives one notification: "2 payments tomorrow: €41.02", then
  "Gym €29.90 · Spotify €11.12 · 1 subscription reminder".
- **Weekly summary**: one notification on Monday, at the chosen time, about
  the week to Sunday, and nothing else. "This week: 3 payments, €61.01";
  expanded, one line per payment ("Tue 8 · Phone plan €19.99 · Internet &
  phone"), then the subscription reminders of the week, then, in the first
  summary after you open Envelo, the envelopes near the limit or over
  ("Groceries is near the limit: €41.60 left"). A quiet week sends nothing.
  Tapping it opens Home.
- **Only what matters**: only what calls for action. A payment that will
  leave its envelope over ("Tomorrow, Internet & phone goes over by
  €0.99"), the subscription reminders, and an envelope that goes over. A
  payment that does not leave its envelope over sends nothing.

Then three switches choose what you get, all on at first, whatever the
pace: a switch turned off leaves its kind out of every notification,
summaries included.

- **Upcoming payments**: the recurring payments taken the next day, in one
  notification per day. "Netflix tomorrow: €13.49", then "From
  Subscriptions · €4.53 left after it". With several payments, "2 payments
  tomorrow: €24.61", and one line per payment when you expand it. A payment
  that leaves its envelope over says so: "Subscriptions over by €12.40". A
  recurring payment never makes an envelope near the limit, so no line ends
  with a percentage.
- **Envelopes near the limit**: an envelope that a recurring payment, taken
  automatically, leaves over: "Internet & phone is over by €0.99". The
  weekly summary also lists the envelopes near the limit or over, as Home
  shows them ("Groceries is near the limit: €41.60 left"). Once per
  envelope and period. Several envelopes at once come in one notification: "2 envelopes
  need a look". An expense you add yourself sends nothing: the add-expense
  screen already shows what it leaves. These alerts come at once, when
  Envelo takes the payments due; the weekly summary sends none, and Only
  what matters sends only those of envelopes that go over.
- **Subscriptions**: 30 days and 7 days before a subscription's commitment
  ends or renews: "Phone plan: commitment ends on June 12".

**When** chooses whether upcoming payments are announced **The day before**
or **On the day**; it is hidden for the weekly summary, always on Monday.
**Time** is the time of every notification, 9:00 at first, whatever the
pace; envelope alerts come at once.

Tapping a notification opens Recurring, the envelope's screen (the
Envelopes screen when it is about several), Recurring at its Subscriptions
group, or Home for the weekly summary.

Good to know:

- Envelo plans the notifications of the next **30 days** on your phone,
  each time you open it and each time your budget changes. If you do not
  open Envelo for more than 30 days, the notifications stop until you open
  it again.
- A notification can come a few minutes late: Android groups them to save
  battery.
- On a locked phone that hides sensitive content, a notification shows only
  "Envelo", not the amounts.
- Nothing goes through a server: notifications are written and scheduled on
  your phone. Their settings belong to this phone: they are not synced and
  not in the backup.
- After a change of time zone or of summer time, a notification can be an
  hour off until you open Envelo again.
- Android's settings for Envelo list the upcoming payments, the envelopes,
  the subscriptions and the weekly summary separately, to change their sound
  or turn one off.
- The pace and the invitation belong to this phone, like the other
  notification settings.

## Backup and restore

In **Settings → Data and backup**:

- **Export a backup** saves your whole budget in one file. Keep it somewhere
  safe: a computer, a cloud drive, an email to yourself. The file is not
  encrypted.
- **Restore a backup** replaces everything on this device with the file's
  content. Export a backup first if you want to keep the current data.

Export a backup before changing phones, and from time to time.

## Starting again

To erase everything and start from nothing, for example after trying
Envelo with made-up amounts or before giving your phone away: **Settings →
Data and backup → Reset everything**, at the bottom.

1. A first message says what is erased. **Export a backup first** saves a
   backup, as the row above does, then shows the message again. Tap
   **Continue** to go on, or **Cancel**.
2. A second message asks once more: **Erase everything** erases, **Cancel**
   keeps everything.

On this phone, Envelo then erases:

- the whole budget: household, incomes, envelopes, transactions, recurring
  payments and subscriptions, and what the import remembers;
- every setting of this phone: theme, language, notifications, the Reports
  range, the import's column choices;
- the scheduled notifications, and those still shown;
- an update downloaded but not installed yet.

The backup files you exported are not touched, nor the permissions given in
Android's settings. Envelo then starts as on its first launch: the four
slides, in the phone's language, then Welcome.

There is no undo. To get your budget back, choose **Restore a backup** on
Welcome with a file you exported (`envelo-backup-2026-12-20.json`, say).
Settings such as the theme are not in backups: set them again.

## Updates

Envelo is published on
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases). Versions
downloaded from there can look for a new version once a day, on GitHub, and
offer it. They do it only if you say yes: the last slide of the first launch
asks, and **Settings → Updates → Check automatically** turns it on or off at
any time. Until then, Envelo makes no network call. Turned on during the first
launch, the first check happens the next time you open the app.

New versions come from GitHub Releases, not from the store you may have
installed Envelo from. To check once without turning automatic checks on,
tap **Check** in **Settings → Updates**.

If you updated from version 0.7.0 or earlier, which checked without asking,
automatic checks stay on: turn them off in Settings if you prefer.

Before updating, **What's new** shows what changed, in the app's language.
If you skipped versions, you see each one since yours, newest first.

When you update, Envelo downloads the version for your phone and checks that
the file is intact. It then opens the Android installer. The first time,
Android asks you to allow Envelo to install apps. Allow it, come back, and tap
**Install**. Your data is kept.

## Support and About

**Settings → Support** opens GitHub, in your browser or the GitHub app:

- **User guide**: this guide, in the app's language, for your version.
- **Report a bug**: the bug report form, with your version of Envelo
  already filled in. Nothing else is sent: write the rest yourself, with
  made-up amounts, as issues are public.
- **Suggest a feature**: the form for an idea. Describe your situation
  first.
- **Star Envelo on GitHub**: the project's page; a star helps other people
  find it.

If no app on the phone can open the link, Envelo says so and offers **Copy
link**, to paste it in a browser.

**Settings → About** shows the version, what Envelo does, a link to the
source code, and the license: Envelo is free software under the GNU GPL v3.

## Questions

**Where is my data?** In a database inside the app, on your phone only. No
one else can see it, and nothing is sent anywhere. The only network
connection is the update check with GitHub, if you turn it on or tap
**Check**.

**What if I uninstall the app?** The data is deleted with it. Export a backup
first.

**Can I use it on two devices?** Not yet. Encrypted sync through your own
Google Drive is planned. See the [roadmap](ROADMAP.md).

**I found a bug or I have an idea.** In **Settings → Support**, tap
**Report a bug** or **Suggest a feature**. You can also open an
[issue on GitHub](https://github.com/FlorianRuen/Envelo/issues) directly.
