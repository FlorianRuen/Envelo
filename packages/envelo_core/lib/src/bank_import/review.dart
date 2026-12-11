import 'analysis.dart';

/// The state of an import's review (R19, R23, R31, R32): the entries as
/// the person changed them, and the payee rules to save when it is
/// applied. Immutable: each change returns a new review.
final class ImportReview {
  ImportReview(
    List<ImportEntry> entries, {
    Map<String, String> newRules = const {},
  }) : entries = List.unmodifiable(entries),
       newRules = Map.unmodifiable(newRules);

  final List<ImportEntry> entries;

  /// Payee key to envelope id: the rules saved when the import is applied
  /// (R19, C6).
  final Map<String, String> newRules;

  /// Guesses not confirmed yet, for "Guesses to check" (R18).
  List<int> get guesses => [
    for (final (i, entry) in entries.indexed)
      if (entry.counts && entry.guess) i,
  ];

  /// Lines without an envelope, for "To check" (R31).
  List<int> get toCheck => [
    for (final (i, entry) in entries.indexed)
      if (entry.isToCheck) i,
  ];

  /// Card totals and own transfers, unticked (R14).
  List<int> get ignored => [
    for (final (i, entry) in entries.indexed)
      if (entry.ignored) i,
  ];

  /// Moves the line at [index] to [envelopeId] (R19). With [always], the
  /// other lines of the same payee move too and a rule is saved for its
  /// key.
  ImportReview move(int index, String envelopeId, {bool always = true}) {
    final moved = entries[index];
    final key = moved.payeeKey;
    final sameKind = moved.kind;
    return ImportReview(
      [
        for (final (i, entry) in entries.indexed)
          if (i == index ||
              (always &&
                  key.isNotEmpty &&
                  entry.payeeKey == key &&
                  entry.isPlaceable &&
                  entry.kind == sameKind))
            entry.copyWith(
              envelopeId: envelopeId,
              source: PlacementSource.person,
              guess: false,
            )
          else
            entry,
      ],
      newRules: {...newRules, if (always && key.isNotEmpty) key: envelopeId},
    );
  }

  /// "Looks right": the guess at [index] is confirmed, with the other
  /// lines of its payee, and a rule is saved (R19).
  ImportReview confirm(int index) {
    final envelopeId = entries[index].envelopeId;
    if (envelopeId == null) return this;
    return move(index, envelopeId);
  }

  /// "They look right": every guess confirmed (R32).
  ImportReview confirmAllGuesses() {
    var review = this;
    for (final index in guesses) {
      if (review.entries[index].guess) review = review.confirm(index);
    }
    return review;
  }

  /// Leaves the line at [index] out of the calculation, or back in (R23).
  ImportReview leaveOut(int index, {bool leftOut = true}) =>
      _replace(index, entries[index].copyWith(leftOut: leftOut));

  /// Ticks an ignored line back, or unticks it (R14). Ticked back, it is
  /// an expense to place.
  ImportReview setIgnored(int index, {required bool ignored}) => _replace(
    index,
    entries[index].copyWith(
      ignored: ignored,
      clearEnvelope: true,
      source: PlacementSource.none,
      guess: false,
    ),
  );

  /// "Put them in Misc": every line to check goes to [miscId], without a
  /// rule (R32).
  ImportReview putToCheckIn(String miscId) => ImportReview([
    for (final entry in entries)
      if (entry.isToCheck)
        entry.copyWith(envelopeId: miscId, source: PlacementSource.misc)
      else
        entry,
  ], newRules: newRules);

  ImportReview _replace(int index, ImportEntry entry) => ImportReview([
    for (final (i, e) in entries.indexed) i == index ? entry : e,
  ], newRules: newRules);
}
