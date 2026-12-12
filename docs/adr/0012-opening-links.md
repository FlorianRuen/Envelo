# 0012. Web links open in another app, with url_launcher

- Status: Accepted
- Date: 2026-12-12

## Context

Settings gets pages that point to the web
([spec 0014](../specs/0014-settings-data-support-about.md)): report a
bug and suggest a feature with the GitHub issue forms, star the
repository, read the user guide and the source code. Today Envelo cannot
open a link at all: Flutter has no API for it, and the app has no plugin
that does. The only Android code of our own is the method channel of the
updater in `MainActivity.kt`, which already starts an `ACTION_VIEW`
intent, to hand a downloaded APK to the installer
([ADR 0006](0006-distribution-and-updates.md)).

The constraints:

- **Privacy.** Envelo makes no network call except the release check
  (ADR 0006); a new one needs an ADR. Opening a page must not become a
  way for Envelo to load web content, and a link must not carry budget
  data.
- **Dependencies.** GPL-3.0 compatible, maintained, no Google Play
  Services ([ADR 0007](0007-license.md), AGENTS.md).
- **Platforms.** Android today; Linux, Windows and macOS later (#54),
  and the web (#55).

## Options

1. **`url_launcher`** (BSD-3-Clause, published by flutter.dev and
   maintained by the Flutter team; 6.3.3 in October 2026, its Android
   part `url_launcher_android` 6.3.35 in November 2026). On Android,
   `launchUrl` with `LaunchMode.externalApplication` starts an
   `ACTION_VIEW` intent and returns `false` when no app can open it. Its
   Android part depends on AndroidX only (`core`, `annotation`,
   `browser` for Custom Tabs), no Play Services, and declares an
   unexported `WebViewActivity` used only by the in-app modes. Android
   11 and later need `<queries>` entries only for `canLaunchUrl` and
   `supportsLaunchMode`, not for `launchUrl`. It has Linux, Windows,
   macOS and web implementations, for #54 and #55.
2. **A method in Envelo's own channel**: about twenty lines of Kotlin in
   `MainActivity.kt` starting an `ACTION_VIEW` intent, no dependency. But
   each later platform needs its own code (`xdg-open`, `ShellExecute`,
   `open`, `window.open`), written and maintained by us, and the
   failure cases (no browser, a work profile that blocks it) are ours to
   find.
3. **No link: show the address to copy.** No dependency, no code, but
   people have to copy a long address with query parameters into a
   browser by hand, on a phone. Few would report a bug that way.

## Decision

- **Option 1**: `url_launcher`, in `app/` only. Recommended by the agent,
  accepted in advance by the maintainer, to review after testing
  (2026-12-12).
- **Always `LaunchMode.externalApplication`.** The page opens in another
  app: the browser, or the GitHub app when it is installed and handles
  github.com links. The in-app modes (WebView, Custom Tabs) are not
  used: the WebView would load the page inside Envelo's process, and a
  Custom Tab looks like part of Envelo. People see that they left the
  app.
- **No `canLaunchUrl`, no `<queries>` in the manifest.** Envelo calls
  `launchUrl` and handles `false` or an error: a message says no app can
  open the link, with an action that copies the address to the
  clipboard (Flutter's `Clipboard`, no dependency).
- **Opening a link is not a network call by Envelo.** Envelo hands an
  address to another app through Android; that app loads it, with its own
  connection, cookies and account. ADR 0006's rule stands: the release
  check is still Envelo's only network call. No permission is added.
- **What a link may carry.** Every address is a constant written in one
  place in `app/`, pointing to `https://github.com/FlorianRuen/Envelo`.
  The only value Envelo adds is the **app version** (in the bug report
  form, and in the user guide's address to match the installed version,
  spec 0014). Never an amount, a name, an envelope, a payee, a date of
  the budget or a device identifier. A link that would carry anything
  else needs a spec that says so, and this ADR's rule changed by a new
  one.
- **Links are opened only when the person taps them.** Nothing is opened
  at start, after an update or in the background.

## Consequences

- One new dependency, with its platform packages and `androidx.browser`
  pulled by Gradle. Renovate keeps it up to date like the others.
- The merged manifest gains the plugin's unexported `WebViewActivity`,
  never started.
- The desktop builds (#54) and the web version (#55) open links with the
  same call; their pages need no other code.
- Envelo depends on GitHub for bug reports and suggestions: people need a
  GitHub account to file one, as today. A store build (Google Play,
  F-Droid) keeps the links: they point to the project, not to a
  download.
- The updater's channel in `MainActivity.kt` is left as it is: it hands a
  file to the installer, which `url_launcher` does not do.
