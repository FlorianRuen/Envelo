<div align="center">

<!-- The logo is rendered from the app's code (spec 0005, docs/screenshots/README.md). -->
<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/wordmark-dark.png">
    <img src="docs/brand/wordmark-light.png" height="64" alt="Envelo">
  </picture>
</h1>

**Open-source envelope budgeting. Offline, no account, no tracking.**

<sub><b>English</b> · <a href="README.fr.md">Français</a></sub>

</div>

> [!NOTE]
> **Envelo is in beta and looks for testers.** The Android app does
> everything below. Screens and wording may still change between versions,
> and sync between devices is not there yet. [Install it](#install), use it
> for a month or two, and [tell us what you think](#give-feedback).

<!-- Screenshots rendered by CI from the app (docs/screenshots/README.md). -->
<table>
  <tr>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/en/light/home.png" width="160" alt="Home screen"><br>
      <sub>Home: what is left, in total and per envelope</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/en/light/envelopes.png" width="160" alt="Envelopes list"><br>
      <sub>Envelopes that renew every period</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/en/light/add-expense.png" width="160" alt="Adding an expense"><br>
      <sub>An expense in a few seconds</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/en/light/recurring.png" width="160" alt="Recurring payments"><br>
      <sub>Subscriptions taken automatically</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/en/dark/home.png" width="160" alt="Home screen in the dark theme">
    </td>
  </tr>
</table>

## What it does

Envelo helps you give every euro (or dollar) a job, without the busywork.

- **Set your budget once.** Enter your household's income and split it into
  envelopes: 800 € rent, 200 € groceries, 150 € outings, 100 € TV
  subscriptions… Envelopes renew by themselves every period: allocations
  stay, spending starts again from zero.
- **Your period, your pay day.** Periods start on the 1st of the month or on
  the day you get paid.
- **Subscriptions on autopilot.** Netflix on the 5th, the gym on the 10th:
  recurring payments are taken from their envelope automatically on their
  date, and show as upcoming until then.
- **Add an expense in seconds.** Amount, envelope, done.
- **Start from your bank's export.** Give it two or three months of your
  current account, as OFX or CSV: it proposes amounts for your envelopes,
  the recurring payments it finds and your income. The file is read on your
  phone.
- **See what is left.** In total, per envelope, and per day until the next
  period on each envelope's screen.
- **Light and dark themes**, French and English, euros and dollars.
- **Your data stays yours.** Everything works offline. Optional sync between
  your phone and your computer through your own Google Drive, end-to-end
  encrypted (coming in phase 2).

## Why Envelo

Envelope budgeting is the method of apps like YNAB or Goodbudget. Envelo
keeps the method, with a few promises:

- **No account, no server.** Your budget is stored on your phone. There is
  nothing to sign up for.
- **No tracking.** No analytics, no crash reporting, no ads. The only
  connection the app makes is to look for a new version on GitHub, if you
  turn it on.
- **No subscription.** Envelo is free, and free software (GPL-3.0): anyone
  can read the code, check what it does and build it.
- **French and English**, euros and dollars, and bank exports from any bank
  that gives OFX or CSV (you name a CSV's columns once).

## Platforms

Android first. Linux, Windows, macOS and web share the same code and will
follow. iOS is possible later.

## Install

Envelo for Android is on
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases/latest):
take `envelo-<version>-arm64-v8a.apk`, or the `universal` APK if unsure. The app
can then offer its own updates: it asks first, and checks GitHub once a day
only if you turn it on. You can also follow releases with
[Obtainium](https://github.com/ImranR98/Obtainium), using this repository's
URL.

## Give feedback

Testers are welcome, in French or English. What helps most is to use
Envelo for real, with your own budget, for a full period or two, then:

- tell what was unclear, missing or not what you expected, with the
  [tester feedback form](https://github.com/FlorianRuen/Envelo/issues/new?template=feedback.yml);
- report what is wrong (a crash, a wrong amount) with the
  [bug report form](https://github.com/FlorianRuen/Envelo/issues/new?template=bug_report.yml).

Issues are public: use made-up amounts, never your real budget. If you
like Envelo, a star on the repository helps other people find it.

## Documentation

- [User guide](docs/USER_GUIDE.md)
- [Roadmap](docs/ROADMAP.md)
- [Architecture decisions](docs/adr/README.md)
- [Contributing](CONTRIBUTING.md)

## License

Envelo is free software, released under the
[GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`).
