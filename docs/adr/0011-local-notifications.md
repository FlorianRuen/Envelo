# 0011. Local notifications with flutter_local_notifications

- Status: Accepted
- Date: 2026-12-12

## Context

People want to be told before a recurring payment is taken, when an
envelope reaches 80 %, and before a subscription's commitment ends or
renews ([spec 0012](../specs/0012-notifications.md),
[spec 0011](../specs/0011-subscriptions.md)). Envelo has no server, no
account and no network call but the release check
([ADR 0006](0006-distribution-and-updates.md)); it must not need Google
Play Services. Most of these notifications must arrive when the app is
closed, so they are scheduled on the phone in advance.

Flutter has no notification API of its own: showing and scheduling
notifications needs a plugin, which is a new dependency.

## Options

1. **`flutter_local_notifications`** (BSD-3-Clause, Flutter Favorite,
   released monthly; 23.x in November 2026). Shows and schedules
   notifications with Android's `NotificationManager` and
   `AlarmManager`, AndroidX only, no Play Services, no network. Needs
   `timezone` (BSD-2-Clause) for scheduled dates and Java core library
   desugaring in Gradle. Also covers Linux, Windows and macOS for the
   desktop builds (#54).
2. **`workmanager`** plus a plugin to show the notification: a periodic
   background Dart task that checks and notifies. Two dependencies,
   runs Dart in the background, timing decided by Android (hours late),
   more battery.
3. **A Kotlin platform channel written in Envelo**: no dependency, but
   our own Android code for channels, permissions, alarms, reboot
   handling and the desktop later; more to maintain than the plugin.
4. **No notifications**: in-app reminders only. Misses the point: the
   app is closed when a payment is taken.

## Decision

- **Option 1**: `flutter_local_notifications` and `timezone`, in `app/`
  only. Recommended by the agent, accepted in advance by the maintainer,
  to review after testing (2026-12-12).
- **Scheduled, not computed in the background.** Each time the app
  starts, comes to the foreground, or the budget changes, Envelo cancels
  what it scheduled and schedules again the notifications of the next
  30 days, computed by `envelo_core` from the budget (due dates,
  commitment ends). No background Dart code runs.
- **Inexact alarms** (`inexactAllowWhileIdle`): a notification may come
  some minutes late; no `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM`
  permission is asked.
- **Permissions**: `POST_NOTIFICATIONS` (Android 13+), asked when the
  person turns notifications on, never at first launch;
  `RECEIVE_BOOT_COMPLETED`, so that the plugin restores the schedule
  after a restart.
- **Times** are computed from the local date and the chosen hour with
  `DateTime` and converted to UTC for the plugin; the `timezone`
  database is not used to guess the zone, and no time zone plugin is
  added. A change of time zone or of daylight saving time is caught at
  the next start, when everything is scheduled again.
- **No network, no data leaves the phone.** The notification text is
  built on the phone; nothing is sent to Google or anyone else.
  `timezone` depends on `http` for its own update scripts, not at run
  time; Envelo calls none of it.
- **Off by default.** Nothing is scheduled until the person turns
  notifications on in Settings.

## Consequences

- Two new dependencies and Gradle desugaring
  (`com.android.tools:desugar_jdk_libs`, downloaded at build time like
  the rest of Gradle's dependencies).
- The manifest gains the two permissions and the plugin's receivers.
- Notifications can be a few minutes late, and are only as fresh as the
  last time the app ran: a payment added on another device (phase 2) is
  notified once this device has opened Envelo.
- The desktop builds (#54) can reuse the plugin.
- Renovate keeps both up to date like the other dependencies.
