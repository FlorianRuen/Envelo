import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/envelope_palette.dart';

/// An icon people can give an envelope (spec 0002, R18), with the palette
/// colour suggested with it.
typedef EnvelopeIconChoice = ({IconData icon, int suggestedColor});

/// Icons people can pick for an envelope, by the key stored in the database,
/// in the order they are offered. Never rename a key: it is stored and
/// synced. Rounded Material icons, built into Flutter (R18).
const envelopeIconChoices = <String, EnvelopeIconChoice>{
  // Home and bills.
  'home': (icon: Icons.home_rounded, suggestedColor: _indigo),
  'energy': (icon: Icons.bolt_rounded, suggestedColor: _yellow),
  'water': (icon: Icons.water_drop_rounded, suggestedColor: _cyan),
  'internet': (icon: Icons.wifi_rounded, suggestedColor: _blue),
  'phone': (icon: Icons.smartphone_rounded, suggestedColor: _blue),
  'insurance': (icon: Icons.shield_rounded, suggestedColor: _blueGrey),
  'taxes': (icon: Icons.account_balance_rounded, suggestedColor: _blueGrey),
  'repairs': (icon: Icons.handyman_rounded, suggestedColor: _brown),
  'furniture': (icon: Icons.chair_rounded, suggestedColor: _brown),
  // Food.
  'groceries': (icon: Icons.shopping_cart_rounded, suggestedColor: _green),
  'restaurant': (icon: Icons.restaurant_rounded, suggestedColor: _orange),
  'cafe': (icon: Icons.local_cafe_rounded, suggestedColor: _brown),
  'takeaway': (icon: Icons.takeout_dining_rounded, suggestedColor: _orange),
  // Getting around.
  // Trains, metro, buses and ride-hailing: drawn as a train so that it
  // does not look like Car beside it (spec 0016, R21). The key stays.
  'transport': (icon: Icons.train_rounded, suggestedColor: _blue),
  // Fuel, tolls, parking, garage (spec 0016, R21): the import finds the
  // envelope by it.
  'car': (icon: Icons.directions_car_rounded, suggestedColor: _blue),
  'fuel': (icon: Icons.local_gas_station_rounded, suggestedColor: _red),
  'publicTransport': (
    icon: Icons.directions_bus_rounded,
    suggestedColor: _cyan,
  ),
  'bike': (icon: Icons.pedal_bike_rounded, suggestedColor: _green),
  'parking': (icon: Icons.local_parking_rounded, suggestedColor: _blueGrey),
  'travel': (icon: Icons.flight_rounded, suggestedColor: _cyan),
  'holidays': (icon: Icons.beach_access_rounded, suggestedColor: _yellow),
  // Leisure.
  'outings': (icon: Icons.local_bar_rounded, suggestedColor: _purple),
  'tv': (icon: Icons.live_tv_rounded, suggestedColor: _purple),
  'subscriptions': (icon: Icons.subscriptions_rounded, suggestedColor: _pink),
  'leisure': (icon: Icons.sports_esports_rounded, suggestedColor: _purple),
  'cinema': (icon: Icons.movie_rounded, suggestedColor: _purple),
  'music': (icon: Icons.music_note_rounded, suggestedColor: _pink),
  'books': (icon: Icons.menu_book_rounded, suggestedColor: _brown),
  'sport': (icon: Icons.fitness_center_rounded, suggestedColor: _red),
  // People and care.
  'health': (icon: Icons.favorite_rounded, suggestedColor: _red),
  'pharmacy': (icon: Icons.local_pharmacy_rounded, suggestedColor: _red),
  'beauty': (icon: Icons.spa_rounded, suggestedColor: _pink),
  'clothes': (icon: Icons.checkroom_rounded, suggestedColor: _pink),
  'shopping': (icon: Icons.shopping_bag_rounded, suggestedColor: _orange),
  'children': (icon: Icons.child_friendly_rounded, suggestedColor: _yellow),
  'pets': (icon: Icons.pets_rounded, suggestedColor: _brown),
  'education': (icon: Icons.school_rounded, suggestedColor: _indigo),
  'gifts': (icon: Icons.card_giftcard_rounded, suggestedColor: _red),
  'charity': (icon: Icons.volunteer_activism_rounded, suggestedColor: _pink),
  // Money.
  'savings': (icon: Icons.savings_rounded, suggestedColor: _teal),
  // Cash withdrawals (spec 0009, R15): the import finds the envelope by it.
  'cash': (icon: Icons.local_atm_rounded, suggestedColor: _green),
  'loans': (icon: Icons.credit_card_rounded, suggestedColor: _blueGrey),
  // Bank fees (spec 0010, R12): the import finds the envelope by it.
  'bankFees': (icon: Icons.request_quote_rounded, suggestedColor: _blueGrey),
  'misc': (icon: Icons.category_rounded, suggestedColor: _teal),
};

/// The icons alone, by key.
final envelopeIcons = <String, IconData>{
  for (final MapEntry(:key, :value) in envelopeIconChoices.entries)
    key: value.icon,
};

// Stored values of the palette (theme/envelope_palette.dart).
const _teal = 0xFF1F7A68;
const _green = 0xFF2E7D32;
const _blue = 0xFF0277BD;
const _indigo = 0xFF3949AB;
const _purple = 0xFF6A1B9A;
const _pink = 0xFFAD1457;
const _red = 0xFFC62828;
const _orange = 0xFFEF6C00;
const _yellow = 0xFFF9A825;
const _brown = 0xFF6D4C41;
const _blueGrey = 0xFF546E7A;
const _cyan = 0xFF00838F;

/// Colours people can pick for an envelope, as stored (spec 0002, R10).
final envelopeColors = [for (final color in envelopePalette) color.stored];

IconData envelopeIcon(String? key) => envelopeIcons[key] ?? Icons.mail_rounded;

/// The envelope's colour in the current theme: its palette colour, the
/// nearest one if the stored value is not in the palette, or the first one
/// if none was chosen.
Color envelopeColor(BuildContext context, int? color) {
  final entry = color == null
      ? envelopePalette.first
      : envelopePaletteColor(color);
  return entry.on(Theme.of(context).brightness);
}

/// The envelope's icon in a tinted circle, or a tinted rounded square in
/// tiles and rows (spec 0004, R11, R27).
class EnvelopeAvatar extends StatelessWidget {
  const EnvelopeAvatar({
    required this.icon,
    required this.color,
    this.size = 40,
    this.square = false,
    super.key,
  });

  EnvelopeAvatar.of(
    Envelope envelope, {
    this.size = 40,
    this.square = false,
    super.key,
  }) : icon = envelope.icon,
       color = envelope.color;

  final String? icon;
  final int? color;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final tint = envelopeColor(context, color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(size / 3) : null,
      ),
      child: Icon(envelopeIcon(icon), color: tint, size: size * 0.55),
    );
  }
}
