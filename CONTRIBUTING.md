# Contributing to Envelo

Thanks for your interest! Bug reports, ideas, translations, documentation and
code are all welcome.

## Before you start

- Read the [architecture decisions](docs/adr/README.md): they explain the
  budget model and why things are the way they are.
- For anything bigger than a small fix, open an issue first so we can agree
  on the approach. New features are described in a
  [spec](docs/specs/README.md) before they are built.
- Every pull request links its issue: `Closes #123` when it finishes it,
  `Refs #123` when it is one step. Issues carry labels (`bug`,
  `enhancement`, `design`, `needs decision`…) and, once planned, a
  milestone: see [AGENTS.md](AGENTS.md#issues-and-labels).
- Coding agents, and anyone resuming the work: read [AGENTS.md](AGENTS.md)
  for the workflow, and the "Now" section of the
  [roadmap](docs/ROADMAP.md) for where things stand.

## Project layout

```
app/                    Flutter application (Android, desktop, web)
  lib/l10n/             translations (ARB files)
  lib/src/              screens, theme, navigation, state
  test_screenshots/     screenshots of the main screens (docs/screenshots/)
packages/envelo_core/   budgeting domain in pure Dart: money, dates,
                        periods, recurring rules, budget engine
packages/envelo_data/   SQLite storage (drift): schema, repository, backups
packages/envelo_import/ bank exports (CSV, OFX) read into statement lines
tool/                   scripts run by the workflows (release notes), tested
docs/                   roadmap, architecture decisions (adr/),
                        feature specs (specs/), user guide, releasing
.claude/skills/         Claude Code skills for the workflow in AGENTS.md
```

Business rules go in `envelo_core`, with tests. The app only displays and
edits; it does not compute budgets itself.

## Setting up

Install [Flutter](https://docs.flutter.dev/get-started/install) (stable
channel, the version of `FLUTTER_VERSION` in
[`ci.yml`](.github/workflows/ci.yml), 3.50 today), then at the repository
root:

```sh
flutter pub get                     # whole workspace
cd app && flutter run               # Android device/emulator, or -d linux, -d chrome
```

## Checks

CI runs these on every pull request; run them before pushing:

```sh
dart format .                                   # at the root
flutter analyze app packages/envelo_core packages/envelo_data packages/envelo_import tool
(cd packages/envelo_core && dart test)
(cd packages/envelo_data && dart test)
(cd packages/envelo_import && dart test)
(cd app && flutter test)
(cd tool && dart test)
```

CI also renders the screenshots of the main screens and fails when a screen
changed without its images: commit the images CI provides, as
[docs/screenshots/README.md](docs/screenshots/README.md) explains.

## Dependencies

[Renovate](https://docs.renovatebot.com/) opens pull requests to update
dependencies; its Dependency Dashboard is an issue of this repository.

Renovate proposes a version three days after its release at the earliest, to
leave time for a broken or malicious one to be withdrawn (the JDK is the
exception: Renovate does not know its release dates).

Renovate merges its pull requests by itself, major updates included, once
every check is green: also the ones `main` does not require, such as
Screenshots. A red one waits for a person. `main` requires an approval, which
the [renovate-approve](https://github.com/apps/renovate-approve) GitHub app
gives to the pull requests Renovate may merge. Updates held on the Dependency
Dashboard still wait there to be ticked.

The workspace has a single `pubspec.lock`, at the root, and Renovate does
not update it when it changes a `pubspec.yaml` in `app/` or `packages/`. The
[Renovate lock file](.github/workflows/renovate-lock.yml) workflow does: it
runs [`tool/update_lock.sh`](tool/update_lock.sh) on Renovate's branch, commits
`pubspec.lock` and starts CI again. The script takes the version Renovate chose,
not a newer one; packages that only come with another one get the version pub
chooses, whatever its age. The CI run of Renovate's own commit fails at "Get dependencies, as
locked": only the run of the last commit counts.

If you push your own commit to a Renovate branch, Renovate no longer updates
or rebases it: tick its rebase box on the Dependency Dashboard to start over,
which drops your commit.

## Changing the database schema

The schema lives in `packages/envelo_data/lib/src/database.dart`; the
generated `database.g.dart` is committed. After editing the tables:

1. bump `schemaVersion` and write the migration step;
2. run `dart run build_runner build` then
   `dart run drift_dev make-migrations` in `packages/envelo_data`, which
   saves the new schema in `drift_schemas/` and generates migration tests;
3. commit everything, generated files included. CI fails if the generated
   code is out of date.

Never edit a released migration: people's databases already went through
it.

## Translations

Strings live in `app/lib/l10n/app_<language>.arb`. English (`app_en.arb`) is
the template: add a new string there first, with a `@description`, then in
the other languages. `flutter gen-l10n` (or `flutter run`) regenerates the
Dart code.

To add a language, copy `app_fr.arb` to `app_<code>.arb`, translate the
values and add the language to `SettingsScreen.languages`.

## Changelog

[CHANGELOG.md](CHANGELOG.md) and [CHANGELOG.fr.md](CHANGELOG.fr.md) say
what changed in each version for the people who use Envelo; the release
notes, and the app's "What's new", are built from them
([spec 0007](docs/specs/0007-release-notes-changelog.md)).

- A pull request that changes something people see or do in the app (a
  feature, a visible fix, a change of wording that matters, a new
  permission) adds **one bullet** under `## Unreleased` in `CHANGELOG.md`
  **and** under `## Pas encore publié` in `CHANGELOG.fr.md`, saying the
  same thing.
- Write it for people, not developers: what they can now do or see, in
  their words, with an example where it helps ("before saving you see
  what will be left in the envelope: '€18.20 left in Groceries'"). Fixes
  start with `Fix:` / `Correction :`.
- Plain text and `**bold**` only: no links, no images, no headings, no
  `---` line. The app shows exactly that.
- Refactors, tests, CI, dependency updates and documentation add nothing.
  When such a pull request touches `app/lib/` or `packages/*/lib/`, give
  it the `no changelog` label.
- The **Changelog** check fails a pull request that changes `app/lib/` or
  `packages/*/lib/` without both files (unless it has the label), and any
  pull request that changes only one of the two.
- The headline of a version and its paragraph for people already using
  Envelo are written in the release pull request
  ([docs/RELEASING.md](docs/RELEASING.md)).

## Releases

Releases are signed APKs on GitHub Releases, built by a workflow when a
`vX.Y.Z` tag is pushed. See [docs/RELEASING.md](docs/RELEASING.md) for the
signing key, the secrets and how to cut a release.

## Commits and pull requests

- Use [Conventional Commits](https://www.conventionalcommits.org/):
  `feat: …`, `fix: …`, `docs: …`, `refactor: …`, `test: …`, `chore: …`.
- Keep pull requests focused on one change, with tests for new behaviour.
- Money is always `Money` (integer cents), dates are always `CalendarDate`.
  Never `double` for amounts. See [ADR 0002](docs/adr/0002-money-and-dates.md).

## License

By contributing, you agree that your contributions are licensed under the
[GPL-3.0-only](LICENSE) license, like the rest of the project.

Please follow our [code of conduct](CODE_OF_CONDUCT.md).
