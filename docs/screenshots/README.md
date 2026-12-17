# Screenshots

Images of the main screens, rendered from the app's code by
[spec 0001](../specs/0001-generated-screenshots.md). They show what Envelo
looks like in the READMEs, the release notes and pull requests.

```
docs/screenshots/<language>/<theme>/<screen>.png
                  en, fr     light, dark
```

| Screen | What it shows |
| --- | --- |
| `onboarding` | First screen of the setup, fresh install |
| `home` | Home in the middle of the period (Gifts, at 0 € and not used, is not shown) |
| `home-notifications` | Home with the invitation to turn notifications on |
| `envelopes` | Envelopes list, with Gifts at 0 € under No amount |
| `envelope` | Groceries' screen, near its limit, with its transactions |
| `envelope-editor` | Editing Groceries, with the icon grid |
| `add-expense` | Adding an expense: amount typed, envelope chosen |
| `transactions` | Transactions of the period |
| `recurring` | Recurring payments in three groups: direct debits, subscriptions (renews soon, committed, no commitment) and in instalments (the washing machine, 2 payments left) |
| `recurring-editor` | Editing Video streaming |
| `recurring-instalments` | A new payment in instalments: washing machine, 400 € in 4, in Misc |
| `settings` | Settings, as after setup: Appearance (notifications off, with Turn on), Budget, Data, Envelo |
| `notifications` | Settings, Notifications, turned on: Every day, the three kinds, the day before, 9:00 |
| `household` | Household and income: Alex with the 2,400 € salary |
| `reports` | Reports: six periods, December selected, where the money went and the averages |
| `onboarding-you` | Step 1 of the quick start: first name and income typed |
| `onboarding-period` | Step 2: the period starts on the 1st |
| `onboarding-envelopes` | Step 3: the suggested envelopes for 2,400 €, no switches (Insurance, Taxes and Gifts further down the list) |
| `intro-1` to `intro-4` | The intro slides of the first launch, at the end of their animation; the fourth asks whether to look for new versions, with Not now and Turn on |
| `data-backup` | Settings, Data and backup: Import, the backups, Reset everything |
| `support` | Settings, Support: user guide, report a bug, suggest a feature, star |
| `about` | Settings, About: the mark and the version, what Envelo does, the source code |
| `import` | Settings, Data and backup, Import: the sources |
| `import-review` | The review of a made-up bank export: to check, with "Put the rest in Misc" and "Ignore the rest"; Withdrawals to create, without a checkbox; the recurring payments with their envelope |

## How they are made

- Widget tests in [`app/test_screenshots/`](../../app/test_screenshots/)
  start the real app on a phone-sized screen: 1080 × 2400 pixels at a
  2.625 pixel ratio.
- The budget is made up ([`demo_budget.dart`](../../app/test_screenshots/demo_budget.dart)):
  household "Alex", 2,400 € a month, period starting on the 1st. Today is
  always Saturday 12 December 2026, so dates and "days left" never change.
- The real fonts are loaded (Manrope from the app's assets, Roboto and
  the Material icons from the Flutter SDK). The app is an updater build
  with automatic update checks off, as on a new install; a check would
  answer "up to date" without the network.
- The app follows the system theme, as by default; the tests set the
  system to light or dark.

They are separate from the normal tests: `flutter test` does not run them.

The same folder checks every screen at 200 % text size
([`large_text_test.dart`](../../app/test_screenshots/large_text_test.dart),
spec 0002, R22): a layout that does not fit fails the check. Its images
are not committed; to look at them, from `app/`:

```sh
flutter test test_screenshots/large_text_test.dart --dart-define=LARGE_TEXT_IMAGES=true --update-goldens
```

They are written to `app/test_screenshots/large_text/`, ignored by git.
Text broken in the middle of a word or squeezed by its neighbours does
not fail the check: look at the images when a screen changes.

## When a pull request changes a screen

CI's **Screenshots** check renders every image, compresses it losslessly
(`optipng`), and compares it with the committed one. If any differs, the
check fails, names the screens, and attaches the new images as the
`screenshots` artifact of the run.

1. Open the failed run (the check's "Details"), then **Summary**, and
   download the `screenshots` artifact.
2. Replace the content of `docs/screenshots/` with it:

   ```sh
   rm -rf docs/screenshots/en docs/screenshots/fr
   unzip -o ~/Downloads/screenshots.zip -d docs/screenshots/
   ```

3. Commit the images in the pull request. GitHub's "Files changed" shows
   each changed screen before and after.

Always commit the artifact's images: images rendered on another machine
can differ by a few pixels, and they are not compressed.

## The logo and the app icon

The same check covers the images of the brand
([spec 0005](../specs/0005-logo-and-app-icon.md)). They are all drawn by
one painter, [`envelo_mark.dart`](../../app/lib/src/brand/envelo_mark.dart),
and rendered by
[`brand_test.dart`](../../app/test_screenshots/brand_test.dart):

| Image | Where |
| --- | --- |
| Legacy icon, 48 dp | `app/android/app/src/main/res/mipmap-*/ic_launcher.png` |
| Adaptive icon, foreground layer, 108 dp | `mipmap-*/ic_launcher_foreground.png` (the background is the colour `ic_launcher_background`) |
| Themed icon (Android 13+), 108 dp | `mipmap-*/ic_launcher_monochrome.png` |
| Launch screen mark, 128 dp | `drawable-*/launch_mark.png` |
| The mark, and the wordmark for GitHub's light and dark modes | `docs/brand/` |
| The icon of the app's page in F-Droid clients, 512 × 512 pixels | `fastlane/metadata/android/*/images/icon.png` |

The test also checks that the adaptive layers stay in the 66 dp circle
that no launcher mask cuts.

### F-Droid's screenshots

F-Droid clients show the screenshots of
`fastlane/metadata/android/<locale>/images/phoneScreenshots/`
([ADR 0015](../adr/0015-izzyondroid-and-f-droid.md)): Home, Envelopes,
Add expense, Recurring, Reports and Import review in the light theme, then
Home in the dark theme, numbered 1 to 7. They are copies of the images
above, written by the same test
([`screenshots_test.dart`](../../app/test_screenshots/screenshots_test.dart),
`_fastlaneScreens`). When they differ, the Screenshots check fails with
the brand images and puts them in the `brand` artifact. Unzip it at the
root of the repository, as below.

To change the mark, change the painter, never the PNGs. When the images
differ, the check fails and attaches them as the `brand` artifact. Unzip
it at the root of the repository, where its folders keep their place,
and commit the images:

```sh
unzip -o ~/Downloads/brand.zip -d .
```

## Rendering them locally

From `app/`:

```sh
flutter test test_screenshots                   # compares with the committed images
flutter test test_screenshots --update-goldens  # rewrites them
```

Useful to look at a change before pushing. A failed comparison writes the
differences to `app/test_screenshots/failures/` (ignored by git).

## Adding a screen

Add a test in `app/test_screenshots/screenshots_test.dart`, add the screen
to the table above and to spec 0001, then commit the artifact's images.
