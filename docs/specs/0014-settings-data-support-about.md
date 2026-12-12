# 0014. Settings: Data and backup, Support, About, Reset everything

- Status: Implemented
- Roadmap: Phase 3, "Settings: Data and backup, Support, About, Reset everything" (#114)
- ADRs: [0012](../adr/0012-opening-links.md) (opening links), [0006](../adr/0006-distribution-and-updates.md) (the only network call), [0011](../adr/0011-local-notifications.md) (scheduled notifications), [0005](../adr/0005-sync-and-encryption.md) (sync, later)
- Specs: [0004](0004-modern-screens.md) (Settings, R21 to R23, amended here), [0006](0006-intro-slides.md) ("What Envelo does", R9, amended here), [0005](0005-logo-and-app-icon.md) (the mark in About, R8), [0003](0003-onboarding-quick-start.md) (Welcome, restore), [0009](0009-bank-statement-import.md) (Import), [0012](0012-notifications.md) (Notifications page)
- Date: 2026-12-12

## Problem

Settings has grown into one long page: the import, the backups and
"What Envelo does" sit between the budget settings and the version, and
nothing tells people where to report a bug or how to start again from
nothing. Someone who tried Envelo with made-up amounts, or who wants to
hand down the phone, has to uninstall the app to erase their budget.
And the app cannot open a link: the bug report form asks for the
version, which people must copy from Settings by hand.

## Goals

- A **Data and backup** page grouping Import, Export a backup, Restore a
  backup and, at the bottom, **Reset everything**.
- **Reset everything**: erase the budget, the settings and the scheduled
  notifications on this phone, after a clear warning that offers a
  backup first, and start again as on the very first launch.
- A **Support** page: the user guide, report a bug with the version
  filled in, suggest a feature, star Envelo on GitHub.
- An **About** page: the logo and version, what Envelo does, the source
  code and the license, in one place.
- A shorter Settings page where every moved row is still found in one
  tap more at most.
- Links open in the browser or the GitHub app; Envelo itself still
  makes no network call but the release check
  ([ADR 0012](../adr/0012-opening-links.md)).

## Non-goals

- Erasing a synced copy (phase 2): Reset erases this phone only. The
  sync specs (#51, #52, #53) will say what Reset does to the other
  devices and to the cloud copy.
- Erasing part of the data (only the transactions, only a period):
  later, if asked.
- A contact by email, a forum or a chat: GitHub issues are the channel.
- Sending logs or a diagnostic file with a bug report: no telemetry,
  ever. The report carries the version only (R13).
- Encrypted or automatic backups: not changed here.
- Rating in a store: Envelo is not in a store.
- "What's new" shown once after an update: still roadmap "Later" (spec
  0007, Q5).

## Behaviour

### Settings

- **R1.** Settings, top to bottom:
  1. back button and the title "Settings" (spec 0004, R21);
  2. the household card (spec 0004, R22);
  3. **APPEARANCE**: Theme, Language, Notifications, unchanged;
  4. **BUDGET**: Period start, Currency, unchanged;
  5. **DATA**: one row, **Data and backup**, subtitle "Import, backups,
     reset", opening the Data and backup page (R3);
  6. **ENVELO**: **Support**, subtitle "User guide, report a bug,
     suggest a feature", opening the Support page (R12); **About**,
     subtitle "Version 0.6.0", opening the About page (R16); then the
     **Updates** tile, unchanged (ADR 0006).
  The Import, Export, Restore and "What Envelo does" rows, and the tile
  with the logo, version and license, leave Settings.
- **R2.** The DATA group is shown when a budget exists, as today. Each
  row has a chevron; the pages open above the navigation bar, with a
  back button returning to Settings, as the Notifications page (spec
  0012, R1).

### Data and backup

- **R3.** The Data and backup page: back button, title "Data and
  backup", then:
  - **IMPORT**: **Import**, "Set up your budget from your bank", opening
    Import (spec 0009) as today; its back button returns here;
  - **BACKUP**: **Export a backup** and **Restore a backup**, with
    their subtitles and behaviour unchanged (the restore confirmation
    included);
  - after a space, alone at the bottom: **Reset everything**, subtitle
    "Erase the budget and settings on this phone", its icon and title in
    the error colour (the overspent red of spec 0002), no chevron.
- **R4.** Welcome keeps its own "Restore a backup" and "From a bank
  export" (spec 0003, R8; spec 0009): this page is for a budget that
  exists.

### Reset everything

- **R5. First dialog.** Tapping Reset everything opens a dialog:
  - title "Erase everything?";
  - text: what is erased (R8) in plain words, and "Export a backup first
    if you may want it back.";
  - three actions: **Cancel**, **Export a backup first**, and
    **Continue** in the error colour.
- **R6. Export first.** "Export a backup first" closes the dialog and
  runs Export a backup exactly as the row does (file name
  `envelo-backup-2026-12-20.json`, the "Backup saved" or "Could not save
  the backup" message). When the save screen closes, whatever happened
  (saved, cancelled or failed), the first dialog opens again, so that the
  person goes on or cancels.
- **R7. Second dialog.** "Continue" replaces the first dialog with a
  second one: title "Erase everything for good?", text "There is no
  undo. Backup files you exported are not touched.", actions
  **Cancel** and **Erase everything**, a filled button in the error
  colour. Nothing is typed. Cancel in either dialog, the back gesture or
  a tap outside erases nothing.
- **R8. What is erased.** "Erase everything" erases, on this phone:
  - the whole budget: household and members, incomes and their amounts
    and changes, envelopes (archived ones included) and allocations,
    transactions (deleted ones kept for undo included), recurring
    payments, their prices and subscriptions, the import's payee rules,
    the budget settings (currency, period start);
  - every device preference: theme, language, the notification settings
    and the envelopes already notified, the intro already seen, the
    "Finish setting up" card, the range of Reports, the import's saved
    CSV mappings, the date of the last update check;
  - the scheduled notifications, and those still shown in the
    notification shade;
  - a downloaded update not yet installed; a download in progress is
    stopped.
- **R9. What stays.** The backup files the person exported, anywhere;
  the permissions given in Android's settings (notifications, install
  apps), which Envelo cannot take back; the version of Envelo installed.
- **R10. Order.** Envelo erases in this order, so that a failure leaves
  either the whole budget or none of it:
  1. turns notifications off and cancels them all (R8);
  2. erases the budget in one database transaction; if it fails, nothing
     of the budget is erased, the message "Could not erase: {error}"
     shows on the page and the steps below are not run;
  3. clears the device preferences and the downloaded update;
  4. resets what the app holds in memory (the budget, the selected
     period, the settings, the update state, the import in progress).
  While it runs, the button shows a progress indicator and both dialogs
  ignore taps; it takes well under a second on a phone.
- **R11. After.** Envelo shows the first launch: the intro slides (spec
  0006) in the phone's language and the system theme, then Welcome. The
  pages behind are gone: Back on the first slide leaves the app, as on a
  first launch. Nothing says "erased" after: the slides are the
  confirmation. There is no undo; restoring an exported backup from
  Welcome brings the budget back (not the device preferences, which are
  not in backups).

### Support

- **R12.** The Support page: back button, title "Support", then four
  rows, each with an "open in new" icon instead of the chevron:
  - **User guide**, "How each screen works": the user guide on GitHub,
    in the app's language (`USER_GUIDE.md` or `USER_GUIDE.fr.md`), at the
    tag of the installed version, so that it describes this version;
  - **Report a bug**, "On GitHub, with the app version filled in": the
    bug report form (R13);
  - **Suggest a feature**, "On GitHub: describe your situation first":
    the feature request form `feature_request.yml`, which already
    exists;
  - **Star Envelo on GitHub**, "It helps other people find it": the
    repository page, where the star button is.
  Under the rows, a muted line: "These links open GitHub in your browser
  or the GitHub app. Envelo itself sends nothing. Issues are public:
  never write your real amounts."
- **R13. The bug report.** The form `bug_report.yml` has a field with
  id `version`; GitHub fills issue form fields from query parameters
  named by their id. The link is
  `https://github.com/FlorianRuen/Envelo/issues/new?template=bug_report.yml&version=0.6.0`.
  Nothing else is added: no amount, no envelope, no date, no device
  identifier (ADR 0012). A development build sends `dev`, as About shows.
- **R14. Opening a link** hands the address to another app (ADR 0012).
  If no app can open it, a message says "No app on this phone can open
  this link.", with the action **Copy link**, which copies the address
  and says "Link copied".
- **R15.** Links open only when tapped; nothing opens by itself.

### About

- **R16.** The About page: back button, title "About", then:
  - a header tile, centred: the Envelo mark at 72 px (spec 0005, R8),
    "Envelo" in large type, and "Version 0.6.0" (`aboutVersion`);
  - **WHAT ENVELO DOES**: the four points of the intro slides, each with
    its icon, title and text, as the "What Envelo does" page shows them
    today (spec 0006, R9);
  - **Source code on GitHub**, a row with the "open in new" icon,
    opening the repository page (R14);
  - at the bottom, muted: "Free software under the GNU GPL v3 license"
    (`aboutLicense`).
- **R17.** "What Envelo does" is no longer a page of its own: its
  content is in About (amends spec 0006, R9). The user guide says
  "Settings → About".

### Desktop

- **R18.** On the desktop builds (#54, later) the three pages are the
  same; links open in the default browser (ADR 0012), and Reset cancels
  the notifications through the same plugin (ADR 0011). The bug report
  form asks for the device and Android version; the desktop spec will
  adapt the form.

### Examples

**Starting again after a trial.** Alex tried Envelo with made-up
amounts: 9 envelopes, 214 transactions, Netflix (13.49 €) and rent
(850 €) as recurring payments, notifications on with 6 scheduled, dark
theme, English on a French phone. On 20 December 2026, in Settings →
Data and backup → Reset everything, Alex taps "Export a backup first",
saves `envelo-backup-2026-12-20.json`, sees "Backup saved" and the first
dialog again, taps Continue, then Erase everything. The intro opens in
French, in the system theme. Android shows no Envelo notification on 4
January, when Netflix would have been announced. Alex goes through
Welcome and creates a new budget; Notifications is Off.

**Changing one's mind.** Same budget; Alex restores
`envelo-backup-2026-12-20.json` from Welcome: the 9 envelopes and 214
transactions are back, Home opens with no "Finish setting up" card (spec
0003, R8). The theme stays the system theme and notifications stay off:
they are device preferences, not in the backup (spec 0012, R3).

**Reporting a bug.** In version 0.6.0, Support → Report a bug opens the
browser on the bug report form, its "Envelo version" field already
showing `0.6.0`. Alex fills the rest with made-up amounts, as the form
asks.

## Data

| Data | Stored | Synced | In the backup | On Reset |
| --- | --- | --- | --- | --- |
| The budget: every table of `envelo_data`, payee rules and deleted rows included | the database | later (ADR 0005) | yes | erased, in one transaction |
| Device preferences (R8) | `shared_preferences` | no | no | all cleared |
| Scheduled and shown notifications | Android, through the plugin (ADR 0011) | no | no | cancelled |
| A downloaded update | the app's cache, `updates/` | no | no | deleted |
| Android permissions | Android | no | no | kept (R9) |
| Link addresses | no: constants in `app/` and the app version | no | no | – |

No schema change, no migration, no new preference; the backup format is
unchanged. `envelo_data` gains **erase everything**: delete every row
of every table in one transaction, then `VACUUM`, so that the erased
values do not stay readable in the free pages of the database file. The
tables and the schema version stay; the app then has no budget, as on a
first launch.

Every device preference is cleared, not a list of keys: a preference
added later is erased by Reset too, unless its spec says it must
survive.

## Screens and text

- **Settings**: R1 (amends spec 0004, R23: groups APPEARANCE, BUDGET,
  DATA, ENVELO).
- **Data and backup** page (R3), with the two dialogs (R5, R7).
- **Support** page (R12), and the message of R14.
- **About** page (R16); the "What Envelo does" page goes.

Existing strings reused: `settingsData` (DATA), `appTitle` (ENVELO, the
eyebrow), `settingsAbout`, `aboutVersion`, `aboutLicense`,
`aboutFeatures` (eyebrow of About), `settingsImport` (the IMPORT eyebrow
and the row), `settingsImportHint`, `exportBackup`, `exportBackupHint`,
`restoreBackup`, `restoreBackupHint`, `backupSaved`, `backupFailed`,
`cancel`, the intro's titles and texts.

| Key | English | French |
| --- | --- | --- |
| `settingsDataBackup` | Data and backup | Données et sauvegarde |
| `settingsDataBackupHint` | Import, backups, reset | Import, sauvegardes, réinitialisation |
| `settingsSupport` | Support | Support |
| `settingsSupportHint` | User guide, report a bug, suggest a feature | Guide, signaler un bug, proposer une idée |
| `dataBackupEyebrow` | Backup | Sauvegarde |
| `resetEverything` | Reset everything | Tout réinitialiser |
| `resetEverythingHint` | Erase the budget and settings on this phone | Effacer le budget et les réglages de ce téléphone |
| `resetTitle` | Erase everything? | Tout effacer ? |
| `resetBody` | On this phone, Envelo erases your budget: envelopes, transactions, recurring payments and subscriptions, incomes and household, and what the import remembers. Your settings go back to how they were at first, and scheduled notifications are cancelled. Envelo then starts as on its first launch.\n\nExport a backup first if you may want it back. | Sur ce téléphone, Envelo efface votre budget : enveloppes, transactions, prélèvements et abonnements, revenus et foyer, et ce que l’import a retenu. Vos réglages reviennent à leur état de départ, et les notifications prévues sont annulées. Envelo redémarre ensuite comme au premier lancement.\n\nExportez d’abord une sauvegarde si vous voulez pouvoir le récupérer. |
| `resetExportFirst` | Export a backup first | Exporter d’abord une sauvegarde |
| `resetContinue` | Continue | Continuer |
| `resetConfirmTitle` | Erase everything for good? | Tout effacer définitivement ? |
| `resetConfirmBody` | There is no undo. Backup files you exported are not touched. | Impossible d’annuler. Les fichiers de sauvegarde que vous avez exportés ne sont pas touchés. |
| `resetConfirm` | Erase everything | Tout effacer |
| `resetFailed` | Could not erase: {error} | Impossible de tout effacer : {error} |
| `supportTitle` | Support | Support |
| `supportGuide` | User guide | Guide d’utilisation |
| `supportGuideHint` | How each screen works | Le fonctionnement de chaque écran |
| `supportBug` | Report a bug | Signaler un bug |
| `supportBugHint` | On GitHub, with the app version filled in | Sur GitHub, avec la version de l’app déjà remplie |
| `supportFeature` | Suggest a feature | Proposer une fonctionnalité |
| `supportFeatureHint` | On GitHub: describe your situation first | Sur GitHub : décrivez d’abord votre situation |
| `supportStar` | Star Envelo on GitHub | Mettre une étoile à Envelo sur GitHub |
| `supportStarHint` | It helps other people find it | Cela aide d’autres personnes à le trouver |
| `supportFooter` | These links open GitHub in your browser or the GitHub app. Envelo itself sends nothing. Issues are public: never write your real amounts. | Ces liens ouvrent GitHub dans votre navigateur ou l’app GitHub. Envelo n’envoie rien lui-même. Les tickets sont publics : n’y écrivez jamais vos vrais montants. |
| `aboutSourceCode` | Source code on GitHub | Code source sur GitHub |
| `linkOpenFailed` | No app on this phone can open this link. | Aucune app de ce téléphone ne peut ouvrir ce lien. |
| `linkCopy` | Copy link | Copier le lien |
| `linkCopied` | Link copied | Lien copié |

`aboutFeatures` ("What Envelo does") becomes the eyebrow of About. The
page titles reuse the row titles (`settingsDataBackup`, `supportTitle`,
`settingsAbout`).

### Screenshots

- `settings`: updated (the new groups).
- `data-backup`: new, the Data and backup page.
- `support`: new, the Support page.
- `about`: new, the About page; it replaces `about-features`, removed
  with its images.
- The two Reset dialogs are not screenshots: a widget test checks them.

## Edge cases

- **Notifications on, with some already shown**: all cancelled, shown
  ones included (R8); none comes after the reset, even after a restart
  (the plugin's saved schedule is cleared too). Android's channel
  settings stay, as Android keeps them; they apply again if the person
  turns notifications on in the new budget.
- **A backup export in progress**: the Reset dialogs are closed while
  the save screen is open (R6), so Reset cannot run during an export.
- **A restore or an import being written**: the database runs one
  transaction at a time; a Reset tapped right after runs once it is
  written, and erases it too.
- **An update downloading or ready to install** (Settings, Updates):
  stopped and its file deleted (R8). After the reset, the release check
  runs as on a first launch: at most once a day (ADR 0006).
- **The "What's new" seen version**: Envelo stores none today (spec
  0007, Q5 is "Later"). If it comes, it is a device preference and is
  cleared like the others.
- **The import's payee rules** (in the database) and **CSV mappings**
  (a preference): both erased; the next import asks again.
- **Undo**: none, by design; the two dialogs and the export offer are
  the protection.
- **The database cannot be written** (full storage): step 2 of R10
  fails, nothing is erased, the message shows; the person can free space
  and try again.
- **Preferences cannot be cleared after the budget is erased** (step 3,
  very unlikely): the app still goes to the first launch; a preference
  left (the theme, say) shows on the new budget and can be changed in
  Settings.
- **Language**: after Reset the app follows the phone's language; Alex,
  who had chosen English on a French phone, sees the slides in French
  (example).
- **No browser on the phone**, or links blocked by a work profile: the
  message of R14 with Copy link.
- **No GitHub account**: GitHub asks to sign in before filing an issue;
  Envelo offers no other channel (Non-goals).
- **Offline**: the browser shows its own offline page; Envelo shows
  nothing more.
- **Development build**: the bug report says `dev`, the user guide link
  goes to `main` instead of a tag.
- **At 200 % text size**: the three dialog actions wrap one under the
  other; the rows keep their subtitles under the title (spec 0002,
  R22).
- **Several devices** (phase 2): Reset erases this phone only
  (Non-goals).

## Acceptance criteria

- [ ] **AC1.** Settings shows the groups and rows of R1 in that order;
  Import, Export, Restore, "What Envelo does" and the version tile are no
  longer on it.
- [ ] **AC2.** Data and backup shows IMPORT, BACKUP and Reset everything
  as R3 says; Import, Export and Restore behave as before.
- [ ] **AC3.** Reset everything opens the first dialog (R5); "Export a
  backup first" runs the export and opens the dialog again after it,
  saved or cancelled (R6).
- [ ] **AC4.** Continue opens the second dialog; Cancel or Back in either
  erases nothing (R7).
- [ ] **AC5.** `envelo_data` test: after erase everything, every table is
  empty, the schema version is unchanged, and a backup restored after it
  gives the same budget as before.
- [ ] **AC6.** Widget test with the first example's budget: after "Erase
  everything", no budget, no preference left, the notification plugin's
  cancel-all called, the intro shown, and Back does not return to
  Settings (R8, R10, R11).
- [ ] **AC7.** If erasing the database fails, the budget and preferences
  are unchanged and the message of R10 shows.
- [ ] **AC8.** Support shows the four rows and the footer (R12); Report a
  bug opens exactly the address of R13 with the app's version; the user
  guide link follows the app's language and the version's tag.
- [ ] **AC9.** Every link uses the external application mode; when the
  launch fails, the message with Copy link shows and copies the address
  (R14, ADR 0012).
- [ ] **AC10.** About shows the header, the four points, Source code and
  the license line (R16); the route of "What Envelo does" is gone.
- [ ] **AC11.** No network call by Envelo besides the release check; no
  link carries anything but the version (ADR 0012).
- [ ] **AC12.** Every string in English and French; the pages pass at
  200 % text size; the user guide, in English and French, is updated
  (Data and backup, Reset everything, Support, About); screenshots
  `settings`, `data-backup`, `support`, `about`, light and dark.

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, Data and backup: a row in Settings opening its own page, like
  Notifications, rather than a group of rows on Settings (R1, R3).
- Q2, order of Settings: APPEARANCE, BUDGET, DATA (Data and backup),
  ENVELO (Support, About, Updates); the Updates tile stays on Settings
  so that "Settings → Updates" in the guide stays true (R1).
- Q3, confirmation: two dialogs, the first offering the export, the
  second with a red "Erase everything" button; nothing to type (R5 to
  R7).
- Q4, after Export first: the first dialog opens again whatever the
  export's result (R6).
- Q5, what Reset erases: the whole budget and every device preference,
  the update check date and the import's CSV mappings included; none is
  kept, so that Reset equals a fresh install and future preferences are
  covered without a list (R8, Data). Android permissions and exported
  files stay (R9).
- Q6, order and failure: notifications, then the database in one
  transaction, then preferences; a failure of the database step erases
  nothing (R10).
- Q7, after Reset: the intro slides then Welcome, no extra message
  (R11).
- Q8, Support rows: User guide, Report a bug, Suggest a feature, Star
  Envelo on GitHub; no separate "Source code" row in Support, it is in
  About (R12, R16).
- Q9, bug report: the existing form with `version` filled from the URL;
  nothing else filled (R13). Suggest a feature uses the existing
  `feature_request.yml`; no new template.
- Q10, user guide link: the guide of the installed version's tag, in the
  app's language (R12).
- Q11, About: "What Envelo does" merged into About; its page and route
  removed (R16, R17).
- Q12, opening links: `url_launcher` in external application mode, see
  [ADR 0012](../adr/0012-opening-links.md) (R14).

## Implementation notes

- `envelo_data`: erase everything (one transaction over all tables, then
  `VACUUM`), tested (AC5). No schema change.
- `app/`: the `url_launcher` dependency (ADR 0012) and the link
  addresses in one file; the Data and backup, Support and About pages
  and their routes under `/settings` (the import routes move under Data
  and backup); the Reset flow (cancel notifications through the
  scheduler, erase, clear `SharedPreferences`, clear the update
  downloads, invalidate the providers; the router's setup status then
  sends to the intro); `FeaturesScreen` folded into About; strings;
  screenshots (`settings`, `data-backup`, `support`, `about`; remove
  `about-features`); the user guide in English and French (lines on
  "Settings → Data", "Settings → About → What Envelo does", a new
  "Starting again" part); the bug template's "Settings › About" stays
  true.
- One PR for `envelo_data`, one for the app. The CHANGELOG bullets come
  with the app PR.
