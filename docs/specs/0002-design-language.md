# 0002. Design language: calm fintech

- Status: Draft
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
- A logo and app icon: they deserve their own item (Q8).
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
  that amounts line up (Q1).
- **R6.** A short type scale, mapped to Material's text styles:

  | Role | Use | Size / weight (indicative) |
  | --- | --- | --- |
  | Hero amount | The one big number of a screen | 40–48, semi-bold, tabular |
  | Title | Screen and section titles | 22, semi-bold |
  | Amount | Amounts in lists and cards | 17, medium, tabular |
  | Body | Text | 15–16, regular |
  | Label | Secondary information, captions | 13, medium, muted colour |

- **R7.** Amounts always use the locale's format (1,245.30 € / 1 245,30 €)
  and tabular figures. Cents are shown at a smaller size in the hero
  amount only (Q3).

### Colour

- **R8.** Surfaces are near-neutral (a warm off-white in light, a deep
  blue-grey in dark, not pure white or black). One accent colour for
  primary actions, selection and focus (Q2).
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

- **R18.** One icon set, rounded style, used everywhere: Material's
  rounded icons (Q4). Envelope icons are chosen from a curated list of about 40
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
palette colour, without changing the stored value (Q5).

## Screens and text

This spec changes no wording. Strings added by the shared widgets (screen
reader labels):

| Key | English | French |
| --- | --- | --- |
| `a11yEnvelopeCard` | {name}, {left} left of {allocation}, {status} | {name}, il reste {left} sur {allocation}, {status} |
| `a11yProgress` | {percent} % spent | {percent} % dépensé |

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

- [ ] **AC1.** The chosen typeface is bundled, licensed OFL, and used by
  every text style; amounts use tabular figures.
- [ ] **AC2.** Light and dark themes implement R8 to R11; an automated
  check verifies the contrast of the text and status colours against their
  backgrounds.
- [ ] **AC3.** The shared widgets of R15 exist in `app/lib/src/widgets/`
  with widget tests, and the existing screens use them instead of their
  own variants.
- [ ] **AC4.** The envelope palette and icon list of R10 and R18 replace the
  current ones; existing envelopes keep their stored values.
- [ ] **AC5.** At 200 % text size, the screenshots of every screen show no
  cut-off or overlapping text.
- [ ] **AC6.** With animations turned off, no animation plays.
- [ ] **AC7.** Screen reader labels of R23 are present on envelope cards and
  progress bars.
- [ ] **AC8.** The screenshots (spec 0001) of every screen are updated in
  the same pull request, light and dark.

## Open questions

- **Q1. Typeface.** Candidates, all OFL with tabular figures:
  **Inter** (neutral, very readable, the safe choice), **Manrope** (rounder
  and warmer, more "friendly fintech"), **Plus Jakarta Sans** (modern,
  slightly geometric). Recommendation: Manrope for the calm-but-friendly
  feel; Inter if you prefer maximum neutrality.
- **Q2. Accent colour.** Keep today's green-teal (`#1F7A68`), associated
  with money without being the bank-app blue, or change it?
  Recommendation: keep the teal family, slightly brighter for the new
  surfaces, so that the app keeps its identity.
- **Q3. Cents in the hero amount.** Smaller cents (1 245,30 € with ",30"
  smaller), cents hidden there (1 245 €), or same size? Recommendation:
  smaller cents.
- **Q4. Icon set.** Material's rounded icons (the `*_rounded` variants
  built into Flutter: no new dependency), Material Symbols Rounded (more
  icons and weights, but a package or a font to add), or today's outlined
  icons? Recommendation: Flutter's built-in rounded icons.
- **Q5. Existing envelope colours.** Show the nearest palette colour
  (stored value unchanged), or migrate stored colours to the palette once?
  Recommendation: nearest at display, no migration.
- **Q6. Emoji instead of icons** for envelopes, as some budget apps do?
  Recommendation: no, icons in the envelope's colour look calmer and
  consistent; emoji differ between phone brands.
- **Q7. Navigation.** Keep the bottom bar with Home, Envelopes,
  Transactions, Recurring and Settings, or move to Home, Envelopes,
  Activity (transactions and recurring together) with Settings reached
  from Home? Recommendation: decide in the home spec, not here.
- **Q8. Logo and app icon** in the same effort? Recommendation: a separate
  roadmap item, after this spec.

## Decisions

- 2026-12-07: "calm fintech" direction (maintainer), over Material 3
  Expressive and a playful style. References are proposed here for the
  maintainer to keep or drop.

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
