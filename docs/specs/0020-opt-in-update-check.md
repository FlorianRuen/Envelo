# 0020. Update check: opt-in, off by default

- Status: Draft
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
- People already on v0.7.0 or earlier treated as decided in Q2.

## Non-goals

- Changing how an update is downloaded, checked and installed, or What's
  new (ADR 0006 steps 2 to 4, spec 0007).
- A different pace (weekly, on Wi-Fi only): "once a day" stays.
- The F-Droid recipe and the reproducible build (#160, #161).
- Builds for other platforms.

## Behaviour

Rules marked *(Q1)*, *(Q2)*, *(Q3)* or *(Q4)* are written as the
recommended answer and change with it.

### Default and consent

- **R1. Off by default.** On a new install, automatic checks are off.
  Envelo makes no network call until the person turns them on (R3) or
  taps **Check** in Settings (R6).
- **R2. On.** While automatic checks are on, Envelo looks for a new
  version at most once a day when the app starts, and offers it as today
  (a message at the bottom with **Update**, and the Updates row in
  Settings).

### The question on a new install

- **R3. Where** *(Q1)*. Slide 4 of the intro, "Free and up to date"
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
- **R5. Who** *(Q3)*. The question is asked whatever app installed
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
  - **Check** *(Q4)* stays while automatic checks are off: one tap is one
    check, nothing more. Before any check, the row says "Look for a new
    version on GitHub" (today's text).

### People updating from an earlier version

- **R7.** *(Q2)* On a phone where a budget already exists and the
  question was never answered (an update from v0.7.0 or earlier),
  automatic checks are off from the first launch of the new version, and
  Home shows a card, once, with the question:
  - it sits where the notifications invitation sits (spec 0015, R2), and
    follows its rule of one card at a time: it waits while "Finish
    setting up" or the notifications invitation is shown;
  - **Turn on**: automatic checks are on, the card goes away, and a
    message says "Automatic update checks on. Change this in Settings.";
  - **Not now**: the card goes away; automatic checks stay off.
  The card is never shown again after either answer, or once the switch
  in Settings has been used.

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
  She installs 0.8.0 through the in-app updater. From its first launch, no
  automatic check. Home shows the card under the tiles; she taps
  **Turn on**: automatic checks resume from the next launch.

## Data

- **Stored, on this phone only**: whether automatic checks are on
  (`on`, `off`), and whether the question was answered. Absent means never
  answered, which reads as off (R1). Device preferences, like the language
  or the notification settings: not in the budget's database, not in
  backups, not synced (ADR 0005), erased by Reset everything (R8).
- The date of the last check is stored as today (`updates.lastCheck`).
- **Computed**: whether to show the question on slide 4 (updater build,
  never answered), whether to show the Home card (R7).
- No schema change.

## Screens and text

**Slide 4, "Free and up to date"** (R3, R4, R9): new text; in updater
builds, the question under it and two buttons instead of Continue.

**Settings → Updates** (R6): the switch and its line above the status;
the rest of the row as today.

**Home card** (R7): an update icon, title, line, **Not now** and
**Turn on**, in the style of the notifications invitation.

| Key | English | French |
| --- | --- | --- |
| `introUpdatesBody` (changed) | Envelo is free and open source. It can tell you when a new version is out and install it, no store needed. | Envelo est gratuit et open source. Il peut vous prévenir quand une nouvelle version sort et l’installer, sans passer par un store. |
| `updatesQuestion` | Look for new versions once a day? Envelo then asks GitHub, where its versions are published, and sends nothing else. They do not go through the store you may have installed it from. | Rechercher les nouvelles versions une fois par jour ? Envelo interroge alors GitHub, où ses versions sont publiées, et n’envoie rien d’autre. Elles ne passent pas par le store d’où vous l’avez peut-être installé. |
| `updatesNotNow` | Not now | Pas maintenant |
| `updatesTurnOn` | Turn on | Activer |
| `updateAutomatic` | Check automatically | Vérifier automatiquement |
| `updateAutomaticHint` | Once a day, on GitHub | Une fois par jour, sur GitHub |
| `updatesInviteTitle` | Automatic update checks are off | La recherche automatique de mises à jour est désactivée |
| `updatesInviteOn` | Automatic update checks on. Change this in Settings. | Recherche automatique des mises à jour activée. Modifiable dans les Réglages. |

The Home card's line is `updatesQuestion`. "Pas maintenant" is the
French of spec 0015's **Not now**: the implementation reuses its string
if it is the same key.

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
- [ ] **AC6.** A phone with a budget and no answer (an update from
  v0.7.0): no automatic check; the Home card shows, waits for other
  cards, and each answer hides it for good (R7).
- [ ] **AC7.** Reset everything brings the question back (R8).
- [ ] **AC8.** Every string above exists in English and French; slide 4
  and the Home card have screenshots in both languages and themes.
- [ ] **AC9.** The user guide (English and French), the READMEs' install
  section and LAUNCH.md's IzzyOnDroid draft describe the opt-in.

## Open questions

- **Q1. Where is a new install asked?**
  - (a) On slide 4 of the intro, "Free and up to date", which already
    talks about updates: two buttons, **Not now** and **Turn on**, instead
    of Continue. Asked at the first launch, as ADR 0015 says, and only
    once. *Recommended.*
  - (b) A card on Home after setup, like the notifications invitation.
    Later than the first launch, and it competes with that card.
  - (c) Only the switch in Settings. Few people would find it: most would
    stay on old versions.
- **Q2. People updating from v0.7.0 or earlier**, whose app checked
  without asking:
  - (a) Off from the update, and a card on Home asks them once (R7).
    Everyone gives the same consent. *Recommended.*
  - (b) Their check stays on, with a one-time message saying it can be
    turned off in Settings. Fewer people on old versions, but those
    people never said yes.
  - (c) Off, without telling them. They may never get another version.
- **Q3. Ask even when a store app installed Envelo** (an F-Droid client,
  Obtainium)?
  - (a) Ask everyone: the question says the versions come from GitHub.
    *Recommended*: nothing to detect, no list of store apps to keep up
    to date.
  - (b) Do not ask when Android says another app installed Envelo; the
    switch in Settings stays. Less noise for store users, but platform
    code and a list to maintain.
- **Q4. "Check" in Settings while automatic checks are off.**
  - (a) Keep it: one tap is one check, an explicit consent for that check.
    *Recommended.*
  - (b) Hide it until the switch is on.

## Decisions

None yet.

## Implementation notes

- One pull request: the setting, slide 4, Settings, the Home card, the
  strings, the user guide, the READMEs and LAUNCH.md. ADR 0016 becomes
  `Accepted` and ADR 0006's status says which part it supersedes, in this
  spec's pull request once the questions are answered.
- `UpdatePrompt` checks on startup only when the setting is on; the
  throttle (`updates.lastCheck`) stays.
- A widget test with a fake `UpdateService` covers AC1, AC3 and AC6.
