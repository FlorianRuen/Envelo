import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Envelo's themes, light and dark: the "calm fintech" design language of
/// spec 0002.
///
/// Colours are set by hand rather than generated from a seed: near-neutral
/// surfaces (a warm off-white in light, near black in dark, spec 0004 R4),
/// one green-teal accent, status colours apart (R8, R9, R21). Every pair of
/// text and background colours is checked for contrast by
/// `test/theme/contrast_test.dart` (R11).
abstract final class AppTheme {
  /// The bundled typeface (R5), declared in `pubspec.yaml`.
  static const fontFamily = 'Manrope';

  /// The accent of the light theme: today's green-teal (`#1F7A68`), more
  /// vivid. Not lighter: it would fall below 4.5:1 on fields.
  static const accent = Color(0xFF0B7560);

  static ThemeData light() => _build(_lightScheme, BudgetColors.light);
  static ThemeData dark() => _build(_darkScheme, BudgetColors.dark);

  static final _lightScheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
      ).copyWith(
        primary: accent,
        onPrimary: const Color(0xFFFFFFFF),
        primaryContainer: const Color(0xFFD3EFE6),
        onPrimaryContainer: const Color(0xFF07382E),
        secondary: const Color(0xFF4E6360),
        onSecondary: const Color(0xFFFFFFFF),
        secondaryContainer: const Color(0xFFDDE7E3),
        onSecondaryContainer: const Color(0xFF17211F),
        error: const Color(0xFFB3261E),
        onError: const Color(0xFFFFFFFF),
        errorContainer: const Color(0xFFF9DEDC),
        onErrorContainer: const Color(0xFF410E0B),
        surface: const Color(0xFFF2F1ED),
        onSurface: const Color(0xFF15171A),
        onSurfaceVariant: const Color(0xFF5A605D),
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: const Color(0xFFFFFFFF),
        surfaceContainer: const Color(0xFFEDECE7),
        surfaceContainerHigh: const Color(0xFFE8E7E2),
        surfaceContainerHighest: const Color(0xFFE1E0DB),
        surfaceDim: const Color(0xFFDDDCD7),
        surfaceBright: const Color(0xFFF2F1ED),
        outline: const Color(0xFF7C827F),
        outlineVariant: const Color(0xFFD9DAD5),
      );

  static final _darkScheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF5DD3B4),
        onPrimary: const Color(0xFF00382D),
        primaryContainer: const Color(0xFF124B40),
        onPrimaryContainer: const Color(0xFFC0F2E3),
        secondary: const Color(0xFFB4C8C3),
        onSecondary: const Color(0xFF1F3330),
        secondaryContainer: const Color(0xFF2C3A3F),
        onSecondaryContainer: const Color(0xFFD6E5E1),
        error: const Color(0xFFFFB4AB),
        onError: const Color(0xFF690005),
        errorContainer: const Color(0xFF93000A),
        onErrorContainer: const Color(0xFFFFDAD6),
        surface: const Color(0xFF0D0F12),
        onSurface: const Color(0xFFF1F2F4),
        onSurfaceVariant: const Color(0xFFA5ADB6),
        surfaceContainerLowest: const Color(0xFF0A0C0E),
        surfaceContainerLow: const Color(0xFF181B20),
        surfaceContainer: const Color(0xFF1E2228),
        surfaceContainerHigh: const Color(0xFF24282F),
        surfaceContainerHighest: const Color(0xFF2C3139),
        surfaceDim: const Color(0xFF0D0F12),
        surfaceBright: const Color(0xFF30353D),
        outline: const Color(0xFF7D8690),
        outlineVariant: const Color(0xFF323A42),
      );

  static ThemeData _build(ColorScheme colors, BudgetColors budget) {
    final text = _textTheme(colors);
    final fieldShape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: BorderSide.none,
    );
    const stadium = StadiumBorder();
    const buttonSize = Size(64, 48);

    return ThemeData(
      colorScheme: colors,
      brightness: colors.brightness,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: colors.surface,
      extensions: [budget],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      // R3, R14: cards stand out by tone, without shadow or border.
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
      // R16: filled fields, no outline until focused.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHigh,
        border: fieldShape,
        enabledBorder: fieldShape,
        disabledBorder: fieldShape,
        focusedBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        errorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: fieldShape.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.l,
          vertical: Space.m,
        ),
      ),
      // Spec 0004, R3: chips are pills; the chosen one is inverted.
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? colors.onSurface
                : colors.outlineVariant,
            width: 1.5,
          ),
        ),
        color: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.onSurface : null,
        ),
        labelStyle: text.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surface
                : colors.onSurface,
          ),
        ),
        iconTheme: IconThemeData(color: colors.onSurfaceVariant, size: 18),
        checkmarkColor: colors.surface,
        showCheckmark: false,
      ),
      // Spec 0004, R3: a capsule, the chosen segment inverted.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: const WidgetStatePropertyAll(BorderSide.none),
          minimumSize: const WidgetStatePropertyAll(buttonSize),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onSurface
                : colors.surfaceContainerLow,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surface
                : colors.onSurfaceVariant,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surface
                : colors.onSurfaceVariant,
          ),
        ),
      ),
      // R13, R17: round buttons, at least 48 high (R23).
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: stadium,
          minimumSize: buttonSize,
          textStyle: text.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: stadium,
          minimumSize: buttonSize,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: stadium,
          minimumSize: buttonSize,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: stadium,
          minimumSize: buttonSize,
          textStyle: text.labelLarge,
        ),
      ),
      // R14: what floats keeps a light elevation.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        shape: stadium,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        extendedTextStyle: text.labelLarge,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.surfaceContainerHighest,
        selectedIconTheme: IconThemeData(color: colors.onSurface),
        unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
        selectedLabelTextStyle: text.labelMedium,
        unselectedLabelTextStyle: text.labelMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: Space.screen),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.field),
        ),
      ),
    );
  }

  /// The type scale of R6, in Manrope with tabular figures everywhere, so
  /// that amounts line up wherever they appear (R7).
  ///
  /// | Role | Style |
  /// | --- | --- |
  /// | Hero amount | `displaySmall`, 44 extra bold (spec 0004, R5) |
  /// | Screen title | `headlineMedium`, 30 extra bold (spec 0004) |
  /// | Title | `titleLarge`, 22 semi-bold |
  /// | Amount | `titleMedium`, 17 medium |
  /// | Body | `bodyLarge` 16, `bodyMedium` 15 |
  /// | Label | `labelMedium`, 13 medium (muted colour set by the widget) |
  static TextTheme _textTheme(ColorScheme colors) {
    const tabular = [FontFeature.tabularFigures()];
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.35,
      double letterSpacing = 0,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabular,
      color: colors.onSurface,
    );

    return TextTheme(
      displayLarge: style(57, FontWeight.w600, height: 1.1, letterSpacing: -1),
      displayMedium: style(48, FontWeight.w600, height: 1.1, letterSpacing: -1),
      displaySmall: style(
        44,
        FontWeight.w800,
        height: 1.15,
        letterSpacing: -1.2,
      ),
      headlineLarge: style(
        34,
        FontWeight.w800,
        height: 1.15,
        letterSpacing: -1,
      ),
      headlineMedium: style(
        30,
        FontWeight.w800,
        height: 1.2,
        letterSpacing: -0.8,
      ),
      headlineSmall: style(24, FontWeight.w600, height: 1.25),
      titleLarge: style(22, FontWeight.w600, height: 1.25),
      titleMedium: style(17, FontWeight.w500),
      titleSmall: style(15, FontWeight.w600),
      bodyLarge: style(16, FontWeight.w400, height: 1.45),
      bodyMedium: style(15, FontWeight.w400, height: 1.45),
      bodySmall: style(13, FontWeight.w400, height: 1.4),
      labelLarge: style(14, FontWeight.w600, letterSpacing: 0.1),
      labelMedium: style(13, FontWeight.w500, letterSpacing: 0.1),
      labelSmall: style(12, FontWeight.w500, letterSpacing: 0.2),
    );
  }
}

/// Status colours of envelopes (R9): the same meaning in both themes, tuned
/// for each. A status is also said in words or with an icon, never by
/// colour alone.
@immutable
class BudgetColors extends ThemeExtension<BudgetColors> {
  const BudgetColors({
    required this.onTrack,
    required this.nearLimit,
    required this.overspent,
  });

  static const light = BudgetColors(
    onTrack: Color(0xFF1A7340),
    nearLimit: Color(0xFF995700),
    overspent: Color(0xFFBF2F26),
  );

  static const dark = BudgetColors(
    onTrack: Color(0xFF72D69A),
    nearLimit: Color(0xFFF2B95A),
    overspent: Color(0xFFFF9389),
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
