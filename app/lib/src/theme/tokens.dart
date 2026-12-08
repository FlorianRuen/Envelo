/// Spacing and corner radii of the design language (spec 0002, R12, R13).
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

/// Corner radii (R13). Buttons and the main action are fully round.
abstract final class Radii {
  /// Cards, bottom sheets, dialogs.
  static const double card = 20;

  /// Fields and chips.
  static const double field = 12;
}
