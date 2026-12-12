# 0002. Design language: calm fintech

- Status: Implemented; R9 read with [ADR 0014](../adr/0014-near-the-limit-from-spending.md) (near the limit), see [0019](0019-home-envelope-cards.md)
- Roadmap: UI refresh, "Design language"
- ADRs: [0001](../adr/0001-flutter-monorepo.md), [0003](../adr/0003-budget-model.md)
- Date: 2026-12-07

## Problem

Envelo looks like a default Material 3 app: one colour generated from a
seed, the system font, plain lists and outlined fields. It works, but it
does not make anyone want to open it every day, and nothing says "this is
Envelo". Without shared rules, each screen redesign would invent its own
sizes, colours and spacing.

## Goals

- One visual language for every screen, written down, so that screen specs
  and pull requests only apply it.
- A "calm fintech" feel: trustworthy, airy, numbers first, quietly modern.
- Readable and accessible: WCAG 2.1 AA contrast, usable at 200 % text
  size, light and dark themes of equal quality.
- Implemented once as a theme and a small set of shared widgets in `app/`.

## Non-goals

- Redesigning each screen: separate specs (onboarding, home…), which apply
  this one.
- A logo and app icon: their own roadmap item.
- Illustrations: none in this spec; screens use icons, numbers and space.
- Desktop and web layouts: when those platforms ship. The rules here are
  for phones; they should not prevent wider layouts.

## References

Taken for an idea each, never copied: no brand assets, no look-alike.

| App | What to take |
| --- | --- |
| **Revolut**, **N26** | The amount as the hero of the screen: one big number, a short line under it, everything else secondary. |
| **Monzo** | One colour and one icon per category, used consistently everywhere the category appears. |
| **Copilot Money** | Calm typography, generous spacing, tabular figures, restrained colour; charts that feel light. |
| **Things 3** | Space and hierarchy instead of borders and dividers; gentle, purposeful motion. |
| **YNAB** | Envelope-budget vocabulary and the "what is left to assign" prompt, made friendlier. |

## Behaviour

### Principles

- **R1. Numbers first.** On a money screen, the most important amount is
  the largest text on the screen, and there is only one of it.
- **R2. Calm.** One accent colour. Status colours (on track, near limit,
  overspent) appear only where a status is shown. No gradients, no heavy
  shadows, no decorative colour.
- **R3. Space over lines.** Group with spacing and soft surfaces, not
  dividers and borders.
- **R4. Same thing, same look.** An envelope always shows its icon in its
  colour; an amount is always formatted the same way; a status always uses
  the same colour and word.

### Typography

- **R5.** One typeface for the whole app, bundled with the app (no
  download, works offline), with an open font license compatible with
  GPL-3.0 (SIL OFL), Latin with French accents, and **tabular figures** so
  that amounts line up: **Manrope**.
- **R6.** A short type scale, mapped to Material's text styles:

  | Role | Use | Size / weight (indicative) |
  | --- | --- | --- |
  | Hero amount | The one big number of a screen | 40–48, semi-bold, tabular |
  | Title | Screen and section titles | 22, semi-bold |
  | Amount | Amounts in lists and cards | 17, medium, tabular |
  | Body | Text | 15–16, regular |
  | Label | Secondary information, captions | 13, medium, muted colour |

- **R7.** Amounts always use the locale's format (1,245.30 € / 1 245,30 €)
  and tabular figures. In the hero amount only, cents are shown at a
  smaller size (1 245,30 € with ",30" smaller).

### Colour

- **R8.** Surfaces are near-neutral (a warm off-white in light, a deep
  blue-grey in dark, not pure white or black). One accent colour for
  primary actions, selection and focus: today's green-teal family
  (`#1F7A68`), made slightly brighter for the new surfaces, so that the
  app keeps its identity.
- **R9.** Status colours keep their meaning in both themes: on track
  (green), near the limit (amber, from 80 %), overspent (red). Each status
  is also said in words or with an icon, never by colour alone.
- **R10.** Envelope colours come from a fixed palette of 10 to 12 colours
  tuned for both themes, so that any envelope colour stays readable on its
  tinted background. A free colour picker is not offered.
- **R11.** Every text and icon meets WCAG AA contrast (4.5:1 for text,
  3:1 for large text and icons) in both themes.

### Shape, space, elevation

- **R12.** Spacing on a 4-point grid (4, 8, 12, 16, 24, 32). Screen side
  margins 16 (20 on wide phones).
- **R13.** Rounded corners: 20 for cards and sheets, 12 for fields and
  chips, fully round for buttons and the main action.
- **R14.** Surfaces are separated by tone, not shadow. Elevation only for
  what floats: bottom sheets, the main action button, dialogs.

### Components

- **R15.** A small set of shared widgets, used by every screen:
  - **Hero amount**: big amount, one line of context under it ("left to
    spend", "≈ 103 € per day").
  - **Envelope card**: icon in its colour on a tinted disc, name, amount
    left, a thin progress bar in the status colour, status word when not
    on track.
  - **Amount row**: label on the left, amount on the right, optional
    secondary line.
  - **Section header**: title and an optional action ("See all").
  - **Amount input**: large, centred, numeric keypad, currency shown.
  - **Empty state**: icon, one sentence, one action.
  - **Bottom sheet** for quick actions (add an expense, pick an envelope)
    instead of full screens where possible.
- **R16.** Fields are filled (soft background), not outlined.
- **R17.** One main action per screen, as a large rounded button or a
  floating button; secondary actions are text buttons or in a menu.

### Icons

- **R18.** One icon set, rounded style, used everywhere: the
  `*_rounded` Material icons built into Flutter (no new dependency).
  Envelopes use icons, not emoji (they differ between phone brands). Envelope icons are chosen from a curated list of about 40
  (today's 25, plus a few), each tied to a suggested colour.

### Motion

- **R19.** Motion explains, it does not decorate: progress bars fill when a
  screen appears, an amount counts to its new value after an expense, a
  bottom sheet slides. Durations 150–300 ms, standard easing.
- **R20.** With Android's "remove animations" setting, all motion is
  replaced by instant changes.

### Dark theme

- **R21.** Dark is designed, not inverted: its own surface tones, accent
  and envelope palette adjusted for dark backgrounds, same contrast rules.
  It follows the system setting by default; the app setting stays.

### Accessibility

- **R22.** Every screen works at 200 % system text size without text cut
  off or overlapping (amounts may wrap; the hero amount scales down to fit
  one line).
- **R23.** Touch targets are at least 48 × 48. Every icon-only button has a
  label for screen readers; an envelope card reads as "Groceries, 154 euros
  left of 320, near the limit".

### Examples

Home in light theme, period starting on the 1st, 12 December:

```
 December · 19 days left
 1 245,30 €                      ← hero amount (R1, R6)
 left to spend · ≈ 65 € per day

 Envelopes                See all
 ╭──────────────╮ ╭──────────────╮
 │ (🛒) Groceries│ │ (🎬) Outings  │  ← icon on tinted disc (R15)
 │ 154 €  left  │ │ 12 €   left  │
 │ ▓▓▓▓▓▓░░░░░  │ │ ▓▓▓▓▓▓▓▓▓▓░  │  ← amber: near the limit (R9)
 ╰──────────────╯ ╰──────────────╯
```

## Data

None new. Envelopes already store an icon key and an ARGB colour
(`Envelope.icon`, `Envelope.color` in `envelo_core`), synced as facts.
Existing colours that are not in the new palette are shown as the nearest
palette colour, without changing the stored value: no migration.

## Screens and text

This spec changes no wording. Strings added by the shared widgets (screen
reader labels):

| Key | English | French |
| --- | --- | --- |
| `a11yEnvelopeCard` | {name}, {left} left of {allocation}, {status} | {name}, il reste {left} sur {allocation}, {status} |
| `a11yProgress` | {percent} % spent | {percent} % dépensé |
| `statusOnTrack` | On track | Dans les clous |
| `statusNearLimit` | Near the limit | Bientôt à sec |
| `statusOverspent` | Overspent | Dépassée |

The status words appear on the envelope card when it is not on track
(R15) and in its screen reader label (R23).

## Edge cases

- Very large amounts (123 456 789,00 €) in the hero amount and in cards:
  shrink to fit, never cut off.
- Long envelope names: two lines in cards, then ellipsis; full name for
  screen readers.
- Negative amounts left (overspent): minus sign and status colour, plus
  the word "overspent".
- Envelopes created before this change with no icon or colour: default
  icon and the first palette colour.
- Old devices (Android 8, minimum supported): no blur or effects that need
  newer Android versions.

## Acceptance criteria

- [x] **AC1.** The chosen typeface is bundled, licensed OFL, and used by
  every text style; amounts use tabular figures.
- [x] **AC2.** Light and dark themes implement R8 to R11; an automated
  check verifies the contrast of the text and status colours against their
  backgrounds.
- [x] **AC3.** The shared widgets of R15 exist in `app/lib/src/widgets/`
  with widget tests, and the existing screens use them instead of their
  own variants.
- [x] **AC4.** The envelope palette and icon list of R10 and R18 replace the
  current ones; existing envelopes keep their stored values.
- [x] **AC5.** At 200 % text size, the screenshots of every screen show no
  cut-off or overlapping text.
- [x] **AC6.** With animations turned off, no animation plays.
- [x] **AC7.** Screen reader labels of R23 are present on envelope cards and
  progress bars.
- [x] **AC8.** The screenshots (spec 0001) of every screen are updated in
  the same pull request, light and dark.

## Open questions

None.

## Decisions

- 2026-12-07: "calm fintech" direction (maintainer), over Material 3
  Expressive and a playful style.
- 2026-12-08, answers of the maintainer, all as recommended; the
  references above are kept:
  - Q1, typeface: Manrope.
  - Q2, accent: today's green-teal family, slightly brighter.
  - Q3, hero amount: smaller cents.
  - Q4, icons: Flutter's built-in rounded Material icons.
  - Q5, existing envelope colours: nearest palette colour at display, no
    migration.
  - Q6, emoji: no, icons in the envelope's colour.
  - Q7, navigation: decided in the home screen's spec.
  - Q8, logo and app icon: a separate roadmap item.
- 2026-12-08, maintainer: the result looked too plain. Spec
  [0004](0004-modern-screens.md) adds to this language (eyebrow labels,
  larger radii, inverted pills, deeper dark backgrounds, extra bold
  amounts, a floating navigation bar), from prototypes the maintainer
  approved. Where they differ, spec 0004 wins.
- 2026-12-08, during the implementation (maintainer):
  - The light accent is `#0B7560`: as light as `#1F7A68` but more vivid.
    A lighter teal falls under 4.5:1 on fields. Shown in #38, merged.
  - Light cards are pure white on the off-white background (`#F4F3EF`):
    "not pure white" applies to the background. Shown in #38, merged.
  - Status words, short: On track / Dans les clous, Near the limit /
    Bientôt à sec, Overspent / Dépassée.
- 2026-12-08, deviations found while applying it to the screens (#40,
  to confirm by the maintainer in its review):
  - The envelope card also shows what is spent and upcoming ("278,40 €
    sur 320,00 €, dont 26,98 € à venir"), under the bar: the home list
    showed it before, and R15 did not list it.
  - The navigation bar's labels keep their size at a larger text size:
    five labels side by side, "Transactions" just fits at 100 % and breaks
    in the middle of the word above it. Icons and screen reader labels are
    unchanged.
  - At a very large text size (above 130 %), Settings puts the language
    picker under its title, and segmented buttons shrink their labels
    rather than breaking a word.
  - An icon brings its suggested colour to a new envelope until a colour
    is picked by hand; an existing envelope keeps its colour.
  - AC6 covers Envelo's own motion and page transitions. Flutter's
    built-in widgets (ink ripples, the navigation indicator) keep their
    own handling of the system setting.
- 2026-12-11, amended by [ADR 0010](../adr/0010-status-when-used-in-full.md):
  an envelope used exactly in full is on track (green), not near the
  limit (R9).

## Implementation notes

- After spec 0001: the pull request shows every screen before and after.
- `app/lib/src/theme/`: theme, colour tokens, type scale, spacing
  constants. `app/lib/src/widgets/`: shared widgets of R15. No screen
  logic changes in this work.
- Font files in `app/assets/fonts/` with their license file; declared in
  `app/pubspec.yaml`. Loaded by the screenshot tests too.
- Suggested split: (1) tokens, typeface and themes; (2) shared widgets;
  (3) applying them to existing screens without changing their layout.
  Layout changes come with each screen's own spec.
