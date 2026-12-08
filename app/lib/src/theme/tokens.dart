/// Spacing and corner radii of the design language (spec 0002, R12, R13,
/// and spec 0004, R2).
library;

/// Spacing, on a 4-point grid (R12).
abstract final class Space {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side margin of a screen.
  static const double screen = 16;
}

/// Corner radii (spec 0002, R13; spec 0004, R2). Buttons, pills and
/// capsules are fully round.
abstract final class Radii {
  /// Tiles, cards, bottom sheets, dialogs.
  static const double card = 26;

  /// Rows that stand alone: a setting, a group of transactions.
  static const double row = 22;

  /// Rounded squares behind an icon, for a size of 36.
  static const double iconSquare = 12;

  /// Fields and chips.
  static const double field = 12;
}
