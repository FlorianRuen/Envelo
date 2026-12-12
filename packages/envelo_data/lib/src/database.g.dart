// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $BudgetSettingsTableTable extends BudgetSettingsTable
    with TableInfo<$BudgetSettingsTableTable, BudgetSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodStartDayMeta = const VerificationMeta(
    'periodStartDay',
  );
  @override
  late final GeneratedColumn<int> periodStartDay = GeneratedColumn<int>(
    'period_start_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    currency,
    periodStartDay,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('period_start_day')) {
      context.handle(
        _periodStartDayMeta,
        periodStartDay.isAcceptableOrUnknown(
          data['period_start_day']!,
          _periodStartDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartDayMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      periodStartDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}period_start_day'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BudgetSettingsTableTable createAlias(String alias) {
    return $BudgetSettingsTableTable(attachedDatabase, alias);
  }
}

class BudgetSettingsRow extends DataClass
    implements Insertable<BudgetSettingsRow> {
  final int id;
  final String currency;
  final int periodStartDay;
  final int updatedAt;
  const BudgetSettingsRow({
    required this.id,
    required this.currency,
    required this.periodStartDay,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['currency'] = Variable<String>(currency);
    map['period_start_day'] = Variable<int>(periodStartDay);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  BudgetSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return BudgetSettingsTableCompanion(
      id: Value(id),
      currency: Value(currency),
      periodStartDay: Value(periodStartDay),
      updatedAt: Value(updatedAt),
    );
  }

  factory BudgetSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      currency: serializer.fromJson<String>(json['currency']),
      periodStartDay: serializer.fromJson<int>(json['periodStartDay']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'currency': serializer.toJson<String>(currency),
      'periodStartDay': serializer.toJson<int>(periodStartDay),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  BudgetSettingsRow copyWith({
    int? id,
    String? currency,
    int? periodStartDay,
    int? updatedAt,
  }) => BudgetSettingsRow(
    id: id ?? this.id,
    currency: currency ?? this.currency,
    periodStartDay: periodStartDay ?? this.periodStartDay,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BudgetSettingsRow copyWithCompanion(BudgetSettingsTableCompanion data) {
    return BudgetSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      currency: data.currency.present ? data.currency.value : this.currency,
      periodStartDay: data.periodStartDay.present
          ? data.periodStartDay.value
          : this.periodStartDay,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetSettingsRow(')
          ..write('id: $id, ')
          ..write('currency: $currency, ')
          ..write('periodStartDay: $periodStartDay, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, currency, periodStartDay, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetSettingsRow &&
          other.id == this.id &&
          other.currency == this.currency &&
          other.periodStartDay == this.periodStartDay &&
          other.updatedAt == this.updatedAt);
}

class BudgetSettingsTableCompanion extends UpdateCompanion<BudgetSettingsRow> {
  final Value<int> id;
  final Value<String> currency;
  final Value<int> periodStartDay;
  final Value<int> updatedAt;
  const BudgetSettingsTableCompanion({
    this.id = const Value.absent(),
    this.currency = const Value.absent(),
    this.periodStartDay = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  BudgetSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required String currency,
    required int periodStartDay,
    required int updatedAt,
  }) : currency = Value(currency),
       periodStartDay = Value(periodStartDay),
       updatedAt = Value(updatedAt);
  static Insertable<BudgetSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? currency,
    Expression<int>? periodStartDay,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (currency != null) 'currency': currency,
      if (periodStartDay != null) 'period_start_day': periodStartDay,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  BudgetSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? currency,
    Value<int>? periodStartDay,
    Value<int>? updatedAt,
  }) {
    return BudgetSettingsTableCompanion(
      id: id ?? this.id,
      currency: currency ?? this.currency,
      periodStartDay: periodStartDay ?? this.periodStartDay,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (periodStartDay.present) {
      map['period_start_day'] = Variable<int>(periodStartDay.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('currency: $currency, ')
          ..write('periodStartDay: $periodStartDay, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $HouseholdMembersTable extends HouseholdMembers
    with TableInfo<$HouseholdMembersTable, MemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HouseholdMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    name,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'household_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemberRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $HouseholdMembersTable createAlias(String alias) {
    return $HouseholdMembersTable(attachedDatabase, alias);
  }
}

class MemberRow extends DataClass implements Insertable<MemberRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String name;
  final int sortOrder;
  const MemberRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.name,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['name'] = Variable<String>(name);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  HouseholdMembersCompanion toCompanion(bool nullToAbsent) {
    return HouseholdMembersCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      name: Value(name),
      sortOrder: Value(sortOrder),
    );
  }

  factory MemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemberRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      name: serializer.fromJson<String>(json['name']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'name': serializer.toJson<String>(name),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  MemberRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? name,
    int? sortOrder,
  }) => MemberRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    name: name ?? this.name,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  MemberRow copyWithCompanion(HouseholdMembersCompanion data) {
    return MemberRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      name: data.name.present ? data.name.value : this.name,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemberRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deleted, updatedAt, name, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemberRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.name == this.name &&
          other.sortOrder == this.sortOrder);
}

class HouseholdMembersCompanion extends UpdateCompanion<MemberRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> name;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const HouseholdMembersCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HouseholdMembersCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String name,
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       name = Value(name);
  static Insertable<MemberRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? name,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (name != null) 'name': name,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HouseholdMembersCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? name,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return HouseholdMembersCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdMembersCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncomesTable extends Incomes with TableInfo<$IncomesTable, IncomeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncomesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberIdMeta = const VerificationMeta(
    'memberId',
  );
  @override
  late final GeneratedColumn<String> memberId = GeneratedColumn<String>(
    'member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payDayMeta = const VerificationMeta('payDay');
  @override
  late final GeneratedColumn<int> payDay = GeneratedColumn<int>(
    'pay_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String>
  archivedOn = GeneratedColumn<String>(
    'archived_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<CalendarDate?>($IncomesTable.$converterarchivedOnn);
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _payeeKeyMeta = const VerificationMeta(
    'payeeKey',
  );
  @override
  late final GeneratedColumn<String> payeeKey = GeneratedColumn<String>(
    'payee_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    label,
    memberId,
    payDay,
    archivedOn,
    sortOrder,
    payeeKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'incomes';
  @override
  VerificationContext validateIntegrity(
    Insertable<IncomeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('member_id')) {
      context.handle(
        _memberIdMeta,
        memberId.isAcceptableOrUnknown(data['member_id']!, _memberIdMeta),
      );
    }
    if (data.containsKey('pay_day')) {
      context.handle(
        _payDayMeta,
        payDay.isAcceptableOrUnknown(data['pay_day']!, _payDayMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('payee_key')) {
      context.handle(
        _payeeKeyMeta,
        payeeKey.isAcceptableOrUnknown(data['payee_key']!, _payeeKeyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IncomeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IncomeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      memberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}member_id'],
      ),
      payDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pay_day'],
      ),
      archivedOn: $IncomesTable.$converterarchivedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}archived_on'],
        ),
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      payeeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_key'],
      ),
    );
  }

  @override
  $IncomesTable createAlias(String alias) {
    return $IncomesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String> $converterarchivedOn =
      const CalendarDateConverter();
  static JsonTypeConverter2<CalendarDate?, String?, String?>
  $converterarchivedOnn = JsonTypeConverter2.asNullable($converterarchivedOn);
}

class IncomeRow extends DataClass implements Insertable<IncomeRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String label;
  final String? memberId;
  final int? payDay;
  final CalendarDate? archivedOn;
  final int sortOrder;

  /// The payee key of the salary a bank import matched it with (schema 2,
  /// spec 0009, R29).
  final String? payeeKey;
  const IncomeRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.label,
    this.memberId,
    this.payDay,
    this.archivedOn,
    required this.sortOrder,
    this.payeeKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || memberId != null) {
      map['member_id'] = Variable<String>(memberId);
    }
    if (!nullToAbsent || payDay != null) {
      map['pay_day'] = Variable<int>(payDay);
    }
    if (!nullToAbsent || archivedOn != null) {
      map['archived_on'] = Variable<String>(
        $IncomesTable.$converterarchivedOnn.toSql(archivedOn),
      );
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || payeeKey != null) {
      map['payee_key'] = Variable<String>(payeeKey);
    }
    return map;
  }

  IncomesCompanion toCompanion(bool nullToAbsent) {
    return IncomesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      label: Value(label),
      memberId: memberId == null && nullToAbsent
          ? const Value.absent()
          : Value(memberId),
      payDay: payDay == null && nullToAbsent
          ? const Value.absent()
          : Value(payDay),
      archivedOn: archivedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedOn),
      sortOrder: Value(sortOrder),
      payeeKey: payeeKey == null && nullToAbsent
          ? const Value.absent()
          : Value(payeeKey),
    );
  }

  factory IncomeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IncomeRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      label: serializer.fromJson<String>(json['label']),
      memberId: serializer.fromJson<String?>(json['memberId']),
      payDay: serializer.fromJson<int?>(json['payDay']),
      archivedOn: $IncomesTable.$converterarchivedOnn.fromJson(
        serializer.fromJson<String?>(json['archivedOn']),
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      payeeKey: serializer.fromJson<String?>(json['payeeKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'label': serializer.toJson<String>(label),
      'memberId': serializer.toJson<String?>(memberId),
      'payDay': serializer.toJson<int?>(payDay),
      'archivedOn': serializer.toJson<String?>(
        $IncomesTable.$converterarchivedOnn.toJson(archivedOn),
      ),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'payeeKey': serializer.toJson<String?>(payeeKey),
    };
  }

  IncomeRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? label,
    Value<String?> memberId = const Value.absent(),
    Value<int?> payDay = const Value.absent(),
    Value<CalendarDate?> archivedOn = const Value.absent(),
    int? sortOrder,
    Value<String?> payeeKey = const Value.absent(),
  }) => IncomeRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    label: label ?? this.label,
    memberId: memberId.present ? memberId.value : this.memberId,
    payDay: payDay.present ? payDay.value : this.payDay,
    archivedOn: archivedOn.present ? archivedOn.value : this.archivedOn,
    sortOrder: sortOrder ?? this.sortOrder,
    payeeKey: payeeKey.present ? payeeKey.value : this.payeeKey,
  );
  IncomeRow copyWithCompanion(IncomesCompanion data) {
    return IncomeRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      label: data.label.present ? data.label.value : this.label,
      memberId: data.memberId.present ? data.memberId.value : this.memberId,
      payDay: data.payDay.present ? data.payDay.value : this.payDay,
      archivedOn: data.archivedOn.present
          ? data.archivedOn.value
          : this.archivedOn,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      payeeKey: data.payeeKey.present ? data.payeeKey.value : this.payeeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IncomeRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('label: $label, ')
          ..write('memberId: $memberId, ')
          ..write('payDay: $payDay, ')
          ..write('archivedOn: $archivedOn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('payeeKey: $payeeKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deleted,
    updatedAt,
    label,
    memberId,
    payDay,
    archivedOn,
    sortOrder,
    payeeKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IncomeRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.label == this.label &&
          other.memberId == this.memberId &&
          other.payDay == this.payDay &&
          other.archivedOn == this.archivedOn &&
          other.sortOrder == this.sortOrder &&
          other.payeeKey == this.payeeKey);
}

class IncomesCompanion extends UpdateCompanion<IncomeRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> label;
  final Value<String?> memberId;
  final Value<int?> payDay;
  final Value<CalendarDate?> archivedOn;
  final Value<int> sortOrder;
  final Value<String?> payeeKey;
  final Value<int> rowid;
  const IncomesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.label = const Value.absent(),
    this.memberId = const Value.absent(),
    this.payDay = const Value.absent(),
    this.archivedOn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.payeeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IncomesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String label,
    this.memberId = const Value.absent(),
    this.payDay = const Value.absent(),
    this.archivedOn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.payeeKey = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       label = Value(label);
  static Insertable<IncomeRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? label,
    Expression<String>? memberId,
    Expression<int>? payDay,
    Expression<String>? archivedOn,
    Expression<int>? sortOrder,
    Expression<String>? payeeKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (label != null) 'label': label,
      if (memberId != null) 'member_id': memberId,
      if (payDay != null) 'pay_day': payDay,
      if (archivedOn != null) 'archived_on': archivedOn,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (payeeKey != null) 'payee_key': payeeKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IncomesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? label,
    Value<String?>? memberId,
    Value<int?>? payDay,
    Value<CalendarDate?>? archivedOn,
    Value<int>? sortOrder,
    Value<String?>? payeeKey,
    Value<int>? rowid,
  }) {
    return IncomesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      label: label ?? this.label,
      memberId: memberId ?? this.memberId,
      payDay: payDay ?? this.payDay,
      archivedOn: archivedOn ?? this.archivedOn,
      sortOrder: sortOrder ?? this.sortOrder,
      payeeKey: payeeKey ?? this.payeeKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (memberId.present) {
      map['member_id'] = Variable<String>(memberId.value);
    }
    if (payDay.present) {
      map['pay_day'] = Variable<int>(payDay.value);
    }
    if (archivedOn.present) {
      map['archived_on'] = Variable<String>(
        $IncomesTable.$converterarchivedOnn.toSql(archivedOn.value),
      );
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (payeeKey.present) {
      map['payee_key'] = Variable<String>(payeeKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('label: $label, ')
          ..write('memberId: $memberId, ')
          ..write('payDay: $payDay, ')
          ..write('archivedOn: $archivedOn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('payeeKey: $payeeKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncomeAmountsTable extends IncomeAmounts
    with TableInfo<$IncomeAmountsTable, IncomeAmountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncomeAmountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _incomeIdMeta = const VerificationMeta(
    'incomeId',
  );
  @override
  late final GeneratedColumn<String> incomeId = GeneratedColumn<String>(
    'income_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String>
  effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CalendarDate>($IncomeAmountsTable.$convertereffectiveFrom);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    incomeId,
    effectiveFrom,
    amountMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'income_amounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<IncomeAmountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('income_id')) {
      context.handle(
        _incomeIdMeta,
        incomeId.isAcceptableOrUnknown(data['income_id']!, _incomeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_incomeIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IncomeAmountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IncomeAmountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      incomeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_id'],
      )!,
      effectiveFrom: $IncomeAmountsTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
    );
  }

  @override
  $IncomeAmountsTable createAlias(String alias) {
    return $IncomeAmountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String>
  $convertereffectiveFrom = const CalendarDateConverter();
}

class IncomeAmountRow extends DataClass implements Insertable<IncomeAmountRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String incomeId;
  final CalendarDate effectiveFrom;
  final int amountMinor;
  const IncomeAmountRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.incomeId,
    required this.effectiveFrom,
    required this.amountMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['income_id'] = Variable<String>(incomeId);
    {
      map['effective_from'] = Variable<String>(
        $IncomeAmountsTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    return map;
  }

  IncomeAmountsCompanion toCompanion(bool nullToAbsent) {
    return IncomeAmountsCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      incomeId: Value(incomeId),
      effectiveFrom: Value(effectiveFrom),
      amountMinor: Value(amountMinor),
    );
  }

  factory IncomeAmountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IncomeAmountRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      incomeId: serializer.fromJson<String>(json['incomeId']),
      effectiveFrom: $IncomeAmountsTable.$convertereffectiveFrom.fromJson(
        serializer.fromJson<String>(json['effectiveFrom']),
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'incomeId': serializer.toJson<String>(incomeId),
      'effectiveFrom': serializer.toJson<String>(
        $IncomeAmountsTable.$convertereffectiveFrom.toJson(effectiveFrom),
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
    };
  }

  IncomeAmountRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? incomeId,
    CalendarDate? effectiveFrom,
    int? amountMinor,
  }) => IncomeAmountRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    incomeId: incomeId ?? this.incomeId,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    amountMinor: amountMinor ?? this.amountMinor,
  );
  IncomeAmountRow copyWithCompanion(IncomeAmountsCompanion data) {
    return IncomeAmountRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      incomeId: data.incomeId.present ? data.incomeId.value : this.incomeId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IncomeAmountRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('incomeId: $incomeId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deleted, updatedAt, incomeId, effectiveFrom, amountMinor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IncomeAmountRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.incomeId == this.incomeId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.amountMinor == this.amountMinor);
}

class IncomeAmountsCompanion extends UpdateCompanion<IncomeAmountRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> incomeId;
  final Value<CalendarDate> effectiveFrom;
  final Value<int> amountMinor;
  final Value<int> rowid;
  const IncomeAmountsCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.incomeId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IncomeAmountsCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String incomeId,
    required CalendarDate effectiveFrom,
    required int amountMinor,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       incomeId = Value(incomeId),
       effectiveFrom = Value(effectiveFrom),
       amountMinor = Value(amountMinor);
  static Insertable<IncomeAmountRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? incomeId,
    Expression<String>? effectiveFrom,
    Expression<int>? amountMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (incomeId != null) 'income_id': incomeId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IncomeAmountsCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? incomeId,
    Value<CalendarDate>? effectiveFrom,
    Value<int>? amountMinor,
    Value<int>? rowid,
  }) {
    return IncomeAmountsCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      incomeId: incomeId ?? this.incomeId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      amountMinor: amountMinor ?? this.amountMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (incomeId.present) {
      map['income_id'] = Variable<String>(incomeId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $IncomeAmountsTable.$convertereffectiveFrom.toSql(effectiveFrom.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomeAmountsCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('incomeId: $incomeId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IncomeOverridesTable extends IncomeOverrides
    with TableInfo<$IncomeOverridesTable, IncomeOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IncomeOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _incomeIdMeta = const VerificationMeta(
    'incomeId',
  );
  @override
  late final GeneratedColumn<String> incomeId = GeneratedColumn<String>(
    'income_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String>
  periodStart = GeneratedColumn<String>(
    'period_start',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CalendarDate>($IncomeOverridesTable.$converterperiodStart);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    incomeId,
    periodStart,
    amountMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'income_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<IncomeOverrideRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('income_id')) {
      context.handle(
        _incomeIdMeta,
        incomeId.isAcceptableOrUnknown(data['income_id']!, _incomeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_incomeIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IncomeOverrideRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IncomeOverrideRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      incomeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_id'],
      )!,
      periodStart: $IncomeOverridesTable.$converterperiodStart.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period_start'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
    );
  }

  @override
  $IncomeOverridesTable createAlias(String alias) {
    return $IncomeOverridesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String>
  $converterperiodStart = const CalendarDateConverter();
}

class IncomeOverrideRow extends DataClass
    implements Insertable<IncomeOverrideRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String incomeId;
  final CalendarDate periodStart;
  final int amountMinor;
  const IncomeOverrideRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.incomeId,
    required this.periodStart,
    required this.amountMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['income_id'] = Variable<String>(incomeId);
    {
      map['period_start'] = Variable<String>(
        $IncomeOverridesTable.$converterperiodStart.toSql(periodStart),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    return map;
  }

  IncomeOverridesCompanion toCompanion(bool nullToAbsent) {
    return IncomeOverridesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      incomeId: Value(incomeId),
      periodStart: Value(periodStart),
      amountMinor: Value(amountMinor),
    );
  }

  factory IncomeOverrideRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IncomeOverrideRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      incomeId: serializer.fromJson<String>(json['incomeId']),
      periodStart: $IncomeOverridesTable.$converterperiodStart.fromJson(
        serializer.fromJson<String>(json['periodStart']),
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'incomeId': serializer.toJson<String>(incomeId),
      'periodStart': serializer.toJson<String>(
        $IncomeOverridesTable.$converterperiodStart.toJson(periodStart),
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
    };
  }

  IncomeOverrideRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? incomeId,
    CalendarDate? periodStart,
    int? amountMinor,
  }) => IncomeOverrideRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    incomeId: incomeId ?? this.incomeId,
    periodStart: periodStart ?? this.periodStart,
    amountMinor: amountMinor ?? this.amountMinor,
  );
  IncomeOverrideRow copyWithCompanion(IncomeOverridesCompanion data) {
    return IncomeOverrideRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      incomeId: data.incomeId.present ? data.incomeId.value : this.incomeId,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IncomeOverrideRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('incomeId: $incomeId, ')
          ..write('periodStart: $periodStart, ')
          ..write('amountMinor: $amountMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deleted, updatedAt, incomeId, periodStart, amountMinor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IncomeOverrideRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.incomeId == this.incomeId &&
          other.periodStart == this.periodStart &&
          other.amountMinor == this.amountMinor);
}

class IncomeOverridesCompanion extends UpdateCompanion<IncomeOverrideRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> incomeId;
  final Value<CalendarDate> periodStart;
  final Value<int> amountMinor;
  final Value<int> rowid;
  const IncomeOverridesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.incomeId = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IncomeOverridesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String incomeId,
    required CalendarDate periodStart,
    required int amountMinor,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       incomeId = Value(incomeId),
       periodStart = Value(periodStart),
       amountMinor = Value(amountMinor);
  static Insertable<IncomeOverrideRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? incomeId,
    Expression<String>? periodStart,
    Expression<int>? amountMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (incomeId != null) 'income_id': incomeId,
      if (periodStart != null) 'period_start': periodStart,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IncomeOverridesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? incomeId,
    Value<CalendarDate>? periodStart,
    Value<int>? amountMinor,
    Value<int>? rowid,
  }) {
    return IncomeOverridesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      incomeId: incomeId ?? this.incomeId,
      periodStart: periodStart ?? this.periodStart,
      amountMinor: amountMinor ?? this.amountMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (incomeId.present) {
      map['income_id'] = Variable<String>(incomeId.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<String>(
        $IncomeOverridesTable.$converterperiodStart.toSql(periodStart.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomeOverridesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('incomeId: $incomeId, ')
          ..write('periodStart: $periodStart, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EnvelopesTable extends Envelopes
    with TableInfo<$EnvelopesTable, EnvelopeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EnvelopesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String>
  archivedOn = GeneratedColumn<String>(
    'archived_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<CalendarDate?>($EnvelopesTable.$converterarchivedOnn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    name,
    icon,
    color,
    sortOrder,
    isDefault,
    archivedOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'envelopes';
  @override
  VerificationContext validateIntegrity(
    Insertable<EnvelopeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EnvelopeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EnvelopeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      archivedOn: $EnvelopesTable.$converterarchivedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}archived_on'],
        ),
      ),
    );
  }

  @override
  $EnvelopesTable createAlias(String alias) {
    return $EnvelopesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String> $converterarchivedOn =
      const CalendarDateConverter();
  static JsonTypeConverter2<CalendarDate?, String?, String?>
  $converterarchivedOnn = JsonTypeConverter2.asNullable($converterarchivedOn);
}

class EnvelopeRow extends DataClass implements Insertable<EnvelopeRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String name;
  final String? icon;
  final int? color;
  final int sortOrder;
  final bool isDefault;
  final CalendarDate? archivedOn;
  const EnvelopeRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.name,
    this.icon,
    this.color,
    required this.sortOrder,
    required this.isDefault,
    this.archivedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || color != null) {
      map['color'] = Variable<int>(color);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_default'] = Variable<bool>(isDefault);
    if (!nullToAbsent || archivedOn != null) {
      map['archived_on'] = Variable<String>(
        $EnvelopesTable.$converterarchivedOnn.toSql(archivedOn),
      );
    }
    return map;
  }

  EnvelopesCompanion toCompanion(bool nullToAbsent) {
    return EnvelopesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      color: color == null && nullToAbsent
          ? const Value.absent()
          : Value(color),
      sortOrder: Value(sortOrder),
      isDefault: Value(isDefault),
      archivedOn: archivedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedOn),
    );
  }

  factory EnvelopeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EnvelopeRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      color: serializer.fromJson<int?>(json['color']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      archivedOn: $EnvelopesTable.$converterarchivedOnn.fromJson(
        serializer.fromJson<String?>(json['archivedOn']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'color': serializer.toJson<int?>(color),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isDefault': serializer.toJson<bool>(isDefault),
      'archivedOn': serializer.toJson<String?>(
        $EnvelopesTable.$converterarchivedOnn.toJson(archivedOn),
      ),
    };
  }

  EnvelopeRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? name,
    Value<String?> icon = const Value.absent(),
    Value<int?> color = const Value.absent(),
    int? sortOrder,
    bool? isDefault,
    Value<CalendarDate?> archivedOn = const Value.absent(),
  }) => EnvelopeRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    color: color.present ? color.value : this.color,
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
    archivedOn: archivedOn.present ? archivedOn.value : this.archivedOn,
  );
  EnvelopeRow copyWithCompanion(EnvelopesCompanion data) {
    return EnvelopeRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      archivedOn: data.archivedOn.present
          ? data.archivedOn.value
          : this.archivedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EnvelopeRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('archivedOn: $archivedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deleted,
    updatedAt,
    name,
    icon,
    color,
    sortOrder,
    isDefault,
    archivedOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EnvelopeRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color &&
          other.sortOrder == this.sortOrder &&
          other.isDefault == this.isDefault &&
          other.archivedOn == this.archivedOn);
}

class EnvelopesCompanion extends UpdateCompanion<EnvelopeRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> name;
  final Value<String?> icon;
  final Value<int?> color;
  final Value<int> sortOrder;
  final Value<bool> isDefault;
  final Value<CalendarDate?> archivedOn;
  final Value<int> rowid;
  const EnvelopesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.archivedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EnvelopesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String name,
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.archivedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       name = Value(name);
  static Insertable<EnvelopeRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? color,
    Expression<int>? sortOrder,
    Expression<bool>? isDefault,
    Expression<String>? archivedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isDefault != null) 'is_default': isDefault,
      if (archivedOn != null) 'archived_on': archivedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EnvelopesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? name,
    Value<String?>? icon,
    Value<int?>? color,
    Value<int>? sortOrder,
    Value<bool>? isDefault,
    Value<CalendarDate?>? archivedOn,
    Value<int>? rowid,
  }) {
    return EnvelopesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      archivedOn: archivedOn ?? this.archivedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (archivedOn.present) {
      map['archived_on'] = Variable<String>(
        $EnvelopesTable.$converterarchivedOnn.toSql(archivedOn.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EnvelopesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isDefault: $isDefault, ')
          ..write('archivedOn: $archivedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AllocationsTable extends Allocations
    with TableInfo<$AllocationsTable, AllocationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AllocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _envelopeIdMeta = const VerificationMeta(
    'envelopeId',
  );
  @override
  late final GeneratedColumn<String> envelopeId = GeneratedColumn<String>(
    'envelope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String>
  effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CalendarDate>($AllocationsTable.$convertereffectiveFrom);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    envelopeId,
    effectiveFrom,
    amountMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'allocations';
  @override
  VerificationContext validateIntegrity(
    Insertable<AllocationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('envelope_id')) {
      context.handle(
        _envelopeIdMeta,
        envelopeId.isAcceptableOrUnknown(data['envelope_id']!, _envelopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_envelopeIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AllocationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AllocationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      envelopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}envelope_id'],
      )!,
      effectiveFrom: $AllocationsTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
    );
  }

  @override
  $AllocationsTable createAlias(String alias) {
    return $AllocationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String>
  $convertereffectiveFrom = const CalendarDateConverter();
}

class AllocationRow extends DataClass implements Insertable<AllocationRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String envelopeId;
  final CalendarDate effectiveFrom;
  final int amountMinor;
  const AllocationRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.envelopeId,
    required this.effectiveFrom,
    required this.amountMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['envelope_id'] = Variable<String>(envelopeId);
    {
      map['effective_from'] = Variable<String>(
        $AllocationsTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    return map;
  }

  AllocationsCompanion toCompanion(bool nullToAbsent) {
    return AllocationsCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      envelopeId: Value(envelopeId),
      effectiveFrom: Value(effectiveFrom),
      amountMinor: Value(amountMinor),
    );
  }

  factory AllocationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AllocationRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      envelopeId: serializer.fromJson<String>(json['envelopeId']),
      effectiveFrom: $AllocationsTable.$convertereffectiveFrom.fromJson(
        serializer.fromJson<String>(json['effectiveFrom']),
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'envelopeId': serializer.toJson<String>(envelopeId),
      'effectiveFrom': serializer.toJson<String>(
        $AllocationsTable.$convertereffectiveFrom.toJson(effectiveFrom),
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
    };
  }

  AllocationRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? envelopeId,
    CalendarDate? effectiveFrom,
    int? amountMinor,
  }) => AllocationRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    envelopeId: envelopeId ?? this.envelopeId,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    amountMinor: amountMinor ?? this.amountMinor,
  );
  AllocationRow copyWithCompanion(AllocationsCompanion data) {
    return AllocationRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      envelopeId: data.envelopeId.present
          ? data.envelopeId.value
          : this.envelopeId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AllocationRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deleted,
    updatedAt,
    envelopeId,
    effectiveFrom,
    amountMinor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AllocationRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.envelopeId == this.envelopeId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.amountMinor == this.amountMinor);
}

class AllocationsCompanion extends UpdateCompanion<AllocationRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> envelopeId;
  final Value<CalendarDate> effectiveFrom;
  final Value<int> amountMinor;
  final Value<int> rowid;
  const AllocationsCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.envelopeId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AllocationsCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String envelopeId,
    required CalendarDate effectiveFrom,
    required int amountMinor,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       envelopeId = Value(envelopeId),
       effectiveFrom = Value(effectiveFrom),
       amountMinor = Value(amountMinor);
  static Insertable<AllocationRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? envelopeId,
    Expression<String>? effectiveFrom,
    Expression<int>? amountMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (envelopeId != null) 'envelope_id': envelopeId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AllocationsCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? envelopeId,
    Value<CalendarDate>? effectiveFrom,
    Value<int>? amountMinor,
    Value<int>? rowid,
  }) {
    return AllocationsCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      envelopeId: envelopeId ?? this.envelopeId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      amountMinor: amountMinor ?? this.amountMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (envelopeId.present) {
      map['envelope_id'] = Variable<String>(envelopeId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $AllocationsTable.$convertereffectiveFrom.toSql(effectiveFrom.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AllocationsCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($TransactionsTable.$converterdate);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _envelopeIdMeta = const VerificationMeta(
    'envelopeId',
  );
  @override
  late final GeneratedColumn<String> envelopeId = GeneratedColumn<String>(
    'envelope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurringRuleIdMeta = const VerificationMeta(
    'recurringRuleId',
  );
  @override
  late final GeneratedColumn<String> recurringRuleId = GeneratedColumn<String>(
    'recurring_rule_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    date,
    amountMinor,
    kind,
    envelopeId,
    description,
    recurringRuleId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('envelope_id')) {
      context.handle(
        _envelopeIdMeta,
        envelopeId.isAcceptableOrUnknown(data['envelope_id']!, _envelopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_envelopeIdMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('recurring_rule_id')) {
      context.handle(
        _recurringRuleIdMeta,
        recurringRuleId.isAcceptableOrUnknown(
          data['recurring_rule_id']!,
          _recurringRuleIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      date: $TransactionsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      envelopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}envelope_id'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      recurringRuleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurring_rule_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String> $converterdate =
      const CalendarDateConverter();
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final CalendarDate date;
  final int amountMinor;

  /// `expense` or `refund`.
  final String kind;
  final String envelopeId;
  final String? description;
  final String? recurringRuleId;
  final int createdAt;
  const TransactionRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.date,
    required this.amountMinor,
    required this.kind,
    required this.envelopeId,
    this.description,
    this.recurringRuleId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    {
      map['date'] = Variable<String>(
        $TransactionsTable.$converterdate.toSql(date),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    map['kind'] = Variable<String>(kind);
    map['envelope_id'] = Variable<String>(envelopeId);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || recurringRuleId != null) {
      map['recurring_rule_id'] = Variable<String>(recurringRuleId);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      date: Value(date),
      amountMinor: Value(amountMinor),
      kind: Value(kind),
      envelopeId: Value(envelopeId),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      recurringRuleId: recurringRuleId == null && nullToAbsent
          ? const Value.absent()
          : Value(recurringRuleId),
      createdAt: Value(createdAt),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      date: $TransactionsTable.$converterdate.fromJson(
        serializer.fromJson<String>(json['date']),
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      kind: serializer.fromJson<String>(json['kind']),
      envelopeId: serializer.fromJson<String>(json['envelopeId']),
      description: serializer.fromJson<String?>(json['description']),
      recurringRuleId: serializer.fromJson<String?>(json['recurringRuleId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'date': serializer.toJson<String>(
        $TransactionsTable.$converterdate.toJson(date),
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'kind': serializer.toJson<String>(kind),
      'envelopeId': serializer.toJson<String>(envelopeId),
      'description': serializer.toJson<String?>(description),
      'recurringRuleId': serializer.toJson<String?>(recurringRuleId),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  TransactionRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    CalendarDate? date,
    int? amountMinor,
    String? kind,
    String? envelopeId,
    Value<String?> description = const Value.absent(),
    Value<String?> recurringRuleId = const Value.absent(),
    int? createdAt,
  }) => TransactionRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    date: date ?? this.date,
    amountMinor: amountMinor ?? this.amountMinor,
    kind: kind ?? this.kind,
    envelopeId: envelopeId ?? this.envelopeId,
    description: description.present ? description.value : this.description,
    recurringRuleId: recurringRuleId.present
        ? recurringRuleId.value
        : this.recurringRuleId,
    createdAt: createdAt ?? this.createdAt,
  );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      date: data.date.present ? data.date.value : this.date,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      kind: data.kind.present ? data.kind.value : this.kind,
      envelopeId: data.envelopeId.present
          ? data.envelopeId.value
          : this.envelopeId,
      description: data.description.present
          ? data.description.value
          : this.description,
      recurringRuleId: data.recurringRuleId.present
          ? data.recurringRuleId.value
          : this.recurringRuleId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('date: $date, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('kind: $kind, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('description: $description, ')
          ..write('recurringRuleId: $recurringRuleId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deleted,
    updatedAt,
    date,
    amountMinor,
    kind,
    envelopeId,
    description,
    recurringRuleId,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.date == this.date &&
          other.amountMinor == this.amountMinor &&
          other.kind == this.kind &&
          other.envelopeId == this.envelopeId &&
          other.description == this.description &&
          other.recurringRuleId == this.recurringRuleId &&
          other.createdAt == this.createdAt);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<CalendarDate> date;
  final Value<int> amountMinor;
  final Value<String> kind;
  final Value<String> envelopeId;
  final Value<String?> description;
  final Value<String?> recurringRuleId;
  final Value<int> createdAt;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.date = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.kind = const Value.absent(),
    this.envelopeId = const Value.absent(),
    this.description = const Value.absent(),
    this.recurringRuleId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required CalendarDate date,
    required int amountMinor,
    required String kind,
    required String envelopeId,
    this.description = const Value.absent(),
    this.recurringRuleId = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       date = Value(date),
       amountMinor = Value(amountMinor),
       kind = Value(kind),
       envelopeId = Value(envelopeId),
       createdAt = Value(createdAt);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? date,
    Expression<int>? amountMinor,
    Expression<String>? kind,
    Expression<String>? envelopeId,
    Expression<String>? description,
    Expression<String>? recurringRuleId,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (date != null) 'date': date,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (kind != null) 'kind': kind,
      if (envelopeId != null) 'envelope_id': envelopeId,
      if (description != null) 'description': description,
      if (recurringRuleId != null) 'recurring_rule_id': recurringRuleId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<CalendarDate>? date,
    Value<int>? amountMinor,
    Value<String>? kind,
    Value<String>? envelopeId,
    Value<String?>? description,
    Value<String?>? recurringRuleId,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      date: date ?? this.date,
      amountMinor: amountMinor ?? this.amountMinor,
      kind: kind ?? this.kind,
      envelopeId: envelopeId ?? this.envelopeId,
      description: description ?? this.description,
      recurringRuleId: recurringRuleId ?? this.recurringRuleId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $TransactionsTable.$converterdate.toSql(date.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (envelopeId.present) {
      map['envelope_id'] = Variable<String>(envelopeId.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (recurringRuleId.present) {
      map['recurring_rule_id'] = Variable<String>(recurringRuleId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('date: $date, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('kind: $kind, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('description: $description, ')
          ..write('recurringRuleId: $recurringRuleId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringRulesTable extends RecurringRules
    with TableInfo<$RecurringRulesTable, RecurringRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _envelopeIdMeta = const VerificationMeta(
    'envelopeId',
  );
  @override
  late final GeneratedColumn<String> envelopeId = GeneratedColumn<String>(
    'envelope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayOfMonthMeta = const VerificationMeta(
    'dayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
    'day_of_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthOfYearMeta = const VerificationMeta(
    'monthOfYear',
  );
  @override
  late final GeneratedColumn<int> monthOfYear = GeneratedColumn<int>(
    'month_of_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> startDate =
      GeneratedColumn<String>(
        'start_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($RecurringRulesTable.$converterstartDate);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String> endDate =
      GeneratedColumn<String>(
        'end_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<CalendarDate?>($RecurringRulesTable.$converterendDaten);
  static const VerificationMeta _pricingModeMeta = const VerificationMeta(
    'pricingMode',
  );
  @override
  late final GeneratedColumn<String> pricingMode = GeneratedColumn<String>(
    'pricing_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payeeKeyMeta = const VerificationMeta(
    'payeeKey',
  );
  @override
  late final GeneratedColumn<String> payeeKey = GeneratedColumn<String>(
    'payee_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSubscriptionMeta = const VerificationMeta(
    'isSubscription',
  );
  @override
  late final GeneratedColumn<bool> isSubscription = GeneratedColumn<bool>(
    'is_subscription',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_subscription" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String>
  commitmentEnd = GeneratedColumn<String>(
    'commitment_end',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<CalendarDate?>($RecurringRulesTable.$convertercommitmentEndn);
  static const VerificationMeta _renewalMonthsMeta = const VerificationMeta(
    'renewalMonths',
  );
  @override
  late final GeneratedColumn<int> renewalMonths = GeneratedColumn<int>(
    'renewal_months',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    name,
    envelopeId,
    frequency,
    dayOfMonth,
    monthOfYear,
    startDate,
    endDate,
    pricingMode,
    payeeKey,
    isSubscription,
    commitmentEnd,
    renewalMonths,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('envelope_id')) {
      context.handle(
        _envelopeIdMeta,
        envelopeId.isAcceptableOrUnknown(data['envelope_id']!, _envelopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_envelopeIdMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
        _dayOfMonthMeta,
        dayOfMonth.isAcceptableOrUnknown(
          data['day_of_month']!,
          _dayOfMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dayOfMonthMeta);
    }
    if (data.containsKey('month_of_year')) {
      context.handle(
        _monthOfYearMeta,
        monthOfYear.isAcceptableOrUnknown(
          data['month_of_year']!,
          _monthOfYearMeta,
        ),
      );
    }
    if (data.containsKey('pricing_mode')) {
      context.handle(
        _pricingModeMeta,
        pricingMode.isAcceptableOrUnknown(
          data['pricing_mode']!,
          _pricingModeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pricingModeMeta);
    }
    if (data.containsKey('payee_key')) {
      context.handle(
        _payeeKeyMeta,
        payeeKey.isAcceptableOrUnknown(data['payee_key']!, _payeeKeyMeta),
      );
    }
    if (data.containsKey('is_subscription')) {
      context.handle(
        _isSubscriptionMeta,
        isSubscription.isAcceptableOrUnknown(
          data['is_subscription']!,
          _isSubscriptionMeta,
        ),
      );
    }
    if (data.containsKey('renewal_months')) {
      context.handle(
        _renewalMonthsMeta,
        renewalMonths.isAcceptableOrUnknown(
          data['renewal_months']!,
          _renewalMonthsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      envelopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}envelope_id'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      dayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_month'],
      )!,
      monthOfYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month_of_year'],
      ),
      startDate: $RecurringRulesTable.$converterstartDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}start_date'],
        )!,
      ),
      endDate: $RecurringRulesTable.$converterendDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}end_date'],
        ),
      ),
      pricingMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pricing_mode'],
      )!,
      payeeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_key'],
      ),
      isSubscription: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_subscription'],
      )!,
      commitmentEnd: $RecurringRulesTable.$convertercommitmentEndn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}commitment_end'],
        ),
      ),
      renewalMonths: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}renewal_months'],
      ),
    );
  }

  @override
  $RecurringRulesTable createAlias(String alias) {
    return $RecurringRulesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String> $converterstartDate =
      const CalendarDateConverter();
  static JsonTypeConverter2<CalendarDate, String, String> $converterendDate =
      const CalendarDateConverter();
  static JsonTypeConverter2<CalendarDate?, String?, String?>
  $converterendDaten = JsonTypeConverter2.asNullable($converterendDate);
  static JsonTypeConverter2<CalendarDate, String, String>
  $convertercommitmentEnd = const CalendarDateConverter();
  static JsonTypeConverter2<CalendarDate?, String?, String?>
  $convertercommitmentEndn = JsonTypeConverter2.asNullable(
    $convertercommitmentEnd,
  );
}

class RecurringRuleRow extends DataClass
    implements Insertable<RecurringRuleRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String name;
  final String envelopeId;

  /// `monthly` or `yearly`.
  final String frequency;
  final int dayOfMonth;
  final int? monthOfYear;
  final CalendarDate startDate;
  final CalendarDate? endDate;

  /// `fixed` or `perMonth`.
  final String pricingMode;

  /// The payee key of the bank lines a bank import matched it with (schema
  /// 2, spec 0009, R26, R27).
  final String? payeeKey;

  /// A subscription or contract (schema 3, spec 0011, R1).
  final bool isSubscription;

  /// The end of its commitment as entered (schema 3, spec 0011).
  final CalendarDate? commitmentEnd;

  /// Its renewal term in months, 1, 3, 6, 12 or 24; null when it does not
  /// renew (schema 3, spec 0011).
  final int? renewalMonths;
  const RecurringRuleRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.name,
    required this.envelopeId,
    required this.frequency,
    required this.dayOfMonth,
    this.monthOfYear,
    required this.startDate,
    this.endDate,
    required this.pricingMode,
    this.payeeKey,
    required this.isSubscription,
    this.commitmentEnd,
    this.renewalMonths,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['name'] = Variable<String>(name);
    map['envelope_id'] = Variable<String>(envelopeId);
    map['frequency'] = Variable<String>(frequency);
    map['day_of_month'] = Variable<int>(dayOfMonth);
    if (!nullToAbsent || monthOfYear != null) {
      map['month_of_year'] = Variable<int>(monthOfYear);
    }
    {
      map['start_date'] = Variable<String>(
        $RecurringRulesTable.$converterstartDate.toSql(startDate),
      );
    }
    if (!nullToAbsent || endDate != null) {
      map['end_date'] = Variable<String>(
        $RecurringRulesTable.$converterendDaten.toSql(endDate),
      );
    }
    map['pricing_mode'] = Variable<String>(pricingMode);
    if (!nullToAbsent || payeeKey != null) {
      map['payee_key'] = Variable<String>(payeeKey);
    }
    map['is_subscription'] = Variable<bool>(isSubscription);
    if (!nullToAbsent || commitmentEnd != null) {
      map['commitment_end'] = Variable<String>(
        $RecurringRulesTable.$convertercommitmentEndn.toSql(commitmentEnd),
      );
    }
    if (!nullToAbsent || renewalMonths != null) {
      map['renewal_months'] = Variable<int>(renewalMonths);
    }
    return map;
  }

  RecurringRulesCompanion toCompanion(bool nullToAbsent) {
    return RecurringRulesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      name: Value(name),
      envelopeId: Value(envelopeId),
      frequency: Value(frequency),
      dayOfMonth: Value(dayOfMonth),
      monthOfYear: monthOfYear == null && nullToAbsent
          ? const Value.absent()
          : Value(monthOfYear),
      startDate: Value(startDate),
      endDate: endDate == null && nullToAbsent
          ? const Value.absent()
          : Value(endDate),
      pricingMode: Value(pricingMode),
      payeeKey: payeeKey == null && nullToAbsent
          ? const Value.absent()
          : Value(payeeKey),
      isSubscription: Value(isSubscription),
      commitmentEnd: commitmentEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(commitmentEnd),
      renewalMonths: renewalMonths == null && nullToAbsent
          ? const Value.absent()
          : Value(renewalMonths),
    );
  }

  factory RecurringRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringRuleRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      name: serializer.fromJson<String>(json['name']),
      envelopeId: serializer.fromJson<String>(json['envelopeId']),
      frequency: serializer.fromJson<String>(json['frequency']),
      dayOfMonth: serializer.fromJson<int>(json['dayOfMonth']),
      monthOfYear: serializer.fromJson<int?>(json['monthOfYear']),
      startDate: $RecurringRulesTable.$converterstartDate.fromJson(
        serializer.fromJson<String>(json['startDate']),
      ),
      endDate: $RecurringRulesTable.$converterendDaten.fromJson(
        serializer.fromJson<String?>(json['endDate']),
      ),
      pricingMode: serializer.fromJson<String>(json['pricingMode']),
      payeeKey: serializer.fromJson<String?>(json['payeeKey']),
      isSubscription: serializer.fromJson<bool>(json['isSubscription']),
      commitmentEnd: $RecurringRulesTable.$convertercommitmentEndn.fromJson(
        serializer.fromJson<String?>(json['commitmentEnd']),
      ),
      renewalMonths: serializer.fromJson<int?>(json['renewalMonths']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'name': serializer.toJson<String>(name),
      'envelopeId': serializer.toJson<String>(envelopeId),
      'frequency': serializer.toJson<String>(frequency),
      'dayOfMonth': serializer.toJson<int>(dayOfMonth),
      'monthOfYear': serializer.toJson<int?>(monthOfYear),
      'startDate': serializer.toJson<String>(
        $RecurringRulesTable.$converterstartDate.toJson(startDate),
      ),
      'endDate': serializer.toJson<String?>(
        $RecurringRulesTable.$converterendDaten.toJson(endDate),
      ),
      'pricingMode': serializer.toJson<String>(pricingMode),
      'payeeKey': serializer.toJson<String?>(payeeKey),
      'isSubscription': serializer.toJson<bool>(isSubscription),
      'commitmentEnd': serializer.toJson<String?>(
        $RecurringRulesTable.$convertercommitmentEndn.toJson(commitmentEnd),
      ),
      'renewalMonths': serializer.toJson<int?>(renewalMonths),
    };
  }

  RecurringRuleRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? name,
    String? envelopeId,
    String? frequency,
    int? dayOfMonth,
    Value<int?> monthOfYear = const Value.absent(),
    CalendarDate? startDate,
    Value<CalendarDate?> endDate = const Value.absent(),
    String? pricingMode,
    Value<String?> payeeKey = const Value.absent(),
    bool? isSubscription,
    Value<CalendarDate?> commitmentEnd = const Value.absent(),
    Value<int?> renewalMonths = const Value.absent(),
  }) => RecurringRuleRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    name: name ?? this.name,
    envelopeId: envelopeId ?? this.envelopeId,
    frequency: frequency ?? this.frequency,
    dayOfMonth: dayOfMonth ?? this.dayOfMonth,
    monthOfYear: monthOfYear.present ? monthOfYear.value : this.monthOfYear,
    startDate: startDate ?? this.startDate,
    endDate: endDate.present ? endDate.value : this.endDate,
    pricingMode: pricingMode ?? this.pricingMode,
    payeeKey: payeeKey.present ? payeeKey.value : this.payeeKey,
    isSubscription: isSubscription ?? this.isSubscription,
    commitmentEnd: commitmentEnd.present
        ? commitmentEnd.value
        : this.commitmentEnd,
    renewalMonths: renewalMonths.present
        ? renewalMonths.value
        : this.renewalMonths,
  );
  RecurringRuleRow copyWithCompanion(RecurringRulesCompanion data) {
    return RecurringRuleRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      name: data.name.present ? data.name.value : this.name,
      envelopeId: data.envelopeId.present
          ? data.envelopeId.value
          : this.envelopeId,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      dayOfMonth: data.dayOfMonth.present
          ? data.dayOfMonth.value
          : this.dayOfMonth,
      monthOfYear: data.monthOfYear.present
          ? data.monthOfYear.value
          : this.monthOfYear,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      pricingMode: data.pricingMode.present
          ? data.pricingMode.value
          : this.pricingMode,
      payeeKey: data.payeeKey.present ? data.payeeKey.value : this.payeeKey,
      isSubscription: data.isSubscription.present
          ? data.isSubscription.value
          : this.isSubscription,
      commitmentEnd: data.commitmentEnd.present
          ? data.commitmentEnd.value
          : this.commitmentEnd,
      renewalMonths: data.renewalMonths.present
          ? data.renewalMonths.value
          : this.renewalMonths,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRuleRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('frequency: $frequency, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('pricingMode: $pricingMode, ')
          ..write('payeeKey: $payeeKey, ')
          ..write('isSubscription: $isSubscription, ')
          ..write('commitmentEnd: $commitmentEnd, ')
          ..write('renewalMonths: $renewalMonths')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deleted,
    updatedAt,
    name,
    envelopeId,
    frequency,
    dayOfMonth,
    monthOfYear,
    startDate,
    endDate,
    pricingMode,
    payeeKey,
    isSubscription,
    commitmentEnd,
    renewalMonths,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringRuleRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.name == this.name &&
          other.envelopeId == this.envelopeId &&
          other.frequency == this.frequency &&
          other.dayOfMonth == this.dayOfMonth &&
          other.monthOfYear == this.monthOfYear &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.pricingMode == this.pricingMode &&
          other.payeeKey == this.payeeKey &&
          other.isSubscription == this.isSubscription &&
          other.commitmentEnd == this.commitmentEnd &&
          other.renewalMonths == this.renewalMonths);
}

class RecurringRulesCompanion extends UpdateCompanion<RecurringRuleRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> name;
  final Value<String> envelopeId;
  final Value<String> frequency;
  final Value<int> dayOfMonth;
  final Value<int?> monthOfYear;
  final Value<CalendarDate> startDate;
  final Value<CalendarDate?> endDate;
  final Value<String> pricingMode;
  final Value<String?> payeeKey;
  final Value<bool> isSubscription;
  final Value<CalendarDate?> commitmentEnd;
  final Value<int?> renewalMonths;
  final Value<int> rowid;
  const RecurringRulesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.envelopeId = const Value.absent(),
    this.frequency = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.monthOfYear = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.pricingMode = const Value.absent(),
    this.payeeKey = const Value.absent(),
    this.isSubscription = const Value.absent(),
    this.commitmentEnd = const Value.absent(),
    this.renewalMonths = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringRulesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String name,
    required String envelopeId,
    required String frequency,
    required int dayOfMonth,
    this.monthOfYear = const Value.absent(),
    required CalendarDate startDate,
    this.endDate = const Value.absent(),
    required String pricingMode,
    this.payeeKey = const Value.absent(),
    this.isSubscription = const Value.absent(),
    this.commitmentEnd = const Value.absent(),
    this.renewalMonths = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       name = Value(name),
       envelopeId = Value(envelopeId),
       frequency = Value(frequency),
       dayOfMonth = Value(dayOfMonth),
       startDate = Value(startDate),
       pricingMode = Value(pricingMode);
  static Insertable<RecurringRuleRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? name,
    Expression<String>? envelopeId,
    Expression<String>? frequency,
    Expression<int>? dayOfMonth,
    Expression<int>? monthOfYear,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<String>? pricingMode,
    Expression<String>? payeeKey,
    Expression<bool>? isSubscription,
    Expression<String>? commitmentEnd,
    Expression<int>? renewalMonths,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (name != null) 'name': name,
      if (envelopeId != null) 'envelope_id': envelopeId,
      if (frequency != null) 'frequency': frequency,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (monthOfYear != null) 'month_of_year': monthOfYear,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (pricingMode != null) 'pricing_mode': pricingMode,
      if (payeeKey != null) 'payee_key': payeeKey,
      if (isSubscription != null) 'is_subscription': isSubscription,
      if (commitmentEnd != null) 'commitment_end': commitmentEnd,
      if (renewalMonths != null) 'renewal_months': renewalMonths,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringRulesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? name,
    Value<String>? envelopeId,
    Value<String>? frequency,
    Value<int>? dayOfMonth,
    Value<int?>? monthOfYear,
    Value<CalendarDate>? startDate,
    Value<CalendarDate?>? endDate,
    Value<String>? pricingMode,
    Value<String?>? payeeKey,
    Value<bool>? isSubscription,
    Value<CalendarDate?>? commitmentEnd,
    Value<int?>? renewalMonths,
    Value<int>? rowid,
  }) {
    return RecurringRulesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      name: name ?? this.name,
      envelopeId: envelopeId ?? this.envelopeId,
      frequency: frequency ?? this.frequency,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      pricingMode: pricingMode ?? this.pricingMode,
      payeeKey: payeeKey ?? this.payeeKey,
      isSubscription: isSubscription ?? this.isSubscription,
      commitmentEnd: commitmentEnd ?? this.commitmentEnd,
      renewalMonths: renewalMonths ?? this.renewalMonths,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (envelopeId.present) {
      map['envelope_id'] = Variable<String>(envelopeId.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (monthOfYear.present) {
      map['month_of_year'] = Variable<int>(monthOfYear.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(
        $RecurringRulesTable.$converterstartDate.toSql(startDate.value),
      );
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(
        $RecurringRulesTable.$converterendDaten.toSql(endDate.value),
      );
    }
    if (pricingMode.present) {
      map['pricing_mode'] = Variable<String>(pricingMode.value);
    }
    if (payeeKey.present) {
      map['payee_key'] = Variable<String>(payeeKey.value);
    }
    if (isSubscription.present) {
      map['is_subscription'] = Variable<bool>(isSubscription.value);
    }
    if (commitmentEnd.present) {
      map['commitment_end'] = Variable<String>(
        $RecurringRulesTable.$convertercommitmentEndn.toSql(
          commitmentEnd.value,
        ),
      );
    }
    if (renewalMonths.present) {
      map['renewal_months'] = Variable<int>(renewalMonths.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringRulesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('name: $name, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('frequency: $frequency, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('monthOfYear: $monthOfYear, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('pricingMode: $pricingMode, ')
          ..write('payeeKey: $payeeKey, ')
          ..write('isSubscription: $isSubscription, ')
          ..write('commitmentEnd: $commitmentEnd, ')
          ..write('renewalMonths: $renewalMonths, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecurringPricesTable extends RecurringPrices
    with TableInfo<$RecurringPricesTable, RecurringPriceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecurringPricesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ruleIdMeta = const VerificationMeta('ruleId');
  @override
  late final GeneratedColumn<String> ruleId = GeneratedColumn<String>(
    'rule_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String>
  effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CalendarDate>($RecurringPricesTable.$convertereffectiveFrom);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    ruleId,
    effectiveFrom,
    amountMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recurring_prices';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecurringPriceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('rule_id')) {
      context.handle(
        _ruleIdMeta,
        ruleId.isAcceptableOrUnknown(data['rule_id']!, _ruleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ruleIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecurringPriceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecurringPriceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      ruleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule_id'],
      )!,
      effectiveFrom: $RecurringPricesTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
    );
  }

  @override
  $RecurringPricesTable createAlias(String alias) {
    return $RecurringPricesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<CalendarDate, String, String>
  $convertereffectiveFrom = const CalendarDateConverter();
}

class RecurringPriceRow extends DataClass
    implements Insertable<RecurringPriceRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String ruleId;
  final CalendarDate effectiveFrom;
  final int amountMinor;
  const RecurringPriceRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.ruleId,
    required this.effectiveFrom,
    required this.amountMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['rule_id'] = Variable<String>(ruleId);
    {
      map['effective_from'] = Variable<String>(
        $RecurringPricesTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    return map;
  }

  RecurringPricesCompanion toCompanion(bool nullToAbsent) {
    return RecurringPricesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      ruleId: Value(ruleId),
      effectiveFrom: Value(effectiveFrom),
      amountMinor: Value(amountMinor),
    );
  }

  factory RecurringPriceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecurringPriceRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      ruleId: serializer.fromJson<String>(json['ruleId']),
      effectiveFrom: $RecurringPricesTable.$convertereffectiveFrom.fromJson(
        serializer.fromJson<String>(json['effectiveFrom']),
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'ruleId': serializer.toJson<String>(ruleId),
      'effectiveFrom': serializer.toJson<String>(
        $RecurringPricesTable.$convertereffectiveFrom.toJson(effectiveFrom),
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
    };
  }

  RecurringPriceRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? ruleId,
    CalendarDate? effectiveFrom,
    int? amountMinor,
  }) => RecurringPriceRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    ruleId: ruleId ?? this.ruleId,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    amountMinor: amountMinor ?? this.amountMinor,
  );
  RecurringPriceRow copyWithCompanion(RecurringPricesCompanion data) {
    return RecurringPriceRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      ruleId: data.ruleId.present ? data.ruleId.value : this.ruleId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecurringPriceRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('ruleId: $ruleId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, deleted, updatedAt, ruleId, effectiveFrom, amountMinor);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecurringPriceRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.ruleId == this.ruleId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.amountMinor == this.amountMinor);
}

class RecurringPricesCompanion extends UpdateCompanion<RecurringPriceRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> ruleId;
  final Value<CalendarDate> effectiveFrom;
  final Value<int> amountMinor;
  final Value<int> rowid;
  const RecurringPricesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.ruleId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecurringPricesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String ruleId,
    required CalendarDate effectiveFrom,
    required int amountMinor,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       ruleId = Value(ruleId),
       effectiveFrom = Value(effectiveFrom),
       amountMinor = Value(amountMinor);
  static Insertable<RecurringPriceRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? ruleId,
    Expression<String>? effectiveFrom,
    Expression<int>? amountMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (ruleId != null) 'rule_id': ruleId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecurringPricesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? ruleId,
    Value<CalendarDate>? effectiveFrom,
    Value<int>? amountMinor,
    Value<int>? rowid,
  }) {
    return RecurringPricesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      ruleId: ruleId ?? this.ruleId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      amountMinor: amountMinor ?? this.amountMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (ruleId.present) {
      map['rule_id'] = Variable<String>(ruleId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $RecurringPricesTable.$convertereffectiveFrom.toSql(
          effectiveFrom.value,
        ),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecurringPricesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('ruleId: $ruleId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeeRulesTable extends PayeeRules
    with TableInfo<$PayeeRulesTable, PayeeRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeeRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payeeKeyMeta = const VerificationMeta(
    'payeeKey',
  );
  @override
  late final GeneratedColumn<String> payeeKey = GeneratedColumn<String>(
    'payee_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _envelopeIdMeta = const VerificationMeta(
    'envelopeId',
  );
  @override
  late final GeneratedColumn<String> envelopeId = GeneratedColumn<String>(
    'envelope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deleted,
    updatedAt,
    payeeKey,
    envelopeId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payee_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('payee_key')) {
      context.handle(
        _payeeKeyMeta,
        payeeKey.isAcceptableOrUnknown(data['payee_key']!, _payeeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeKeyMeta);
    }
    if (data.containsKey('envelope_id')) {
      context.handle(
        _envelopeIdMeta,
        envelopeId.isAcceptableOrUnknown(data['envelope_id']!, _envelopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_envelopeIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PayeeRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      payeeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_key'],
      )!,
      envelopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}envelope_id'],
      )!,
    );
  }

  @override
  $PayeeRulesTable createAlias(String alias) {
    return $PayeeRulesTable(attachedDatabase, alias);
  }
}

class PayeeRuleRow extends DataClass implements Insertable<PayeeRuleRow> {
  final String id;
  final bool deleted;
  final int updatedAt;
  final String payeeKey;
  final String envelopeId;
  const PayeeRuleRow({
    required this.id,
    required this.deleted,
    required this.updatedAt,
    required this.payeeKey,
    required this.envelopeId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deleted'] = Variable<bool>(deleted);
    map['updated_at'] = Variable<int>(updatedAt);
    map['payee_key'] = Variable<String>(payeeKey);
    map['envelope_id'] = Variable<String>(envelopeId);
    return map;
  }

  PayeeRulesCompanion toCompanion(bool nullToAbsent) {
    return PayeeRulesCompanion(
      id: Value(id),
      deleted: Value(deleted),
      updatedAt: Value(updatedAt),
      payeeKey: Value(payeeKey),
      envelopeId: Value(envelopeId),
    );
  }

  factory PayeeRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeRuleRow(
      id: serializer.fromJson<String>(json['id']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      payeeKey: serializer.fromJson<String>(json['payeeKey']),
      envelopeId: serializer.fromJson<String>(json['envelopeId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deleted': serializer.toJson<bool>(deleted),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'payeeKey': serializer.toJson<String>(payeeKey),
      'envelopeId': serializer.toJson<String>(envelopeId),
    };
  }

  PayeeRuleRow copyWith({
    String? id,
    bool? deleted,
    int? updatedAt,
    String? payeeKey,
    String? envelopeId,
  }) => PayeeRuleRow(
    id: id ?? this.id,
    deleted: deleted ?? this.deleted,
    updatedAt: updatedAt ?? this.updatedAt,
    payeeKey: payeeKey ?? this.payeeKey,
    envelopeId: envelopeId ?? this.envelopeId,
  );
  PayeeRuleRow copyWithCompanion(PayeeRulesCompanion data) {
    return PayeeRuleRow(
      id: data.id.present ? data.id.value : this.id,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      payeeKey: data.payeeKey.present ? data.payeeKey.value : this.payeeKey,
      envelopeId: data.envelopeId.present
          ? data.envelopeId.value
          : this.envelopeId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRuleRow(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('payeeKey: $payeeKey, ')
          ..write('envelopeId: $envelopeId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, deleted, updatedAt, payeeKey, envelopeId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeRuleRow &&
          other.id == this.id &&
          other.deleted == this.deleted &&
          other.updatedAt == this.updatedAt &&
          other.payeeKey == this.payeeKey &&
          other.envelopeId == this.envelopeId);
}

class PayeeRulesCompanion extends UpdateCompanion<PayeeRuleRow> {
  final Value<String> id;
  final Value<bool> deleted;
  final Value<int> updatedAt;
  final Value<String> payeeKey;
  final Value<String> envelopeId;
  final Value<int> rowid;
  const PayeeRulesCompanion({
    this.id = const Value.absent(),
    this.deleted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.payeeKey = const Value.absent(),
    this.envelopeId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeeRulesCompanion.insert({
    required String id,
    this.deleted = const Value.absent(),
    required int updatedAt,
    required String payeeKey,
    required String envelopeId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       payeeKey = Value(payeeKey),
       envelopeId = Value(envelopeId);
  static Insertable<PayeeRuleRow> custom({
    Expression<String>? id,
    Expression<bool>? deleted,
    Expression<int>? updatedAt,
    Expression<String>? payeeKey,
    Expression<String>? envelopeId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deleted != null) 'deleted': deleted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (payeeKey != null) 'payee_key': payeeKey,
      if (envelopeId != null) 'envelope_id': envelopeId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeeRulesCompanion copyWith({
    Value<String>? id,
    Value<bool>? deleted,
    Value<int>? updatedAt,
    Value<String>? payeeKey,
    Value<String>? envelopeId,
    Value<int>? rowid,
  }) {
    return PayeeRulesCompanion(
      id: id ?? this.id,
      deleted: deleted ?? this.deleted,
      updatedAt: updatedAt ?? this.updatedAt,
      payeeKey: payeeKey ?? this.payeeKey,
      envelopeId: envelopeId ?? this.envelopeId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (payeeKey.present) {
      map['payee_key'] = Variable<String>(payeeKey.value);
    }
    if (envelopeId.present) {
      map['envelope_id'] = Variable<String>(envelopeId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRulesCompanion(')
          ..write('id: $id, ')
          ..write('deleted: $deleted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('payeeKey: $payeeKey, ')
          ..write('envelopeId: $envelopeId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$EnveloDatabase extends GeneratedDatabase {
  _$EnveloDatabase(QueryExecutor e) : super(e);
  $EnveloDatabaseManager get managers => $EnveloDatabaseManager(this);
  late final $BudgetSettingsTableTable budgetSettingsTable =
      $BudgetSettingsTableTable(this);
  late final $HouseholdMembersTable householdMembers = $HouseholdMembersTable(
    this,
  );
  late final $IncomesTable incomes = $IncomesTable(this);
  late final $IncomeAmountsTable incomeAmounts = $IncomeAmountsTable(this);
  late final $IncomeOverridesTable incomeOverrides = $IncomeOverridesTable(
    this,
  );
  late final $EnvelopesTable envelopes = $EnvelopesTable(this);
  late final $AllocationsTable allocations = $AllocationsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $RecurringRulesTable recurringRules = $RecurringRulesTable(this);
  late final $RecurringPricesTable recurringPrices = $RecurringPricesTable(
    this,
  );
  late final $PayeeRulesTable payeeRules = $PayeeRulesTable(this);
  late final Index incomeAmountsIncome = Index(
    'income_amounts_income',
    'CREATE INDEX income_amounts_income ON income_amounts (income_id)',
  );
  late final Index incomeOverridesIncome = Index(
    'income_overrides_income',
    'CREATE INDEX income_overrides_income ON income_overrides (income_id)',
  );
  late final Index allocationsEnvelope = Index(
    'allocations_envelope',
    'CREATE INDEX allocations_envelope ON allocations (envelope_id)',
  );
  late final Index transactionsDate = Index(
    'transactions_date',
    'CREATE INDEX transactions_date ON transactions (date)',
  );
  late final Index transactionsRule = Index(
    'transactions_rule',
    'CREATE INDEX transactions_rule ON transactions (recurring_rule_id)',
  );
  late final Index recurringPricesRule = Index(
    'recurring_prices_rule',
    'CREATE INDEX recurring_prices_rule ON recurring_prices (rule_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    budgetSettingsTable,
    householdMembers,
    incomes,
    incomeAmounts,
    incomeOverrides,
    envelopes,
    allocations,
    transactions,
    recurringRules,
    recurringPrices,
    payeeRules,
    incomeAmountsIncome,
    incomeOverridesIncome,
    allocationsEnvelope,
    transactionsDate,
    transactionsRule,
    recurringPricesRule,
  ];
}

typedef $$BudgetSettingsTableTableCreateCompanionBuilder =
    BudgetSettingsTableCompanion Function({
      Value<int> id,
      required String currency,
      required int periodStartDay,
      required int updatedAt,
    });
typedef $$BudgetSettingsTableTableUpdateCompanionBuilder =
    BudgetSettingsTableCompanion Function({
      Value<int> id,
      Value<String> currency,
      Value<int> periodStartDay,
      Value<int> updatedAt,
    });

class $$BudgetSettingsTableTableFilterComposer
    extends Composer<_$EnveloDatabase, $BudgetSettingsTableTable> {
  $$BudgetSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periodStartDay => $composableBuilder(
    column: $table.periodStartDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BudgetSettingsTableTableOrderingComposer
    extends Composer<_$EnveloDatabase, $BudgetSettingsTableTable> {
  $$BudgetSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periodStartDay => $composableBuilder(
    column: $table.periodStartDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BudgetSettingsTableTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $BudgetSettingsTableTable> {
  $$BudgetSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<int> get periodStartDay => $composableBuilder(
    column: $table.periodStartDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BudgetSettingsTableTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $BudgetSettingsTableTable,
          BudgetSettingsRow,
          $$BudgetSettingsTableTableFilterComposer,
          $$BudgetSettingsTableTableOrderingComposer,
          $$BudgetSettingsTableTableAnnotationComposer,
          $$BudgetSettingsTableTableCreateCompanionBuilder,
          $$BudgetSettingsTableTableUpdateCompanionBuilder,
          (
            BudgetSettingsRow,
            BaseReferences<
              _$EnveloDatabase,
              $BudgetSettingsTableTable,
              BudgetSettingsRow
            >,
          ),
          BudgetSettingsRow,
          PrefetchHooks Function()
        > {
  $$BudgetSettingsTableTableTableManager(
    _$EnveloDatabase db,
    $BudgetSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BudgetSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BudgetSettingsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$BudgetSettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<int> periodStartDay = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => BudgetSettingsTableCompanion(
                id: id,
                currency: currency,
                periodStartDay: periodStartDay,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String currency,
                required int periodStartDay,
                required int updatedAt,
              }) => BudgetSettingsTableCompanion.insert(
                id: id,
                currency: currency,
                periodStartDay: periodStartDay,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BudgetSettingsTableTable, BudgetSettingsRow>(
                    table,
                  ),
                  BaseReferences<
                    _$EnveloDatabase,
                    $BudgetSettingsTableTable,
                    BudgetSettingsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BudgetSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $BudgetSettingsTableTable,
      BudgetSettingsRow,
      $$BudgetSettingsTableTableFilterComposer,
      $$BudgetSettingsTableTableOrderingComposer,
      $$BudgetSettingsTableTableAnnotationComposer,
      $$BudgetSettingsTableTableCreateCompanionBuilder,
      $$BudgetSettingsTableTableUpdateCompanionBuilder,
      (
        BudgetSettingsRow,
        BaseReferences<
          _$EnveloDatabase,
          $BudgetSettingsTableTable,
          BudgetSettingsRow
        >,
      ),
      BudgetSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$HouseholdMembersTableCreateCompanionBuilder =
    HouseholdMembersCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String name,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$HouseholdMembersTableUpdateCompanionBuilder =
    HouseholdMembersCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> name,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$HouseholdMembersTableFilterComposer
    extends Composer<_$EnveloDatabase, $HouseholdMembersTable> {
  $$HouseholdMembersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HouseholdMembersTableOrderingComposer
    extends Composer<_$EnveloDatabase, $HouseholdMembersTable> {
  $$HouseholdMembersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HouseholdMembersTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $HouseholdMembersTable> {
  $$HouseholdMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$HouseholdMembersTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $HouseholdMembersTable,
          MemberRow,
          $$HouseholdMembersTableFilterComposer,
          $$HouseholdMembersTableOrderingComposer,
          $$HouseholdMembersTableAnnotationComposer,
          $$HouseholdMembersTableCreateCompanionBuilder,
          $$HouseholdMembersTableUpdateCompanionBuilder,
          (
            MemberRow,
            BaseReferences<_$EnveloDatabase, $HouseholdMembersTable, MemberRow>,
          ),
          MemberRow,
          PrefetchHooks Function()
        > {
  $$HouseholdMembersTableTableManager(
    _$EnveloDatabase db,
    $HouseholdMembersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HouseholdMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HouseholdMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HouseholdMembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HouseholdMembersCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String name,
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HouseholdMembersCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HouseholdMembersTable, MemberRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $HouseholdMembersTable,
                    MemberRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HouseholdMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $HouseholdMembersTable,
      MemberRow,
      $$HouseholdMembersTableFilterComposer,
      $$HouseholdMembersTableOrderingComposer,
      $$HouseholdMembersTableAnnotationComposer,
      $$HouseholdMembersTableCreateCompanionBuilder,
      $$HouseholdMembersTableUpdateCompanionBuilder,
      (
        MemberRow,
        BaseReferences<_$EnveloDatabase, $HouseholdMembersTable, MemberRow>,
      ),
      MemberRow,
      PrefetchHooks Function()
    >;
typedef $$IncomesTableCreateCompanionBuilder = IncomesCompanion Function({
  required String id,
  Value<bool> deleted,
  required int updatedAt,
  required String label,
  Value<String?> memberId,
  Value<int?> payDay,
  Value<CalendarDate?> archivedOn,
  Value<int> sortOrder,
  Value<String?> payeeKey,
  Value<int> rowid,
});
typedef $$IncomesTableUpdateCompanionBuilder = IncomesCompanion Function({
  Value<String> id,
  Value<bool> deleted,
  Value<int> updatedAt,
  Value<String> label,
  Value<String?> memberId,
  Value<int?> payDay,
  Value<CalendarDate?> archivedOn,
  Value<int> sortOrder,
  Value<String?> payeeKey,
  Value<int> rowid,
});

class $$IncomesTableFilterComposer
    extends Composer<_$EnveloDatabase, $IncomesTable> {
  $$IncomesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get payDay => $composableBuilder(
    column: $table.payDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get archivedOn => $composableBuilder(
    column: $table.archivedOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncomesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $IncomesTable> {
  $$IncomesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get memberId => $composableBuilder(
    column: $table.memberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get payDay => $composableBuilder(
    column: $table.payDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivedOn => $composableBuilder(
    column: $table.archivedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncomesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $IncomesTable> {
  $$IncomesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get memberId =>
      $composableBuilder(column: $table.memberId, builder: (column) => column);

  GeneratedColumn<int> get payDay =>
      $composableBuilder(column: $table.payDay, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get archivedOn =>
      $composableBuilder(
        column: $table.archivedOn,
        builder: (column) => column,
      );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get payeeKey =>
      $composableBuilder(column: $table.payeeKey, builder: (column) => column);
}

class $$IncomesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $IncomesTable,
          IncomeRow,
          $$IncomesTableFilterComposer,
          $$IncomesTableOrderingComposer,
          $$IncomesTableAnnotationComposer,
          $$IncomesTableCreateCompanionBuilder,
          $$IncomesTableUpdateCompanionBuilder,
          (
            IncomeRow,
            BaseReferences<_$EnveloDatabase, $IncomesTable, IncomeRow>,
          ),
          IncomeRow,
          PrefetchHooks Function()
        > {
  $$IncomesTableTableManager(_$EnveloDatabase db, $IncomesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncomesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncomesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncomesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> memberId = const Value.absent(),
                Value<int?> payDay = const Value.absent(),
                Value<CalendarDate?> archivedOn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> payeeKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncomesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                label: label,
                memberId: memberId,
                payDay: payDay,
                archivedOn: archivedOn,
                sortOrder: sortOrder,
                payeeKey: payeeKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String label,
                Value<String?> memberId = const Value.absent(),
                Value<int?> payDay = const Value.absent(),
                Value<CalendarDate?> archivedOn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> payeeKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncomesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                label: label,
                memberId: memberId,
                payDay: payDay,
                archivedOn: archivedOn,
                sortOrder: sortOrder,
                payeeKey: payeeKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IncomesTable, IncomeRow>(table),
                  BaseReferences<_$EnveloDatabase, $IncomesTable, IncomeRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IncomesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $IncomesTable,
      IncomeRow,
      $$IncomesTableFilterComposer,
      $$IncomesTableOrderingComposer,
      $$IncomesTableAnnotationComposer,
      $$IncomesTableCreateCompanionBuilder,
      $$IncomesTableUpdateCompanionBuilder,
      (IncomeRow, BaseReferences<_$EnveloDatabase, $IncomesTable, IncomeRow>),
      IncomeRow,
      PrefetchHooks Function()
    >;
typedef $$IncomeAmountsTableCreateCompanionBuilder =
    IncomeAmountsCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String incomeId,
      required CalendarDate effectiveFrom,
      required int amountMinor,
      Value<int> rowid,
    });
typedef $$IncomeAmountsTableUpdateCompanionBuilder =
    IncomeAmountsCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> incomeId,
      Value<CalendarDate> effectiveFrom,
      Value<int> amountMinor,
      Value<int> rowid,
    });

class $$IncomeAmountsTableFilterComposer
    extends Composer<_$EnveloDatabase, $IncomeAmountsTable> {
  $$IncomeAmountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incomeId => $composableBuilder(
    column: $table.incomeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncomeAmountsTableOrderingComposer
    extends Composer<_$EnveloDatabase, $IncomeAmountsTable> {
  $$IncomeAmountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incomeId => $composableBuilder(
    column: $table.incomeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncomeAmountsTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $IncomeAmountsTable> {
  $$IncomeAmountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get incomeId =>
      $composableBuilder(column: $table.incomeId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get effectiveFrom =>
      $composableBuilder(
        column: $table.effectiveFrom,
        builder: (column) => column,
      );

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );
}

class $$IncomeAmountsTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $IncomeAmountsTable,
          IncomeAmountRow,
          $$IncomeAmountsTableFilterComposer,
          $$IncomeAmountsTableOrderingComposer,
          $$IncomeAmountsTableAnnotationComposer,
          $$IncomeAmountsTableCreateCompanionBuilder,
          $$IncomeAmountsTableUpdateCompanionBuilder,
          (
            IncomeAmountRow,
            BaseReferences<
              _$EnveloDatabase,
              $IncomeAmountsTable,
              IncomeAmountRow
            >,
          ),
          IncomeAmountRow,
          PrefetchHooks Function()
        > {
  $$IncomeAmountsTableTableManager(
    _$EnveloDatabase db,
    $IncomeAmountsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncomeAmountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncomeAmountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncomeAmountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> incomeId = const Value.absent(),
                Value<CalendarDate> effectiveFrom = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncomeAmountsCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                incomeId: incomeId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String incomeId,
                required CalendarDate effectiveFrom,
                required int amountMinor,
                Value<int> rowid = const Value.absent(),
              }) => IncomeAmountsCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                incomeId: incomeId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IncomeAmountsTable, IncomeAmountRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $IncomeAmountsTable,
                    IncomeAmountRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IncomeAmountsTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $IncomeAmountsTable,
      IncomeAmountRow,
      $$IncomeAmountsTableFilterComposer,
      $$IncomeAmountsTableOrderingComposer,
      $$IncomeAmountsTableAnnotationComposer,
      $$IncomeAmountsTableCreateCompanionBuilder,
      $$IncomeAmountsTableUpdateCompanionBuilder,
      (
        IncomeAmountRow,
        BaseReferences<_$EnveloDatabase, $IncomeAmountsTable, IncomeAmountRow>,
      ),
      IncomeAmountRow,
      PrefetchHooks Function()
    >;
typedef $$IncomeOverridesTableCreateCompanionBuilder =
    IncomeOverridesCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String incomeId,
      required CalendarDate periodStart,
      required int amountMinor,
      Value<int> rowid,
    });
typedef $$IncomeOverridesTableUpdateCompanionBuilder =
    IncomeOverridesCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> incomeId,
      Value<CalendarDate> periodStart,
      Value<int> amountMinor,
      Value<int> rowid,
    });

class $$IncomeOverridesTableFilterComposer
    extends Composer<_$EnveloDatabase, $IncomeOverridesTable> {
  $$IncomeOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get incomeId => $composableBuilder(
    column: $table.incomeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IncomeOverridesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $IncomeOverridesTable> {
  $$IncomeOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get incomeId => $composableBuilder(
    column: $table.incomeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IncomeOverridesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $IncomeOverridesTable> {
  $$IncomeOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get incomeId =>
      $composableBuilder(column: $table.incomeId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get periodStart =>
      $composableBuilder(
        column: $table.periodStart,
        builder: (column) => column,
      );

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );
}

class $$IncomeOverridesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $IncomeOverridesTable,
          IncomeOverrideRow,
          $$IncomeOverridesTableFilterComposer,
          $$IncomeOverridesTableOrderingComposer,
          $$IncomeOverridesTableAnnotationComposer,
          $$IncomeOverridesTableCreateCompanionBuilder,
          $$IncomeOverridesTableUpdateCompanionBuilder,
          (
            IncomeOverrideRow,
            BaseReferences<
              _$EnveloDatabase,
              $IncomeOverridesTable,
              IncomeOverrideRow
            >,
          ),
          IncomeOverrideRow,
          PrefetchHooks Function()
        > {
  $$IncomeOverridesTableTableManager(
    _$EnveloDatabase db,
    $IncomeOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IncomeOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IncomeOverridesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IncomeOverridesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> incomeId = const Value.absent(),
                Value<CalendarDate> periodStart = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IncomeOverridesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                incomeId: incomeId,
                periodStart: periodStart,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String incomeId,
                required CalendarDate periodStart,
                required int amountMinor,
                Value<int> rowid = const Value.absent(),
              }) => IncomeOverridesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                incomeId: incomeId,
                periodStart: periodStart,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IncomeOverridesTable, IncomeOverrideRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $IncomeOverridesTable,
                    IncomeOverrideRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IncomeOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $IncomeOverridesTable,
      IncomeOverrideRow,
      $$IncomeOverridesTableFilterComposer,
      $$IncomeOverridesTableOrderingComposer,
      $$IncomeOverridesTableAnnotationComposer,
      $$IncomeOverridesTableCreateCompanionBuilder,
      $$IncomeOverridesTableUpdateCompanionBuilder,
      (
        IncomeOverrideRow,
        BaseReferences<
          _$EnveloDatabase,
          $IncomeOverridesTable,
          IncomeOverrideRow
        >,
      ),
      IncomeOverrideRow,
      PrefetchHooks Function()
    >;
typedef $$EnvelopesTableCreateCompanionBuilder = EnvelopesCompanion Function({
  required String id,
  Value<bool> deleted,
  required int updatedAt,
  required String name,
  Value<String?> icon,
  Value<int?> color,
  Value<int> sortOrder,
  Value<bool> isDefault,
  Value<CalendarDate?> archivedOn,
  Value<int> rowid,
});
typedef $$EnvelopesTableUpdateCompanionBuilder = EnvelopesCompanion Function({
  Value<String> id,
  Value<bool> deleted,
  Value<int> updatedAt,
  Value<String> name,
  Value<String?> icon,
  Value<int?> color,
  Value<int> sortOrder,
  Value<bool> isDefault,
  Value<CalendarDate?> archivedOn,
  Value<int> rowid,
});

class $$EnvelopesTableFilterComposer
    extends Composer<_$EnveloDatabase, $EnvelopesTable> {
  $$EnvelopesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get archivedOn => $composableBuilder(
    column: $table.archivedOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$EnvelopesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $EnvelopesTable> {
  $$EnvelopesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get archivedOn => $composableBuilder(
    column: $table.archivedOn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EnvelopesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $EnvelopesTable> {
  $$EnvelopesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get archivedOn =>
      $composableBuilder(
        column: $table.archivedOn,
        builder: (column) => column,
      );
}

class $$EnvelopesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $EnvelopesTable,
          EnvelopeRow,
          $$EnvelopesTableFilterComposer,
          $$EnvelopesTableOrderingComposer,
          $$EnvelopesTableAnnotationComposer,
          $$EnvelopesTableCreateCompanionBuilder,
          $$EnvelopesTableUpdateCompanionBuilder,
          (
            EnvelopeRow,
            BaseReferences<_$EnveloDatabase, $EnvelopesTable, EnvelopeRow>,
          ),
          EnvelopeRow,
          PrefetchHooks Function()
        > {
  $$EnvelopesTableTableManager(_$EnveloDatabase db, $EnvelopesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EnvelopesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EnvelopesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EnvelopesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<CalendarDate?> archivedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EnvelopesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                icon: icon,
                color: color,
                sortOrder: sortOrder,
                isDefault: isDefault,
                archivedOn: archivedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<CalendarDate?> archivedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EnvelopesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                icon: icon,
                color: color,
                sortOrder: sortOrder,
                isDefault: isDefault,
                archivedOn: archivedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EnvelopesTable, EnvelopeRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $EnvelopesTable,
                    EnvelopeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EnvelopesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $EnvelopesTable,
      EnvelopeRow,
      $$EnvelopesTableFilterComposer,
      $$EnvelopesTableOrderingComposer,
      $$EnvelopesTableAnnotationComposer,
      $$EnvelopesTableCreateCompanionBuilder,
      $$EnvelopesTableUpdateCompanionBuilder,
      (
        EnvelopeRow,
        BaseReferences<_$EnveloDatabase, $EnvelopesTable, EnvelopeRow>,
      ),
      EnvelopeRow,
      PrefetchHooks Function()
    >;
typedef $$AllocationsTableCreateCompanionBuilder =
    AllocationsCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String envelopeId,
      required CalendarDate effectiveFrom,
      required int amountMinor,
      Value<int> rowid,
    });
typedef $$AllocationsTableUpdateCompanionBuilder =
    AllocationsCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> envelopeId,
      Value<CalendarDate> effectiveFrom,
      Value<int> amountMinor,
      Value<int> rowid,
    });

class $$AllocationsTableFilterComposer
    extends Composer<_$EnveloDatabase, $AllocationsTable> {
  $$AllocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AllocationsTableOrderingComposer
    extends Composer<_$EnveloDatabase, $AllocationsTable> {
  $$AllocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AllocationsTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $AllocationsTable> {
  $$AllocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CalendarDate, String> get effectiveFrom =>
      $composableBuilder(
        column: $table.effectiveFrom,
        builder: (column) => column,
      );

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );
}

class $$AllocationsTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $AllocationsTable,
          AllocationRow,
          $$AllocationsTableFilterComposer,
          $$AllocationsTableOrderingComposer,
          $$AllocationsTableAnnotationComposer,
          $$AllocationsTableCreateCompanionBuilder,
          $$AllocationsTableUpdateCompanionBuilder,
          (
            AllocationRow,
            BaseReferences<_$EnveloDatabase, $AllocationsTable, AllocationRow>,
          ),
          AllocationRow,
          PrefetchHooks Function()
        > {
  $$AllocationsTableTableManager(_$EnveloDatabase db, $AllocationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AllocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AllocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AllocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> envelopeId = const Value.absent(),
                Value<CalendarDate> effectiveFrom = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AllocationsCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                envelopeId: envelopeId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String envelopeId,
                required CalendarDate effectiveFrom,
                required int amountMinor,
                Value<int> rowid = const Value.absent(),
              }) => AllocationsCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                envelopeId: envelopeId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AllocationsTable, AllocationRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $AllocationsTable,
                    AllocationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AllocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $AllocationsTable,
      AllocationRow,
      $$AllocationsTableFilterComposer,
      $$AllocationsTableOrderingComposer,
      $$AllocationsTableAnnotationComposer,
      $$AllocationsTableCreateCompanionBuilder,
      $$AllocationsTableUpdateCompanionBuilder,
      (
        AllocationRow,
        BaseReferences<_$EnveloDatabase, $AllocationsTable, AllocationRow>,
      ),
      AllocationRow,
      PrefetchHooks Function()
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required CalendarDate date,
      required int amountMinor,
      required String kind,
      required String envelopeId,
      Value<String?> description,
      Value<String?> recurringRuleId,
      required int createdAt,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<CalendarDate> date,
      Value<int> amountMinor,
      Value<String> kind,
      Value<String> envelopeId,
      Value<String?> description,
      Value<String?> recurringRuleId,
      Value<int> createdAt,
      Value<int> rowid,
    });

class $$TransactionsTableFilterComposer
    extends Composer<_$EnveloDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$EnveloDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurringRuleId => $composableBuilder(
    column: $table.recurringRuleId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $TransactionsTable,
          TransactionRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (
            TransactionRow,
            BaseReferences<
              _$EnveloDatabase,
              $TransactionsTable,
              TransactionRow
            >,
          ),
          TransactionRow,
          PrefetchHooks Function()
        > {
  $$TransactionsTableTableManager(_$EnveloDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<CalendarDate> date = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> envelopeId = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> recurringRuleId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                date: date,
                amountMinor: amountMinor,
                kind: kind,
                envelopeId: envelopeId,
                description: description,
                recurringRuleId: recurringRuleId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required CalendarDate date,
                required int amountMinor,
                required String kind,
                required String envelopeId,
                Value<String?> description = const Value.absent(),
                Value<String?> recurringRuleId = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                date: date,
                amountMinor: amountMinor,
                kind: kind,
                envelopeId: envelopeId,
                description: description,
                recurringRuleId: recurringRuleId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $TransactionsTable,
                    TransactionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $TransactionsTable,
      TransactionRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (
        TransactionRow,
        BaseReferences<_$EnveloDatabase, $TransactionsTable, TransactionRow>,
      ),
      TransactionRow,
      PrefetchHooks Function()
    >;
typedef $$RecurringRulesTableCreateCompanionBuilder =
    RecurringRulesCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String name,
      required String envelopeId,
      required String frequency,
      required int dayOfMonth,
      Value<int?> monthOfYear,
      required CalendarDate startDate,
      Value<CalendarDate?> endDate,
      required String pricingMode,
      Value<String?> payeeKey,
      Value<bool> isSubscription,
      Value<CalendarDate?> commitmentEnd,
      Value<int?> renewalMonths,
      Value<int> rowid,
    });
typedef $$RecurringRulesTableUpdateCompanionBuilder =
    RecurringRulesCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> name,
      Value<String> envelopeId,
      Value<String> frequency,
      Value<int> dayOfMonth,
      Value<int?> monthOfYear,
      Value<CalendarDate> startDate,
      Value<CalendarDate?> endDate,
      Value<String> pricingMode,
      Value<String?> payeeKey,
      Value<bool> isSubscription,
      Value<CalendarDate?> commitmentEnd,
      Value<int?> renewalMonths,
      Value<int> rowid,
    });

class $$RecurringRulesTableFilterComposer
    extends Composer<_$EnveloDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get pricingMode => $composableBuilder(
    column: $table.pricingMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSubscription => $composableBuilder(
    column: $table.isSubscription,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get commitmentEnd => $composableBuilder(
    column: $table.commitmentEnd,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get renewalMonths => $composableBuilder(
    column: $table.renewalMonths,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecurringRulesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pricingMode => $composableBuilder(
    column: $table.pricingMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSubscription => $composableBuilder(
    column: $table.isSubscription,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commitmentEnd => $composableBuilder(
    column: $table.commitmentEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get renewalMonths => $composableBuilder(
    column: $table.renewalMonths,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecurringRulesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $RecurringRulesTable> {
  $$RecurringRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthOfYear => $composableBuilder(
    column: $table.monthOfYear,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CalendarDate, String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<String> get pricingMode => $composableBuilder(
    column: $table.pricingMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payeeKey =>
      $composableBuilder(column: $table.payeeKey, builder: (column) => column);

  GeneratedColumn<bool> get isSubscription => $composableBuilder(
    column: $table.isSubscription,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get commitmentEnd =>
      $composableBuilder(
        column: $table.commitmentEnd,
        builder: (column) => column,
      );

  GeneratedColumn<int> get renewalMonths => $composableBuilder(
    column: $table.renewalMonths,
    builder: (column) => column,
  );
}

class $$RecurringRulesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $RecurringRulesTable,
          RecurringRuleRow,
          $$RecurringRulesTableFilterComposer,
          $$RecurringRulesTableOrderingComposer,
          $$RecurringRulesTableAnnotationComposer,
          $$RecurringRulesTableCreateCompanionBuilder,
          $$RecurringRulesTableUpdateCompanionBuilder,
          (
            RecurringRuleRow,
            BaseReferences<
              _$EnveloDatabase,
              $RecurringRulesTable,
              RecurringRuleRow
            >,
          ),
          RecurringRuleRow,
          PrefetchHooks Function()
        > {
  $$RecurringRulesTableTableManager(
    _$EnveloDatabase db,
    $RecurringRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> envelopeId = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<int> dayOfMonth = const Value.absent(),
                Value<int?> monthOfYear = const Value.absent(),
                Value<CalendarDate> startDate = const Value.absent(),
                Value<CalendarDate?> endDate = const Value.absent(),
                Value<String> pricingMode = const Value.absent(),
                Value<String?> payeeKey = const Value.absent(),
                Value<bool> isSubscription = const Value.absent(),
                Value<CalendarDate?> commitmentEnd = const Value.absent(),
                Value<int?> renewalMonths = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                envelopeId: envelopeId,
                frequency: frequency,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                startDate: startDate,
                endDate: endDate,
                pricingMode: pricingMode,
                payeeKey: payeeKey,
                isSubscription: isSubscription,
                commitmentEnd: commitmentEnd,
                renewalMonths: renewalMonths,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String name,
                required String envelopeId,
                required String frequency,
                required int dayOfMonth,
                Value<int?> monthOfYear = const Value.absent(),
                required CalendarDate startDate,
                Value<CalendarDate?> endDate = const Value.absent(),
                required String pricingMode,
                Value<String?> payeeKey = const Value.absent(),
                Value<bool> isSubscription = const Value.absent(),
                Value<CalendarDate?> commitmentEnd = const Value.absent(),
                Value<int?> renewalMonths = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringRulesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                name: name,
                envelopeId: envelopeId,
                frequency: frequency,
                dayOfMonth: dayOfMonth,
                monthOfYear: monthOfYear,
                startDate: startDate,
                endDate: endDate,
                pricingMode: pricingMode,
                payeeKey: payeeKey,
                isSubscription: isSubscription,
                commitmentEnd: commitmentEnd,
                renewalMonths: renewalMonths,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecurringRulesTable, RecurringRuleRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $RecurringRulesTable,
                    RecurringRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecurringRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $RecurringRulesTable,
      RecurringRuleRow,
      $$RecurringRulesTableFilterComposer,
      $$RecurringRulesTableOrderingComposer,
      $$RecurringRulesTableAnnotationComposer,
      $$RecurringRulesTableCreateCompanionBuilder,
      $$RecurringRulesTableUpdateCompanionBuilder,
      (
        RecurringRuleRow,
        BaseReferences<
          _$EnveloDatabase,
          $RecurringRulesTable,
          RecurringRuleRow
        >,
      ),
      RecurringRuleRow,
      PrefetchHooks Function()
    >;
typedef $$RecurringPricesTableCreateCompanionBuilder =
    RecurringPricesCompanion Function({
      required String id,
      Value<bool> deleted,
      required int updatedAt,
      required String ruleId,
      required CalendarDate effectiveFrom,
      required int amountMinor,
      Value<int> rowid,
    });
typedef $$RecurringPricesTableUpdateCompanionBuilder =
    RecurringPricesCompanion Function({
      Value<String> id,
      Value<bool> deleted,
      Value<int> updatedAt,
      Value<String> ruleId,
      Value<CalendarDate> effectiveFrom,
      Value<int> amountMinor,
      Value<int> rowid,
    });

class $$RecurringPricesTableFilterComposer
    extends Composer<_$EnveloDatabase, $RecurringPricesTable> {
  $$RecurringPricesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ruleId => $composableBuilder(
    column: $table.ruleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecurringPricesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $RecurringPricesTable> {
  $$RecurringPricesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ruleId => $composableBuilder(
    column: $table.ruleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecurringPricesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $RecurringPricesTable> {
  $$RecurringPricesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get ruleId =>
      $composableBuilder(column: $table.ruleId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get effectiveFrom =>
      $composableBuilder(
        column: $table.effectiveFrom,
        builder: (column) => column,
      );

  GeneratedColumn<int> get amountMinor => $composableBuilder(
    column: $table.amountMinor,
    builder: (column) => column,
  );
}

class $$RecurringPricesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $RecurringPricesTable,
          RecurringPriceRow,
          $$RecurringPricesTableFilterComposer,
          $$RecurringPricesTableOrderingComposer,
          $$RecurringPricesTableAnnotationComposer,
          $$RecurringPricesTableCreateCompanionBuilder,
          $$RecurringPricesTableUpdateCompanionBuilder,
          (
            RecurringPriceRow,
            BaseReferences<
              _$EnveloDatabase,
              $RecurringPricesTable,
              RecurringPriceRow
            >,
          ),
          RecurringPriceRow,
          PrefetchHooks Function()
        > {
  $$RecurringPricesTableTableManager(
    _$EnveloDatabase db,
    $RecurringPricesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecurringPricesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecurringPricesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecurringPricesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> ruleId = const Value.absent(),
                Value<CalendarDate> effectiveFrom = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RecurringPricesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                ruleId: ruleId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String ruleId,
                required CalendarDate effectiveFrom,
                required int amountMinor,
                Value<int> rowid = const Value.absent(),
              }) => RecurringPricesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                ruleId: ruleId,
                effectiveFrom: effectiveFrom,
                amountMinor: amountMinor,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RecurringPricesTable, RecurringPriceRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $RecurringPricesTable,
                    RecurringPriceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecurringPricesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $RecurringPricesTable,
      RecurringPriceRow,
      $$RecurringPricesTableFilterComposer,
      $$RecurringPricesTableOrderingComposer,
      $$RecurringPricesTableAnnotationComposer,
      $$RecurringPricesTableCreateCompanionBuilder,
      $$RecurringPricesTableUpdateCompanionBuilder,
      (
        RecurringPriceRow,
        BaseReferences<
          _$EnveloDatabase,
          $RecurringPricesTable,
          RecurringPriceRow
        >,
      ),
      RecurringPriceRow,
      PrefetchHooks Function()
    >;
typedef $$PayeeRulesTableCreateCompanionBuilder = PayeeRulesCompanion Function({
  required String id,
  Value<bool> deleted,
  required int updatedAt,
  required String payeeKey,
  required String envelopeId,
  Value<int> rowid,
});
typedef $$PayeeRulesTableUpdateCompanionBuilder = PayeeRulesCompanion Function({
  Value<String> id,
  Value<bool> deleted,
  Value<int> updatedAt,
  Value<String> payeeKey,
  Value<String> envelopeId,
  Value<int> rowid,
});

class $$PayeeRulesTableFilterComposer
    extends Composer<_$EnveloDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PayeeRulesTableOrderingComposer
    extends Composer<_$EnveloDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payeeKey => $composableBuilder(
    column: $table.payeeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PayeeRulesTableAnnotationComposer
    extends Composer<_$EnveloDatabase, $PayeeRulesTable> {
  $$PayeeRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get payeeKey =>
      $composableBuilder(column: $table.payeeKey, builder: (column) => column);

  GeneratedColumn<String> get envelopeId => $composableBuilder(
    column: $table.envelopeId,
    builder: (column) => column,
  );
}

class $$PayeeRulesTableTableManager
    extends
        RootTableManager<
          _$EnveloDatabase,
          $PayeeRulesTable,
          PayeeRuleRow,
          $$PayeeRulesTableFilterComposer,
          $$PayeeRulesTableOrderingComposer,
          $$PayeeRulesTableAnnotationComposer,
          $$PayeeRulesTableCreateCompanionBuilder,
          $$PayeeRulesTableUpdateCompanionBuilder,
          (
            PayeeRuleRow,
            BaseReferences<_$EnveloDatabase, $PayeeRulesTable, PayeeRuleRow>,
          ),
          PayeeRuleRow,
          PrefetchHooks Function()
        > {
  $$PayeeRulesTableTableManager(_$EnveloDatabase db, $PayeeRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PayeeRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PayeeRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PayeeRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> payeeKey = const Value.absent(),
                Value<String> envelopeId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                payeeKey: payeeKey,
                envelopeId: envelopeId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<bool> deleted = const Value.absent(),
                required int updatedAt,
                required String payeeKey,
                required String envelopeId,
                Value<int> rowid = const Value.absent(),
              }) => PayeeRulesCompanion.insert(
                id: id,
                deleted: deleted,
                updatedAt: updatedAt,
                payeeKey: payeeKey,
                envelopeId: envelopeId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PayeeRulesTable, PayeeRuleRow>(table),
                  BaseReferences<
                    _$EnveloDatabase,
                    $PayeeRulesTable,
                    PayeeRuleRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PayeeRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$EnveloDatabase,
      $PayeeRulesTable,
      PayeeRuleRow,
      $$PayeeRulesTableFilterComposer,
      $$PayeeRulesTableOrderingComposer,
      $$PayeeRulesTableAnnotationComposer,
      $$PayeeRulesTableCreateCompanionBuilder,
      $$PayeeRulesTableUpdateCompanionBuilder,
      (
        PayeeRuleRow,
        BaseReferences<_$EnveloDatabase, $PayeeRulesTable, PayeeRuleRow>,
      ),
      PayeeRuleRow,
      PrefetchHooks Function()
    >;

class $EnveloDatabaseManager {
  final _$EnveloDatabase _db;
  $EnveloDatabaseManager(this._db);
  $$BudgetSettingsTableTableTableManager get budgetSettingsTable =>
      $$BudgetSettingsTableTableTableManager(_db, _db.budgetSettingsTable);
  $$HouseholdMembersTableTableManager get householdMembers =>
      $$HouseholdMembersTableTableManager(_db, _db.householdMembers);
  $$IncomesTableTableManager get incomes =>
      $$IncomesTableTableManager(_db, _db.incomes);
  $$IncomeAmountsTableTableManager get incomeAmounts =>
      $$IncomeAmountsTableTableManager(_db, _db.incomeAmounts);
  $$IncomeOverridesTableTableManager get incomeOverrides =>
      $$IncomeOverridesTableTableManager(_db, _db.incomeOverrides);
  $$EnvelopesTableTableManager get envelopes =>
      $$EnvelopesTableTableManager(_db, _db.envelopes);
  $$AllocationsTableTableManager get allocations =>
      $$AllocationsTableTableManager(_db, _db.allocations);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$RecurringRulesTableTableManager get recurringRules =>
      $$RecurringRulesTableTableManager(_db, _db.recurringRules);
  $$RecurringPricesTableTableManager get recurringPrices =>
      $$RecurringPricesTableTableManager(_db, _db.recurringPrices);
  $$PayeeRulesTableTableManager get payeeRules =>
      $$PayeeRulesTableTableManager(_db, _db.payeeRules);
}
