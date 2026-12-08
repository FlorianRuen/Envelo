import 'package:material_ui/material_ui.dart';

/// One colour of the envelope palette (spec 0002, R10).
///
/// [stored] is the ARGB value saved with the envelope and synced: never
/// change it. [light] and [dark] are what the themes show, tuned so that
/// the icon stays readable on its tinted disc.
@immutable
class EnvelopeColor {
  const EnvelopeColor(this.stored, {required this.light, required this.dark});

  final int stored;
  final Color light;
  final Color dark;

  Color on(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;
}

/// The colours people can give an envelope. The first eleven are the ones
/// of phase 1, with the same stored values, so that existing envelopes keep
/// their colour.
const envelopePalette = <EnvelopeColor>[
  // Green-teal, the accent.
  EnvelopeColor(0xFF1F7A68, light: Color(0xFF0B7560), dark: Color(0xFF5DD3B4)),
  // Green.
  EnvelopeColor(0xFF2E7D32, light: Color(0xFF2E7D32), dark: Color(0xFF85D68B)),
  // Blue.
  EnvelopeColor(0xFF0277BD, light: Color(0xFF0272B5), dark: Color(0xFF72C3F2)),
  // Indigo.
  EnvelopeColor(0xFF3949AB, light: Color(0xFF3949AB), dark: Color(0xFFA2ADF2)),
  // Purple.
  EnvelopeColor(0xFF6A1B9A, light: Color(0xFF7B2FA8), dark: Color(0xFFCF9CEB)),
  // Pink.
  EnvelopeColor(0xFFAD1457, light: Color(0xFFAD1457), dark: Color(0xFFF493BC)),
  // Red.
  EnvelopeColor(0xFFC62828, light: Color(0xFFC0302B), dark: Color(0xFFFF9690)),
  // Orange.
  EnvelopeColor(0xFFEF6C00, light: Color(0xFFB45200), dark: Color(0xFFFFAC6B)),
  // Yellow.
  EnvelopeColor(0xFFF9A825, light: Color(0xFF8C6A00), dark: Color(0xFFF0CA55)),
  // Brown.
  EnvelopeColor(0xFF6D4C41, light: Color(0xFF7A5446), dark: Color(0xFFD2AE9C)),
  // Blue-grey.
  EnvelopeColor(0xFF546E7A, light: Color(0xFF546E7A), dark: Color(0xFFAABFCA)),
  // Cyan, new.
  EnvelopeColor(0xFF00838F, light: Color(0xFF00788A), dark: Color(0xFF62D3E2)),
];

/// The palette colour for a stored [argb] value: its own entry, or the
/// nearest one for a colour that is not in the palette (an old or imported
/// value). The stored value is never changed (spec 0002, Q5).
EnvelopeColor envelopePaletteColor(int argb) {
  for (final color in envelopePalette) {
    if (color.stored == argb) return color;
  }
  final target = Color(argb);
  EnvelopeColor? nearest;
  var best = double.infinity;
  for (final color in envelopePalette) {
    final candidate = Color(color.stored);
    // Weighted RGB distance ("redmean"): close enough to human perception
    // for picking among a dozen well-separated colours.
    final r = (target.r + candidate.r) / 2;
    final dr = target.r - candidate.r;
    final dg = target.g - candidate.g;
    final db = target.b - candidate.b;
    final distance = (2 + r) * dr * dr + 4 * dg * dg + (3 - r) * db * db;
    if (distance < best) {
      best = distance;
      nearest = color;
    }
  }
  return nearest!;
}
