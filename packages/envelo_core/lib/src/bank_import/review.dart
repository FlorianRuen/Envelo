import '../entities.dart';
import '../money.dart';
import '../recurring.dart';
import 'analysis.dart';
import 'proposals.dart';

/// The state of an import's review (R19, R23, R31, R32): the entries as
/// the person changed them, and the payee rules to save when it is
/// applied. Immutable: each change returns a new review.
///
/// With a [sizing] period (spec 0010, R1, R2), only its lines are in the
/// groups and placed by the group actions; the others are still there for
/// the recurring payments and the salaries.
final class ImportReview {
  ImportReview(
    List<ImportEntry> entries, {
    Map<String, String> newRules = const {},
    this.sizing,
    this.giftsEnvelopeId,
  }) : entries = List.unmodifiable(entries),
       newRules = Map.unmodifiable(newRules);

  /// The review of [lines] against the budget's [envelopes] and payee
  /// [rules] (see [analyzeImportLines]), with the Gifts envelope found in
  /// [envelopes] (spec 0016, R22). The recurring payees with no envelope
  /// are not to check: they go to the envelope of the budget's
  /// [recurringRules] they match, or to Misc for now (spec 0017, R9; see
  /// [placeRecurringPayees]).
  factory ImportReview.analyze(
    List<ImportLine> lines, {
    required List<Envelope> envelopes,
    List<PayeeRule> rules = const [],
    List<RecurringRule> recurringRules = const [],
    SizingPeriod? sizing,
  }) => ImportReview(
    placeRecurringPayees(
      analyzeImportLines(lines, envelopes: envelopes, rules: rules),
      envelopes: envelopes,
      recurringRules: recurringRules,
    ),
    sizing: sizing,
    giftsEnvelopeId: giftsEnvelopeIdIn(envelopes),
  );

  final List<ImportEntry> entries;

  /// Payee key to envelope id: the rules saved when the import is applied
  /// (R19, C6).
  final Map<String, String> newRules;

  /// The days whose lines size the envelopes; null for all of them.
  final SizingPeriod? sizing;

  /// The Gifts envelope: a line the person places there starts left out
  /// of the calculation (spec 0016, R22).
  final String? giftsEnvelopeId;

  /// The same review, with its lines sized from [sizing].
  ImportReview withSizing(SizingPeriod? sizing) => ImportReview(
    entries,
    newRules: newRules,
    sizing: sizing,
    giftsEnvelopeId: giftsEnvelopeId,
  );

  ImportReview _with(
    List<ImportEntry> entries, {
    Map<String, String>? newRules,
  }) => ImportReview(
    entries,
    newRules: newRules ?? this.newRules,
    sizing: sizing,
    giftsEnvelopeId: giftsEnvelopeId,
  );

  /// True when the line at [index] is in the sizing period (spec 0010, R2).
  bool inSizing(int index) =>
      sizing?.contains(entries[index].line.date) ?? true;

  /// Guesses not confirmed yet, for "Guesses to check" (R18).
  List<int> get guesses => [
    for (final (i, entry) in entries.indexed)
      if (entry.counts && entry.guess && inSizing(i)) i,
  ];

  /// Lines without an envelope, for "To check" (R31).
  List<int> get toCheck => [
    for (final (i, entry) in entries.indexed)
      if (entry.isToCheck && inSizing(i)) i,
  ];

  /// Card totals and own transfers, unticked (R14).
  List<int> get ignored => [
    for (final (i, entry) in entries.indexed)
      if (entry.ignored) i,
  ];

  /// Lines of the sizing period without an envelope and left out: "Ignore
  /// the rest" (spec 0016, R1, R4). They are in the Ignored group.
  List<int> get notCounted => [
    for (final (i, entry) in entries.indexed)
      if (entry.isNotCounted && inSizing(i)) i,
  ];

  /// [notCounted], one row per payee (spec 0016, R4).
  List<PayeeGroup> get notCountedGroups => _groups(notCounted);

  /// "Guesses to check", one row per payee and envelope (spec 0010, R5).
  List<PayeeGroup> get guessGroups => _groups(guesses, byEnvelope: true);

  /// "To check", one row per payee (spec 0010, R5).
  List<PayeeGroup> get toCheckGroups => _groups(toCheck);

  /// [indexes] grouped by payee key, largest total first. Lines without a
  /// key are a group each: nothing says they share a payee.
  List<PayeeGroup> _groups(List<int> indexes, {bool byEnvelope = false}) {
    final byKey = <(String, String?), List<int>>{};
    for (final index in indexes) {
      final entry = entries[index];
      final key = entry.payeeKey.isEmpty ? '#$index' : entry.payeeKey;
      (byKey[(key, byEnvelope ? entry.envelopeId : null)] ??= []).add(index);
    }
    final groups = [
      for (final MapEntry(key: (_, envelopeId), value: lines) in byKey.entries)
        PayeeGroup._(
          entries,
          [...lines]..sort(
            (a, b) => entries[b].line.date.compareTo(entries[a].line.date),
          ),
          envelopeId: envelopeId,
        ),
    ];
    groups.sort((a, b) {
      final byTotal = b.total.minor.compareTo(a.total.minor);
      if (byTotal != 0) return byTotal;
      final byPayee = a.payee.compareTo(b.payee);
      return byPayee != 0 ? byPayee : a.indexes.first - b.indexes.first;
    });
    return groups;
  }

  /// Moves the line at [index] to [envelopeId] (R19). With [always], the
  /// other lines of the same payee move too and a rule is saved for its
  /// key.
  ImportReview move(int index, String envelopeId, {bool always = true}) {
    final moved = entries[index];
    final key = moved.payeeKey;
    final sameKind = moved.kind;
    return _with(
      [
        for (final (i, entry) in entries.indexed)
          if (i == index ||
              (always &&
                  key.isNotEmpty &&
                  entry.payeeKey == key &&
                  entry.isPlaceable &&
                  entry.kind == sameKind))
            _placed(entry, envelopeId)
          else
            entry,
      ],
      newRules: {...newRules, if (always && key.isNotEmpty) key: envelopeId},
    );
  }

  /// [entry] placed by the person in [envelopeId]. Moved to another
  /// envelope, or placed from no envelope, it counts again, unless it goes
  /// to Gifts or looks yearly (spec 0016, R4, R22, R33).
  ImportEntry _placed(ImportEntry entry, String envelopeId) => entry.copyWith(
    envelopeId: envelopeId,
    source: PlacementSource.person,
    guess: false,
    leftOut: entry.envelopeId == envelopeId
        ? entry.leftOut
        : envelopeId == giftsEnvelopeId || entry.looksYearly,
  );

  /// Places the lines of a payee row (spec 0010, R6): every line at
  /// [indexes] goes to [envelopeId]. With [always], every other line of
  /// the payee goes there too, older ones included (they give the
  /// envelope of a recurring payment), and a rule is saved for its key.
  ImportReview placeLines(
    List<int> indexes,
    String envelopeId, {
    bool always = true,
  }) {
    if (indexes.isEmpty) return this;
    final key = entries[indexes.first].payeeKey;
    final rule = always && key.isNotEmpty;
    final chosen = indexes.toSet();
    return _with(
      [
        for (final (i, entry) in entries.indexed)
          if (chosen.contains(i) ||
              (rule && entry.payeeKey == key && entry.isPlaceable))
            _placed(entry, envelopeId)
          else
            entry,
      ],
      newRules: {...newRules, if (rule) key: envelopeId},
    );
  }

  /// Places every line of the payee [payeeKey] in the files in
  /// [envelopeId], older ones too, so that its recurring payment follows:
  /// a choice from a Recurring row (spec 0017, R10, R12). With [always], a
  /// rule is saved for the key; without, none is, and one chosen earlier in
  /// this review is dropped.
  ImportReview placePayee(
    String payeeKey,
    String envelopeId, {
    bool always = true,
  }) {
    if (payeeKey.isEmpty) return this;
    return _with(
      [
        for (final entry in entries)
          if (entry.payeeKey == payeeKey && entry.isPlaceable)
            _placed(entry, envelopeId)
          else
            entry,
      ],
      newRules: always
          ? {...newRules, payeeKey: envelopeId}
          : ({...newRules}..remove(payeeKey)),
    );
  }

  /// "Looks right": the guess at [index] is confirmed, with the other
  /// lines of its payee, and a rule is saved (R19).
  ImportReview confirm(int index) {
    final envelopeId = entries[index].envelopeId;
    if (envelopeId == null) return this;
    return move(index, envelopeId);
  }

  /// "Looks right" on a payee row (spec 0010, R6): its lines are
  /// confirmed in its envelope and a rule is saved.
  ImportReview confirmGroup(PayeeGroup group) {
    final envelopeId = group.envelopeId;
    if (envelopeId == null) return this;
    return placeLines(group.indexes, envelopeId);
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

  /// Leaves the lines at [indexes] out of the calculation, or back in:
  /// "Leave out of the calculation" on a payee row (spec 0010, R6).
  ImportReview leaveOutLines(List<int> indexes, {bool leftOut = true}) {
    final chosen = indexes.toSet();
    return _with([
      for (final (i, e) in entries.indexed)
        chosen.contains(i) ? e.copyWith(leftOut: leftOut) : e,
    ]);
  }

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

  /// "Put them in Misc" (R32) and "Put the rest in Misc" (spec 0010, R7):
  /// every line to check of the sizing period goes to [miscId], without a
  /// rule.
  ImportReview putToCheckIn(String miscId) => _with([
    for (final (i, entry) in entries.indexed)
      if (entry.isToCheck && inSizing(i))
        entry.copyWith(envelopeId: miscId, source: PlacementSource.misc)
      else
        entry,
  ]);

  /// "Ignore the rest" (spec 0016, R1): every line to check of the sizing
  /// period is left out of the calculation, in no envelope, without a
  /// rule. They still find recurring payments (R2). Undo with [countAgain]
  /// on the [toCheck] lines of before.
  ImportReview ignoreRest() => _with([
    for (final (i, entry) in entries.indexed)
      if (entry.isToCheck && inSizing(i))
        entry.copyWith(leftOut: true)
      else
        entry,
  ]);

  /// Undoes [ignoreRest] for the lines at [indexes] still without an
  /// envelope: they are to check again; a line placed since stays placed
  /// (spec 0016, R3, edge cases).
  ImportReview countAgain(List<int> indexes) {
    final chosen = indexes.toSet();
    return _with([
      for (final (i, entry) in entries.indexed)
        if (chosen.contains(i) && entry.isNotCounted)
          entry.copyWith(leftOut: false)
        else
          entry,
    ]);
  }

  ImportReview _replace(int index, ImportEntry entry) =>
      _with([for (final (i, e) in entries.indexed) i == index ? entry : e]);
}

/// One row of "Guesses to check" or "To check" (spec 0010, R5): the lines
/// of one payee in the sizing period.
final class PayeeGroup {
  PayeeGroup._(List<ImportEntry> entries, this.indexes, {this.envelopeId})
    : payee = entries[indexes.first].payee,
      payeeKey = entries[indexes.first].payeeKey,
      label = entries[indexes.first].line.label,
      total = Money.sum(
        indexes.map((i) => entries[i].spending),
        entries[indexes.first].line.amount.currency,
      );

  /// The payee of its latest line.
  final String payee;
  final String payeeKey;

  /// The bank's label of its latest line, as written.
  final String label;

  /// Its lines' indexes in the review, newest first.
  final List<int> indexes;

  /// What its lines spend: positive for debits.
  final Money total;

  /// For a guess, the envelope guessed.
  final String? envelopeId;

  int get count => indexes.length;
}
