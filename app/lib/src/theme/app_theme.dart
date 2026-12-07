import 'package:material_ui/material_ui.dart';

/// Envelo's Material 3 themes, light and dark, built from one seed colour.
abstract final class AppTheme {
  /// Brand colour: a calm green-teal, associated with money without being
  /// the bank-app blue.
  static const seed = Color(0xFF1F7A68);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      brightness: brightness,
      extensions: [BudgetColors.of(brightness)],
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}

/// Status colours for envelopes. They keep the same meaning in both themes,
/// whatever the seed colour.
@immutable
class BudgetColors extends ThemeExtension<BudgetColors> {
  const BudgetColors({
    required this.onTrack,
    required this.nearLimit,
    required this.overspent,
  });

  factory BudgetColors.of(Brightness brightness) =>
      brightness == Brightness.light
      ? const BudgetColors(
          onTrack: Color(0xFF2E7D32),
          nearLimit: Color(0xFFB26A00),
          overspent: Color(0xFFC62828),
        )
      : const BudgetColors(
          onTrack: Color(0xFF81C784),
          nearLimit: Color(0xFFFFB74D),
          overspent: Color(0xFFEF9A9A),
        );

  final Color onTrack;
  final Color nearLimit;
  final Color overspent;

  @override
  BudgetColors copyWith({Color? onTrack, Color? nearLimit, Color? overspent}) =>
      BudgetColors(
        onTrack: onTrack ?? this.onTrack,
        nearLimit: nearLimit ?? this.nearLimit,
        overspent: overspent ?? this.overspent,
      );

  @override
  BudgetColors lerp(BudgetColors? other, double t) {
    if (other == null) return this;
    return BudgetColors(
      onTrack: Color.lerp(onTrack, other.onTrack, t)!,
      nearLimit: Color.lerp(nearLimit, other.nearLimit, t)!,
      overspent: Color.lerp(overspent, other.overspent, t)!,
    );
  }
}
