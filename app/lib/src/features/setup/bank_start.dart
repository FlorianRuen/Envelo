import 'package:envelo_core/envelo_core.dart';
import 'package:material_ui/material_ui.dart';

import '../import/bank_import.dart';

/// The id of an envelope of the quick start, before it exists: the
/// template's icon, or a number for one the person added.
String draftEnvelopeId(String key) => 'draft:$key';

/// Misc, before it exists.
final miscDraftId = draftEnvelopeId('misc');

/// The quick start from a bank export (spec 0009, R34 to R37): the files
/// read, the review of their lines and the ticks of the recurring
/// payments, against the envelopes about to be created.
class BankStart {
  BankStart(this.files, {required List<Envelope> envelopes})
    : review = ValueNotifier(
        ImportReview.analyze(files.lines, envelopes: envelopes),
      );

  final BankFilesRead files;
  final ValueNotifier<ImportReview> review;
  ImportChoices choices = const ImportChoices();

  /// The proposals with the period [rule] chosen in the quick start (R35).
  ImportProposals proposals({
    required PeriodRule rule,
    required CalendarDate today,
    required Currency currency,
    required List<Envelope> envelopes,
  }) => ImportProposals(
    review: review.value,
    range: files.range!,
    rule: rule,
    current: rule.periodContaining(today),
    currency: currency,
    today: today,
    envelopes: envelopes,
    choices: choices,
  );

  void dispose() => review.dispose();
}
