# Changelog

What changed in each version of Envelo, written for the people who use it.
The app shows a version's part before you update, under "What's new". In
French: [CHANGELOG.fr.md](CHANGELOG.fr.md).

How to fill it in (see [CONTRIBUTING.md](CONTRIBUTING.md#changelog)): a
pull request that changes something people see or do adds one bullet under
"Unreleased", in this file and in `CHANGELOG.fr.md`. Plain text and
`**bold**` only. Fixes start with "Fix:". The headline of each version is
written when the release is prepared, in lower case: it follows
"Envelo X.Y.Z:" in the notes.

## Unreleased

- **Update checks only if you want them**: Envelo no longer asks GitHub for a new version without asking you first. On a new install, the last intro slide asks: **Not now** or **Turn on**. **Settings → Updates → Check automatically** changes it at any time, and **Check** still looks once. Already using Envelo? Nothing changes for you: automatic checks stay on, and the switch turns them off.

## 0.7.0 (2026-12-12)

clearer Home and envelope cards, every envelope in the import, and payments in instalments

- **Clearer Home and envelope cards**: Home's card says what is spent, what is still to come and what the envelopes add up to ("€1,333.29 spent · €26.98 to come", "of €1,445.00 in envelopes"), then your income and what is left to allocate ("Income €2,400.00 · €955.00 to allocate"); the Per day and To allocate tiles are gone, and each envelope's screen shows what is left for each day instead ("€41.60 left for 20 days, about €2.08 a day"). Cards and the Envelopes list say "€41.60 left" or "€22.50 over", and every bar now shows what is left, with the payments still to come in a lighter shade. Recurring payments no longer make an envelope "Near the limit": only what you spend yourself counts, against what is left once they are set aside, so an envelope sized for its subscriptions stays on track, and payment notifications no longer end with "at 88 %".
- **Every envelope in the import, and only the envelopes you use on Home**: when you place a line or a payee of a bank export, every envelope is offered, Car, Home or Loans and credits included even before a line goes there (the ones used first, the others under "No amount"). The quick start no longer has switches: every suggested envelope is created, 0 € included, and the import's new envelopes have no checkbox. Home shows only the envelopes with an amount, an expense or a payment to come in the period, and Misc; Envelopes lists the others under "No amount", and adding an expense offers them after the others. A payee that is a recurring payment is no longer under To check: its row in Recurring payments says its envelope ("In Insurance", or "Envelope to choose · in Misc for now") and a tap chooses it, and the review says that a recurring payment is already part of its envelope's amount.
- **Direct debit, subscription or instalments**: every recurring payment now has a kind, chosen at the top of its editor. Recurring shows them in three groups, each with its summary: direct debits ("€850.00 per month"), subscriptions ("€80.47 per month · €965.64 per year", with a Renews soon or Ends soon tag) and in instalments ("€200.00 left to pay"); the All · Subscriptions switch is gone, and a subscription reminder opens Recurring at Subscriptions. **Instalments** pays a purchase in several times: enter the total and the number of payments (2, 3, 4, 10, 12 or any number up to 60), and Envelo divides it, extra cents on the first payment, takes one payment a month and stops after the last; each payment shows which one it is ("Misc · 2/4", "Last instalment"), and the plan what is left to pay. Your subscriptions stay subscriptions and your other recurring payments become direct debits.

Already using Envelo? Your budget is kept. On the first launch, the update gives each recurring payment a kind, on your phone: your subscriptions stay subscriptions and your other recurring payments become direct debits. Envelopes with no amount and nothing spent this period leave Home and wait under "No amount" in Envelopes; Misc always stays. An envelope is no longer "Near the limit" because of its planned payments alone.

## 0.6.0 (2026-12-12)

tidier settings with reset and support, a pace for notifications, and an import that knows insurers, taxes and cars

- **Notifications, an invitation and a pace**: while notifications are off, Home shows a card to turn them on (once your budget has a recurring payment; "Not now" hides it for good) and the Notifications row of Settings has a Turn on button; when Android blocks them, both open the phone's settings. Choose a pace: Every day (at most one notification a day, payments and subscription reminders together), a Weekly summary on Monday (the week's payments, reminders and envelopes to watch), or Only what matters (payments that will put an envelope over, reminders, and envelopes that go over). Envelope alerts of the same moment now come in one notification.
- Fix: notifications can be turned on again after you refused them. Android stops asking after two refusals; the Notifications page now has a button that opens the phone's settings, and the switch turns on when you come back having allowed them.
- **Settings, tidied up**: Import and the backups move to **Data and backup**, which also gets **Reset everything** to erase the budget, the settings and the notifications on this phone and start again from the first launch, after two confirmations and the offer to export a backup first. **Support** opens the user guide for your version, the bug report form with your version filled in, and the feature request form, on GitHub in your browser or the GitHub app. **About** gathers the version, what Envelo does, the source code and the license.
- **Bank import, fewer lines to place and fairer amounts**: "Ignore the rest" counts the payees left to check in no envelope, with Undo, also when you apply; names are found in the whole bank label ("PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT" goes to Taxes); more insurers and mutual insurers are known; new envelopes Car (fuel by card, tolls, parking), Home, Clothing, Children, Pets, Holidays and Gifts are proposed when you have such lines, Gifts at 0 € with its lines left out; health refunds lower Health instead of passing for a salary; a yearly payment seen once ("€482.30 every year on Oct 2") is proposed as yearly and left out of the monthly amount; insurance, loans, taxes and bank fees are never created as subscriptions. The quick start suggests Insurance, Taxes and Gifts, and Transport's icon is now a train, next to a new car icon.

Already using Envelo? Your budget is kept, and nothing changes in it on update. If you refused notifications, Home now offers to turn them on and opens the phone's settings when Android stopped asking. The new import rules apply to what you import from now on: envelopes and subscriptions already created stay as they are.

## 0.5.0 (2026-12-12)

subscriptions, notifications, reports, and a bank import with fewer lines to place

- **Bank import, fewer lines to place**: the envelopes are worked out from the last full period of your files, the older months still finding your recurring payments and income; lines to check are asked once per payee, largest first, with "Put the rest in Misc"; taxes, loans and credits, insurance and bank fees go to envelopes of their own, created when you have such lines.
- **Subscriptions**: mark a recurring payment as a "Subscription or contract" and enter its commitment end, whether it renews automatically (every 1 to 24 months) and whether to stop the payments at the end. Recurring gets an All · Subscriptions switch: what your subscriptions cost per month and per year, those that renew soon, those you are committed to, and those you can cancel now ("Renews on 1 Mar", "€29.99 / month"). Your recurring payments in a Subscriptions envelope become subscriptions when you update.
- **Notifications**, off until you turn them on in Settings → Notifications: the recurring payments taken tomorrow (or today) and what they leave in their envelopes ("Netflix tomorrow: €13.49"), an envelope that an automatic payment leaves near the limit or over, and 30 and 7 days before a subscription's commitment ends or renews. Choose the kinds, the day before or on the day, and the time. They are written and scheduled on your phone, for the next 30 days each time you open Envelo, and show no amounts on a locked screen.
- **Reports**, from the bar chart button on Home: your spending in each of the last 6 or 12 periods against your income, where the money went in a period envelope by envelope ("€412.10 · 29 %"), and each envelope's average against its amount, the ones that spend more first ("+€25.00"). Each envelope's screen also shows its last 6 periods against its amount.

Already using Envelo? Your budget and its data are kept: on the first launch, the update adds what subscriptions need, on your phone, and your recurring payments in a Subscriptions envelope become subscriptions. Notifications stay off until you turn them on.

## 0.4.0 (2026-12-11)

import from your bank, and redesigned screens

- "What's new" shows the changes in your language, formatted, with every version you skipped since your last update.
- **Import from a bank export**, in Settings → Import: Envelo reads two or three months of OFX or CSV files from your bank, on your phone, and proposes amounts for your envelopes, your recurring payments and your income. You check each line, apply, and can undo.
- **Start from a bank export**, on Welcome: the quick start fills your income, your envelopes and your recurring payments from two or three months of your bank account.
- **A screen for each envelope**: tap an envelope on Home, in Envelopes or the icon of a transaction to see what is left, its recurring payments and its transactions of the period, and move between periods. Envelopes has a new look: what is left to allocate first, then your envelopes with what is left in each. Press an envelope for a moment and drag it to reorder; archived envelopes are folded under the list. The envelope editor opens full screen, with the amount in large type.
- **Recurring, redesigned**: what your payments cost per month and over 12 months, then the payments of this period (those already taken marked "Paid"), the later ones, and the ended ones folded away. The recurring payment editor opens full screen: the price in large type, the envelope as tiles, the due day as pills; deleting a payment is at the bottom of its editor.
- **Household and income, redesigned**: the income of the period first, then one card per person with their incomes, what was received when it differs, and "Add an income". The income editor opens full screen: the amount in large type, the pay day as pills.
- Fix: an envelope used exactly in full, such as rent paid to the cent, shows "On track" instead of "Near the limit".

Already using Envelo? Your budget and its data are kept: on the first launch, the update adds what the import needs, on your phone. Rent or any envelope used exactly in full now shows "On track".

## 0.3.0 (2026-12-09)

a logo, and a quicker start

- Envelo has its own icon: an open envelope with a gold coin going in. It follows your theme on the launch screen, and takes your colours with Android 13 themed icons.
- On first launch, four short slides show what Envelo does: envelopes, recurring payments entered once, a budget that stays on your phone, free updates without a store.
- Setting up takes three short steps: your first name and income, when your budget starts again, and suggested envelopes with amounts already filled in from your income. Change them, drop them, or add your own.
- After setup, a "Finish setting up" card on Home suggests the rest: the people in your household, your subscriptions and regular bills, a look at your envelopes. Each line is ticked once done.
- In Settings, About: a "What Envelo does" page, with the same four points.
- Fix: at very large text sizes, a long word in a transaction is no longer cut in two. In English, a monthly payment reads "on the 5th".

Already using Envelo? Your budget and its data do not change. You will not see the slides or the setup steps again; the new icon and the About page are there after the update.

## 0.2.0 (2026-12-08)

a new look

- A new look: rounded type, calm light and dark themes, rounded envelope icons. Screens stay readable at large text sizes.
- A floating bar at the bottom, with a "+" in the middle to add an expense from any tab.
- Home in tiles: what is available this period, per day, what is left to allocate, and your envelopes two by two. Settings open from the gear at the top.
- Adding an expense: a keypad, and before saving you see what will be left in the envelope ("€18.20 left in Groceries"). Today, yesterday or another date in one tap, and a note.
- Settings start with your household: members, income per month, envelopes and recurring payments.
- Transactions: the period's days in a strip (tap a day to see only that day), each day with its total, and a search by note or envelope.

Your budget and its data do not change.

## 0.1.0 (2026-12-07)

the first version

- Envelopes: give each one an amount per period, and see what is spent, what is coming and what is left.
- Add an expense or a refund in a few taps, in an envelope, with a note.
- Recurring payments (rent, subscriptions, bills) are entered once and added on their day, with prices that can change over time.
- Your budget period starts on the day you choose, such as payday, and past periods stay readable.
- Everything stays on your phone, with no account. Back up your budget to a file and restore it.
- Updates come from GitHub: Envelo tells you when a new version is out, and installs it when you say so.
