import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:envelo_core/envelo_core.dart';
import 'package:envelo_data/envelo_data.dart';
import 'package:envelo_import/envelo_import.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../settings/app_settings.dart';

/// One file given to the bank import: its name and bytes, or pasted text.
final class BankFile {
  BankFile.bytes(this.name, List<int> this.bytes) : text = null;
  BankFile.pasted(String this.text) : name = null, bytes = null;

  final String? name;
  final List<int>? bytes;
  final String? text;

  /// The file's text, decoded (spec 0009, R4).
  String get content => text ?? decodeBankText(bytes!);

  BankExportRead read(
    Currency currency, {
    CsvMapping? mapping,
    Map<String, CsvMapping> saved = const {},
  }) => bytes != null
      ? readBankExport(bytes!, currency, mapping: mapping, savedMappings: saved)
      : readBankExportText(
          text!,
          currency,
          mapping: mapping,
          savedMappings: saved,
        );
}

/// The outcome of reading every file of an import.
sealed class FilesRead {
  const FilesRead();
}

/// Every file was read.
final class FilesReadOk extends FilesRead {
  const FilesReadOk(this.files);

  final BankFilesRead files;
}

/// The file at [index] needs its columns (R8).
final class FilesNeedMapping extends FilesRead {
  const FilesNeedMapping(this.index, this.preview);

  final int index;
  final CsvPreview preview;
}

/// The file at [index] cannot be used (R5).
final class FilesFailed extends FilesRead {
  const FilesFailed(this.index, this.problem, {this.currencyCode});

  final int index;
  final BankExportProblem problem;
  final String? currencyCode;
}

/// The lines of every file, merged (R3).
final class BankFilesRead {
  BankFilesRead({
    required this.files,
    required this.statements,
    required this.mappings,
  });

  final List<BankFile> files;
  final List<Statement> statements;

  /// The CSV mapping used for each file; null for OFX.
  final List<CsvMapping?> mappings;

  late final List<ImportLine> lines = [
    for (final line in mergeStatements(statements))
      ImportLine(
        date: line.date,
        amount: line.amount,
        label: line.label,
        merchant: line.merchant,
        category: line.category,
        parentCategory: line.parentCategory,
        bankType: line.type,
      ),
  ];

  int get notRead => statements.fold(0, (sum, s) => sum + s.notRead);

  /// The days covered: the lines, and the OFX statement bounds (R21).
  late final ImportRange? range = ImportRange.of(
    lines.map((l) => l.date),
    bounds: [
      for (final s in statements) ...[?s.start, ?s.end],
    ],
  );

  /// The first CSV file, for the review's Columns action (R31).
  int? get firstCsv {
    for (final (i, mapping) in mappings.indexed) {
      if (mapping != null) return i;
    }
    return null;
  }
}

/// Reads [files] in [currency]. [mappings] are the columns chosen for
/// some files, by index; [saved] the mappings remembered on this device.
FilesRead readFiles(
  List<BankFile> files,
  Currency currency, {
  Map<int, CsvMapping> mappings = const {},
  Map<String, CsvMapping> saved = const {},
}) {
  final statements = <Statement>[];
  final used = <CsvMapping?>[];
  for (final (i, file) in files.indexed) {
    switch (file.read(currency, mapping: mappings[i], saved: saved)) {
      case BankExportLines(:final statement, :final mapping):
        statements.add(statement);
        used.add(mapping);
      case BankExportNeedsMapping(:final preview):
        return FilesNeedMapping(i, preview);
      case BankExportFailed(:final problem, :final currencyCode):
        return FilesFailed(i, problem, currencyCode: currencyCode);
    }
  }
  return FilesReadOk(
    BankFilesRead(files: files, statements: statements, mappings: used),
  );
}

/// Reads [files] like [readFiles], with the columns remembered on this
/// device for files of the same header row (R8) and those [chosen] now.
FilesRead readFilesWithStore(
  List<BankFile> files,
  Currency currency,
  CsvMappingStore store, {
  Map<int, CsvMapping> chosen = const {},
}) {
  final mappings = {...chosen};
  for (final (i, file) in files.indexed) {
    if (mappings.containsKey(i)) continue;
    final preview = previewCsv(file.content);
    final saved = preview == null ? null : store.find(preview);
    if (saved != null) mappings[i] = saved;
  }
  return readFiles(files, currency, mappings: mappings);
}

/// The CSV mappings chosen on this device, by header row (R8). A device
/// preference: not in the budget, not synced, not in backups.
final csvMappingStoreProvider = Provider<CsvMappingStore>(
  (ref) => CsvMappingStore(ref.watch(sharedPreferencesProvider)),
);

class CsvMappingStore {
  CsvMappingStore(this._prefs);

  static const _key = 'import.csvMappings';
  final SharedPreferences _prefs;

  /// The preference key of a header row: a hash, not the header itself.
  static String keyOf(CsvPreview preview) =>
      sha256.convert(utf8.encode(preview.key)).toString().substring(0, 16);

  Map<String, Object?> get _all {
    final raw = _prefs.getString(_key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } on FormatException {
      return {};
    }
  }

  /// The saved mappings, by [CsvPreview.key] as the readers expect them.
  /// They are stored by hash, so they are looked up for [previews].
  CsvMapping? find(CsvPreview preview) =>
      CsvMapping.fromJson(_all[keyOf(preview)]);

  Future<void> save(CsvPreview preview, CsvMapping mapping) async {
    final all = _all..[keyOf(preview)] = mapping.toJson();
    await _prefs.setString(_key, jsonEncode(all));
  }
}

/// Everything the review shows, worked out from the entries as the person
/// changes them (R21 to R29). Pure: rebuilt on every change.
final class ImportProposals {
  ImportProposals({
    required ImportReview review,
    required this.range,
    required this.rule,
    required this.current,
    required this.currency,
    required this.today,
    this.envelopes = const [],
    this.allocations = const {},
    this.recurringRules = const [],
    this.incomes = const [],
    this.incomeAmounts = const [],
    this.choices = const ImportChoices(),
  }) : entries = review.entries;

  final List<ImportEntry> entries;
  final ImportRange range;
  final PeriodRule rule;
  final BudgetPeriod current;
  final Currency currency;
  final CalendarDate today;
  final List<Envelope> envelopes;
  final Map<String, Money> allocations;
  final List<RecurringRule> recurringRules;
  final List<Income> incomes;
  final List<IncomeAmount> incomeAmounts;

  /// The ticks of the review: a ticked recurring payment makes the
  /// envelope the import creates for it used (spec 0017, R6, case 2).
  final ImportChoices choices;

  /// The envelopes the ticked new recurring payments go to.
  late final List<String?> _recurringEnvelopeIds = [
    for (final p in recurring.whereType<NewRecurringProposal>())
      if (choices.recurringTicked(p)) p.candidate.envelopeId,
  ];

  /// One per envelope with lines in the sizing period, and per envelope the
  /// import creates for a ticked recurring payment: the envelopes the
  /// import creates listed here are the ones it uses, and creates (spec
  /// 0017, R6 to R8).
  late final List<EnvelopeProposal> envelopeProposals = () {
    final proposals = [
      for (final p in envelopeProposalsOf(
        entries,
        range: range,
        rule: rule,
        current: current,
        currency: currency,
        currentAllocations: allocations,
        recurringEnvelopeIds: _recurringEnvelopeIds,
      ))
        p,
    ];
    // The budget's envelopes in their order, then the ones the import
    // creates in the order of spec 0016, R20.
    final created = newImportEnvelopes.keys.toList();
    int order(String id) =>
        envelopes.where((e) => e.id == id).firstOrNull?.sortOrder ??
        (1 << 20) + (created.contains(id) ? created.indexOf(id) : 1 << 10);
    proposals.sort(
      (a, b) => order(a.envelopeId).compareTo(order(b.envelopeId)),
    );
    return proposals;
  }();

  late final List<RecurringProposal> recurring = recurringProposals(
    findRecurring(entries),
    rules: recurringRules,
    today: today,
  );

  late final List<SalaryFound> salaries = findSalaries(
    entries,
    range: range,
    rule: rule,
    current: current,
    currency: currency,
  );

  late final List<IncomeProposal> incomeChanges = incomeProposals(
    salaries,
    incomes: incomes,
    amounts: incomeAmounts,
    current: current,
  );

  late final Money? deferredCard = deferredCardHint(entries, currency);

  int get coveredPeriods => range.coveredPeriods(rule).length;

  /// The days whose lines size the envelopes (spec 0010, R1).
  late final SizingPeriod sizing = range.sizingPeriod(rule);

  /// The second summary line is shown when other lines than the sizing
  /// period's are in the files (spec 0010, R3).
  late final bool showsSizing =
      coveredPeriods > 1 || entries.any((e) => !sizing.contains(e.line.date));
}

/// The name of an envelope the import creates (spec 0009, R15; spec 0010,
/// R10; spec 0016, R19), by its id before it exists; null for any other id.
String? newImportEnvelopeName(String? id, AppLocalizations l10n) =>
    switch (id) {
      newWithdrawalsEnvelopeId => l10n.importWithdrawals,
      newTaxesEnvelopeId => l10n.templateTaxes,
      newLoansEnvelopeId => l10n.templateLoans,
      newInsuranceEnvelopeId => l10n.templateInsurance,
      newBankFeesEnvelopeId => l10n.templateBankFees,
      newCarEnvelopeId => l10n.templateCar,
      newHomeEnvelopeId => l10n.templateHome,
      newClothingEnvelopeId => l10n.templateClothing,
      newChildrenEnvelopeId => l10n.templateChildren,
      newPetsEnvelopeId => l10n.templatePets,
      newHolidaysEnvelopeId => l10n.templateHolidays,
      newGiftsEnvelopeId => l10n.templateGifts,
      _ => null,
    };

/// The envelopes an import sheet offers (spec 0017, R1, R2): those used
/// first, then the others, under "No amount".
typedef ImportSheetEnvelopes = ({List<Envelope> used, List<Envelope> notUsed});

/// [listed] (the budget's envelopes not archived, or step 3's, in their
/// order) and every envelope the import can create whose icon none of them
/// has, named by [l10n], the [used] ones first (spec 0017, R1, R2).
ImportSheetEnvelopes importSheetEnvelopes(
  List<Envelope> listed, {
  required bool Function(String id) used,
  required AppLocalizations l10n,
}) {
  final choices = importEnvelopeChoices(listed, used: used);
  Envelope envelopeOf(String id) =>
      listed.where((e) => e.id == id).firstOrNull ??
      Envelope(
        id: id,
        name: newImportEnvelopeName(id, l10n) ?? '',
        icon: newImportEnvelopes[id],
      );
  return (
    used: [for (final id in choices.used) envelopeOf(id)],
    notUsed: [for (final id in choices.notUsed) envelopeOf(id)],
  );
}

/// The lines the sheet of a Recurring row shows (spec 0017, R10): the
/// payee's lines of the sizing period, newest first, or its latest line
/// when none is in the period.
List<int> recurringSheetLines(ImportReview review, String payeeKey) {
  final lines =
      [
        for (final (i, entry) in review.entries.indexed)
          if (entry.payeeKey == payeeKey && entry.isPlaceable) i,
      ]..sort(
        (a, b) =>
            review.entries[b].line.date.compareTo(review.entries[a].line.date),
      );
  final inSizing = [
    for (final i in lines)
      if (review.inSizing(i)) i,
  ];
  return inSizing.isNotEmpty ? inSizing : lines.take(1).toList();
}

/// The icon of the budget's envelope [id], or of the one the import
/// creates under that id.
String? importEnvelopeIcon(BudgetSnapshot snapshot, String? id) =>
    snapshot.envelope(id ?? '')?.icon ?? newImportEnvelopes[id];

/// [envelopeProposals] of envelo_core, under a name the class can use.
List<EnvelopeProposal> envelopeProposalsOf(
  List<ImportEntry> entries, {
  required ImportRange range,
  required PeriodRule rule,
  required BudgetPeriod current,
  required Currency currency,
  Map<String, Money> currentAllocations = const {},
  Iterable<String?> recurringEnvelopeIds = const [],
}) => envelopeProposals(
  entries,
  range: range,
  rule: rule,
  current: current,
  currency: currency,
  currentAllocations: currentAllocations,
  recurringEnvelopeIds: recurringEnvelopeIds,
);

/// The proposals for an existing budget (R24, R26, R29).
ImportProposals proposalsFor(
  BudgetSnapshot snapshot,
  ImportReview review,
  ImportRange range,
  CalendarDate today, {
  ImportChoices choices = const ImportChoices(),
}) {
  final current = snapshot.periodOf(today);
  final summary = BudgetEngine.summarize(snapshot.data, current, today: today);
  return ImportProposals(
    review: review,
    range: range,
    rule: snapshot.periodRule,
    current: current,
    currency: snapshot.currency,
    today: today,
    envelopes: snapshot.data.envelopes,
    allocations: {
      for (final e in summary.envelopes) e.envelope.id: e.allocated,
    },
    recurringRules: snapshot.data.recurringRules,
    incomes: snapshot.data.incomes,
    incomeAmounts: snapshot.data.incomeAmounts,
    choices: choices,
  );
}

/// Which proposals are ticked: their keys, unticked ones removed (R30).
final class ImportChoices {
  const ImportChoices({
    this.untickedEnvelopes = const {},
    this.tickedEnvelopes = const {},
    this.recurring = const {},
    this.incomes = const {},
  });

  /// Envelope ids the person unticked or ticked, over the defaults.
  final Set<String> untickedEnvelopes;
  final Set<String> tickedEnvelopes;

  /// Payee keys of recurring and income proposals switched from their
  /// default.
  final Set<String> recurring;
  final Set<String> incomes;

  /// An envelope the import creates has no checkbox: it is always created
  /// (spec 0017, R7, R8).
  bool envelopeTicked(EnvelopeProposal p) =>
      isNewImportEnvelope(p.envelopeId) ||
      p.proposed != null &&
          !untickedEnvelopes.contains(p.envelopeId) &&
          (p.ticked || tickedEnvelopes.contains(p.envelopeId));

  bool recurringTicked(RecurringProposal p) =>
      p.ticked != recurring.contains(p.candidate.payeeKey);

  bool incomeTicked(IncomeProposal p) =>
      p.ticked != incomes.contains(p.salary.payeeKey);

  ImportChoices toggleEnvelope(EnvelopeProposal p) {
    final on = envelopeTicked(p);
    return ImportChoices(
      untickedEnvelopes: on
          ? {...untickedEnvelopes, p.envelopeId}
          : ({...untickedEnvelopes}..remove(p.envelopeId)),
      tickedEnvelopes: on
          ? ({...tickedEnvelopes}..remove(p.envelopeId))
          : {...tickedEnvelopes, p.envelopeId},
      recurring: recurring,
      incomes: incomes,
    );
  }

  ImportChoices toggleRecurring(RecurringProposal p) => ImportChoices(
    untickedEnvelopes: untickedEnvelopes,
    tickedEnvelopes: tickedEnvelopes,
    recurring: _toggle(recurring, p.candidate.payeeKey),
    incomes: incomes,
  );

  ImportChoices toggleIncome(IncomeProposal p) => ImportChoices(
    untickedEnvelopes: untickedEnvelopes,
    tickedEnvelopes: tickedEnvelopes,
    recurring: recurring,
    incomes: _toggle(incomes, p.salary.payeeKey),
  );

  static Set<String> _toggle(Set<String> set, String key) =>
      set.contains(key) ? ({...set}..remove(key)) : {...set, key};
}

/// What to save for the ticked proposals (R33). Every envelope the import
/// uses is created, at its proposed amount or 0, named by [l10n] (spec
/// 0010, R10; spec 0017, R8); the others are not.
ImportPlan planFor(
  ImportProposals proposals,
  ImportChoices choices,
  ImportReview review, {
  required BudgetSnapshot snapshot,
  required AppLocalizations l10n,
}) {
  final allocations = {
    for (final p in proposals.envelopeProposals)
      if (choices.envelopeTicked(p))
        p.envelopeId: p.proposed ?? Money.zero(proposals.currency),
  };
  final created = {
    for (final MapEntry(key: id, value: amount) in allocations.entries)
      if (newImportEnvelopes[id] case final icon?)
        id: EnvelopeDraft(
          name: newImportEnvelopeName(id, l10n)!,
          allocation: amount,
          icon: icon,
        ),
  };
  bool exists(String id) => !isNewImportEnvelope(id) || created.containsKey(id);
  String envelopeOf(String? id) =>
      id != null && exists(id) ? id : snapshot.defaultEnvelope.id;

  return ImportPlan(
    allocations: allocations,
    newEnvelopes: created,
    newRecurringRules: [
      for (final p in proposals.recurring.whereType<NewRecurringProposal>())
        if (choices.recurringTicked(p))
          RecurringRuleDraft(
            name: p.candidate.payee,
            envelopeId: envelopeOf(p.candidate.envelopeId),
            // Yearly for a yearly payment seen once (spec 0016, R32).
            frequency: p.candidate.frequency,
            dayOfMonth: p.candidate.dayOfMonth,
            monthOfYear: p.candidate.monthOfYear,
            startDate: p.startDate,
            prices: [Effective(p.startDate, p.candidate.amount)],
            payeeKey: p.candidate.payeeKey,
            // A Subscriptions keyword, or an envelope of subscriptions,
            // internet or phone; never insurance, loans, taxes or bank fees
            // (spec 0016, R8); never instalments (spec 0018, R26).
            kind: p.candidate.kindIn(
              importEnvelopeIcon(snapshot, envelopeOf(p.candidate.envelopeId)),
            ),
          ),
    ],
    newPrices: [
      for (final p in proposals.recurring.whereType<NewPriceProposal>())
        if (choices.recurringTicked(p))
          ImportPriceChange(
            ruleId: p.rule.id,
            from: p.from,
            amount: p.newPrice,
            payeeKey: p.candidate.payeeKey,
          ),
    ],
    incomeAmounts: [
      for (final p in proposals.incomeChanges.whereType<IncomeAmountProposal>())
        if (choices.incomeTicked(p))
          ImportIncomeChange(
            incomeId: p.income.id,
            amount: p.newAmount,
            payeeKey: p.salary.payeeKey,
          ),
    ],
    newIncomes: [
      for (final p in proposals.incomeChanges.whereType<NewIncomeProposal>())
        if (choices.incomeTicked(p))
          ImportNewIncome(
            label: p.salary.payee,
            amount: p.salary.amount,
            payDay: p.salary.payDay,
            memberId: snapshot.members.firstOrNull?.id,
            payeeKey: p.salary.payeeKey,
          ),
    ],
    payeeRules: {
      for (final MapEntry(:key, :value) in review.newRules.entries)
        if (exists(value)) key: value,
    },
  );
}
