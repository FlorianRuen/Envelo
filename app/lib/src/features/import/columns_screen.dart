import 'package:envelo_import/envelo_import.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/tokens.dart';

/// What a column holds, as the person chooses it (spec 0009, R8).
enum ColumnRole { date, label, amount, debit, credit, unused }

/// The columns of a CSV file Envelo could not work out, or that the person
/// wants to change: the first five rows, a selector over each column, the
/// date order (spec 0009, R8). Pops with the [CsvMapping] chosen.
class ColumnsScreen extends StatefulWidget {
  const ColumnsScreen({required this.preview, super.key});

  final CsvPreview preview;

  @override
  State<ColumnsScreen> createState() => _ColumnsScreenState();
}

class _ColumnsScreenState extends State<ColumnsScreen> {
  late final List<ColumnRole> _roles;
  late DateOrder _order;
  var _tried = false;

  @override
  void initState() {
    super.initState();
    final proposed = widget.preview.proposed;
    _order = proposed?.dateOrder ?? DateOrder.dayFirst;
    _roles = [
      for (var i = 0; i < widget.preview.columnCount; i++)
        switch (i) {
          _ when proposed == null => ColumnRole.unused,
          _ when i == proposed.dateColumn => ColumnRole.date,
          _ when i == proposed.labelColumn => ColumnRole.label,
          _ when i == proposed.amountColumn => ColumnRole.amount,
          _ when i == proposed.debitColumn => ColumnRole.debit,
          _ when i == proposed.creditColumn => ColumnRole.credit,
          _ => ColumnRole.unused,
        },
    ];
  }

  int? _first(ColumnRole role) {
    final index = _roles.indexOf(role);
    return index < 0 ? null : index;
  }

  bool get _hasDate => _first(ColumnRole.date) != null;
  bool get _hasAmount =>
      _first(ColumnRole.amount) != null ||
      (_first(ColumnRole.debit) != null && _first(ColumnRole.credit) != null);

  void _setRole(int column, ColumnRole role) => setState(() {
    // One column per role, except Not used.
    if (role != ColumnRole.unused) {
      for (var i = 0; i < _roles.length; i++) {
        if (_roles[i] == role) _roles[i] = ColumnRole.unused;
      }
    }
    _roles[column] = role;
  });

  void _continue() {
    setState(() => _tried = true);
    if (!_hasDate || !_hasAmount) return;
    final amount = _first(ColumnRole.amount);
    final proposed = widget.preview.proposed;
    Navigator.pop(
      context,
      CsvMapping(
        separator: widget.preview.separator,
        headerRow: widget.preview.headerRow,
        dateColumn: _first(ColumnRole.date)!,
        // Without a label column, the date column is the label: the lines
        // are still read, and placed by hand.
        labelColumn: _first(ColumnRole.label) ?? _first(ColumnRole.date)!,
        amountColumn: amount,
        debitColumn: amount == null ? _first(ColumnRole.debit) : null,
        creditColumn: amount == null ? _first(ColumnRole.credit) : null,
        dateOrder: _order,
        merchantColumn: proposed?.merchantColumn,
        categoryColumn: proposed?.categoryColumn,
        parentCategoryColumn: proposed?.parentCategoryColumn,
        currencyColumn: proposed?.currencyColumn,
        statusColumn: proposed?.statusColumn,
      ),
    );
  }

  String _roleName(AppLocalizations l10n, ColumnRole role) => switch (role) {
    ColumnRole.date => l10n.importColumnDate,
    ColumnRole.label => l10n.importColumnLabel,
    ColumnRole.amount => l10n.importColumnAmount,
    ColumnRole.debit => l10n.importColumnDebit,
    ColumnRole.credit => l10n.importColumnCredit,
    ColumnRole.unused => l10n.importColumnUnused,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final preview = widget.preview;
    String cell(List<String> row, int i) => i < row.length ? row[i] : '';
    final errors = [
      if (_tried && !_hasDate) l10n.importNeedDate,
      if (_tried && !_hasAmount) l10n.importNeedAmount,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.importColumnsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            for (var i = 0; i < _roles.length; i++)
              Card(
                margin: const EdgeInsets.only(bottom: Space.s),
                child: Padding(
                  padding: const EdgeInsets.all(Space.m),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              i < preview.header.length &&
                                      preview.header[i].isNotEmpty
                                  ? preview.header[i]
                                  : l10n.importColumnNumber(i + 1),
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          DropdownButton<ColumnRole>(
                            value: _roles[i],
                            onChanged: (role) => _setRole(i, role!),
                            items: [
                              for (final role in ColumnRole.values)
                                DropdownMenuItem(
                                  value: role,
                                  child: Text(_roleName(l10n, role)),
                                ),
                            ],
                          ),
                        ],
                      ),
                      for (final row in preview.rows)
                        Text(
                          cell(row, i),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: Space.m),
            RadioGroup<DateOrder>(
              groupValue: _order,
              onChanged: (order) => setState(() => _order = order!),
              child: Column(
                children: [
                  RadioListTile<DateOrder>(
                    value: DateOrder.dayFirst,
                    title: Text(l10n.importDayFirst),
                  ),
                  RadioListTile<DateOrder>(
                    value: DateOrder.monthFirst,
                    title: Text(l10n.importMonthFirst),
                  ),
                ],
              ),
            ),
            for (final error in errors)
              Padding(
                padding: const EdgeInsets.only(top: Space.s),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            const SizedBox(height: Space.l),
            FilledButton(
              onPressed: _continue,
              child: Text(l10n.importContinue),
            ),
          ],
        ),
      ),
    );
  }
}
