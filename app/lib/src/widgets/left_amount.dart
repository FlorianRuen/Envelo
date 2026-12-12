import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'envelope_status.dart';
import 'money.dart';

/// What is left in an envelope, with its word, on one line (spec 0019, R5,
/// R9): "€41.60 left", "Reste 41,60 €"; overspent, the amount over without
/// a minus sign, "€22.50 over". The amount in [amountStyle], the word small
/// in [wordStyle]; both shrink together to stay on one line.
class LeftAmount extends StatelessWidget {
  const LeftAmount({
    required this.summary,
    required this.amountStyle,
    required this.wordStyle,
    this.alignment = AlignmentDirectional.centerStart,
    super.key,
  });

  final EnvelopeSummary summary;
  final TextStyle? amountStyle;
  final TextStyle? wordStyle;
  final AlignmentGeometry alignment;

  /// Stands for the amount in the message, to split it around the amount.
  static const _marker = '\u{E000}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final available = summary.available;
    final over = available.isNegative;
    final amount = money(context, over ? -available : available);
    String message(String amount) =>
        over ? l10n.envelopeCardOver(amount) : l10n.envelopeCardLeft(amount);
    final template = message(_marker);
    final at = template.indexOf(_marker);
    final before = template.substring(0, at);
    final after = template.substring(at + _marker.length);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text.rich(
        TextSpan(
          children: [
            if (before.isNotEmpty) TextSpan(text: before, style: wordStyle),
            TextSpan(text: amount, style: amountStyle),
            if (after.isNotEmpty) TextSpan(text: after, style: wordStyle),
          ],
        ),
        maxLines: 1,
        // The line is as high as the amount alone, however it is measured:
        // a row of cards takes the height its tallest card measures.
        strutStyle: amountStyle == null
            ? null
            : StrutStyle.fromTextStyle(amountStyle!, forceStrutHeight: true),
        semanticsLabel: message(amount),
      ),
    );
  }
}

/// An envelope card or a row of Envelopes as one sentence for screen
/// readers (spec 0019, R17): "Groceries, €41.60 left of €320.00, near the
/// limit"; with payments to come, "Subscriptions, €4.53 left of €45.00,
/// €26.98 to come, on track"; overspent, "Outings, €22.50 over its
/// €150.00, overspent".
String envelopeSentence(BuildContext context, EnvelopeSummary summary) {
  final l10n = AppLocalizations.of(context);
  final name = summary.envelope.name;
  final available = summary.available;
  final allocation = money(context, summary.allocated);
  final status = statusLabel(context, summary.status).toLowerCase();
  if (available.isNegative) {
    return l10n.a11yEnvelopeCardOver(
      name,
      money(context, -available),
      allocation,
      status,
    );
  }
  if (!summary.upcoming.isZero) {
    return l10n.a11yEnvelopeCardToCome(
      name,
      money(context, available),
      allocation,
      money(context, summary.upcoming),
      status,
    );
  }
  return l10n.a11yEnvelopeCard(
    name,
    money(context, available),
    allocation,
    status,
  );
}
