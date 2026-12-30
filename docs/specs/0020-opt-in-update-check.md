# 0020. Update check: opt-in, off by default

- Status: Implemented
- Roadmap: Distribution, "Update check: opt-in, off by default" (#159)
- ADRs: [0016](../adr/0016-update-check-with-consent.md) (consent before
  any check), [0015](../adr/0015-izzyondroid-and-f-droid.md) (option A),
  [0006](../adr/0006-distribution-and-updates.md) (the updater)
- Specs: [0006](0006-intro-slides.md) (slide 4, amended here),
  [0007](0007-release-notes-changelog.md) (What's new, unchanged),
  [0014](0014-settings-data-support-about.md) (Reset everything),
  [0015](0015-notifications-invitation-and-pace.md) (the invitation card on
  Home, one card at a time)
- Date: 2026-12-17

## Problem

Today the GitHub build of Envelo asks GitHub for a new version once a day
from the first launch, without asking the person. IzzyOnDroid and F-Droid
list the same APK only if that check is off until the person turns it on,
and if the person is told where the new versions come from. Someone who
turns it on should still get what they have today: a new version offered,
then installed in two taps.

## Goals

- No network call before the person says yes (ADR 0016).
- The question asked once, early, in plain words, with "Not now" as easy
  as "Turn on".
- The answer changed at any time in Settings → Updates.
- People already on v0.7.0 or earlier keep what they have: automatic
  checks on.

## Non-goals

- Changing how an update is downloaded, checked and installed, or What's
  new (ADR 0006 steps 2 to 4, spec 0007).
- A different pace (weekly, on Wi-Fi only): "once a day" stays.
- The F-Droid recipe and the reproducible build (#160, #161).
- Builds for other platforms.

## Behaviour

### Default and consent

- **R1. Off by default.** On a new install, automatic checks are off.
  Envelo makes no network call until the person turns them on (R3) or
  taps **Check** in Settings (R6).
- **R2. On.** While automatic checks are on, Envelo looks for a new
  version at most once a day when the app starts, and offers it as today
  (a message at the bottom with **Update**, and the Updates row in
  Settings).

### The question on a new install

- **R3. Where**. Slide 4 of the intro, "Free and up to date"
  (spec 0006, R3), asks the question. Its text says what turning it on
  does (R9). Instead of **Continue**, it has two buttons of the same size:
  **Not now** and **Turn on**. Both open Welcome, as Continue did.
  - **Turn on**: automatic checks are on. The first check happens at the
    next launch of the app, not during setup.
  - **Not now**: they stay off.
  Either way the question is not asked again on this phone; Settings keeps
  the choice (R6).
- **R4. Not in other builds.** In a build without the updater (a
  development build, or a store build without it), slide 4 shows its new
  text (R9) without the question, and keeps **Continue**.
- **R5. Who**. The question is asked whatever app installed
  Envelo (a browser, Obtainium, an F-Droid client). Its text says that
  the versions come from GitHub, so someone who installed from a store can
  say Not now.

### Settings

- **R6. The Updates row** in Settings (today: a status and a **Check**
  button) gains a switch **Check automatically**, with the line "Once a
  day, on GitHub" under it.
  - Turning it on: automatic checks are on; a check runs at once, as
    **Check** does, so the row shows the result.
  - Turning it off: no more automatic checks. A download in progress
    finishes.
  - **Check** stays while automatic checks are off: one tap is one
    check, nothing more. Before any check, the row says "Look for a new
    version on GitHub" (today's text).

### People updating from an earlier version

- **R7.** On a phone that already checked for updates before this
  version (an update from v0.7.0 or earlier, which checked without
  asking), automatic checks stay **on**, as if the person had said yes.
  Nothing is asked and no message is shown: the switch in Settings shows
  "on" and turns them off. These phones never see slide 4 again (spec
  0006, R1).

### Reset and text

- **R8. Reset everything** (spec 0014) erases the answer with the other
  settings: after a reset, the intro (and so the question) comes back as on
  a new install.
- **R9. The words.** Slide 4's text no longer says as a fact that Envelo
  tells you about new versions: it says it can, if you want. The question
  says, in this order: Envelo can look for a new version once a day on
  GitHub; new versions come from GitHub Releases, not from the store the
  app may come from; nothing else is sent. The exact strings are below.

### Examples

- **New install, 18 December.** Marie installs Envelo 0.8.0 from GitHub
  Releases, goes through the slides and taps **Turn on** on slide 4, then
  sets up her budget. No call to GitHub that day. On 19 December she opens
  Envelo: it checks, finds nothing newer, and says nothing. On 3 January,
  0.9.0 is out; that day's first launch shows "Envelo 0.9.0 is
  available." with **Update**.
- **New install from an F-Droid client.** Paul taps **Not now**. Envelo
  never contacts GitHub. In Settings → Updates, the switch is off; he
  taps **Check** once out of curiosity: one call, "Envelo is up to date".
  The switch stays off.
- **Update from 0.7.0.** Léa had Envelo 0.7.0, which checked every day.
  She installs 0.8.0 through the in-app updater. Nothing changes for her:
  Envelo still checks once a day, and Settings → Updates shows
  **Check automatically** on.

## Data

- **Stored, on this phone only**: whether automatic checks are on
  (`on`, `off`), and whether the question was answered. Absent means never
  answered, which reads as off (R1). Device preferences, like the language
  or the notification settings: not in the budget's database, not in
  backups, not synced (ADR 0005), erased by Reset everything (R8).
- The date of the last check is stored as today (`updates.lastCheck`).
- **Computed**: whether to show the question on slide 4 (updater build,
  never answered). With no answer stored, a phone that has
  `updates.lastCheck` (it checked under an earlier version) reads as on
  (R7); any other reads as off (R1).
- No schema change.

## Screens and text

**Slide 4, "Free and up to date"** (R3, R4, R9): new text; in updater
builds, the question under it and two buttons instead of Continue.

**Settings → Updates** (R6): the switch and its line above the status;
the rest of the row as today.

| Key | English | French |
| --- | --- | --- |
| `introUpdatesBody` (changed) | Envelo is free and open source. It can tell you when a new version is out and install it, no store needed. | Envelo est gratuit et open source. Il peut vous prévenir quand une nouvelle version sort et l’installer, sans passer par un store. |
| `updatesQuestion` | Look for new versions once a day? Envelo then asks GitHub, where its versions are published, and sends nothing else. They do not go through the store you may have installed it from. | Rechercher les nouvelles versions une fois par jour ? Envelo interroge alors GitHub, où ses versions sont publiées, et n’envoie rien d’autre. Elles ne passent pas par le store d’où vous l’avez peut-être installé. |
| `updatesNotNow` | Not now | Pas maintenant |
| `updatesTurnOn` | Turn on | Activer |
| `updateAutomatic` | Check automatically | Vérifier automatiquement |
| `updateAutomaticHint` | Once a day, on GitHub | Une fois par jour, sur GitHub |

"Pas maintenant" is the French of spec 0015's **Not now**: the
implementation reuses its string if it is the same key.

## Edge cases

- **Offline when turning on.** Nothing is shown at once on slide 4 (R3).
  In Settings (R6), the immediate check fails with today's network message;
  the switch stays on, and the next launch tries again.
- **Turned on during setup, setup not finished.** The first check happens
  at the next launch, whatever the setup's state; its message waits for
  Home as today.
- **Several phones.** The answer is per phone (Data); a restored backup
  does not carry it.
- **Clock set back.** The once-a-day rule keeps today's behaviour: a
  date in the future does not block checks.
- **Update found, then switched off.** The update stays offered in
  Settings until the app restarts; no new check is made.
- **Installed from F-Droid with our signature, then switched on.** The
  update comes from GitHub, same key: it installs over it (ADR 0015).
- **Accessibility.** The two buttons on slide 4 are reachable by screen
  readers and switch access in reading order, the question before them
  (spec 0006, R2). At 200 % text, they stack, Turn on first.

## Acceptance criteria

- [ ] **AC1.** A new install makes no request to GitHub before an answer,
  through the intro and the whole setup (R1). Checked by a test with a
  fake update service that counts calls.
- [ ] **AC2.** Slide 4 in an updater build shows the question with
  **Not now** and **Turn on**, both opening Welcome; each answer is stored
  and the question does not come back (R3).
- [ ] **AC3.** Turn on: no check during setup; at the next launch, one
  check; then at most one a day (R2, R3).
- [ ] **AC4.** In a build without the updater, slide 4 shows the new text
  and Continue, no question (R4).
- [ ] **AC5.** Settings → Updates: the switch reflects the answer;
  turning it on checks at once; **Check** works while it is off and does
  not turn it on (R6).
- [ ] **AC6.** A phone that checked under an earlier version and has no
  answer stored (an update from v0.7.0): automatic checks are on, the
  switch shows on, nothing is asked (R7).
- [ ] **AC7.** Reset everything brings the question back (R8).
- [ ] **AC8.** Every string above exists in English and French; slide 4
  has screenshots in both languages and themes.
- [ ] **AC9.** The user guide (English and French), the READMEs' install
  section and LAUNCH.md's IzzyOnDroid draft describe the opt-in.

## Open questions

None.

## Decisions

Answered by the maintainer on 2026-12-17:

- **Q1. Where is a new install asked?** On slide 4 of the intro, "Free
  and up to date", with **Not now** and **Turn on** instead of Continue
  (R3). Not a card on Home, not only in Settings.
- **Q2. People updating from v0.7.0 or earlier.** Their automatic checks
  stay on (R7): today the only such phone is the maintainer's. No card
  and no message: the agent's reading of "it stays on", since the message
  would reach no one else.
- **Q3. Ask even when a store app installed Envelo?** Yes, everyone (R5).
- **Q4. Check in Settings while automatic checks are off.** Kept: one tap
  is one check (R6).

## Implementation notes

- One pull request: the setting, slide 4, Settings, the strings, the
  user guide, the READMEs and LAUNCH.md. ADR 0016 and ADR 0006's status
  are updated by this spec's pull request.
- `UpdatePrompt` checks on startup only when the setting is on; the
  throttle (`updates.lastCheck`) stays.
- A widget test with a fake `UpdateService` covers AC1, AC3 and AC6.
