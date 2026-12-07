# 0001. Flutter, one codebase, pub workspace

- Status: Accepted
- Date: 2026-12-07

## Context

Envelo targets Android first, then desktop (Linux, Windows, macOS) and the
web, possibly iOS later. The project is maintained by volunteers, so one
codebase that is easy to read matters more than squeezing the last bit of
native feel out of each platform.

Options considered: Flutter, Kotlin Multiplatform with Compose Multiplatform,
React Native, a web app wrapped with Tauri or Capacitor.

## Decision

- **Flutter** for every platform. It is the only option where Android,
  desktop and web are all stable from a single UI codebase, and Material 3
  with light and dark themes comes built in. iOS uses the same code.
- **Pub workspace** (monorepo), one dependency resolution:
  - `packages/envelo_core`: the budgeting domain in pure Dart (money, dates,
    periods, envelopes, recurring rules, budget engine). No Flutter, no
    storage. Everything that computes a number lives here and is unit-tested.
  - `packages/envelo_data` (phase 1): SQLite storage with drift, versioned and
    tested migrations.
  - `packages/envelo_sync` (phase 2): see [0005](0005-sync-and-encryption.md).
  - `app/`: the Flutter application.
- **Riverpod** for state, **go_router** for navigation, **gen-l10n** with ARB
  files for translations.
- Device preferences that are not budget data (theme, language) are stored
  with `shared_preferences` and never synced.

## Consequences

- Contributors need only Dart.
- Business rules can be tested in milliseconds with `dart test`, without an
  emulator.
- The web build relies on SQLite compiled to WebAssembly, which drift
  supports. Browser storage can be evicted, so the web version is mainly
  useful together with sync.
- Building for iOS needs a Mac (or a macOS CI runner) and an Apple developer
  account to distribute.
