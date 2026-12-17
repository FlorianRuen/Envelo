# 0006. GitHub Releases and in-app updates

- Status: Accepted; the daily update check (step 1) superseded by [0016](0016-update-check-with-consent.md)
- Date: 2026-12-07

## Context

The app is distributed as APK files on GitHub Releases. Asking people to go
back to GitHub, download and install every new version by hand means most of
them stay on old versions.

## Decision

- **GitHub Releases** is the main channel: one APK per CPU architecture plus
  a universal APK, with SHA-256 checksums.
- **In-app updater** (Android, GitHub build only), planned for phase 1:
  1. At most once a day, or from Settings, read the latest release from the
     GitHub API.
  2. If it is newer, show its release notes and offer to update.
  3. Download the APK for the device's architecture and check its SHA-256.
  4. Hand it to the Android installer. Android asks once to allow Envelo to
     install apps, then one confirmation tap per update. That is an Android
     safeguard and is not worked around.
- Every release is signed with the **same key**, kept in GitHub Actions
  secrets with an offline backup. Losing it would make updates impossible.
- The updater is turned off in builds for stores that forbid self-updates
  (Google Play) or sign the APK themselves (F-Droid).
- The README also points to Obtainium, which follows GitHub releases.
- No dependency on Google Play Services is mandatory, to keep F-Droid
  possible later.

## Consequences

- The app needs the `REQUEST_INSTALL_PACKAGES` and network permissions in the
  GitHub build.
- iOS cannot update itself; it would go through the App Store or TestFlight.
