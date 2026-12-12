# 0015. Notifications: an invitation to turn them on, and their pace

- Status: Implemented; R10, R11 and R12 amended by [0019](0019-home-envelope-cards.md) ([ADR 0014](../adr/0014-near-the-limit-from-spending.md)); R16 amended by [0018](0018-recurring-kinds-instalments.md)
- Roadmap: Phase 3, "Notifications: invitation and pace" (#115)
- ADRs: [0011](../adr/0011-local-notifications.md) (local notifications, 30 days scheduled), [0003](../adr/0003-budget-model.md) (statuses), [0010](../adr/0010-status-when-used-in-full.md) (used in full), [0004](../adr/0004-recurring-operations.md) (due dates, posting)
- Specs: [0012](0012-notifications.md) (notifications, amended here), [0011](0011-subscriptions.md) (subscription reminders), [0003](0003-onboarding-quick-start.md) (the "Finish setting up" card on Home), [0004](0004-modern-screens.md) (Home, Settings rows)
- Date: 2026-12-12

## Problem

Notifications are off until people turn them on (spec 0012, Q2), and
nothing in the app says they exist: someone who never opens Settings →
Notifications never learns that Envelo can warn them the day before rent
is taken. Those who do turn them on can get several a day (a payment, a
subscription reminder and an envelope alert), and some would rather have
one summary a week, or only the warnings that call for action.

## Goals

- Tell people, once on Home and then always in Settings, that
  notifications are off, with a button that turns them on.
- When Android blocks the permission, lead them to the phone's settings
  from the same places.
- Let them choose a **pace**: every day (at most one a day), a weekly
  summary on Monday, or only what matters.
- Keep every planning rule in `envelo_core`, pure and tested; the app
  only writes the texts and schedules them (ADR 0011).

## Non-goals

- Choosing the day of the weekly summary: Monday, fixed (Q8).
- A monthly or per-period summary: later, if asked.
- Choosing per envelope or per payment: still the three kinds of spec
  0012, R1.
- Notifications computed when they are sent (background code): ADR 0011
  schedules them in advance; this spec does not reopen it.
- The blocked-permission line and the "Open the phone's settings"
  button on the Notifications page: bug fix #113, before this spec.
- Desktop notifications (#54).

## Behaviour

### The invitation on Home

- **R1.** Home shows an **invitation card** when all of these hold:
  - notifications are off;
  - they were never turned on on this phone (v0.5.0 included), and the
    card was never dismissed (R3);
  - the budget has at least one recurring payment that is not ended, in
    an envelope that is not archived: the first notification would have
    something to say;
  - the "Finish setting up" card (spec 0003, R7) is not shown: one card
    at a time, and adding recurring payments is one of its items.
- **R2.** The card sits where "Finish setting up" sits: under the
  "per day" and "to allocate" tiles, above ENVELOPES. It shows a
  notifications icon, the title **Notifications are off**, a line
  "Envelo can tell you the day before a payment is taken, and when an
  envelope is over. From your phone, never from a server.", and two
  buttons: **Not now** and **Turn on**. It is shown whatever period Home
  shows, like "Finish setting up".
- **R3.** **Not now** hides the card for good on this phone. Settings
  still offers to turn them on (R6).
- **R4.** **Turn on** does what the main switch of the Notifications
  page does (spec 0012, R2): it asks Android for the permission
  (Android 13 and later; earlier versions do not ask).
  - Granted: notifications are on with the defaults (Every day, the day
    before, 9:00, the three kinds), the card goes away for good, and a
    message at the bottom says "Notifications on: the day before each
    payment, at 9:00. Change this in Settings."
  - Refused in Android's dialog: notifications stay off; the card stays,
    its line becomes "Android blocks Envelo’s notifications. Allow them
    in the phone’s settings." and its button becomes **Open the phone’s
    settings** (R5). Envelo does not open the phone's settings on its
    own right after a refusal: the person has just said no.
- **R5.** **Blocked permission.** Since #113, Envelo knows when Android
  blocks its notifications (refused, or removed in the phone's
  settings): the Notifications page shows a line and a button **Open
  the phone’s settings**, which opens Envelo's notification settings in
  Android; back in Envelo with notifications allowed, they are turned
  on. While Envelo knows the permission is blocked, the invitation
  does not ask Android (Android would not show its dialog): its button
  reads **Open the phone’s settings** and does what #113's button does.
  Back with notifications allowed: they are on, the card goes away for
  good, with R4's message. Back without: nothing changes.

### The invitation in Settings

- **R6.** The **Notifications** row of Settings (spec 0012, R1):
  - off: its value is "Off", and a **Turn on** button sits at the end
    of the row; it does what R4 does, or what R5 does when the
    permission is blocked. At 200 % text, the button goes under the
    value, as the Language row's picker does. Tapping the rest of the
    row opens the Notifications page, as before;
  - off and blocked: its value is "Off · blocked by the phone", and
    **Turn on** opens the phone's settings (R5);
  - on: its value is "On · " and the pace: "On · Every day", "On ·
    Weekly summary", "On · Only what matters"; no button.
  This invitation never goes away while notifications are off.

### The pace

- **R7.** The Notifications page, under the main switch and shown when
  it is on, gets a **PACE** section: three choices, one selected, each
  with a line under it:
  - **Every day**: "At most one a day, only on the days with something
    to say." Selected at first, and for those who turned notifications
    on in v0.5.0;
  - **Weekly summary**: "One on Monday: the week’s payments, reminders
    and envelopes to watch.";
  - **Only what matters**: "When an envelope will be over, and before a
    commitment ends. Nothing for ordinary payments."
  Then, as in spec 0012, R1: the three kinds, **When** (the day before ·
  on the day) and **Time**. **When** is hidden for the weekly summary,
  which is always on Monday; **Time** applies to every pace. Changing
  the pace schedules everything again (spec 0012, R4).
- **R8.** The three kinds of spec 0012, R1 keep their switches in every
  pace: the pace says how often, the kinds say about what. A kind
  switched off is left out of every notification, summaries included.

### Every day

- **R9.** At most **one scheduled notification a day**, at the chosen
  time, combining what that day has:
  - the recurring payments taken the next day (the day before) or that
    day (on the day), as spec 0012, R5;
  - the subscription reminders of that day (spec 0011, R9; spec 0012,
    R8).
  Only payments: spec 0012, R5's notification, unchanged. Only one
  reminder: spec 0011's, unchanged. Several reminders and no payment:
  title "2 subscriptions end or renew soon", one line per reminder (its
  spec 0011 title). Payments and reminders: the payments' title; the text is
  the payments' text followed by " · 1 subscription reminder"; expanded, their
  lines then the reminders' titles. A day with nothing sends nothing.
  In v0.5.0 these were separate notifications at the same time.
- **R10.** The envelope alerts of spec 0012, R6 stay apart: they are
  sent at once, when Envelo posts the payments due at start, not at the
  chosen time, so they cannot be planned into the day's notification.
  They are rare (once per envelope, status and period). The alerts of
  one posting are **one notification**: one envelope, spec 0012's text;
  several, title "2 envelopes need a look" and one line per envelope
  (spec 0012's texts). This applies to every pace that sends alerts.

### Weekly summary

- **R11.** One notification on **Monday** at the chosen time, about the
  week from that Monday to Sunday, and nothing else: no daily
  notification, and no envelope alert of R10 (they come when Envelo is
  open, where Home shows the envelope). It contains, as the kinds of R8
  allow:
  - **payments**: the recurring payments due that week, by date, each
    with its effect on its envelope as in spec 0012, R5 ("Subscriptions
    at 88 %", "Internet & phone over by 0.99 €");
  - **reminders**: the subscription reminders dated in that week (30 or
    7 days before a commitment end), with spec 0011's titles;
  - **envelopes**: the envelopes near the limit or overspent in the
    period that contains the Monday, as of that Monday: what was spent
    when Envelo scheduled it, plus the recurring payments due up to the
    Monday. Archived envelopes are left out.
- **R12.** Its text:
  - title, with payments: "This week: 3 payments, 61.01 €"; without:
    "This week in Envelo";
  - collapsed text: the payments, "Phone plan 19.99 € · Gym 29.90 € ·
    …"; without payments, the other lines joined with " · ";
  - expanded: one line per payment, "Tue 8 · Phone plan 19.99 € ·
    Internet & phone", with spec 0012, R5's ending when it leaves its envelope
    near the limit or over; then one line per reminder; then one line
    per envelope, "Groceries is near the limit: 41.60 € left" or
    "Outings is over by 22.50 €" (spec 0012's texts). Android cuts the
    lines it cannot show; the title already gives the count and total.
  - A week with no payment, no reminder and no envelope to watch sends
    nothing.
- **R13.** Envelo schedules the summaries of the Mondays of the next
  30 days (ADR 0011): four or five. A week may end after the 30 days:
  its payments and reminders are counted to its Sunday all the same. The
  **envelopes** part is only in the **first** summary after scheduling;
  later ones would show spending that is weeks old. Each time Envelo
  starts or the budget changes, all are scheduled again (spec 0012,
  R4), so the next Monday's summary is usually as fresh as the last
  time Envelo was open. A Monday whose time has passed today is
  skipped.
- **R14.** Tapping the summary opens Home.

### Only what matters

- **R15.** Only what calls for action, still at most one scheduled
  notification a day (R9's combining):
  - **a payment that will leave its envelope overspent**, the day before
    (or on the day), at the chosen time: "Tomorrow, Internet & phone
    goes over by 0.99 €", text the payments of that day in that
    envelope, "Phone plan 19.99 €". Several envelopes the same day: "Tomorrow, 2
    envelopes go over", one line per payment as in spec 0012, R5, with its "over
    by" ending. Payments that leave their envelope on track or near the
    limit send nothing;
  - **subscription reminders**, 30 and 7 days before, as R9;
  - **envelope alerts** of R10 for **overspent** envelopes only; near
    the limit sends nothing.
  Near the limit is not "what matters": from 80 % used is a normal end
  of period (ADR 0003, ADR 0010); over means money must be moved.
- **R16.** Tapping: a notification about one envelope opens its screen;
  about several, the Envelopes screen; reminders, the Subscriptions view
  of Recurring (spec 0012, R10).

### On the phone

- **R17.** A fourth Android channel, **Weekly summary**, for R11's
  notification. A notification combining payments and reminders (R9)
  goes in the Upcoming payments channel; reminders alone, in
  Subscriptions; R15's payments in Upcoming payments. Private
  visibility, language and amounts as spec 0012, R9, R11, R12.

### Examples

The budget of these examples: period from the 1st; Subscriptions 45.00 €
allocated, Internet & phone 25.00 €, Sport 30.00 €, Groceries 320.00 €.
Recurring payments: Netflix 13.49 € on the 5th and Spotify 11.12 € on
the 10th (Subscriptions; Spotify renews every year on 10 January),
Phone plan 19.99 € on the 8th (Internet & phone; committed until
12 June 2027), Gym 29.90 € on the 10th (Sport). On Saturday 5 December
2026 at 18:00 Envelo is opened: Netflix is posted; Subscriptions has
28.49 € spent (15.00 € before Netflix), Internet & phone 6.00 €, Sport
nothing, Groceries 278.40 €. Time 9:00.

**Invitation.** Alex finished the quick start and dismissed "Finish
setting up"; the budget has the five recurring payments above;
notifications are off. Home shows the card. Alex taps Turn on, allows in
Android's dialog: the card goes, the message says "Notifications on: the
day before each payment, at 9:00. Change this in Settings." The
Settings row reads "On · Every day". Had Alex refused, the card would
read "Android blocks Envelo’s notifications…" and its button "Open the
phone’s settings".

**Every day**, the day before:
- Monday 7 December: "Phone plan tomorrow: 19.99 €", "From Internet &
  phone · 0.00 € left after it, Internet & phone over by 0.99 €"
  (6.00 + 19.99 = 25.99 € of 25.00 €).
- Wednesday 9 December: "2 payments tomorrow: 41.02 €", "Gym 29.90 € ·
  Spotify 11.12 €"; expanded "Gym 29.90 € · Sport, Sport at 99 %"
  (29.90 of 30.00 €, 0.10 € left), "Spotify 11.12 € · Subscriptions,
  Subscriptions at 88 %" (28.49 + 11.12 = 39.61 € of 45.00 €).
- Friday 11 December: "Spotify renews on January 10" (30 days before),
  alone.
- With **On the day** instead, Thursday 10 December has the two
  payments; had Spotify's reminder fallen on the 10th, it would be in
  the same notification: text "Gym 29.90 € · Spotify 11.12 € · 1
  subscription reminder", and the reminder's line at the end once
  expanded.
- Spring 2027, the day before: the phone plan's reminders, 13 May and
  5 June 2027, come alone; with On the day, 5 June has Netflix and the
  phone plan reminder in one notification.

**Weekly summary.** Monday 7 December 2026 at 9:00:
- title "This week: 3 payments, 61.01 €" (19.99 + 29.90 + 11.12);
- text "Phone plan 19.99 € · Gym 29.90 € · Spotify 11.12 €";
- expanded:
  - "Tue 8 · Phone plan 19.99 € · Internet & phone, Internet & phone
    over by 0.99 €"
  - "Thu 10 · Gym 29.90 € · Sport, Sport at 99 %"
  - "Thu 10 · Spotify 11.12 € · Subscriptions, Subscriptions at 88 %"
  - "Spotify renews on January 10" (reminder dated Friday 11 December)
  - "Groceries is near the limit: 41.60 € left" (278.40 of 320.00 €,
    87 %)
- Mondays 14 and 21 December: no payment and no reminder in their
  weeks, and no envelopes part after the first summary (R13): nothing
  is sent.
- Monday 28 December: "This week in Envelo", "Spotify renews on
  January 10" (the reminder 7 days before, dated 3 January).
- Monday 4 January is past the 30 days (5 December to 3 January): it is
  scheduled when Envelo is next opened.

**Only what matters**, the day before:
- Monday 7 December: "Tomorrow, Internet & phone goes over by 0.99 €",
  "Phone plan 19.99 €".
- Wednesday 9 December: nothing (Sport at 99 % and Subscriptions at
  88 % are near the limit, not over).
- Friday 11 December: "Spotify renews on January 10".
- If Envelo is opened on 8 December, the phone plan is posted at start
  and leaves Internet & phone over: "Internet & phone is over by 0.99 €"
  is sent at once (R10), as in spec 0012.

**Alerts grouped.** Every day; add to the budget a newspaper, 9.90 € on
the 8th in Subscriptions. Envelo is opened on 8 December and posts the
phone plan and the newspaper at start: Internet & phone goes over by
0.99 €, Subscriptions reaches 85 % (28.49 + 9.90 = 38.39 € of 45.00 €).
One notification: "2 envelopes need a look", lines "Internet & phone is
over by 0.99 €", "Subscriptions is near the limit: 6.61 € left".

## Data

| Data | Stored | Synced | In the backup |
| --- | --- | --- | --- |
| Pace (every day, weekly summary, only what matters) | device preferences, "every day" when absent | no | no |
| Invitation dismissed | device preferences | no | no |
| Notifications turned on once on this phone | device preferences: the saved main switch of spec 0012 (written the first time they are turned on, v0.5.0 included) | no | no |
| Permission blocked | known as #113 does | no | no |
| What each notification says (payments of the day or week, effects, envelopes to watch) | no, computed when scheduling | no | no |

No schema change. The planner of spec 0012 takes the pace and returns at
most one scheduled notification a day (R9, R15), or the Monday
summaries (R11), with their parts as data; R10's grouping is in the
alerts it returns.

## Screens and text

- **Home**: the invitation card (R1 to R5).
- **Settings**: the Notifications row's value and Turn on button (R6).
- **Notifications** page: the PACE section; When hidden for the weekly
  summary (R7).
- The notifications themselves (R9 to R15).

| Key | English | French |
| --- | --- | --- |
| `notificationsInviteTitle` | Notifications are off | Les notifications sont désactivées |
| `notificationsInviteText` | Envelo can tell you the day before a payment is taken, and when an envelope is over. From your phone, never from a server. | Envelo peut vous prévenir la veille d’un prélèvement, et quand une enveloppe est dépassée. Depuis votre téléphone, jamais depuis un serveur. |
| `notificationsInviteBlocked` | Android blocks Envelo’s notifications. Allow them in the phone’s settings. | Android bloque les notifications d’Envelo. Autorisez-les dans les réglages du téléphone. |
| `notificationsNotNow` | Not now | Pas maintenant |
| `notificationsTurnOn` | Turn on | Activer |
| `notificationsTurnedOn` | Notifications on: the day before each payment, at {time}. Change this in Settings. | Notifications activées : la veille de chaque prélèvement, à {time}. Modifiable dans les réglages. |
| `settingsNotificationsOnPace` | On · {pace} | Activées · {pace} |
| `settingsNotificationsBlocked` | Off · blocked by the phone | Désactivées · bloquées par le téléphone |
| `notificationsPaceEyebrow` | Pace | Rythme |
| `notificationsPaceDaily` | Every day | Chaque jour |
| `notificationsPaceDailyHint` | At most one a day, only on the days with something to say. | Au plus une par jour, seulement les jours où il y a quelque chose à dire. |
| `notificationsPaceWeekly` | Weekly summary | Résumé de la semaine |
| `notificationsPaceWeeklyHint` | One on Monday: the week’s payments, reminders and envelopes to watch. | Une le lundi : les prélèvements de la semaine, les rappels et les enveloppes à surveiller. |
| `notificationsPaceEssential` | Only what matters | L’essentiel seulement |
| `notificationsPaceEssentialHint` | When an envelope will be over, and before a commitment ends. Nothing for ordinary payments. | Quand une enveloppe va être dépassée, et avant la fin d’un engagement. Rien pour les prélèvements ordinaires. |
| `notifyRemindersCount` | {count, plural, =1{1 subscription reminder} other{{count} subscription reminders}} | {count, plural, =1{1 rappel d’abonnement} other{{count} rappels d’abonnement}} |
| `notifyRemindersMany` | {count} subscriptions end or renew soon | {count} abonnements se terminent ou se renouvellent bientôt |
| `notifyEnvelopesMany` | {count} envelopes need a look | {count} enveloppes à surveiller |
| `notifyWeekPayments` | This week: {count, plural, =1{1 payment} other{{count} payments}}, {amount} | Cette semaine : {count, plural, =1{1 prélèvement} other{{count} prélèvements}}, {amount} |
| `notifyWeekTitle` | This week in Envelo | Cette semaine dans Envelo |
| `notifyWeekLine` | {day} · {line} | {day} · {line} |
| `notifyOverTomorrow` | Tomorrow, {envelope} goes over by {amount} | Demain, {envelope} sera dépassée de {amount} |
| `notifyOverToday` | Today, {envelope} goes over by {amount} | Aujourd’hui, {envelope} sera dépassée de {amount} |
| `notifyOverManyTomorrow` | Tomorrow, {count} envelopes go over | Demain, {count} enveloppes seront dépassées |
| `notifyOverManyToday` | Today, {count} envelopes go over | Aujourd’hui, {count} enveloppes seront dépassées |

- "Open the phone’s settings" is #113's string, reused (R4, R5).
- The Weekly summary channel (R17) is named with
  `notificationsPaceWeekly`.
- In `notifyWeekLine`, `{day}` is the short weekday and the day of the
  month in the app's language ("Tue 8", "mar. 8"); `{line}` is spec
  0012's `notifyPaymentLine`, with `notifyEnvelopeAt` or
  `notifyEnvelopeOverBy` after ", " as in spec 0012, R5.
- `notifyRemindersCount` follows the payments' text after " · " (R9).

## Edge cases

- **Upgrade from v0.5.0, notifications on**: pace Every day; the card
  never shows; reminders that fell on a day with payments now come in
  the same notification (R9).
- **Upgrade, notifications never turned on**: the card shows once R1
  holds.
- **Turned on, then off**: the card does not come back; the Settings
  row still offers Turn on (R6).
- **Quick start just done**: "Finish setting up" shows first; the
  invitation comes after it is done or dismissed, if R1 holds.
- **No recurring payment**, or only ended ones or ones in archived
  envelopes: no card; Settings still offers.
- **Android 12 and earlier**: no dialog; Turn on turns them on at once.
  Notifications switched off for Envelo in Android's settings count as
  blocked (#113).
- **The person comes back from the phone's settings without allowing**:
  nothing changes; the card and the row still offer.
- **Several devices**: pace and invitation belong to each phone (spec
  0012, R3).
- **Restore a backup**: pace and invitation stay as they were on this
  phone.
- **Weekly, the app not opened for weeks**: summaries come for the
  Mondays of the 30 days scheduled, without the envelopes part after
  the first (R13); then nothing until Envelo is opened (ADR 0011).
- **Weekly, a week across two periods** (period from the 25th, week of
  Monday 22): each payment's effect is in its own period, as spec 0012,
  R5; the envelopes part is about the period of the Monday.
- **Weekly, Monday today and the time passed**: that summary is
  skipped; the next is the following Monday.
- **Every day, all three kinds off**: nothing scheduled, as in v0.5.0.
- **Only what matters, a payment that leaves its envelope used exactly
  in full**: on track (ADR 0010), nothing.
- **Pace changed, time changed, language changed**: scheduled again
  (spec 0012, R4, R11).
- **Daylight saving time, travel**: as ADR 0011.
- **Large text**: the card's buttons wrap under the text; the PACE
  choices' lines wrap; the page and the card pass at 200 % (spec 0002,
  R22).

## Acceptance criteria

- [ ] **AC1.** Home shows the card exactly when R1 holds; Not now hides
  it for good; it is not shown with "Finish setting up".
- [ ] **AC2.** Turn on asks the permission; granted, notifications are
  on with the defaults, the card goes and R4's message shows; refused,
  the card shows the blocked line and "Open the phone’s settings".
- [ ] **AC3.** With the permission blocked (#113), the card's and the
  row's buttons open Envelo's notification settings in Android; back
  with it allowed, notifications are on and the card is gone (R5).
- [ ] **AC4.** The Settings row reads "Off" with Turn on, "Off · blocked
  by the phone", or "On · <pace>" (R6).
- [ ] **AC5.** The page shows PACE with Every day selected at first;
  When is hidden for Weekly summary; changing the pace reschedules
  (R7).
- [ ] **AC6.** `envelo_core`, Every day, the examples' budget: one
  notification on 7, 9 and 11 December with the titles and lines
  written there; never two scheduled the same day; payments and a
  reminder of the same day in one (R9).
- [ ] **AC7.** `envelo_core`, Weekly summary: one notification on
  Monday 7 December with the title, lines and envelopes written there;
  14 December sends nothing; 21 and 28 December have no envelopes part;
  no daily notification (R11 to R13).
- [ ] **AC8.** `envelo_core`, Only what matters: 7 and 11 December as
  written; nothing on 9 December; R6 alerts for overspent only (R15).
- [ ] **AC9.** The alerts of one posting are one notification (R10).
- [ ] **AC10.** A Weekly summary channel; tapping opens the screens of
  R14 and R16.
- [ ] **AC11.** No network call; nothing asked at first launch; the
  invitation asks only when tapped.
- [ ] **AC12.** Every string in English and French; the card and the
  page pass at 200 % text size; the user guide, in English and French,
  explains the invitation and the three paces; screenshots as the
  implementation notes list.

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, where and when the invitation shows: on Home, in the slot of
  "Finish setting up" and never with it, when notifications are off,
  were never turned on on this phone, and the budget has a recurring
  payment that is not ended (R1, R2).
- Q2, dismissing it: Not now hides it for good on this phone; Settings
  keeps offering while notifications are off (R3, R6).
- Q3, a refusal or a blocked permission: no automatic jump to the
  phone's settings after a refusal; the card then shows the blocked
  line and its button opens the phone's settings, as #113's does
  (R4, R5).
- Q4, Every day: one scheduled notification a day combining the
  payments and the reminders of that day; envelope alerts stay apart,
  sent at once, but those of one posting are grouped (R9, R10).
- Q5, the weekly summary: Monday, the week to Sunday, payments with
  their effect, reminders dated in the week, envelopes near the limit or
  over in the Monday's period; no other notification in this pace;
  nothing sent for an empty week; opens Home (R11, R12, R14).
- Q6, freshness of the weekly summary: the envelopes part only in the
  first summary after scheduling (R13).
- Q7, Only what matters: payments that will leave an envelope
  overspent, reminders, overspent alerts; near the limit does not count
  (R15).
- Q8, the default and the options: Every day by default, v0.5.0 users
  included; When hidden for the weekly summary; Monday not configurable;
  Time applies to every pace (R7).
- Q9, horizon: the Mondays of the 30 days of ADR 0011; a week may run
  past them; no ADR change (R13).
- Q10, the Settings row: "Off" with a Turn on button, "Off · blocked by
  the phone", "On · <pace>" (R6).
- Q11, channels: a fourth one for the weekly summary; combined daily
  notifications in the channel of their payments (R17).
- Q12, screenshots: `notifications` shows PACE; a new
  `home-notifications` shows the card; `home` stays without it
  (implementation notes).

## Implementation notes

- **Screenshots.** `notifications`: turned on, Every day selected,
  the three kinds, the day before, 9:00. New `home-notifications`: Home
  with the invitation card (the demo budget has notifications off and
  recurring payments). `home` is rendered with the invitation dismissed,
  so that the READMEs' image does not change. `settings` changes: its
  Notifications row shows Turn on. Add the new one to
  `docs/screenshots/README.md`.
- Needs #113 merged first (the blocked state and the "Open the phone's
  settings" action are reused).
- `envelo_core`: the pace in the notification settings; the planner
  combines per day, plans Monday summaries with their parts, filters for
  Only what matters, and groups the alerts of one posting. Pure, the
  examples above as tests.
- `app/`: the pace preference, the invitation card and its
  preference, the Settings row, the PACE section, the texts and the
  fourth channel, the guide (EN, FR), the screenshots.
- One PR for core, one for the app; the app PR sets this spec
  `Implemented`.
