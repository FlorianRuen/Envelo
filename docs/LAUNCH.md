# Launch: finding testers

This page is the project's memory for presenting Envelo to people: where it
was posted, what is left, and the drafts to post. Update the
[channels table](#channels) each time something is posted. The issue is
[#154](https://github.com/FlorianRuen/Envelo/issues/154).

## Goal

Find people who use Envelo for their real budget and say what goes wrong.
Testers first: stars follow from people who use the app, not from posts.

## Principles

- **One post per community**, written for it. The same text pasted
  everywhere on the same day reads as spam and gets removed.
- **Check the rules of each community before posting.** Many limit
  self-promotion, ask for a flair, or want a ratio of other contributions.
  This page does not list rules it could not verify.
- **Answer every comment**, the same day if possible. Questions and
  criticism are the feedback we are looking for; a thread with answers
  also stays visible longer.
- **Be honest about the state**: a beta, Android only, sync not built yet.
- **Posts do not say how Envelo is built**: the repository already shows
  it (the commits, AGENTS.md). If someone asks, answer plainly. A request
  to a repository that asks for it, such as IzzyOnDroid, says it
  ([ADR 0015](adr/0015-izzyondroid-and-f-droid.md)).
- **No bought stars, no star exchanges.** GitHub removes them, and they
  tell us nothing.
- **No analytics to measure it.** Envelo has no analytics, no telemetry
  and no tracking, ever ([AGENTS.md](../AGENTS.md#rules-for-the-code)),
  and the launch does not add any. We measure with what GitHub already
  shows:
  - stars: `gh repo view FlorianRuen/Envelo --json stargazerCount`;
  - downloads of each release's APKs (the in-app updater's downloads count
    too):

    ```sh
    gh api repos/FlorianRuen/Envelo/releases --jq \
      '.[] | "\(.tag_name) \([.assets[] | select(.name | endswith(".apk")) | .download_count] | add)"'
    ```

  - issues opened by testers, with the "Feedback from a tester" form.

## Decisions

Answered by the maintainer on 2026-12-17.

1. **Posts do not say that Envelo is built with an AI coding assistant.**
   It is visible in the repository (the commits carry `Co-Authored-By:
   Claude`, AGENTS.md describes how agents work), and a question about it
   in a thread gets a plain answer. Requests to a repository that asks,
   such as IzzyOnDroid, say it ([ADR 0015](adr/0015-izzyondroid-and-f-droid.md)).
2. **Every post is made by the maintainer**, from their own account. The
   drafts are written in the maintainer's voice ("I built…"). Agents do
   not post.

## Before posting

1. The README invites testers and says why Envelo
   ([#152](https://github.com/FlorianRuen/Envelo/issues/152)), merged.
2. The social preview image uploaded: **Settings → General → Social
   preview** on GitHub, from `docs/brand/social-preview.png`. It is what
   Reddit, Mastodon and Discord show for a link to the repository. Done on
   2026-12-17.
3. The repository's description and topics set (a repository setting: the
   maintainer runs it, or approves an agent running it). Done on
   2026-12-17:

   ```sh
   gh repo edit FlorianRuen/Envelo \
     --description "Open-source envelope budgeting for Android. Offline, no account, no tracking." \
     --add-topic budget --add-topic envelope-budgeting \
     --add-topic personal-finance --add-topic android --add-topic flutter \
     --add-topic offline-first --add-topic privacy --add-topic foss \
     --add-topic gpl3
   ```

4. A release out with the latest fixes: `v0.8.0`. Testers install the
   newest version; the first impression is the one that counts.
5. How Envelo is built is not in the posts ([Decisions](#decisions)).

## Sequence

1. **French first.** The bank import knows the exports of French banks,
   and the maintainer can answer in their own language. A smaller audience
   also means fewer people see the first rough edges.
2. **English a week or two later**, after fixing what the French testers
   found.
3. **Directories** at any time after the prerequisites: they bring
   visitors over months, not a spike.
4. **Later**: Show HN once a web demo exists
   ([#55](https://github.com/FlorianRuen/Envelo/issues/55)); people there
   try things in the browser, an APK is a hard sell. IzzyOnDroid and
   F-Droid: see [Repository requests](#repository-requests).

## Channels

Every post is made by the maintainer, from their own account. "Status" is
`not posted`, or the date and the link to the post.

| Channel | Language | Link | Angle | Status |
| --- | --- | --- | --- | --- |
| r/vosfinances | French | <https://www.reddit.com/r/vosfinances/> | the budget method | not posted |
| LinuxFr.org, journal | French | <https://linuxfr.org/> | free software, the architecture | not posted |
| Journal du hacker | French | <https://www.journalduhacker.net/> | link to the LinuxFr journal | not posted |
| Framalibre | French | <https://framalibre.org/> | directory entry | not posted |
| Korben | French | <https://korben.info/> | a suggestion through the site's contact, no post | not posted |
| r/fossdroid | English | <https://www.reddit.com/r/fossdroid/> | free Android app | not posted |
| r/androidapps | English | <https://www.reddit.com/r/androidapps/> | free Android app | not posted |
| r/opensource | English | <https://www.reddit.com/r/opensource/> | free software | not posted |
| r/FlutterDev | English | <https://www.reddit.com/r/FlutterDev/> | technical | not posted |
| r/budget | English | <https://www.reddit.com/r/budget/> | the budget method | not posted |
| Lemmy, fossdroid and open source communities | English | <https://lemmy.ml/c/opensource> and the fossdroid community | free Android app | not posted |
| Mastodon | English and French | <https://fosstodon.org/> | short, with hashtags | not posted |
| AlternativeTo | English | <https://alternativeto.net/> | alternative to YNAB, Goodbudget, Bankin' | not listed |
| android-foss list | English | <https://github.com/offa/android-foss> | a pull request to the list, after reading its contribution rules | not listed |
| itsallwidgets | English | <https://itsallwidgets.com/> | made with Flutter | not listed |
| Show HN | English | <https://news.ycombinator.com/> | later, with a web demo (#55) | not posted |
| IzzyOnDroid, F-Droid | English | see [Repository requests](#repository-requests) | free Android app | not listed |

Check the rules of each channel before posting: whether self-promotion is
allowed, which flair or tag to use, which day is reserved for it.

## Drafts

Ready to paste once the [prerequisites](#before-posting) are met. Check
the version number and the links before posting.

Sentences about the maintainer's own experience ("I tried other apps",
"I test it on my own budget") are marked *(you)*. An agent wrote them
without knowing: rewrite them in your own words, or remove them. A post
that tells a true story works better than one that sounds written for you.

### r/vosfinances (French)

**Titre** : J'ai fait une appli libre de budget par enveloppes, sans compte
ni pistage : je cherche des testeurs

> Bonjour,
>
> *(you)* Je gère mon budget par enveloppes depuis un moment, et je n'ai pas
> trouvé d'appli qui me convienne : soit il faut un compte et un
> abonnement, soit les données partent sur un serveur. Alors j'en ai fait
> une, Envelo, et je cherche des gens pour l'essayer sur leur vrai budget.
>
> Le principe :
>
> - on entre les revenus du foyer et on les répartit en enveloppes :
>   800 € de loyer, 400 € de courses, 150 € de sorties, 30 €
>   d'abonnements… ;
> - les enveloppes repartent à chaque période, le 1er du mois ou le jour
>   de la paie ;
> - les prélèvements (loyer, Netflix, assurance) sont retirés de leur
>   enveloppe tout seuls à leur date, et affichés « à venir » avant ;
> - on ajoute une dépense en quelques secondes, et on voit ce qu'il reste,
>   au total et par enveloppe.
>
> Pour démarrer plus vite, on peut partir d'un relevé de son compte
> (OFX ou CSV, deux ou trois mois) : l'appli propose des montants
> d'enveloppes, retrouve les prélèvements et les salaires. J'ai testé avec
> les exports du Crédit Mutuel, du CIC et de BoursoBank ; pour les autres
> banques, le CSV marche en indiquant une fois les colonnes. Le fichier est
> lu sur le téléphone, rien ne part en ligne.
>
> Ce qu'elle n'est pas (encore) : c'est une bêta, seulement sur Android,
> et sans synchronisation entre appareils pour l'instant (prévue, chiffrée
> de bout en bout). Pas de compte, pas de pub, pas de statistiques
> d'usage. Libre (GPL-3.0), le code est public.
>
> Pour l'essayer : l'APK est sur GitHub (prenez `arm64-v8a` pour un
> téléphone récent), ou suivez le dépôt avec Obtainium. L'appli propose
> ensuite ses mises à jour.
> https://github.com/FlorianRuen/Envelo
>
> Ce qui m'aiderait le plus : ce qui vous bloque, ce qui ne colle pas à
> votre façon de faire votre budget, et si l'import marche avec votre
> banque. Vous pouvez répondre ici, ou ouvrir un « Feedback from a
> tester » sur GitHub (en français, c'est très bien).

### LinuxFr.org, journal (French)

**Titre** : Envelo, une appli libre de budget par enveloppes, et comment
elle est construite

> Envelo est une appli de budget par enveloppes pour Android, sous
> GPL-3.0 : on répartit ses revenus en enveloppes (loyer, courses,
> sorties…), les prélèvements récurrents sont retirés tout seuls à leur
> date, et on voit ce qu'il reste. Elle marche hors ligne, sans compte,
> sans pub, sans télémétrie ni rapport de plantage. Le seul appel réseau
> est la vérification des nouvelles versions sur GitHub.
>
> C'est une bêta : Android seulement pour l'instant, sans synchronisation.
> Je cherche des testeurs, et des avis sur la façon dont le projet est
> mené.
>
> **Ce qu'elle fait**
>
> - enveloppes qui repartent à chaque période (le 1er du mois ou le jour
>   de la paie) ;
> - abonnements et prélèvements pris automatiquement, paiements en
>   plusieurs fois ;
> - import d'un relevé bancaire OFX ou CSV, lu sur le téléphone, pour
>   proposer un budget de départ (testé avec le Crédit Mutuel, le CIC et
>   BoursoBank) ;
> - rapports, notifications locales (désactivées par défaut), sauvegarde
>   dans un fichier JSON, thèmes clair et sombre, français et anglais.
>
> **Comment elle est construite**
>
> - Flutter, un seul code pour Android aujourd'hui, Linux, Windows, macOS
>   et le web ensuite.
> - Toutes les règles de budget sont dans un paquet Dart pur, sans
>   Flutter, sans I/O, sans horloge : les dates sont passées en paramètre,
>   ce qui les rend faciles à tester. Les montants sont des entiers en
>   centimes, jamais des `double`.
> - Stockage SQLite avec drift ; les valeurs dérivées (dépensé, reste) sont
>   toujours recalculées, jamais stockées.
> - Les décisions sont écrites en ADR, chaque fonction en spécification
>   avant d'être codée, et les captures d'écran du README sont générées par
>   la CI depuis l'appli.
> - Synchronisation prévue (phase 2) via des journaux de changements par
>   appareil, chiffrés de bout en bout, dans un dossier caché du Google
>   Drive de l'utilisateur ; le stockage est derrière une interface, pour
>   WebDAV ou Nextcloud plus tard.
>
> Le dépôt : https://github.com/FlorianRuen/Envelo. L'APK est dans les
> Releases (ou via Obtainium). Les retours sont bienvenus ici ou en
> issue sur GitHub, en français.

For Journal du hacker: submit the link to the LinuxFr journal once it is
published, with its title.

### Framalibre (French)

Directory entry. Fill the site's form with:

- **Nom** : Envelo
- **Description courte** : Budget par enveloppes, hors ligne, sans compte
  ni pistage.
- **Description** : Envelo aide à donner un rôle à chaque euro : on
  répartit ses revenus en enveloppes (loyer, courses, sorties…) qui
  repartent à chaque période, les prélèvements récurrents sont retirés
  automatiquement, et on voit ce qu'il reste. Tout reste sur le
  téléphone ; un relevé bancaire OFX ou CSV peut servir à démarrer. Bêta,
  Android.
- **Licence** : GPL-3.0
- **Site** : https://github.com/FlorianRuen/Envelo

### Korben (French)

A suggestion through the site's contact, not a post. Short:

> Bonjour, je développe Envelo, une appli Android libre (GPL-3.0) de budget
> par enveloppes : hors ligne, sans compte, sans pub ni pistage, avec
> import des relevés bancaires lu sur le téléphone. C'est une bêta et je
> cherche des testeurs. https://github.com/FlorianRuen/Envelo

### r/fossdroid, r/androidapps, Lemmy (English)

**Title**: Envelo: free and open-source envelope budgeting, offline, no
account (beta, looking for testers)

> *(you)* I built Envelo because the envelope budgeting apps I tried wanted an
> account, a subscription, or my data on their server.
>
> - Split your income into envelopes (800 € rent, 400 € groceries, 150 €
>   outings) that renew every period, on the 1st or on pay day.
> - Subscriptions and direct debits are taken from their envelope on their
>   date, and shown as upcoming until then.
> - Add an expense in a few seconds, see what is left in total and per
>   envelope.
> - Optional start from a bank export (OFX or CSV), read on the phone.
> - Offline, no account, no ads, no analytics, no crash reporting, no
>   Google Play Services. GPL-3.0. Euros and dollars, English and French.
>
> It is a beta, Android only, and sync between devices is not built yet
> (planned, end-to-end encrypted).
>
> Install the APK from GitHub Releases (`arm64-v8a` for most phones), or
> follow the repository with Obtainium; the app then offers its updates.
> Not on F-Droid or IzzyOnDroid yet.
>
> https://github.com/FlorianRuen/Envelo
>
> Feedback is welcome here or with the "Feedback from a tester" form on
> GitHub.

r/opensource: the same post.

### r/FlutterDev (English)

**Title**: Envelope budgeting app in Flutter: pure-Dart core, integer
money, screenshots rendered by CI (open source, looking for feedback)

> Envelo is an offline envelope budgeting app, GPL-3.0, Android for now.
> A few choices that may interest Flutter people:
>
> - **Every budget rule is in a pure Dart package**: no Flutter, no I/O,
>   no clock. Dates are passed in, so a test of "what is left on the 14th"
>   is a plain `dart test`. Storage (drift, SQLite) and the app are
>   separate packages in a pub workspace, and neither computes budgets.
> - **Money is an integer number of minor units** with its currency, never
>   a `double`; budget dates are a calendar date type, never `DateTime`.
> - **Derived values are never stored**: spent, upcoming, available and
>   left to allocate are computed from the transactions each time, which
>   keeps the upcoming sync simple.
> - **Recurring postings have deterministic IDs**, so two devices creating
>   the same subscription payment create the same row.
> - **Screenshots in the README are golden files rendered by CI** from the
>   real widgets, in both languages and both themes; a check fails when
>   the screens change.
> - Riverpod for state, go_router for navigation, l10n with ARB files.
>
> The specs and architecture decision records are in `docs/`.
>
> Repository: https://github.com/FlorianRuen/Envelo
>
> I would welcome a review of the architecture, and testers (APK in the
> Releases).

### r/budget (English)

**Title**: I made a free envelope budgeting app with no account and no
subscription: looking for testers

> *(you)* Envelope budgeting worked for me, but every app I tried wanted an
> account and a monthly fee. Envelo is free and open source, and
> everything stays on your phone.
>
> You enter your income, split it into envelopes (rent, groceries,
> outings, subscriptions…), and they renew every period, on the 1st or on
> pay day. Subscriptions are taken from their envelope on their date. You
> add an expense in a few seconds and see what is left.
>
> It is a beta, Android only, in English and French, euros and dollars,
> and does not sync between devices yet.
>
> *(you)* I test it on my own budget.
>
> https://github.com/FlorianRuen/Envelo (the APK is under Releases)
>
> What I would like to know: does it fit the way you budget, and what is
> missing?

### Mastodon

English (under 500 characters):

> Envelo: envelope budgeting for Android. Offline, no account, no
> tracking, GPL-3.0. Split your income into envelopes, subscriptions are
> taken on their date, see what is left. Beta, looking for testers.
> https://github.com/FlorianRuen/Envelo
> #FOSS #Android #Flutter #Privacy #PersonalFinance

French (under 500 characters):

> Envelo : le budget par enveloppes sur Android. Hors ligne, sans compte,
> sans pistage, sous GPL-3.0. On répartit ses revenus en enveloppes, les
> prélèvements sont pris à leur date, on voit ce qu'il reste. Bêta, je
> cherche des testeurs.
> https://github.com/FlorianRuen/Envelo
> #LogicielLibre #Android #Budget #ViePrivée

### AlternativeTo (English)

Add Envelo as an application, then as an alternative to YNAB, Goodbudget
and Bankin'.

- **Name**: Envelo
- **Short description**: Envelope budgeting for Android. Offline, no
  account, no tracking.
- **Description**: Envelo helps you give every euro or dollar a job. Split
  your income into envelopes that renew every period, on the 1st of the
  month or on pay day. Subscriptions and direct debits are taken from
  their envelope on their date. Add an expense in seconds and see what is
  left, in total and per envelope. Start from a bank export (OFX or CSV),
  read on your phone. Everything works offline, with no account, no ads
  and no analytics. Free software under GPL-3.0. Beta, Android only.
- **License**: Open source, free
- **Platforms**: Android
- **Tags**: budget, envelope-budgeting, personal-finance, privacy,
  offline, open-source
- **Website**: https://github.com/FlorianRuen/Envelo

## Repository requests

Requests to app repositories, decided in
[ADR 0015](adr/0015-izzyondroid-and-f-droid.md). Like posts, they are
made by the maintainer from their own account. Record each one here with
its date, link and answer.

| Repository | Where | What | Status |
| --- | --- | --- | --- |
| IzzyOnDroid | <https://codeberg.org/IzzyOnDroid/repodata/issues> | whether an app written with an AI agent can be listed | not asked |
| F-Droid | merge request to `fdroiddata` | inclusion, with an exception to the six months | after the opt-in update check ships |

### IzzyOnDroid (English)

A question before a request for inclusion: their policy says they reject
apps made in part with generative AI tools. The update check is opt-in
since version 0.8.0 (spec 0020): send this once that version is released.
Fill in their issue template if they ask for one; the fields
are not confirmed.

**Title**: Question before an inclusion request: Envelo, written with an
AI coding agent

> Hello,
>
> I would like to ask whether Envelo could be listed in IzzyOnDroid, before
> I make a formal request. Your inclusion policy says you are strongly
> opposed to apps made in part with generative AI tools, and Envelo is: I
> would rather ask than hide it.
>
> **The app**: Envelo (`io.github.florianruen.envelo`), envelope budgeting
> for Android. Offline, no account, no ads, no analytics, no crash
> reporting, no Google Play Services. GPL-3.0. Flutter.
> https://github.com/FlorianRuen/Envelo
>
> **How it is built**: I develop it alone with an AI coding agent (Claude
> Code), which writes most of the code and the documents. I decide what
> the app does, review every pull request and test the app on my phone.
> Each feature starts with a written spec, decisions that are costly to
> reverse are recorded as ADRs, and the budget rules are covered by tests;
> all of it is in the repository (`docs/specs`, `docs/adr`, `AGENTS.md`).
> The commits say which ones the agent co-wrote.
>
> **Ready for your rules**: signed APKs per ABI (about 25 MB) on GitHub
> Releases, tags `vX.Y.Z`, fastlane metadata in English and French. The
> in-app update check is opt-in and off by default since version 0.8.0:
> the app asks once, saying that new versions come from GitHub Releases
> and not from the store it was installed from, and makes no network call
> before the person says yes. It can be turned off in Settings.
>
> Would an app made this way be accepted? If not, no problem, thank you
> for reading.
