import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/envelope_palette.dart';

/// Icons people can pick for an envelope, by the key stored in the database.
/// Never rename a key: it is stored and synced.
const envelopeIcons = <String, IconData>{
  'home': Icons.home_outlined,
  'groceries': Icons.shopping_cart_outlined,
  'restaurant': Icons.restaurant_outlined,
  'outings': Icons.local_bar_outlined,
  'tv': Icons.live_tv_outlined,
  'subscriptions': Icons.subscriptions_outlined,
  'phone': Icons.smartphone_outlined,
  'internet': Icons.wifi,
  'energy': Icons.bolt_outlined,
  'transport': Icons.directions_car_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'health': Icons.favorite_outline,
  'sport': Icons.fitness_center_outlined,
  'clothes': Icons.checkroom_outlined,
  'children': Icons.child_friendly_outlined,
  'pets': Icons.pets_outlined,
  'gifts': Icons.card_giftcard_outlined,
  'travel': Icons.flight_outlined,
  'education': Icons.school_outlined,
  'savings': Icons.savings_outlined,
  'insurance': Icons.shield_outlined,
  'taxes': Icons.account_balance_outlined,
  'leisure': Icons.sports_esports_outlined,
  'beauty': Icons.spa_outlined,
  'misc': Icons.category_outlined,
};

/// Colours people can pick for an envelope, as stored (spec 0002, R10).
final envelopeColors = [for (final color in envelopePalette) color.stored];

IconData envelopeIcon(String? key) => envelopeIcons[key] ?? Icons.mail_outline;

/// The envelope's colour in the current theme: its palette colour, the
/// nearest one if the stored value is not in the palette, or the first one
/// if none was chosen.
Color envelopeColor(BuildContext context, int? color) {
  final entry = color == null
      ? envelopePalette.first
      : envelopePaletteColor(color);
  return entry.on(Theme.of(context).brightness);
}

/// The envelope's icon in a tinted circle.
class EnvelopeAvatar extends StatelessWidget {
  const EnvelopeAvatar({
    required this.icon,
    required this.color,
    this.size = 40,
    super.key,
  });

  EnvelopeAvatar.of(Envelope envelope, {this.size = 40, super.key})
    : icon = envelope.icon,
      color = envelope.color;

  final String? icon;
  final int? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = envelopeColor(context, color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(envelopeIcon(icon), color: tint, size: size * 0.55),
    );
  }
}
