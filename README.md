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
> Envelo is in early development. Phase 1 (offline Android app) is complete,
> but there is no stable release yet. See the [roadmap](docs/ROADMAP.md).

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
- **See what is left.** In total, per envelope, and per day until the next
  period on each envelope's screen.
- **Light and dark themes**, French and English, euros and dollars.
- **Your data stays yours.** Everything works offline. Optional sync between
  your phone and your computer through your own Google Drive, end-to-end
  encrypted (coming in phase 2).

## Platforms

Android first. Linux, Windows, macOS and web share the same code and will
follow. iOS is possible later.

## Install

Once released, Envelo for Android is on
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases): take
`envelo-<version>-arm64-v8a.apk`, or the `universal` APK if unsure. The app
then offers its own updates. You can also follow releases with
[Obtainium](https://github.com/ImranR98/Obtainium), using this repository's
URL.

## Documentation

- [User guide](docs/USER_GUIDE.md)
- [Roadmap](docs/ROADMAP.md)
- [Architecture decisions](docs/adr/README.md)
- [Contributing](CONTRIBUTING.md)

## License

Envelo is free software, released under the
[GNU General Public License v3.0](LICENSE) (`GPL-3.0-only`).
