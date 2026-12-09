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
flutter analyze app packages/envelo_core packages/envelo_data
(cd packages/envelo_core && dart test)
(cd packages/envelo_data && dart test)
(cd app && flutter test)
```

CI also renders the screenshots of the main screens and fails when a screen
changed without its images: commit the images CI provides, as
[docs/screenshots/README.md](docs/screenshots/README.md) explains.

## Dependencies

[Renovate](https://docs.renovatebot.com/) opens pull requests to update
dependencies; its Dependency Dashboard is an issue of this repository.

The workspace has a single `pubspec.lock`, at the root, and Renovate does
not update it when it changes a `pubspec.yaml` in `app/` or `packages/`. CI
runs `flutter pub get --enforce-lockfile`, so such a pull request fails at
"Get dependencies, as locked". To fix it, on the pull request's branch:

```sh
flutter pub get        # at the root: updates pubspec.lock
git commit pubspec.lock -m "chore(deps): update pubspec.lock"
```

After that commit, Renovate no longer rebases the branch by itself: tick
its rebase box on the Dependency Dashboard if `main` moves on.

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
