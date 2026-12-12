# 0012. Notifications: upcoming payments, envelopes, subscriptions

- Status: Implemented; R5 and R6 amended by [0019](0019-home-envelope-cards.md) ([ADR 0014](../adr/0014-near-the-limit-from-spending.md)); R10 amended by [0018](0018-recurring-kinds-instalments.md)
- Roadmap: Phase 3, "Notifications: upcoming payment, envelope at 80 %" (#57)
- ADRs: [0011](../adr/0011-local-notifications.md) (local notifications), [0003](../adr/0003-budget-model.md) (statuses), [0010](../adr/0010-status-when-used-in-full.md) (used in full), [0004](../adr/0004-recurring-operations.md) (due dates, posting)
- Specs: [0011](0011-subscriptions.md) (subscription reminders), [0004](0004-modern-screens.md) (settings rows)
- Date: 2026-12-12

## Problem

Envelo knows that rent leaves tomorrow, that the subscriptions envelope
will be nearly empty after it, and that the phone plan renews in a
month. But people only learn it if they open the app at the right
moment, and the moment that matters is often when they do not.

## Goals

- Tell the person, the day before, which recurring payments will be
  taken, and what it leaves in their envelopes.
- Tell them when an envelope reaches the limit or goes over, when they
  did not do it themselves on the screen.
- Remind them before a subscription's commitment ends or renews (spec
  0011, R9).
- Everything on the phone, off until they turn it on, no network
  ([ADR 0011](../adr/0011-local-notifications.md)).

## Non-goals

- A daily summary, a weekly report: later, if asked.
- Notifications for income received: Envelo does not see the bank.
- Choosing per envelope or per payment: the three kinds are switched as
  a whole; Android's own channel settings refine them.
- Sounds or vibrations of our own: Android's defaults per channel.

## Behaviour

### Settings

- **R1.** Settings gets a **Notifications** row in its APP group (next to
  Appearance and Language), with "Off" or "On" as its value. It opens the
  Notifications page:
  - **Notifications**, a main switch, off at first;
  - under it, shown when on: **Upcoming payments**, **Envelopes near
    the limit**, **Subscriptions**, three switches, all on;
  - **When**: for upcoming payments, a capsule **The day before** ·
    **On the day**, the day before selected;
  - **Time**: a row with the time, 9:00 at first, opening the time
    picker. Every notification is sent at that time, except R6's.
- **R2.** Turning the main switch on asks Android for the permission
  (Android 13 and later). Refused: the switch goes back off and a line
  says "Notifications are blocked for Envelo. Allow them in your
  phone’s settings, then try again." Nothing is asked at first launch.
- **R3.** These settings belong to the phone: not synced, not in the
  backup. A restored backup keeps this phone's settings.

### Scheduling

- **R4.** When notifications are on, each time Envelo starts, comes back
  to the foreground, or the budget changes (a transaction, a recurring
  payment, an allocation, a setting of R1), Envelo cancels the
  notifications it scheduled and schedules those of the **next 30 days**
  again (ADR 0011). Turning the main switch off cancels them all.

### Upcoming payments

- **R5.** For each day with recurring payments due (ADR 0004), one
  notification, the day before (or on the day) at the chosen time:
  - one payment: title "Netflix tomorrow: 13.49 €" ("Netflix today:
    13.49 €" on the day), text "From Subscriptions · 4.53 € left after
    it";
  - several: title "3 payments tomorrow: 862.48 €", text one line each,
    "Rent 850.00 € · Netflix 13.49 € · …"; expanded, one line per
    payment with its envelope;
  - when a payment leaves its envelope near the limit or overspent
    (ADR 0003, ADR 0010), its line ends with "Subscriptions at 90 %" or
    "Subscriptions over by 12.40 €".
  The amount left is what is available in the envelope after the
  payment, computed as on the envelope's screen, at the time of
  scheduling. Ended payments and payments of archived envelopes are
  left out.

### Envelopes near the limit

- **R6.** When a change the person did not make in the add-expense
  screen (a recurring payment posted at start, ADR 0004; later, a change
  from another device) makes an envelope **near the limit** or
  **overspent** for the current period, Envelo sends at once:
  "Groceries is near the limit: 41.60 € left" or "Outings is over by
  22.50 €". Once per envelope, status and period: an envelope going
  back and forth is notified once. A change made in add expense sends
  nothing: its effect line already says it (spec 0004).
- **R7.** Misc is notified like the other envelopes; archived envelopes
  are not.

### Subscriptions

- **R8.** The reminders of spec 0011, R9: 30 and 7 days before the
  current commitment end, at the chosen time.

### On the phone

- **R9.** Three Android channels, named as the switches of R1, so that
  the person can tune each one in Android's settings. The notifications
  are marked **private**: on a locked phone that hides sensitive
  content, only "Envelo" shows, not the amounts.
- **R10.** Tapping a notification opens Envelo on: the Recurring screen
  (upcoming payments), the envelope's screen (envelopes), the
  Subscriptions view of Recurring (subscriptions).
- **R11.** The texts are in the app's language; changing the language
  schedules them again (R4).
- **R12.** Amounts are formatted as everywhere in the app (currency,
  separators).

### Examples

**The day before.** Settings: on, the day before, 9:00. On 4 December
2026 at 9:00, with Netflix (13.49 €, on the 5th, Subscriptions) and
Spotify (11.12 €, on the 5th, Subscriptions), Subscriptions having
45.00 € allocated and 15.00 € already spent:
- title "2 payments tomorrow: 24.61 €";
- text "Netflix 13.49 € · Spotify 11.12 €";
- expanded: "Netflix 13.49 € · Subscriptions", "Spotify 11.12 € ·
  Subscriptions, Subscriptions at 88 %": after both, 15.00 + 13.49 +
  11.12 = 39.61 € of 45.00 €, 88 % (the share used, rounded down), near
  the limit. Netflix alone leaves it at 63 %, on track: no ending.

**At start.** On 1 December, Alex opens Envelo; rent (850 €) is posted
in Rent (allocated 850 €): Rent is used in full, on track (ADR 0010),
nothing is sent. The phone plan (19.99 €) is posted in Internet &
phone, which had 25.00 € and 6.00 € spent: 25.99 € > 25.00 €,
overspent: "Internet & phone is over by 0.99 €", once.

**Reminder.** Phone plan committed until 12 June 2027: notifications on
13 May and 5 June 2027 at 9:00 (spec 0011).

## Data

| Data | Stored | Synced | In the backup |
| --- | --- | --- | --- |
| Main switch, three kinds, day before / on the day, time | device preferences | no | no |
| Envelopes already notified (envelope, status, period) | device preferences, pruned to the current period | no | no |
| Scheduled notifications | Android, through the plugin (ADR 0011) | no | no |
| What a notification says (amounts left, percentages) | no, computed when scheduling | no | no |

No schema change. In `envelo_core`, a pure function returns the
notifications of a date range from the budget, the settings and today
(due dates, effects, commitment ends), tested without Flutter; `app/`
turns them into scheduled notifications.

## Screens and text

- **Settings**: the Notifications row.
- **Notifications** page (R1, R2).
- The notifications themselves (R5, R6, R8).

| Key | English | French |
| --- | --- | --- |
| `settingsNotifications` | Notifications | Notifications |
| `settingsOn` | On | Activées |
| `settingsOff` | Off | Désactivées |
| `notificationsTitle` | Notifications | Notifications |
| `notificationsMain` | Notifications | Notifications |
| `notificationsMainHint` | Sent by Envelo from your phone, never from a server. | Envoyées par Envelo depuis votre téléphone, jamais depuis un serveur. |
| `notificationsUpcoming` | Upcoming payments | Prélèvements à venir |
| `notificationsEnvelopes` | Envelopes near the limit | Enveloppes bientôt à sec |
| `notificationsSubscriptions` | Subscriptions | Abonnements |
| `notificationsWhenEyebrow` | When | Quand |
| `notificationsDayBefore` | The day before | La veille |
| `notificationsOnTheDay` | On the day | Le jour même |
| `notificationsTime` | Time | Heure |
| `notificationsBlocked` | Notifications are blocked for Envelo. Allow them in your phone’s settings, then try again. | Les notifications sont bloquées pour Envelo. Autorisez-les dans les réglages du téléphone, puis réessayez. |
| `notifyOneTomorrow` | {name} tomorrow: {amount} | {name} demain : {amount} |
| `notifyOneToday` | {name} today: {amount} | {name} aujourd’hui : {amount} |
| `notifyManyTomorrow` | {count} payments tomorrow: {amount} | {count} prélèvements demain : {amount} |
| `notifyManyToday` | {count} payments today: {amount} | {count} prélèvements aujourd’hui : {amount} |
| `notifyFromEnvelope` | From {envelope} · {left} left after it | Depuis {envelope} · {left} restants après |
| `notifyPaymentLine` | {name} {amount} · {envelope} | {name} {amount} · {envelope} |
| `notifyEnvelopeAt` | {envelope} at {percent} % | {envelope} à {percent} % |
| `notifyEnvelopeOverBy` | {envelope} over by {amount} | {envelope} dépassée de {amount} |
| `notifyNearLimit` | {envelope} is near the limit: {left} left | {envelope} est bientôt à sec : {left} restants |
| `notifyOverspent` | {envelope} is over by {amount} | {envelope} est dépassée de {amount} |

`notifyPaymentLine` with `notifyEnvelopeAt` or `notifyEnvelopeOverBy`
appended after ", ". The subscription reminders use spec 0011's strings.

## Edge cases

- **The app is not opened for weeks**: what was scheduled for the next
  30 days still comes; after that, nothing until the next start (ADR
  0011). The page says nothing about it; the user guide does.
- **A payment changed or deleted** after scheduling: R4 schedules again
  on the change.
- **Daylight saving time, travel**: scheduled again at the next start;
  a notification may be an hour off until then (ADR 0011).
- **Permission removed** in Android's settings while on: nothing shows;
  at the next start Envelo sees it, turns the main switch off and shows
  R2's line on the page.
- **Several payments the same day in several envelopes**: one
  notification (R5).
- **A posting that leaves an envelope exactly used in full**: on track
  (ADR 0010), nothing sent.
- **Past periods**: R6 is only about the current period.
- **Restore a backup**: notifications are scheduled again from the
  restored budget (R4).

## Acceptance criteria

- [ ] **AC1.** Settings has the Notifications row; the page shows the
  switches, When and Time as R1 says; all off at first.
- [ ] **AC2.** Turning on asks the permission; refused, the switch goes
  back off with the message (R2).
- [ ] **AC3.** `envelo_core` gives, for the first example, one
  notification on 4 December at 9:00 with the title, lines and "at 88 %"
  written there.
- [ ] **AC4.** "On the day" moves it to 5 December; a different time
  moves the hour.
- [ ] **AC5.** A recurring payment posted at start that makes an
  envelope overspent sends one notification, once per period (R6); a
  manual expense sends none.
- [ ] **AC6.** Subscription reminders 30 and 7 days before (R8).
- [ ] **AC7.** Turning off cancels everything; a change of budget
  reschedules (R4).
- [ ] **AC8.** Three channels, private visibility, tapping opens the
  screens of R10.
- [ ] **AC9.** No network call; no permission asked at first launch.
- [ ] **AC10.** Every string in English and French; the page passes at
  200 % text size; the user guide, in English and French, explains the
  page and the 30-day limit; screenshot of the page.

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, dependency: `flutter_local_notifications` and `timezone`, see
  [ADR 0011](../adr/0011-local-notifications.md).
- Q2, default: off until turned on in Settings; the permission asked
  then (R1, R2).
- Q3, upcoming payments: the day before at 9:00 by default, one
  notification per day, with the effect on the envelope (R5).
- Q4, envelope at 80 %: only for changes the person did not make in add
  expense, once per envelope, status and period (R6).
- Q5, lock screen: private notifications (R9).
- Q6, horizon: 30 days scheduled, refreshed at each start and change
  (R4).

## Implementation notes

- `envelo_core`: the notifications of a range (pure, dates passed in).
- `app/`: the dependency and Gradle desugaring, the manifest, the
  Notifications page, the scheduler service (Riverpod), R6 after
  posting, strings, guide, screenshot. Subscription reminders need spec
  0011's fields: implement after its PRs.
- One PR for core, one for the app.
