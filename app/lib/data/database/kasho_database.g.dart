// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kasho_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts
    with TableInfo<$AccountsTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<AccountKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountKind>($AccountsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> openingBalancePaise =
      GeneratedColumn<int>(
        'opening_balance_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($AccountsTable.$converteropeningBalancePaise);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> openedOn =
      GeneratedColumn<String>(
        'opened_on',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($AccountsTable.$converteropenedOn);
  static const VerificationMeta _billDayMeta = const VerificationMeta(
    'billDay',
  );
  @override
  late final GeneratedColumn<int> billDay = GeneratedColumn<int>(
    'bill_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  @override
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isArchivedMeta = const VerificationMeta(
    'isArchived',
  );
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
    'is_archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    openingBalancePaise,
    openedOn,
    billDay,
    dueDay,
    isArchived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('bill_day')) {
      context.handle(
        _billDayMeta,
        billDay.isAcceptableOrUnknown(data['bill_day']!, _billDayMeta),
      );
    }
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('is_archived')) {
      context.handle(
        _isArchivedMeta,
        isArchived.isAcceptableOrUnknown(data['is_archived']!, _isArchivedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: $AccountsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      openingBalancePaise: $AccountsTable.$converteropeningBalancePaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}opening_balance_paise'],
        )!,
      ),
      openedOn: $AccountsTable.$converteropenedOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}opened_on'],
        )!,
      ),
      billDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bill_day'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      isArchived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_archived'],
      )!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AccountKind, String, String> $converterkind =
      const EnumNameConverter<AccountKind>(AccountKind.values);
  static TypeConverter<Money, int> $converteropeningBalancePaise =
      const MoneyConverter();
  static TypeConverter<CalendarDate, String> $converteropenedOn =
      const CalendarDateConverter();
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  /// Stable identifier.
  final String id;

  /// Display name.
  final String name;

  /// [AccountKind] by name.
  final AccountKind kind;

  /// Opening balance in paise (amount owed for a credit card, §4.2).
  final Money openingBalancePaise;

  /// Date tracking started.
  final CalendarDate openedOn;

  /// Credit card statement day.
  final int? billDay;

  /// Credit card due day.
  final int? dueDay;

  /// Hidden from pickers.
  final bool isArchived;
  const AccountRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalancePaise,
    required this.openedOn,
    this.billDay,
    this.dueDay,
    required this.isArchived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>($AccountsTable.$converterkind.toSql(kind));
    }
    {
      map['opening_balance_paise'] = Variable<int>(
        $AccountsTable.$converteropeningBalancePaise.toSql(openingBalancePaise),
      );
    }
    {
      map['opened_on'] = Variable<String>(
        $AccountsTable.$converteropenedOn.toSql(openedOn),
      );
    }
    if (!nullToAbsent || billDay != null) {
      map['bill_day'] = Variable<int>(billDay);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    map['is_archived'] = Variable<bool>(isArchived);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      openingBalancePaise: Value(openingBalancePaise),
      openedOn: Value(openedOn),
      billDay: billDay == null && nullToAbsent
          ? const Value.absent()
          : Value(billDay),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      isArchived: Value(isArchived),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: $AccountsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      openingBalancePaise: serializer.fromJson<Money>(
        json['openingBalancePaise'],
      ),
      openedOn: serializer.fromJson<CalendarDate>(json['openedOn']),
      billDay: serializer.fromJson<int?>(json['billDay']),
      dueDay: serializer.fromJson<int?>(json['dueDay']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(
        $AccountsTable.$converterkind.toJson(kind),
      ),
      'openingBalancePaise': serializer.toJson<Money>(openingBalancePaise),
      'openedOn': serializer.toJson<CalendarDate>(openedOn),
      'billDay': serializer.toJson<int?>(billDay),
      'dueDay': serializer.toJson<int?>(dueDay),
      'isArchived': serializer.toJson<bool>(isArchived),
    };
  }

  AccountRow copyWith({
    String? id,
    String? name,
    AccountKind? kind,
    Money? openingBalancePaise,
    CalendarDate? openedOn,
    Value<int?> billDay = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    bool? isArchived,
  }) => AccountRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
    openedOn: openedOn ?? this.openedOn,
    billDay: billDay.present ? billDay.value : this.billDay,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    isArchived: isArchived ?? this.isArchived,
  );
  AccountRow copyWithCompanion(AccountsCompanion data) {
    return AccountRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      openingBalancePaise: data.openingBalancePaise.present
          ? data.openingBalancePaise.value
          : this.openingBalancePaise,
      openedOn: data.openedOn.present ? data.openedOn.value : this.openedOn,
      billDay: data.billDay.present ? data.billDay.value : this.billDay,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      isArchived: data.isArchived.present
          ? data.isArchived.value
          : this.isArchived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('openedOn: $openedOn, ')
          ..write('billDay: $billDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('isArchived: $isArchived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    openingBalancePaise,
    openedOn,
    billDay,
    dueDay,
    isArchived,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.openingBalancePaise == this.openingBalancePaise &&
          other.openedOn == this.openedOn &&
          other.billDay == this.billDay &&
          other.dueDay == this.dueDay &&
          other.isArchived == this.isArchived);
}

class AccountsCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<AccountKind> kind;
  final Value<Money> openingBalancePaise;
  final Value<CalendarDate> openedOn;
  final Value<int?> billDay;
  final Value<int?> dueDay;
  final Value<bool> isArchived;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.openingBalancePaise = const Value.absent(),
    this.openedOn = const Value.absent(),
    this.billDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    required AccountKind kind,
    required Money openingBalancePaise,
    required CalendarDate openedOn,
    this.billDay = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       openingBalancePaise = Value(openingBalancePaise),
       openedOn = Value(openedOn);
  static Insertable<AccountRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<int>? openingBalancePaise,
    Expression<String>? openedOn,
    Expression<int>? billDay,
    Expression<int>? dueDay,
    Expression<bool>? isArchived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (openingBalancePaise != null)
        'opening_balance_paise': openingBalancePaise,
      if (openedOn != null) 'opened_on': openedOn,
      if (billDay != null) 'bill_day': billDay,
      if (dueDay != null) 'due_day': dueDay,
      if (isArchived != null) 'is_archived': isArchived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<AccountKind>? kind,
    Value<Money>? openingBalancePaise,
    Value<CalendarDate>? openedOn,
    Value<int?>? billDay,
    Value<int?>? dueDay,
    Value<bool>? isArchived,
    Value<int>? rowid,
  }) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      openedOn: openedOn ?? this.openedOn,
      billDay: billDay ?? this.billDay,
      dueDay: dueDay ?? this.dueDay,
      isArchived: isArchived ?? this.isArchived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AccountsTable.$converterkind.toSql(kind.value),
      );
    }
    if (openingBalancePaise.present) {
      map['opening_balance_paise'] = Variable<int>(
        $AccountsTable.$converteropeningBalancePaise.toSql(
          openingBalancePaise.value,
        ),
      );
    }
    if (openedOn.present) {
      map['opened_on'] = Variable<String>(
        $AccountsTable.$converteropenedOn.toSql(openedOn.value),
      );
    }
    if (billDay.present) {
      map['bill_day'] = Variable<int>(billDay.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('openingBalancePaise: $openingBalancePaise, ')
          ..write('openedOn: $openedOn, ')
          ..write('billDay: $billDay, ')
          ..write('dueDay: $dueDay, ')
          ..write('isArchived: $isArchived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalsTable extends Goals with TableInfo<$GoalsTable, GoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<GoalKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GoalKind>($GoalsTable.$converterkind);
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> createdOn =
      GeneratedColumn<String>(
        'created_on',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($GoalsTable.$convertercreatedOn);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> targetMinPaise =
      GeneratedColumn<int>(
        'target_min_paise',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<Money?>($GoalsTable.$convertertargetMinPaisen);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> targetMaxPaise =
      GeneratedColumn<int>(
        'target_max_paise',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<Money?>($GoalsTable.$convertertargetMaxPaisen);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int>
  recurringAmountPaise = GeneratedColumn<int>(
    'recurring_amount_paise',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  ).withConverter<Money?>($GoalsTable.$converterrecurringAmountPaisen);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String> deadline =
      GeneratedColumn<String>(
        'deadline',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<CalendarDate?>($GoalsTable.$converterdeadlinen);
  @override
  late final GeneratedColumnWithTypeConverter<SavingStyle, String> savingStyle =
      GeneratedColumn<String>(
        'saving_style',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SavingStyle>($GoalsTable.$convertersavingStyle);
  static const VerificationMeta _isSurpriseMeta = const VerificationMeta(
    'isSurprise',
  );
  @override
  late final GeneratedColumn<bool> isSurprise = GeneratedColumn<bool>(
    'is_surprise',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_surprise" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GoalStatus>($GoalsTable.$converterstatus);
  static const VerificationMeta _emojiMeta = const VerificationMeta('emoji');
  @override
  late final GeneratedColumn<String> emoji = GeneratedColumn<String>(
    'emoji',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sharedGoalIdMeta = const VerificationMeta(
    'sharedGoalId',
  );
  @override
  late final GeneratedColumn<String> sharedGoalId = GeneratedColumn<String>(
    'shared_goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    priority,
    createdOn,
    targetMinPaise,
    targetMaxPaise,
    recurringAmountPaise,
    deadline,
    savingStyle,
    isSurprise,
    status,
    emoji,
    sharedGoalId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    } else if (isInserting) {
      context.missing(_priorityMeta);
    }
    if (data.containsKey('is_surprise')) {
      context.handle(
        _isSurpriseMeta,
        isSurprise.isAcceptableOrUnknown(data['is_surprise']!, _isSurpriseMeta),
      );
    }
    if (data.containsKey('emoji')) {
      context.handle(
        _emojiMeta,
        emoji.isAcceptableOrUnknown(data['emoji']!, _emojiMeta),
      );
    }
    if (data.containsKey('shared_goal_id')) {
      context.handle(
        _sharedGoalIdMeta,
        sharedGoalId.isAcceptableOrUnknown(
          data['shared_goal_id']!,
          _sharedGoalIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: $GoalsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      createdOn: $GoalsTable.$convertercreatedOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}created_on'],
        )!,
      ),
      targetMinPaise: $GoalsTable.$convertertargetMinPaisen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}target_min_paise'],
        ),
      ),
      targetMaxPaise: $GoalsTable.$convertertargetMaxPaisen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}target_max_paise'],
        ),
      ),
      recurringAmountPaise: $GoalsTable.$converterrecurringAmountPaisen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}recurring_amount_paise'],
        ),
      ),
      deadline: $GoalsTable.$converterdeadlinen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}deadline'],
        ),
      ),
      savingStyle: $GoalsTable.$convertersavingStyle.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}saving_style'],
        )!,
      ),
      isSurprise: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_surprise'],
      )!,
      status: $GoalsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      emoji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emoji'],
      ),
      sharedGoalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shared_goal_id'],
      ),
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalKind, String, String> $converterkind =
      const EnumNameConverter<GoalKind>(GoalKind.values);
  static TypeConverter<CalendarDate, String> $convertercreatedOn =
      const CalendarDateConverter();
  static TypeConverter<Money, int> $convertertargetMinPaise =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $convertertargetMinPaisen =
      NullAwareTypeConverter.wrap($convertertargetMinPaise);
  static TypeConverter<Money, int> $convertertargetMaxPaise =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $convertertargetMaxPaisen =
      NullAwareTypeConverter.wrap($convertertargetMaxPaise);
  static TypeConverter<Money, int> $converterrecurringAmountPaise =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $converterrecurringAmountPaisen =
      NullAwareTypeConverter.wrap($converterrecurringAmountPaise);
  static TypeConverter<CalendarDate, String> $converterdeadline =
      const CalendarDateConverter();
  static TypeConverter<CalendarDate?, String?> $converterdeadlinen =
      NullAwareTypeConverter.wrap($converterdeadline);
  static JsonTypeConverter2<SavingStyle, String, String> $convertersavingStyle =
      const EnumNameConverter<SavingStyle>(SavingStyle.values);
  static JsonTypeConverter2<GoalStatus, String, String> $converterstatus =
      const EnumNameConverter<GoalStatus>(GoalStatus.values);
}

class GoalRow extends DataClass implements Insertable<GoalRow> {
  /// Stable identifier.
  final String id;

  /// User's name (sensitive when surprise mode is on, D13).
  final String name;

  /// [GoalKind] by name.
  final GoalKind kind;

  /// 1 = highest.
  final int priority;

  /// Creation date.
  final CalendarDate createdOn;

  /// Lower end of a range target, paise.
  final Money? targetMinPaise;

  /// Upper end of a range target, paise.
  final Money? targetMaxPaise;

  /// Per-cycle amount for a recurring goal, paise.
  final Money? recurringAmountPaise;

  /// Deadline for a by-date goal.
  final CalendarDate? deadline;

  /// [SavingStyle] by name.
  final SavingStyle savingStyle;

  /// Surprise mode (D13).
  final bool isSurprise;

  /// [GoalStatus] by name.
  final GoalStatus status;

  /// Optional emoji.
  final String? emoji;

  /// Shared goal id for v2 couple/group goals (§7.3). Unused in v1.
  final String? sharedGoalId;
  const GoalRow({
    required this.id,
    required this.name,
    required this.kind,
    required this.priority,
    required this.createdOn,
    this.targetMinPaise,
    this.targetMaxPaise,
    this.recurringAmountPaise,
    this.deadline,
    required this.savingStyle,
    required this.isSurprise,
    required this.status,
    this.emoji,
    this.sharedGoalId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>($GoalsTable.$converterkind.toSql(kind));
    }
    map['priority'] = Variable<int>(priority);
    {
      map['created_on'] = Variable<String>(
        $GoalsTable.$convertercreatedOn.toSql(createdOn),
      );
    }
    if (!nullToAbsent || targetMinPaise != null) {
      map['target_min_paise'] = Variable<int>(
        $GoalsTable.$convertertargetMinPaisen.toSql(targetMinPaise),
      );
    }
    if (!nullToAbsent || targetMaxPaise != null) {
      map['target_max_paise'] = Variable<int>(
        $GoalsTable.$convertertargetMaxPaisen.toSql(targetMaxPaise),
      );
    }
    if (!nullToAbsent || recurringAmountPaise != null) {
      map['recurring_amount_paise'] = Variable<int>(
        $GoalsTable.$converterrecurringAmountPaisen.toSql(recurringAmountPaise),
      );
    }
    if (!nullToAbsent || deadline != null) {
      map['deadline'] = Variable<String>(
        $GoalsTable.$converterdeadlinen.toSql(deadline),
      );
    }
    {
      map['saving_style'] = Variable<String>(
        $GoalsTable.$convertersavingStyle.toSql(savingStyle),
      );
    }
    map['is_surprise'] = Variable<bool>(isSurprise);
    {
      map['status'] = Variable<String>(
        $GoalsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || emoji != null) {
      map['emoji'] = Variable<String>(emoji);
    }
    if (!nullToAbsent || sharedGoalId != null) {
      map['shared_goal_id'] = Variable<String>(sharedGoalId);
    }
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      priority: Value(priority),
      createdOn: Value(createdOn),
      targetMinPaise: targetMinPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(targetMinPaise),
      targetMaxPaise: targetMaxPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(targetMaxPaise),
      recurringAmountPaise: recurringAmountPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(recurringAmountPaise),
      deadline: deadline == null && nullToAbsent
          ? const Value.absent()
          : Value(deadline),
      savingStyle: Value(savingStyle),
      isSurprise: Value(isSurprise),
      status: Value(status),
      emoji: emoji == null && nullToAbsent
          ? const Value.absent()
          : Value(emoji),
      sharedGoalId: sharedGoalId == null && nullToAbsent
          ? const Value.absent()
          : Value(sharedGoalId),
    );
  }

  factory GoalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: $GoalsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      priority: serializer.fromJson<int>(json['priority']),
      createdOn: serializer.fromJson<CalendarDate>(json['createdOn']),
      targetMinPaise: serializer.fromJson<Money?>(json['targetMinPaise']),
      targetMaxPaise: serializer.fromJson<Money?>(json['targetMaxPaise']),
      recurringAmountPaise: serializer.fromJson<Money?>(
        json['recurringAmountPaise'],
      ),
      deadline: serializer.fromJson<CalendarDate?>(json['deadline']),
      savingStyle: $GoalsTable.$convertersavingStyle.fromJson(
        serializer.fromJson<String>(json['savingStyle']),
      ),
      isSurprise: serializer.fromJson<bool>(json['isSurprise']),
      status: $GoalsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      emoji: serializer.fromJson<String?>(json['emoji']),
      sharedGoalId: serializer.fromJson<String?>(json['sharedGoalId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(
        $GoalsTable.$converterkind.toJson(kind),
      ),
      'priority': serializer.toJson<int>(priority),
      'createdOn': serializer.toJson<CalendarDate>(createdOn),
      'targetMinPaise': serializer.toJson<Money?>(targetMinPaise),
      'targetMaxPaise': serializer.toJson<Money?>(targetMaxPaise),
      'recurringAmountPaise': serializer.toJson<Money?>(recurringAmountPaise),
      'deadline': serializer.toJson<CalendarDate?>(deadline),
      'savingStyle': serializer.toJson<String>(
        $GoalsTable.$convertersavingStyle.toJson(savingStyle),
      ),
      'isSurprise': serializer.toJson<bool>(isSurprise),
      'status': serializer.toJson<String>(
        $GoalsTable.$converterstatus.toJson(status),
      ),
      'emoji': serializer.toJson<String?>(emoji),
      'sharedGoalId': serializer.toJson<String?>(sharedGoalId),
    };
  }

  GoalRow copyWith({
    String? id,
    String? name,
    GoalKind? kind,
    int? priority,
    CalendarDate? createdOn,
    Value<Money?> targetMinPaise = const Value.absent(),
    Value<Money?> targetMaxPaise = const Value.absent(),
    Value<Money?> recurringAmountPaise = const Value.absent(),
    Value<CalendarDate?> deadline = const Value.absent(),
    SavingStyle? savingStyle,
    bool? isSurprise,
    GoalStatus? status,
    Value<String?> emoji = const Value.absent(),
    Value<String?> sharedGoalId = const Value.absent(),
  }) => GoalRow(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    priority: priority ?? this.priority,
    createdOn: createdOn ?? this.createdOn,
    targetMinPaise: targetMinPaise.present
        ? targetMinPaise.value
        : this.targetMinPaise,
    targetMaxPaise: targetMaxPaise.present
        ? targetMaxPaise.value
        : this.targetMaxPaise,
    recurringAmountPaise: recurringAmountPaise.present
        ? recurringAmountPaise.value
        : this.recurringAmountPaise,
    deadline: deadline.present ? deadline.value : this.deadline,
    savingStyle: savingStyle ?? this.savingStyle,
    isSurprise: isSurprise ?? this.isSurprise,
    status: status ?? this.status,
    emoji: emoji.present ? emoji.value : this.emoji,
    sharedGoalId: sharedGoalId.present ? sharedGoalId.value : this.sharedGoalId,
  );
  GoalRow copyWithCompanion(GoalsCompanion data) {
    return GoalRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      priority: data.priority.present ? data.priority.value : this.priority,
      createdOn: data.createdOn.present ? data.createdOn.value : this.createdOn,
      targetMinPaise: data.targetMinPaise.present
          ? data.targetMinPaise.value
          : this.targetMinPaise,
      targetMaxPaise: data.targetMaxPaise.present
          ? data.targetMaxPaise.value
          : this.targetMaxPaise,
      recurringAmountPaise: data.recurringAmountPaise.present
          ? data.recurringAmountPaise.value
          : this.recurringAmountPaise,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      savingStyle: data.savingStyle.present
          ? data.savingStyle.value
          : this.savingStyle,
      isSurprise: data.isSurprise.present
          ? data.isSurprise.value
          : this.isSurprise,
      status: data.status.present ? data.status.value : this.status,
      emoji: data.emoji.present ? data.emoji.value : this.emoji,
      sharedGoalId: data.sharedGoalId.present
          ? data.sharedGoalId.value
          : this.sharedGoalId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('priority: $priority, ')
          ..write('createdOn: $createdOn, ')
          ..write('targetMinPaise: $targetMinPaise, ')
          ..write('targetMaxPaise: $targetMaxPaise, ')
          ..write('recurringAmountPaise: $recurringAmountPaise, ')
          ..write('deadline: $deadline, ')
          ..write('savingStyle: $savingStyle, ')
          ..write('isSurprise: $isSurprise, ')
          ..write('status: $status, ')
          ..write('emoji: $emoji, ')
          ..write('sharedGoalId: $sharedGoalId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    priority,
    createdOn,
    targetMinPaise,
    targetMaxPaise,
    recurringAmountPaise,
    deadline,
    savingStyle,
    isSurprise,
    status,
    emoji,
    sharedGoalId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.priority == this.priority &&
          other.createdOn == this.createdOn &&
          other.targetMinPaise == this.targetMinPaise &&
          other.targetMaxPaise == this.targetMaxPaise &&
          other.recurringAmountPaise == this.recurringAmountPaise &&
          other.deadline == this.deadline &&
          other.savingStyle == this.savingStyle &&
          other.isSurprise == this.isSurprise &&
          other.status == this.status &&
          other.emoji == this.emoji &&
          other.sharedGoalId == this.sharedGoalId);
}

class GoalsCompanion extends UpdateCompanion<GoalRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<GoalKind> kind;
  final Value<int> priority;
  final Value<CalendarDate> createdOn;
  final Value<Money?> targetMinPaise;
  final Value<Money?> targetMaxPaise;
  final Value<Money?> recurringAmountPaise;
  final Value<CalendarDate?> deadline;
  final Value<SavingStyle> savingStyle;
  final Value<bool> isSurprise;
  final Value<GoalStatus> status;
  final Value<String?> emoji;
  final Value<String?> sharedGoalId;
  final Value<int> rowid;
  const GoalsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdOn = const Value.absent(),
    this.targetMinPaise = const Value.absent(),
    this.targetMaxPaise = const Value.absent(),
    this.recurringAmountPaise = const Value.absent(),
    this.deadline = const Value.absent(),
    this.savingStyle = const Value.absent(),
    this.isSurprise = const Value.absent(),
    this.status = const Value.absent(),
    this.emoji = const Value.absent(),
    this.sharedGoalId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalsCompanion.insert({
    required String id,
    required String name,
    required GoalKind kind,
    required int priority,
    required CalendarDate createdOn,
    this.targetMinPaise = const Value.absent(),
    this.targetMaxPaise = const Value.absent(),
    this.recurringAmountPaise = const Value.absent(),
    this.deadline = const Value.absent(),
    required SavingStyle savingStyle,
    this.isSurprise = const Value.absent(),
    required GoalStatus status,
    this.emoji = const Value.absent(),
    this.sharedGoalId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       priority = Value(priority),
       createdOn = Value(createdOn),
       savingStyle = Value(savingStyle),
       status = Value(status);
  static Insertable<GoalRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<int>? priority,
    Expression<String>? createdOn,
    Expression<int>? targetMinPaise,
    Expression<int>? targetMaxPaise,
    Expression<int>? recurringAmountPaise,
    Expression<String>? deadline,
    Expression<String>? savingStyle,
    Expression<bool>? isSurprise,
    Expression<String>? status,
    Expression<String>? emoji,
    Expression<String>? sharedGoalId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (priority != null) 'priority': priority,
      if (createdOn != null) 'created_on': createdOn,
      if (targetMinPaise != null) 'target_min_paise': targetMinPaise,
      if (targetMaxPaise != null) 'target_max_paise': targetMaxPaise,
      if (recurringAmountPaise != null)
        'recurring_amount_paise': recurringAmountPaise,
      if (deadline != null) 'deadline': deadline,
      if (savingStyle != null) 'saving_style': savingStyle,
      if (isSurprise != null) 'is_surprise': isSurprise,
      if (status != null) 'status': status,
      if (emoji != null) 'emoji': emoji,
      if (sharedGoalId != null) 'shared_goal_id': sharedGoalId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<GoalKind>? kind,
    Value<int>? priority,
    Value<CalendarDate>? createdOn,
    Value<Money?>? targetMinPaise,
    Value<Money?>? targetMaxPaise,
    Value<Money?>? recurringAmountPaise,
    Value<CalendarDate?>? deadline,
    Value<SavingStyle>? savingStyle,
    Value<bool>? isSurprise,
    Value<GoalStatus>? status,
    Value<String?>? emoji,
    Value<String?>? sharedGoalId,
    Value<int>? rowid,
  }) {
    return GoalsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      priority: priority ?? this.priority,
      createdOn: createdOn ?? this.createdOn,
      targetMinPaise: targetMinPaise ?? this.targetMinPaise,
      targetMaxPaise: targetMaxPaise ?? this.targetMaxPaise,
      recurringAmountPaise: recurringAmountPaise ?? this.recurringAmountPaise,
      deadline: deadline ?? this.deadline,
      savingStyle: savingStyle ?? this.savingStyle,
      isSurprise: isSurprise ?? this.isSurprise,
      status: status ?? this.status,
      emoji: emoji ?? this.emoji,
      sharedGoalId: sharedGoalId ?? this.sharedGoalId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $GoalsTable.$converterkind.toSql(kind.value),
      );
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (createdOn.present) {
      map['created_on'] = Variable<String>(
        $GoalsTable.$convertercreatedOn.toSql(createdOn.value),
      );
    }
    if (targetMinPaise.present) {
      map['target_min_paise'] = Variable<int>(
        $GoalsTable.$convertertargetMinPaisen.toSql(targetMinPaise.value),
      );
    }
    if (targetMaxPaise.present) {
      map['target_max_paise'] = Variable<int>(
        $GoalsTable.$convertertargetMaxPaisen.toSql(targetMaxPaise.value),
      );
    }
    if (recurringAmountPaise.present) {
      map['recurring_amount_paise'] = Variable<int>(
        $GoalsTable.$converterrecurringAmountPaisen.toSql(
          recurringAmountPaise.value,
        ),
      );
    }
    if (deadline.present) {
      map['deadline'] = Variable<String>(
        $GoalsTable.$converterdeadlinen.toSql(deadline.value),
      );
    }
    if (savingStyle.present) {
      map['saving_style'] = Variable<String>(
        $GoalsTable.$convertersavingStyle.toSql(savingStyle.value),
      );
    }
    if (isSurprise.present) {
      map['is_surprise'] = Variable<bool>(isSurprise.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $GoalsTable.$converterstatus.toSql(status.value),
      );
    }
    if (emoji.present) {
      map['emoji'] = Variable<String>(emoji.value);
    }
    if (sharedGoalId.present) {
      map['shared_goal_id'] = Variable<String>(sharedGoalId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('priority: $priority, ')
          ..write('createdOn: $createdOn, ')
          ..write('targetMinPaise: $targetMinPaise, ')
          ..write('targetMaxPaise: $targetMaxPaise, ')
          ..write('recurringAmountPaise: $recurringAmountPaise, ')
          ..write('deadline: $deadline, ')
          ..write('savingStyle: $savingStyle, ')
          ..write('isSurprise: $isSurprise, ')
          ..write('status: $status, ')
          ..write('emoji: $emoji, ')
          ..write('sharedGoalId: $sharedGoalId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FixedCostsTable extends FixedCosts
    with TableInfo<$FixedCostsTable, FixedCostRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FixedCostsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> minPaise =
      GeneratedColumn<int>(
        'min_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($FixedCostsTable.$converterminPaise);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> maxPaise =
      GeneratedColumn<int>(
        'max_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($FixedCostsTable.$convertermaxPaise);
  static const VerificationMeta _dueDayOfMonthMeta = const VerificationMeta(
    'dueDayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dueDayOfMonth = GeneratedColumn<int>(
    'due_day_of_month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String>
  activeFrom = GeneratedColumn<String>(
    'active_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<CalendarDate?>($FixedCostsTable.$converteractiveFromn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    minPaise,
    maxPaise,
    dueDayOfMonth,
    accountId,
    isActive,
    activeFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fixed_costs';
  @override
  VerificationContext validateIntegrity(
    Insertable<FixedCostRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('due_day_of_month')) {
      context.handle(
        _dueDayOfMonthMeta,
        dueDayOfMonth.isAcceptableOrUnknown(
          data['due_day_of_month']!,
          _dueDayOfMonthMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dueDayOfMonthMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FixedCostRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FixedCostRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      minPaise: $FixedCostsTable.$converterminPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}min_paise'],
        )!,
      ),
      maxPaise: $FixedCostsTable.$convertermaxPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}max_paise'],
        )!,
      ),
      dueDayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day_of_month'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      activeFrom: $FixedCostsTable.$converteractiveFromn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}active_from'],
        ),
      ),
    );
  }

  @override
  $FixedCostsTable createAlias(String alias) {
    return $FixedCostsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converterminPaise = const MoneyConverter();
  static TypeConverter<Money, int> $convertermaxPaise = const MoneyConverter();
  static TypeConverter<CalendarDate, String> $converteractiveFrom =
      const CalendarDateConverter();
  static TypeConverter<CalendarDate?, String?> $converteractiveFromn =
      NullAwareTypeConverter.wrap($converteractiveFrom);
}

class FixedCostRow extends DataClass implements Insertable<FixedCostRow> {
  /// Stable identifier.
  final String id;

  /// Display name.
  final String name;

  /// Lowest expected amount in paise.
  final Money minPaise;

  /// Highest expected amount in paise (what gets reserved).
  final Money maxPaise;

  /// Day of month it normally debits.
  final int dueDayOfMonth;

  /// Account it normally debits from.
  final String? accountId;

  /// Inactive costs are ignored by the engine.
  final bool isActive;

  /// First day the cost applies (B-18). Schema v3.
  final CalendarDate? activeFrom;
  const FixedCostRow({
    required this.id,
    required this.name,
    required this.minPaise,
    required this.maxPaise,
    required this.dueDayOfMonth,
    this.accountId,
    required this.isActive,
    this.activeFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['min_paise'] = Variable<int>(
        $FixedCostsTable.$converterminPaise.toSql(minPaise),
      );
    }
    {
      map['max_paise'] = Variable<int>(
        $FixedCostsTable.$convertermaxPaise.toSql(maxPaise),
      );
    }
    map['due_day_of_month'] = Variable<int>(dueDayOfMonth);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || activeFrom != null) {
      map['active_from'] = Variable<String>(
        $FixedCostsTable.$converteractiveFromn.toSql(activeFrom),
      );
    }
    return map;
  }

  FixedCostsCompanion toCompanion(bool nullToAbsent) {
    return FixedCostsCompanion(
      id: Value(id),
      name: Value(name),
      minPaise: Value(minPaise),
      maxPaise: Value(maxPaise),
      dueDayOfMonth: Value(dueDayOfMonth),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      isActive: Value(isActive),
      activeFrom: activeFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(activeFrom),
    );
  }

  factory FixedCostRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FixedCostRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      minPaise: serializer.fromJson<Money>(json['minPaise']),
      maxPaise: serializer.fromJson<Money>(json['maxPaise']),
      dueDayOfMonth: serializer.fromJson<int>(json['dueDayOfMonth']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      activeFrom: serializer.fromJson<CalendarDate?>(json['activeFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'minPaise': serializer.toJson<Money>(minPaise),
      'maxPaise': serializer.toJson<Money>(maxPaise),
      'dueDayOfMonth': serializer.toJson<int>(dueDayOfMonth),
      'accountId': serializer.toJson<String?>(accountId),
      'isActive': serializer.toJson<bool>(isActive),
      'activeFrom': serializer.toJson<CalendarDate?>(activeFrom),
    };
  }

  FixedCostRow copyWith({
    String? id,
    String? name,
    Money? minPaise,
    Money? maxPaise,
    int? dueDayOfMonth,
    Value<String?> accountId = const Value.absent(),
    bool? isActive,
    Value<CalendarDate?> activeFrom = const Value.absent(),
  }) => FixedCostRow(
    id: id ?? this.id,
    name: name ?? this.name,
    minPaise: minPaise ?? this.minPaise,
    maxPaise: maxPaise ?? this.maxPaise,
    dueDayOfMonth: dueDayOfMonth ?? this.dueDayOfMonth,
    accountId: accountId.present ? accountId.value : this.accountId,
    isActive: isActive ?? this.isActive,
    activeFrom: activeFrom.present ? activeFrom.value : this.activeFrom,
  );
  FixedCostRow copyWithCompanion(FixedCostsCompanion data) {
    return FixedCostRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      minPaise: data.minPaise.present ? data.minPaise.value : this.minPaise,
      maxPaise: data.maxPaise.present ? data.maxPaise.value : this.maxPaise,
      dueDayOfMonth: data.dueDayOfMonth.present
          ? data.dueDayOfMonth.value
          : this.dueDayOfMonth,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      activeFrom: data.activeFrom.present
          ? data.activeFrom.value
          : this.activeFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FixedCostRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('minPaise: $minPaise, ')
          ..write('maxPaise: $maxPaise, ')
          ..write('dueDayOfMonth: $dueDayOfMonth, ')
          ..write('accountId: $accountId, ')
          ..write('isActive: $isActive, ')
          ..write('activeFrom: $activeFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    minPaise,
    maxPaise,
    dueDayOfMonth,
    accountId,
    isActive,
    activeFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FixedCostRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.minPaise == this.minPaise &&
          other.maxPaise == this.maxPaise &&
          other.dueDayOfMonth == this.dueDayOfMonth &&
          other.accountId == this.accountId &&
          other.isActive == this.isActive &&
          other.activeFrom == this.activeFrom);
}

class FixedCostsCompanion extends UpdateCompanion<FixedCostRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<Money> minPaise;
  final Value<Money> maxPaise;
  final Value<int> dueDayOfMonth;
  final Value<String?> accountId;
  final Value<bool> isActive;
  final Value<CalendarDate?> activeFrom;
  final Value<int> rowid;
  const FixedCostsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.minPaise = const Value.absent(),
    this.maxPaise = const Value.absent(),
    this.dueDayOfMonth = const Value.absent(),
    this.accountId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.activeFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FixedCostsCompanion.insert({
    required String id,
    required String name,
    required Money minPaise,
    required Money maxPaise,
    required int dueDayOfMonth,
    this.accountId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.activeFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       minPaise = Value(minPaise),
       maxPaise = Value(maxPaise),
       dueDayOfMonth = Value(dueDayOfMonth);
  static Insertable<FixedCostRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? minPaise,
    Expression<int>? maxPaise,
    Expression<int>? dueDayOfMonth,
    Expression<String>? accountId,
    Expression<bool>? isActive,
    Expression<String>? activeFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (minPaise != null) 'min_paise': minPaise,
      if (maxPaise != null) 'max_paise': maxPaise,
      if (dueDayOfMonth != null) 'due_day_of_month': dueDayOfMonth,
      if (accountId != null) 'account_id': accountId,
      if (isActive != null) 'is_active': isActive,
      if (activeFrom != null) 'active_from': activeFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FixedCostsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<Money>? minPaise,
    Value<Money>? maxPaise,
    Value<int>? dueDayOfMonth,
    Value<String?>? accountId,
    Value<bool>? isActive,
    Value<CalendarDate?>? activeFrom,
    Value<int>? rowid,
  }) {
    return FixedCostsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      minPaise: minPaise ?? this.minPaise,
      maxPaise: maxPaise ?? this.maxPaise,
      dueDayOfMonth: dueDayOfMonth ?? this.dueDayOfMonth,
      accountId: accountId ?? this.accountId,
      isActive: isActive ?? this.isActive,
      activeFrom: activeFrom ?? this.activeFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (minPaise.present) {
      map['min_paise'] = Variable<int>(
        $FixedCostsTable.$converterminPaise.toSql(minPaise.value),
      );
    }
    if (maxPaise.present) {
      map['max_paise'] = Variable<int>(
        $FixedCostsTable.$convertermaxPaise.toSql(maxPaise.value),
      );
    }
    if (dueDayOfMonth.present) {
      map['due_day_of_month'] = Variable<int>(dueDayOfMonth.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (activeFrom.present) {
      map['active_from'] = Variable<String>(
        $FixedCostsTable.$converteractiveFromn.toSql(activeFrom.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FixedCostsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('minPaise: $minPaise, ')
          ..write('maxPaise: $maxPaise, ')
          ..write('dueDayOfMonth: $dueDayOfMonth, ')
          ..write('accountId: $accountId, ')
          ..write('isActive: $isActive, ')
          ..write('activeFrom: $activeFrom, ')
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
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES accounts (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> amountPaise =
      GeneratedColumn<int>(
        'amount_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($TransactionsTable.$converteramountPaise);
  @override
  late final GeneratedColumnWithTypeConverter<TxnDirection, String> direction =
      GeneratedColumn<String>(
        'direction',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnDirection>($TransactionsTable.$converterdirection);
  @override
  late final GeneratedColumnWithTypeConverter<TxnType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnType>($TransactionsTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($TransactionsTable.$converterdate);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> timestampUs =
      GeneratedColumn<int>(
        'timestamp_us',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TransactionsTable.$convertertimestampUs);
  @override
  late final GeneratedColumnWithTypeConverter<TxnSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnSource>($TransactionsTable.$convertersource);
  @override
  late final GeneratedColumnWithTypeConverter<TxnStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnStatus>($TransactionsTable.$converterstatus);
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _merchantMeta = const VerificationMeta(
    'merchant',
  );
  @override
  late final GeneratedColumn<String> merchant = GeneratedColumn<String>(
    'merchant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id)',
    ),
  );
  static const VerificationMeta _fixedCostIdMeta = const VerificationMeta(
    'fixedCostId',
  );
  @override
  late final GeneratedColumn<String> fixedCostId = GeneratedColumn<String>(
    'fixed_cost_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES fixed_costs (id)',
    ),
  );
  static const VerificationMeta _transferPairIdMeta = const VerificationMeta(
    'transferPairId',
  );
  @override
  late final GeneratedColumn<String> transferPairId = GeneratedColumn<String>(
    'transfer_pair_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _refundOfIdMeta = const VerificationMeta(
    'refundOfId',
  );
  @override
  late final GeneratedColumn<String> refundOfId = GeneratedColumn<String>(
    'refund_of_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _counterpartyNameMeta = const VerificationMeta(
    'counterpartyName',
  );
  @override
  late final GeneratedColumn<String> counterpartyName = GeneratedColumn<String>(
    'counterparty_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawTextHashMeta = const VerificationMeta(
    'rawTextHash',
  );
  @override
  late final GeneratedColumn<String> rawTextHash = GeneratedColumn<String>(
    'raw_text_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    amountPaise,
    direction,
    type,
    date,
    timestampUs,
    source,
    status,
    categoryId,
    merchant,
    note,
    goalId,
    fixedCostId,
    transferPairId,
    refundOfId,
    counterpartyName,
    rawTextHash,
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
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('merchant')) {
      context.handle(
        _merchantMeta,
        merchant.isAcceptableOrUnknown(data['merchant']!, _merchantMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    }
    if (data.containsKey('fixed_cost_id')) {
      context.handle(
        _fixedCostIdMeta,
        fixedCostId.isAcceptableOrUnknown(
          data['fixed_cost_id']!,
          _fixedCostIdMeta,
        ),
      );
    }
    if (data.containsKey('transfer_pair_id')) {
      context.handle(
        _transferPairIdMeta,
        transferPairId.isAcceptableOrUnknown(
          data['transfer_pair_id']!,
          _transferPairIdMeta,
        ),
      );
    }
    if (data.containsKey('refund_of_id')) {
      context.handle(
        _refundOfIdMeta,
        refundOfId.isAcceptableOrUnknown(
          data['refund_of_id']!,
          _refundOfIdMeta,
        ),
      );
    }
    if (data.containsKey('counterparty_name')) {
      context.handle(
        _counterpartyNameMeta,
        counterpartyName.isAcceptableOrUnknown(
          data['counterparty_name']!,
          _counterpartyNameMeta,
        ),
      );
    }
    if (data.containsKey('raw_text_hash')) {
      context.handle(
        _rawTextHashMeta,
        rawTextHash.isAcceptableOrUnknown(
          data['raw_text_hash']!,
          _rawTextHashMeta,
        ),
      );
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
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      amountPaise: $TransactionsTable.$converteramountPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}amount_paise'],
        )!,
      ),
      direction: $TransactionsTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      type: $TransactionsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      date: $TransactionsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      timestampUs: $TransactionsTable.$convertertimestampUs.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}timestamp_us'],
        )!,
      ),
      source: $TransactionsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      status: $TransactionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      merchant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merchant'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      ),
      fixedCostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fixed_cost_id'],
      ),
      transferPairId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_pair_id'],
      ),
      refundOfId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}refund_of_id'],
      ),
      counterpartyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_name'],
      ),
      rawTextHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_text_hash'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converteramountPaise =
      const MoneyConverter();
  static JsonTypeConverter2<TxnDirection, String, String> $converterdirection =
      const EnumNameConverter<TxnDirection>(TxnDirection.values);
  static JsonTypeConverter2<TxnType, String, String> $convertertype =
      const EnumNameConverter<TxnType>(TxnType.values);
  static TypeConverter<CalendarDate, String> $converterdate =
      const CalendarDateConverter();
  static TypeConverter<DateTime, int> $convertertimestampUs =
      const UtcMicrosConverter();
  static JsonTypeConverter2<TxnSource, String, String> $convertersource =
      const EnumNameConverter<TxnSource>(TxnSource.values);
  static JsonTypeConverter2<TxnStatus, String, String> $converterstatus =
      const EnumNameConverter<TxnStatus>(TxnStatus.values);
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  /// Stable identifier.
  final String id;

  /// Account the money moved in.
  final String accountId;

  /// Always positive (contract invariant); sign comes from [direction].
  final Money amountPaise;

  /// [TxnDirection] by name.
  final TxnDirection direction;

  /// [TxnType] by name.
  final TxnType type;

  /// Budget day.
  final CalendarDate date;

  /// Exact instant, microseconds since epoch UTC.
  final DateTime timestampUs;

  /// [TxnSource] by name.
  final TxnSource source;

  /// [TxnStatus] by name.
  final TxnStatus status;

  /// Category (Phase 1C; no foreign key until categories are seeded).
  final String? categoryId;

  /// Merchant or payee.
  final String? merchant;

  /// Free-text note.
  final String? note;

  /// Goal for goal saving/spending.
  final String? goalId;

  /// Fixed cost for a fixed-cost payment.
  final String? fixedCostId;

  /// Other leg of a transfer.
  final String? transferPairId;

  /// Original spend for a refund.
  final String? refundOfId;

  /// Person for lent/borrowed.
  final String? counterpartyName;

  /// Hash of the source notification text for dedup (§7.3, §7.4). The raw
  /// text itself is never stored. Not part of the domain model yet.
  final String? rawTextHash;
  const TransactionRow({
    required this.id,
    required this.accountId,
    required this.amountPaise,
    required this.direction,
    required this.type,
    required this.date,
    required this.timestampUs,
    required this.source,
    required this.status,
    this.categoryId,
    this.merchant,
    this.note,
    this.goalId,
    this.fixedCostId,
    this.transferPairId,
    this.refundOfId,
    this.counterpartyName,
    this.rawTextHash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    {
      map['amount_paise'] = Variable<int>(
        $TransactionsTable.$converteramountPaise.toSql(amountPaise),
      );
    }
    {
      map['direction'] = Variable<String>(
        $TransactionsTable.$converterdirection.toSql(direction),
      );
    }
    {
      map['type'] = Variable<String>(
        $TransactionsTable.$convertertype.toSql(type),
      );
    }
    {
      map['date'] = Variable<String>(
        $TransactionsTable.$converterdate.toSql(date),
      );
    }
    {
      map['timestamp_us'] = Variable<int>(
        $TransactionsTable.$convertertimestampUs.toSql(timestampUs),
      );
    }
    {
      map['source'] = Variable<String>(
        $TransactionsTable.$convertersource.toSql(source),
      );
    }
    {
      map['status'] = Variable<String>(
        $TransactionsTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    if (!nullToAbsent || merchant != null) {
      map['merchant'] = Variable<String>(merchant);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || goalId != null) {
      map['goal_id'] = Variable<String>(goalId);
    }
    if (!nullToAbsent || fixedCostId != null) {
      map['fixed_cost_id'] = Variable<String>(fixedCostId);
    }
    if (!nullToAbsent || transferPairId != null) {
      map['transfer_pair_id'] = Variable<String>(transferPairId);
    }
    if (!nullToAbsent || refundOfId != null) {
      map['refund_of_id'] = Variable<String>(refundOfId);
    }
    if (!nullToAbsent || counterpartyName != null) {
      map['counterparty_name'] = Variable<String>(counterpartyName);
    }
    if (!nullToAbsent || rawTextHash != null) {
      map['raw_text_hash'] = Variable<String>(rawTextHash);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      amountPaise: Value(amountPaise),
      direction: Value(direction),
      type: Value(type),
      date: Value(date),
      timestampUs: Value(timestampUs),
      source: Value(source),
      status: Value(status),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      merchant: merchant == null && nullToAbsent
          ? const Value.absent()
          : Value(merchant),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      goalId: goalId == null && nullToAbsent
          ? const Value.absent()
          : Value(goalId),
      fixedCostId: fixedCostId == null && nullToAbsent
          ? const Value.absent()
          : Value(fixedCostId),
      transferPairId: transferPairId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferPairId),
      refundOfId: refundOfId == null && nullToAbsent
          ? const Value.absent()
          : Value(refundOfId),
      counterpartyName: counterpartyName == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyName),
      rawTextHash: rawTextHash == null && nullToAbsent
          ? const Value.absent()
          : Value(rawTextHash),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      amountPaise: serializer.fromJson<Money>(json['amountPaise']),
      direction: $TransactionsTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      type: $TransactionsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      date: serializer.fromJson<CalendarDate>(json['date']),
      timestampUs: serializer.fromJson<DateTime>(json['timestampUs']),
      source: $TransactionsTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      status: $TransactionsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      merchant: serializer.fromJson<String?>(json['merchant']),
      note: serializer.fromJson<String?>(json['note']),
      goalId: serializer.fromJson<String?>(json['goalId']),
      fixedCostId: serializer.fromJson<String?>(json['fixedCostId']),
      transferPairId: serializer.fromJson<String?>(json['transferPairId']),
      refundOfId: serializer.fromJson<String?>(json['refundOfId']),
      counterpartyName: serializer.fromJson<String?>(json['counterpartyName']),
      rawTextHash: serializer.fromJson<String?>(json['rawTextHash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'amountPaise': serializer.toJson<Money>(amountPaise),
      'direction': serializer.toJson<String>(
        $TransactionsTable.$converterdirection.toJson(direction),
      ),
      'type': serializer.toJson<String>(
        $TransactionsTable.$convertertype.toJson(type),
      ),
      'date': serializer.toJson<CalendarDate>(date),
      'timestampUs': serializer.toJson<DateTime>(timestampUs),
      'source': serializer.toJson<String>(
        $TransactionsTable.$convertersource.toJson(source),
      ),
      'status': serializer.toJson<String>(
        $TransactionsTable.$converterstatus.toJson(status),
      ),
      'categoryId': serializer.toJson<String?>(categoryId),
      'merchant': serializer.toJson<String?>(merchant),
      'note': serializer.toJson<String?>(note),
      'goalId': serializer.toJson<String?>(goalId),
      'fixedCostId': serializer.toJson<String?>(fixedCostId),
      'transferPairId': serializer.toJson<String?>(transferPairId),
      'refundOfId': serializer.toJson<String?>(refundOfId),
      'counterpartyName': serializer.toJson<String?>(counterpartyName),
      'rawTextHash': serializer.toJson<String?>(rawTextHash),
    };
  }

  TransactionRow copyWith({
    String? id,
    String? accountId,
    Money? amountPaise,
    TxnDirection? direction,
    TxnType? type,
    CalendarDate? date,
    DateTime? timestampUs,
    TxnSource? source,
    TxnStatus? status,
    Value<String?> categoryId = const Value.absent(),
    Value<String?> merchant = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> goalId = const Value.absent(),
    Value<String?> fixedCostId = const Value.absent(),
    Value<String?> transferPairId = const Value.absent(),
    Value<String?> refundOfId = const Value.absent(),
    Value<String?> counterpartyName = const Value.absent(),
    Value<String?> rawTextHash = const Value.absent(),
  }) => TransactionRow(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    amountPaise: amountPaise ?? this.amountPaise,
    direction: direction ?? this.direction,
    type: type ?? this.type,
    date: date ?? this.date,
    timestampUs: timestampUs ?? this.timestampUs,
    source: source ?? this.source,
    status: status ?? this.status,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    merchant: merchant.present ? merchant.value : this.merchant,
    note: note.present ? note.value : this.note,
    goalId: goalId.present ? goalId.value : this.goalId,
    fixedCostId: fixedCostId.present ? fixedCostId.value : this.fixedCostId,
    transferPairId: transferPairId.present
        ? transferPairId.value
        : this.transferPairId,
    refundOfId: refundOfId.present ? refundOfId.value : this.refundOfId,
    counterpartyName: counterpartyName.present
        ? counterpartyName.value
        : this.counterpartyName,
    rawTextHash: rawTextHash.present ? rawTextHash.value : this.rawTextHash,
  );
  TransactionRow copyWithCompanion(TransactionsCompanion data) {
    return TransactionRow(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      direction: data.direction.present ? data.direction.value : this.direction,
      type: data.type.present ? data.type.value : this.type,
      date: data.date.present ? data.date.value : this.date,
      timestampUs: data.timestampUs.present
          ? data.timestampUs.value
          : this.timestampUs,
      source: data.source.present ? data.source.value : this.source,
      status: data.status.present ? data.status.value : this.status,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      merchant: data.merchant.present ? data.merchant.value : this.merchant,
      note: data.note.present ? data.note.value : this.note,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      fixedCostId: data.fixedCostId.present
          ? data.fixedCostId.value
          : this.fixedCostId,
      transferPairId: data.transferPairId.present
          ? data.transferPairId.value
          : this.transferPairId,
      refundOfId: data.refundOfId.present
          ? data.refundOfId.value
          : this.refundOfId,
      counterpartyName: data.counterpartyName.present
          ? data.counterpartyName.value
          : this.counterpartyName,
      rawTextHash: data.rawTextHash.present
          ? data.rawTextHash.value
          : this.rawTextHash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('type: $type, ')
          ..write('date: $date, ')
          ..write('timestampUs: $timestampUs, ')
          ..write('source: $source, ')
          ..write('status: $status, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('goalId: $goalId, ')
          ..write('fixedCostId: $fixedCostId, ')
          ..write('transferPairId: $transferPairId, ')
          ..write('refundOfId: $refundOfId, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('rawTextHash: $rawTextHash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    amountPaise,
    direction,
    type,
    date,
    timestampUs,
    source,
    status,
    categoryId,
    merchant,
    note,
    goalId,
    fixedCostId,
    transferPairId,
    refundOfId,
    counterpartyName,
    rawTextHash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.amountPaise == this.amountPaise &&
          other.direction == this.direction &&
          other.type == this.type &&
          other.date == this.date &&
          other.timestampUs == this.timestampUs &&
          other.source == this.source &&
          other.status == this.status &&
          other.categoryId == this.categoryId &&
          other.merchant == this.merchant &&
          other.note == this.note &&
          other.goalId == this.goalId &&
          other.fixedCostId == this.fixedCostId &&
          other.transferPairId == this.transferPairId &&
          other.refundOfId == this.refundOfId &&
          other.counterpartyName == this.counterpartyName &&
          other.rawTextHash == this.rawTextHash);
}

class TransactionsCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<Money> amountPaise;
  final Value<TxnDirection> direction;
  final Value<TxnType> type;
  final Value<CalendarDate> date;
  final Value<DateTime> timestampUs;
  final Value<TxnSource> source;
  final Value<TxnStatus> status;
  final Value<String?> categoryId;
  final Value<String?> merchant;
  final Value<String?> note;
  final Value<String?> goalId;
  final Value<String?> fixedCostId;
  final Value<String?> transferPairId;
  final Value<String?> refundOfId;
  final Value<String?> counterpartyName;
  final Value<String?> rawTextHash;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.direction = const Value.absent(),
    this.type = const Value.absent(),
    this.date = const Value.absent(),
    this.timestampUs = const Value.absent(),
    this.source = const Value.absent(),
    this.status = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.goalId = const Value.absent(),
    this.fixedCostId = const Value.absent(),
    this.transferPairId = const Value.absent(),
    this.refundOfId = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.rawTextHash = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String accountId,
    required Money amountPaise,
    required TxnDirection direction,
    required TxnType type,
    required CalendarDate date,
    required DateTime timestampUs,
    required TxnSource source,
    required TxnStatus status,
    this.categoryId = const Value.absent(),
    this.merchant = const Value.absent(),
    this.note = const Value.absent(),
    this.goalId = const Value.absent(),
    this.fixedCostId = const Value.absent(),
    this.transferPairId = const Value.absent(),
    this.refundOfId = const Value.absent(),
    this.counterpartyName = const Value.absent(),
    this.rawTextHash = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       amountPaise = Value(amountPaise),
       direction = Value(direction),
       type = Value(type),
       date = Value(date),
       timestampUs = Value(timestampUs),
       source = Value(source),
       status = Value(status);
  static Insertable<TransactionRow> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<int>? amountPaise,
    Expression<String>? direction,
    Expression<String>? type,
    Expression<String>? date,
    Expression<int>? timestampUs,
    Expression<String>? source,
    Expression<String>? status,
    Expression<String>? categoryId,
    Expression<String>? merchant,
    Expression<String>? note,
    Expression<String>? goalId,
    Expression<String>? fixedCostId,
    Expression<String>? transferPairId,
    Expression<String>? refundOfId,
    Expression<String>? counterpartyName,
    Expression<String>? rawTextHash,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (direction != null) 'direction': direction,
      if (type != null) 'type': type,
      if (date != null) 'date': date,
      if (timestampUs != null) 'timestamp_us': timestampUs,
      if (source != null) 'source': source,
      if (status != null) 'status': status,
      if (categoryId != null) 'category_id': categoryId,
      if (merchant != null) 'merchant': merchant,
      if (note != null) 'note': note,
      if (goalId != null) 'goal_id': goalId,
      if (fixedCostId != null) 'fixed_cost_id': fixedCostId,
      if (transferPairId != null) 'transfer_pair_id': transferPairId,
      if (refundOfId != null) 'refund_of_id': refundOfId,
      if (counterpartyName != null) 'counterparty_name': counterpartyName,
      if (rawTextHash != null) 'raw_text_hash': rawTextHash,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<Money>? amountPaise,
    Value<TxnDirection>? direction,
    Value<TxnType>? type,
    Value<CalendarDate>? date,
    Value<DateTime>? timestampUs,
    Value<TxnSource>? source,
    Value<TxnStatus>? status,
    Value<String?>? categoryId,
    Value<String?>? merchant,
    Value<String?>? note,
    Value<String?>? goalId,
    Value<String?>? fixedCostId,
    Value<String?>? transferPairId,
    Value<String?>? refundOfId,
    Value<String?>? counterpartyName,
    Value<String?>? rawTextHash,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      amountPaise: amountPaise ?? this.amountPaise,
      direction: direction ?? this.direction,
      type: type ?? this.type,
      date: date ?? this.date,
      timestampUs: timestampUs ?? this.timestampUs,
      source: source ?? this.source,
      status: status ?? this.status,
      categoryId: categoryId ?? this.categoryId,
      merchant: merchant ?? this.merchant,
      note: note ?? this.note,
      goalId: goalId ?? this.goalId,
      fixedCostId: fixedCostId ?? this.fixedCostId,
      transferPairId: transferPairId ?? this.transferPairId,
      refundOfId: refundOfId ?? this.refundOfId,
      counterpartyName: counterpartyName ?? this.counterpartyName,
      rawTextHash: rawTextHash ?? this.rawTextHash,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(
        $TransactionsTable.$converteramountPaise.toSql(amountPaise.value),
      );
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $TransactionsTable.$converterdirection.toSql(direction.value),
      );
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $TransactionsTable.$convertertype.toSql(type.value),
      );
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $TransactionsTable.$converterdate.toSql(date.value),
      );
    }
    if (timestampUs.present) {
      map['timestamp_us'] = Variable<int>(
        $TransactionsTable.$convertertimestampUs.toSql(timestampUs.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $TransactionsTable.$convertersource.toSql(source.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TransactionsTable.$converterstatus.toSql(status.value),
      );
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (merchant.present) {
      map['merchant'] = Variable<String>(merchant.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (fixedCostId.present) {
      map['fixed_cost_id'] = Variable<String>(fixedCostId.value);
    }
    if (transferPairId.present) {
      map['transfer_pair_id'] = Variable<String>(transferPairId.value);
    }
    if (refundOfId.present) {
      map['refund_of_id'] = Variable<String>(refundOfId.value);
    }
    if (counterpartyName.present) {
      map['counterparty_name'] = Variable<String>(counterpartyName.value);
    }
    if (rawTextHash.present) {
      map['raw_text_hash'] = Variable<String>(rawTextHash.value);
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
          ..write('accountId: $accountId, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('type: $type, ')
          ..write('date: $date, ')
          ..write('timestampUs: $timestampUs, ')
          ..write('source: $source, ')
          ..write('status: $status, ')
          ..write('categoryId: $categoryId, ')
          ..write('merchant: $merchant, ')
          ..write('note: $note, ')
          ..write('goalId: $goalId, ')
          ..write('fixedCostId: $fixedCostId, ')
          ..write('transferPairId: $transferPairId, ')
          ..write('refundOfId: $refundOfId, ')
          ..write('counterpartyName: $counterpartyName, ')
          ..write('rawTextHash: $rawTextHash, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailySnapshotsTable extends DailySnapshots
    with TableInfo<$DailySnapshotsTable, DailySnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailySnapshotsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($DailySnapshotsTable.$converterdate);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> allowancePaise =
      GeneratedColumn<int>(
        'allowance_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($DailySnapshotsTable.$converterallowancePaise);
  @override
  List<GeneratedColumn> get $columns => [date, allowancePaise];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_snapshots';
  @override
  Set<GeneratedColumn> get $primaryKey => {date};
  @override
  DailySnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailySnapshotRow(
      date: $DailySnapshotsTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      allowancePaise: $DailySnapshotsTable.$converterallowancePaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}allowance_paise'],
        )!,
      ),
    );
  }

  @override
  $DailySnapshotsTable createAlias(String alias) {
    return $DailySnapshotsTable(attachedDatabase, alias);
  }

  static TypeConverter<CalendarDate, String> $converterdate =
      const CalendarDateConverter();
  static TypeConverter<Money, int> $converterallowancePaise =
      const MoneyConverter();
}

class DailySnapshotRow extends DataClass
    implements Insertable<DailySnapshotRow> {
  /// Budget day, ISO text.
  final CalendarDate date;

  /// Allowance computed at start of [date], paise.
  final Money allowancePaise;
  const DailySnapshotRow({required this.date, required this.allowancePaise});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['date'] = Variable<String>(
        $DailySnapshotsTable.$converterdate.toSql(date),
      );
    }
    {
      map['allowance_paise'] = Variable<int>(
        $DailySnapshotsTable.$converterallowancePaise.toSql(allowancePaise),
      );
    }
    return map;
  }

  DailySnapshotsCompanion toCompanion(bool nullToAbsent) {
    return DailySnapshotsCompanion(
      date: Value(date),
      allowancePaise: Value(allowancePaise),
    );
  }

  factory DailySnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailySnapshotRow(
      date: serializer.fromJson<CalendarDate>(json['date']),
      allowancePaise: serializer.fromJson<Money>(json['allowancePaise']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'date': serializer.toJson<CalendarDate>(date),
      'allowancePaise': serializer.toJson<Money>(allowancePaise),
    };
  }

  DailySnapshotRow copyWith({CalendarDate? date, Money? allowancePaise}) =>
      DailySnapshotRow(
        date: date ?? this.date,
        allowancePaise: allowancePaise ?? this.allowancePaise,
      );
  DailySnapshotRow copyWithCompanion(DailySnapshotsCompanion data) {
    return DailySnapshotRow(
      date: data.date.present ? data.date.value : this.date,
      allowancePaise: data.allowancePaise.present
          ? data.allowancePaise.value
          : this.allowancePaise,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailySnapshotRow(')
          ..write('date: $date, ')
          ..write('allowancePaise: $allowancePaise')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(date, allowancePaise);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailySnapshotRow &&
          other.date == this.date &&
          other.allowancePaise == this.allowancePaise);
}

class DailySnapshotsCompanion extends UpdateCompanion<DailySnapshotRow> {
  final Value<CalendarDate> date;
  final Value<Money> allowancePaise;
  final Value<int> rowid;
  const DailySnapshotsCompanion({
    this.date = const Value.absent(),
    this.allowancePaise = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailySnapshotsCompanion.insert({
    required CalendarDate date,
    required Money allowancePaise,
    this.rowid = const Value.absent(),
  }) : date = Value(date),
       allowancePaise = Value(allowancePaise);
  static Insertable<DailySnapshotRow> custom({
    Expression<String>? date,
    Expression<int>? allowancePaise,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (date != null) 'date': date,
      if (allowancePaise != null) 'allowance_paise': allowancePaise,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailySnapshotsCompanion copyWith({
    Value<CalendarDate>? date,
    Value<Money>? allowancePaise,
    Value<int>? rowid,
  }) {
    return DailySnapshotsCompanion(
      date: date ?? this.date,
      allowancePaise: allowancePaise ?? this.allowancePaise,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (date.present) {
      map['date'] = Variable<String>(
        $DailySnapshotsTable.$converterdate.toSql(date.value),
      );
    }
    if (allowancePaise.present) {
      map['allowance_paise'] = Variable<int>(
        $DailySnapshotsTable.$converterallowancePaise.toSql(
          allowancePaise.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailySnapshotsCompanion(')
          ..write('date: $date, ')
          ..write('allowancePaise: $allowancePaise, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  /// Setting key.
  final String key;

  /// Setting value.
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [id, name, icon];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  /// Stable identifier.
  final String id;

  /// Display name.
  final String name;

  /// Icon identifier.
  final String? icon;
  const CategoryRow({required this.id, required this.name, this.icon});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
    };
  }

  CategoryRow copyWith({
    String? id,
    String? name,
    Value<String?> icon = const Value.absent(),
  }) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, icon);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> icon;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    this.icon = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<CategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? icon,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MerchantRulesTable extends MerchantRules
    with TableInfo<$MerchantRulesTable, MerchantRuleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MerchantRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id)',
    ),
  );
  static const VerificationMeta _learnedFromUserMeta = const VerificationMeta(
    'learnedFromUser',
  );
  @override
  late final GeneratedColumn<bool> learnedFromUser = GeneratedColumn<bool>(
    'learned_from_user',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("learned_from_user" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    pattern,
    categoryId,
    learnedFromUser,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'merchant_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<MerchantRuleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('learned_from_user')) {
      context.handle(
        _learnedFromUserMeta,
        learnedFromUser.isAcceptableOrUnknown(
          data['learned_from_user']!,
          _learnedFromUserMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MerchantRuleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MerchantRuleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      learnedFromUser: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}learned_from_user'],
      )!,
    );
  }

  @override
  $MerchantRulesTable createAlias(String alias) {
    return $MerchantRulesTable(attachedDatabase, alias);
  }
}

class MerchantRuleRow extends DataClass implements Insertable<MerchantRuleRow> {
  /// Row id.
  final int id;

  /// Merchant pattern.
  final String pattern;

  /// Category it maps to.
  final String categoryId;

  /// True if learned from a user correction rather than shipped as a default.
  final bool learnedFromUser;
  const MerchantRuleRow({
    required this.id,
    required this.pattern,
    required this.categoryId,
    required this.learnedFromUser,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pattern'] = Variable<String>(pattern);
    map['category_id'] = Variable<String>(categoryId);
    map['learned_from_user'] = Variable<bool>(learnedFromUser);
    return map;
  }

  MerchantRulesCompanion toCompanion(bool nullToAbsent) {
    return MerchantRulesCompanion(
      id: Value(id),
      pattern: Value(pattern),
      categoryId: Value(categoryId),
      learnedFromUser: Value(learnedFromUser),
    );
  }

  factory MerchantRuleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MerchantRuleRow(
      id: serializer.fromJson<int>(json['id']),
      pattern: serializer.fromJson<String>(json['pattern']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      learnedFromUser: serializer.fromJson<bool>(json['learnedFromUser']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pattern': serializer.toJson<String>(pattern),
      'categoryId': serializer.toJson<String>(categoryId),
      'learnedFromUser': serializer.toJson<bool>(learnedFromUser),
    };
  }

  MerchantRuleRow copyWith({
    int? id,
    String? pattern,
    String? categoryId,
    bool? learnedFromUser,
  }) => MerchantRuleRow(
    id: id ?? this.id,
    pattern: pattern ?? this.pattern,
    categoryId: categoryId ?? this.categoryId,
    learnedFromUser: learnedFromUser ?? this.learnedFromUser,
  );
  MerchantRuleRow copyWithCompanion(MerchantRulesCompanion data) {
    return MerchantRuleRow(
      id: data.id.present ? data.id.value : this.id,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      learnedFromUser: data.learnedFromUser.present
          ? data.learnedFromUser.value
          : this.learnedFromUser,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRuleRow(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('learnedFromUser: $learnedFromUser')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, pattern, categoryId, learnedFromUser);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MerchantRuleRow &&
          other.id == this.id &&
          other.pattern == this.pattern &&
          other.categoryId == this.categoryId &&
          other.learnedFromUser == this.learnedFromUser);
}

class MerchantRulesCompanion extends UpdateCompanion<MerchantRuleRow> {
  final Value<int> id;
  final Value<String> pattern;
  final Value<String> categoryId;
  final Value<bool> learnedFromUser;
  const MerchantRulesCompanion({
    this.id = const Value.absent(),
    this.pattern = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.learnedFromUser = const Value.absent(),
  });
  MerchantRulesCompanion.insert({
    this.id = const Value.absent(),
    required String pattern,
    required String categoryId,
    this.learnedFromUser = const Value.absent(),
  }) : pattern = Value(pattern),
       categoryId = Value(categoryId);
  static Insertable<MerchantRuleRow> custom({
    Expression<int>? id,
    Expression<String>? pattern,
    Expression<String>? categoryId,
    Expression<bool>? learnedFromUser,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pattern != null) 'pattern': pattern,
      if (categoryId != null) 'category_id': categoryId,
      if (learnedFromUser != null) 'learned_from_user': learnedFromUser,
    });
  }

  MerchantRulesCompanion copyWith({
    Value<int>? id,
    Value<String>? pattern,
    Value<String>? categoryId,
    Value<bool>? learnedFromUser,
  }) {
    return MerchantRulesCompanion(
      id: id ?? this.id,
      pattern: pattern ?? this.pattern,
      categoryId: categoryId ?? this.categoryId,
      learnedFromUser: learnedFromUser ?? this.learnedFromUser,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (learnedFromUser.present) {
      map['learned_from_user'] = Variable<bool>(learnedFromUser.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MerchantRulesCompanion(')
          ..write('id: $id, ')
          ..write('pattern: $pattern, ')
          ..write('categoryId: $categoryId, ')
          ..write('learnedFromUser: $learnedFromUser')
          ..write(')'))
        .toString();
  }
}

class $CycleClosesTable extends CycleCloses
    with TableInfo<$CycleClosesTable, CycleCloseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CycleClosesTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> cycleStart =
      GeneratedColumn<String>(
        'cycle_start',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($CycleClosesTable.$convertercycleStart);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> cycleEnd =
      GeneratedColumn<String>(
        'cycle_end',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($CycleClosesTable.$convertercycleEnd);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> closedOn =
      GeneratedColumn<String>(
        'closed_on',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CalendarDate>($CycleClosesTable.$converterclosedOn);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> leftoverPaise =
      GeneratedColumn<int>(
        'leftover_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($CycleClosesTable.$converterleftoverPaise);
  static const VerificationMeta _leftoverGoalIdMeta = const VerificationMeta(
    'leftoverGoalId',
  );
  @override
  late final GeneratedColumn<String> leftoverGoalId = GeneratedColumn<String>(
    'leftover_goal_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> leftoverToGoalPaise =
      GeneratedColumn<int>(
        'leftover_to_goal_paise',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<Money?>($CycleClosesTable.$converterleftoverToGoalPaisen);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> carriedOverPaise =
      GeneratedColumn<int>(
        'carried_over_paise',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<Money?>($CycleClosesTable.$convertercarriedOverPaisen);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate?, String> decidedOn =
      GeneratedColumn<String>(
        'decided_on',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<CalendarDate?>($CycleClosesTable.$converterdecidedOnn);
  @override
  List<GeneratedColumn> get $columns => [
    cycleStart,
    cycleEnd,
    closedOn,
    leftoverPaise,
    leftoverGoalId,
    leftoverToGoalPaise,
    carriedOverPaise,
    decidedOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cycle_closes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CycleCloseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('leftover_goal_id')) {
      context.handle(
        _leftoverGoalIdMeta,
        leftoverGoalId.isAcceptableOrUnknown(
          data['leftover_goal_id']!,
          _leftoverGoalIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cycleStart};
  @override
  CycleCloseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CycleCloseRow(
      cycleStart: $CycleClosesTable.$convertercycleStart.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}cycle_start'],
        )!,
      ),
      cycleEnd: $CycleClosesTable.$convertercycleEnd.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}cycle_end'],
        )!,
      ),
      closedOn: $CycleClosesTable.$converterclosedOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}closed_on'],
        )!,
      ),
      leftoverPaise: $CycleClosesTable.$converterleftoverPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}leftover_paise'],
        )!,
      ),
      leftoverGoalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}leftover_goal_id'],
      ),
      leftoverToGoalPaise: $CycleClosesTable.$converterleftoverToGoalPaisen
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}leftover_to_goal_paise'],
            ),
          ),
      carriedOverPaise: $CycleClosesTable.$convertercarriedOverPaisen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}carried_over_paise'],
        ),
      ),
      decidedOn: $CycleClosesTable.$converterdecidedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}decided_on'],
        ),
      ),
    );
  }

  @override
  $CycleClosesTable createAlias(String alias) {
    return $CycleClosesTable(attachedDatabase, alias);
  }

  static TypeConverter<CalendarDate, String> $convertercycleStart =
      const CalendarDateConverter();
  static TypeConverter<CalendarDate, String> $convertercycleEnd =
      const CalendarDateConverter();
  static TypeConverter<CalendarDate, String> $converterclosedOn =
      const CalendarDateConverter();
  static TypeConverter<Money, int> $converterleftoverPaise =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterleftoverToGoalPaise =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $converterleftoverToGoalPaisen =
      NullAwareTypeConverter.wrap($converterleftoverToGoalPaise);
  static TypeConverter<Money, int> $convertercarriedOverPaise =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $convertercarriedOverPaisen =
      NullAwareTypeConverter.wrap($convertercarriedOverPaise);
  static TypeConverter<CalendarDate, String> $converterdecidedOn =
      const CalendarDateConverter();
  static TypeConverter<CalendarDate?, String?> $converterdecidedOnn =
      NullAwareTypeConverter.wrap($converterdecidedOn);
}

class CycleCloseRow extends DataClass implements Insertable<CycleCloseRow> {
  /// First day of the closed cycle.
  final CalendarDate cycleStart;

  /// Last day of the closed cycle, inclusive.
  final CalendarDate cycleEnd;

  /// Day the close ran.
  final CalendarDate closedOn;

  /// Remaining free money at the end of the cycle, paise; negative when
  /// overspent.
  final Money leftoverPaise;

  /// Goal that received (part of) the leftover.
  final String? leftoverGoalId;

  /// Leftover sent to [leftoverGoalId], paise. Null while pending.
  final Money? leftoverToGoalPaise;

  /// Leftover carried into the next cycle, paise. Null while pending.
  final Money? carriedOverPaise;

  /// Day the leftover was decided. Null while pending.
  final CalendarDate? decidedOn;
  const CycleCloseRow({
    required this.cycleStart,
    required this.cycleEnd,
    required this.closedOn,
    required this.leftoverPaise,
    this.leftoverGoalId,
    this.leftoverToGoalPaise,
    this.carriedOverPaise,
    this.decidedOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['cycle_start'] = Variable<String>(
        $CycleClosesTable.$convertercycleStart.toSql(cycleStart),
      );
    }
    {
      map['cycle_end'] = Variable<String>(
        $CycleClosesTable.$convertercycleEnd.toSql(cycleEnd),
      );
    }
    {
      map['closed_on'] = Variable<String>(
        $CycleClosesTable.$converterclosedOn.toSql(closedOn),
      );
    }
    {
      map['leftover_paise'] = Variable<int>(
        $CycleClosesTable.$converterleftoverPaise.toSql(leftoverPaise),
      );
    }
    if (!nullToAbsent || leftoverGoalId != null) {
      map['leftover_goal_id'] = Variable<String>(leftoverGoalId);
    }
    if (!nullToAbsent || leftoverToGoalPaise != null) {
      map['leftover_to_goal_paise'] = Variable<int>(
        $CycleClosesTable.$converterleftoverToGoalPaisen.toSql(
          leftoverToGoalPaise,
        ),
      );
    }
    if (!nullToAbsent || carriedOverPaise != null) {
      map['carried_over_paise'] = Variable<int>(
        $CycleClosesTable.$convertercarriedOverPaisen.toSql(carriedOverPaise),
      );
    }
    if (!nullToAbsent || decidedOn != null) {
      map['decided_on'] = Variable<String>(
        $CycleClosesTable.$converterdecidedOnn.toSql(decidedOn),
      );
    }
    return map;
  }

  CycleClosesCompanion toCompanion(bool nullToAbsent) {
    return CycleClosesCompanion(
      cycleStart: Value(cycleStart),
      cycleEnd: Value(cycleEnd),
      closedOn: Value(closedOn),
      leftoverPaise: Value(leftoverPaise),
      leftoverGoalId: leftoverGoalId == null && nullToAbsent
          ? const Value.absent()
          : Value(leftoverGoalId),
      leftoverToGoalPaise: leftoverToGoalPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(leftoverToGoalPaise),
      carriedOverPaise: carriedOverPaise == null && nullToAbsent
          ? const Value.absent()
          : Value(carriedOverPaise),
      decidedOn: decidedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedOn),
    );
  }

  factory CycleCloseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CycleCloseRow(
      cycleStart: serializer.fromJson<CalendarDate>(json['cycleStart']),
      cycleEnd: serializer.fromJson<CalendarDate>(json['cycleEnd']),
      closedOn: serializer.fromJson<CalendarDate>(json['closedOn']),
      leftoverPaise: serializer.fromJson<Money>(json['leftoverPaise']),
      leftoverGoalId: serializer.fromJson<String?>(json['leftoverGoalId']),
      leftoverToGoalPaise: serializer.fromJson<Money?>(
        json['leftoverToGoalPaise'],
      ),
      carriedOverPaise: serializer.fromJson<Money?>(json['carriedOverPaise']),
      decidedOn: serializer.fromJson<CalendarDate?>(json['decidedOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cycleStart': serializer.toJson<CalendarDate>(cycleStart),
      'cycleEnd': serializer.toJson<CalendarDate>(cycleEnd),
      'closedOn': serializer.toJson<CalendarDate>(closedOn),
      'leftoverPaise': serializer.toJson<Money>(leftoverPaise),
      'leftoverGoalId': serializer.toJson<String?>(leftoverGoalId),
      'leftoverToGoalPaise': serializer.toJson<Money?>(leftoverToGoalPaise),
      'carriedOverPaise': serializer.toJson<Money?>(carriedOverPaise),
      'decidedOn': serializer.toJson<CalendarDate?>(decidedOn),
    };
  }

  CycleCloseRow copyWith({
    CalendarDate? cycleStart,
    CalendarDate? cycleEnd,
    CalendarDate? closedOn,
    Money? leftoverPaise,
    Value<String?> leftoverGoalId = const Value.absent(),
    Value<Money?> leftoverToGoalPaise = const Value.absent(),
    Value<Money?> carriedOverPaise = const Value.absent(),
    Value<CalendarDate?> decidedOn = const Value.absent(),
  }) => CycleCloseRow(
    cycleStart: cycleStart ?? this.cycleStart,
    cycleEnd: cycleEnd ?? this.cycleEnd,
    closedOn: closedOn ?? this.closedOn,
    leftoverPaise: leftoverPaise ?? this.leftoverPaise,
    leftoverGoalId: leftoverGoalId.present
        ? leftoverGoalId.value
        : this.leftoverGoalId,
    leftoverToGoalPaise: leftoverToGoalPaise.present
        ? leftoverToGoalPaise.value
        : this.leftoverToGoalPaise,
    carriedOverPaise: carriedOverPaise.present
        ? carriedOverPaise.value
        : this.carriedOverPaise,
    decidedOn: decidedOn.present ? decidedOn.value : this.decidedOn,
  );
  CycleCloseRow copyWithCompanion(CycleClosesCompanion data) {
    return CycleCloseRow(
      cycleStart: data.cycleStart.present
          ? data.cycleStart.value
          : this.cycleStart,
      cycleEnd: data.cycleEnd.present ? data.cycleEnd.value : this.cycleEnd,
      closedOn: data.closedOn.present ? data.closedOn.value : this.closedOn,
      leftoverPaise: data.leftoverPaise.present
          ? data.leftoverPaise.value
          : this.leftoverPaise,
      leftoverGoalId: data.leftoverGoalId.present
          ? data.leftoverGoalId.value
          : this.leftoverGoalId,
      leftoverToGoalPaise: data.leftoverToGoalPaise.present
          ? data.leftoverToGoalPaise.value
          : this.leftoverToGoalPaise,
      carriedOverPaise: data.carriedOverPaise.present
          ? data.carriedOverPaise.value
          : this.carriedOverPaise,
      decidedOn: data.decidedOn.present ? data.decidedOn.value : this.decidedOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CycleCloseRow(')
          ..write('cycleStart: $cycleStart, ')
          ..write('cycleEnd: $cycleEnd, ')
          ..write('closedOn: $closedOn, ')
          ..write('leftoverPaise: $leftoverPaise, ')
          ..write('leftoverGoalId: $leftoverGoalId, ')
          ..write('leftoverToGoalPaise: $leftoverToGoalPaise, ')
          ..write('carriedOverPaise: $carriedOverPaise, ')
          ..write('decidedOn: $decidedOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cycleStart,
    cycleEnd,
    closedOn,
    leftoverPaise,
    leftoverGoalId,
    leftoverToGoalPaise,
    carriedOverPaise,
    decidedOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CycleCloseRow &&
          other.cycleStart == this.cycleStart &&
          other.cycleEnd == this.cycleEnd &&
          other.closedOn == this.closedOn &&
          other.leftoverPaise == this.leftoverPaise &&
          other.leftoverGoalId == this.leftoverGoalId &&
          other.leftoverToGoalPaise == this.leftoverToGoalPaise &&
          other.carriedOverPaise == this.carriedOverPaise &&
          other.decidedOn == this.decidedOn);
}

class CycleClosesCompanion extends UpdateCompanion<CycleCloseRow> {
  final Value<CalendarDate> cycleStart;
  final Value<CalendarDate> cycleEnd;
  final Value<CalendarDate> closedOn;
  final Value<Money> leftoverPaise;
  final Value<String?> leftoverGoalId;
  final Value<Money?> leftoverToGoalPaise;
  final Value<Money?> carriedOverPaise;
  final Value<CalendarDate?> decidedOn;
  final Value<int> rowid;
  const CycleClosesCompanion({
    this.cycleStart = const Value.absent(),
    this.cycleEnd = const Value.absent(),
    this.closedOn = const Value.absent(),
    this.leftoverPaise = const Value.absent(),
    this.leftoverGoalId = const Value.absent(),
    this.leftoverToGoalPaise = const Value.absent(),
    this.carriedOverPaise = const Value.absent(),
    this.decidedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CycleClosesCompanion.insert({
    required CalendarDate cycleStart,
    required CalendarDate cycleEnd,
    required CalendarDate closedOn,
    required Money leftoverPaise,
    this.leftoverGoalId = const Value.absent(),
    this.leftoverToGoalPaise = const Value.absent(),
    this.carriedOverPaise = const Value.absent(),
    this.decidedOn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : cycleStart = Value(cycleStart),
       cycleEnd = Value(cycleEnd),
       closedOn = Value(closedOn),
       leftoverPaise = Value(leftoverPaise);
  static Insertable<CycleCloseRow> custom({
    Expression<String>? cycleStart,
    Expression<String>? cycleEnd,
    Expression<String>? closedOn,
    Expression<int>? leftoverPaise,
    Expression<String>? leftoverGoalId,
    Expression<int>? leftoverToGoalPaise,
    Expression<int>? carriedOverPaise,
    Expression<String>? decidedOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cycleStart != null) 'cycle_start': cycleStart,
      if (cycleEnd != null) 'cycle_end': cycleEnd,
      if (closedOn != null) 'closed_on': closedOn,
      if (leftoverPaise != null) 'leftover_paise': leftoverPaise,
      if (leftoverGoalId != null) 'leftover_goal_id': leftoverGoalId,
      if (leftoverToGoalPaise != null)
        'leftover_to_goal_paise': leftoverToGoalPaise,
      if (carriedOverPaise != null) 'carried_over_paise': carriedOverPaise,
      if (decidedOn != null) 'decided_on': decidedOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CycleClosesCompanion copyWith({
    Value<CalendarDate>? cycleStart,
    Value<CalendarDate>? cycleEnd,
    Value<CalendarDate>? closedOn,
    Value<Money>? leftoverPaise,
    Value<String?>? leftoverGoalId,
    Value<Money?>? leftoverToGoalPaise,
    Value<Money?>? carriedOverPaise,
    Value<CalendarDate?>? decidedOn,
    Value<int>? rowid,
  }) {
    return CycleClosesCompanion(
      cycleStart: cycleStart ?? this.cycleStart,
      cycleEnd: cycleEnd ?? this.cycleEnd,
      closedOn: closedOn ?? this.closedOn,
      leftoverPaise: leftoverPaise ?? this.leftoverPaise,
      leftoverGoalId: leftoverGoalId ?? this.leftoverGoalId,
      leftoverToGoalPaise: leftoverToGoalPaise ?? this.leftoverToGoalPaise,
      carriedOverPaise: carriedOverPaise ?? this.carriedOverPaise,
      decidedOn: decidedOn ?? this.decidedOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cycleStart.present) {
      map['cycle_start'] = Variable<String>(
        $CycleClosesTable.$convertercycleStart.toSql(cycleStart.value),
      );
    }
    if (cycleEnd.present) {
      map['cycle_end'] = Variable<String>(
        $CycleClosesTable.$convertercycleEnd.toSql(cycleEnd.value),
      );
    }
    if (closedOn.present) {
      map['closed_on'] = Variable<String>(
        $CycleClosesTable.$converterclosedOn.toSql(closedOn.value),
      );
    }
    if (leftoverPaise.present) {
      map['leftover_paise'] = Variable<int>(
        $CycleClosesTable.$converterleftoverPaise.toSql(leftoverPaise.value),
      );
    }
    if (leftoverGoalId.present) {
      map['leftover_goal_id'] = Variable<String>(leftoverGoalId.value);
    }
    if (leftoverToGoalPaise.present) {
      map['leftover_to_goal_paise'] = Variable<int>(
        $CycleClosesTable.$converterleftoverToGoalPaisen.toSql(
          leftoverToGoalPaise.value,
        ),
      );
    }
    if (carriedOverPaise.present) {
      map['carried_over_paise'] = Variable<int>(
        $CycleClosesTable.$convertercarriedOverPaisen.toSql(
          carriedOverPaise.value,
        ),
      );
    }
    if (decidedOn.present) {
      map['decided_on'] = Variable<String>(
        $CycleClosesTable.$converterdecidedOnn.toSql(decidedOn.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CycleClosesCompanion(')
          ..write('cycleStart: $cycleStart, ')
          ..write('cycleEnd: $cycleEnd, ')
          ..write('closedOn: $closedOn, ')
          ..write('leftoverPaise: $leftoverPaise, ')
          ..write('leftoverGoalId: $leftoverGoalId, ')
          ..write('leftoverToGoalPaise: $leftoverToGoalPaise, ')
          ..write('carriedOverPaise: $carriedOverPaise, ')
          ..write('decidedOn: $decidedOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalCycleEntriesTable extends GoalCycleEntries
    with TableInfo<$GoalCycleEntriesTable, GoalCycleEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalCycleEntriesTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<CalendarDate, String> cycleStart =
      GeneratedColumn<String>(
        'cycle_start',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES cycle_closes (cycle_start)',
        ),
      ).withConverter<CalendarDate>(
        $GoalCycleEntriesTable.$convertercycleStart,
      );
  static const VerificationMeta _goalIdMeta = const VerificationMeta('goalId');
  @override
  late final GeneratedColumn<String> goalId = GeneratedColumn<String>(
    'goal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES goals (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> savedBeforePaise =
      GeneratedColumn<int>(
        'saved_before_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($GoalCycleEntriesTable.$convertersavedBeforePaise);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> creditedPaise =
      GeneratedColumn<int>(
        'credited_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($GoalCycleEntriesTable.$convertercreditedPaise);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> spentPaise =
      GeneratedColumn<int>(
        'spent_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($GoalCycleEntriesTable.$converterspentPaise);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> releasedPaise =
      GeneratedColumn<int>(
        'released_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($GoalCycleEntriesTable.$converterreleasedPaise);
  @override
  List<GeneratedColumn> get $columns => [
    cycleStart,
    goalId,
    savedBeforePaise,
    creditedPaise,
    spentPaise,
    releasedPaise,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goal_cycle_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalCycleEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('goal_id')) {
      context.handle(
        _goalIdMeta,
        goalId.isAcceptableOrUnknown(data['goal_id']!, _goalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_goalIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cycleStart, goalId};
  @override
  GoalCycleEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalCycleEntryRow(
      cycleStart: $GoalCycleEntriesTable.$convertercycleStart.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}cycle_start'],
        )!,
      ),
      goalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_id'],
      )!,
      savedBeforePaise: $GoalCycleEntriesTable.$convertersavedBeforePaise
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}saved_before_paise'],
            )!,
          ),
      creditedPaise: $GoalCycleEntriesTable.$convertercreditedPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}credited_paise'],
        )!,
      ),
      spentPaise: $GoalCycleEntriesTable.$converterspentPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}spent_paise'],
        )!,
      ),
      releasedPaise: $GoalCycleEntriesTable.$converterreleasedPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}released_paise'],
        )!,
      ),
    );
  }

  @override
  $GoalCycleEntriesTable createAlias(String alias) {
    return $GoalCycleEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<CalendarDate, String> $convertercycleStart =
      const CalendarDateConverter();
  static TypeConverter<Money, int> $convertersavedBeforePaise =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertercreditedPaise =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterspentPaise =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterreleasedPaise =
      const MoneyConverter();
}

class GoalCycleEntryRow extends DataClass
    implements Insertable<GoalCycleEntryRow> {
  /// Closed cycle this entry belongs to.
  final CalendarDate cycleStart;

  /// Goal.
  final String goalId;

  /// Balance carried into the cycle, paise.
  final Money savedBeforePaise;

  /// max(reserve, deposits) this cycle, paise.
  final Money creditedPaise;

  /// Net goal spending covered by the goal, paise.
  final Money spentPaise;

  /// Unused envelope released after the deadline, paise.
  final Money releasedPaise;
  const GoalCycleEntryRow({
    required this.cycleStart,
    required this.goalId,
    required this.savedBeforePaise,
    required this.creditedPaise,
    required this.spentPaise,
    required this.releasedPaise,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['cycle_start'] = Variable<String>(
        $GoalCycleEntriesTable.$convertercycleStart.toSql(cycleStart),
      );
    }
    map['goal_id'] = Variable<String>(goalId);
    {
      map['saved_before_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$convertersavedBeforePaise.toSql(
          savedBeforePaise,
        ),
      );
    }
    {
      map['credited_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$convertercreditedPaise.toSql(creditedPaise),
      );
    }
    {
      map['spent_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$converterspentPaise.toSql(spentPaise),
      );
    }
    {
      map['released_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$converterreleasedPaise.toSql(releasedPaise),
      );
    }
    return map;
  }

  GoalCycleEntriesCompanion toCompanion(bool nullToAbsent) {
    return GoalCycleEntriesCompanion(
      cycleStart: Value(cycleStart),
      goalId: Value(goalId),
      savedBeforePaise: Value(savedBeforePaise),
      creditedPaise: Value(creditedPaise),
      spentPaise: Value(spentPaise),
      releasedPaise: Value(releasedPaise),
    );
  }

  factory GoalCycleEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalCycleEntryRow(
      cycleStart: serializer.fromJson<CalendarDate>(json['cycleStart']),
      goalId: serializer.fromJson<String>(json['goalId']),
      savedBeforePaise: serializer.fromJson<Money>(json['savedBeforePaise']),
      creditedPaise: serializer.fromJson<Money>(json['creditedPaise']),
      spentPaise: serializer.fromJson<Money>(json['spentPaise']),
      releasedPaise: serializer.fromJson<Money>(json['releasedPaise']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cycleStart': serializer.toJson<CalendarDate>(cycleStart),
      'goalId': serializer.toJson<String>(goalId),
      'savedBeforePaise': serializer.toJson<Money>(savedBeforePaise),
      'creditedPaise': serializer.toJson<Money>(creditedPaise),
      'spentPaise': serializer.toJson<Money>(spentPaise),
      'releasedPaise': serializer.toJson<Money>(releasedPaise),
    };
  }

  GoalCycleEntryRow copyWith({
    CalendarDate? cycleStart,
    String? goalId,
    Money? savedBeforePaise,
    Money? creditedPaise,
    Money? spentPaise,
    Money? releasedPaise,
  }) => GoalCycleEntryRow(
    cycleStart: cycleStart ?? this.cycleStart,
    goalId: goalId ?? this.goalId,
    savedBeforePaise: savedBeforePaise ?? this.savedBeforePaise,
    creditedPaise: creditedPaise ?? this.creditedPaise,
    spentPaise: spentPaise ?? this.spentPaise,
    releasedPaise: releasedPaise ?? this.releasedPaise,
  );
  GoalCycleEntryRow copyWithCompanion(GoalCycleEntriesCompanion data) {
    return GoalCycleEntryRow(
      cycleStart: data.cycleStart.present
          ? data.cycleStart.value
          : this.cycleStart,
      goalId: data.goalId.present ? data.goalId.value : this.goalId,
      savedBeforePaise: data.savedBeforePaise.present
          ? data.savedBeforePaise.value
          : this.savedBeforePaise,
      creditedPaise: data.creditedPaise.present
          ? data.creditedPaise.value
          : this.creditedPaise,
      spentPaise: data.spentPaise.present
          ? data.spentPaise.value
          : this.spentPaise,
      releasedPaise: data.releasedPaise.present
          ? data.releasedPaise.value
          : this.releasedPaise,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalCycleEntryRow(')
          ..write('cycleStart: $cycleStart, ')
          ..write('goalId: $goalId, ')
          ..write('savedBeforePaise: $savedBeforePaise, ')
          ..write('creditedPaise: $creditedPaise, ')
          ..write('spentPaise: $spentPaise, ')
          ..write('releasedPaise: $releasedPaise')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    cycleStart,
    goalId,
    savedBeforePaise,
    creditedPaise,
    spentPaise,
    releasedPaise,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalCycleEntryRow &&
          other.cycleStart == this.cycleStart &&
          other.goalId == this.goalId &&
          other.savedBeforePaise == this.savedBeforePaise &&
          other.creditedPaise == this.creditedPaise &&
          other.spentPaise == this.spentPaise &&
          other.releasedPaise == this.releasedPaise);
}

class GoalCycleEntriesCompanion extends UpdateCompanion<GoalCycleEntryRow> {
  final Value<CalendarDate> cycleStart;
  final Value<String> goalId;
  final Value<Money> savedBeforePaise;
  final Value<Money> creditedPaise;
  final Value<Money> spentPaise;
  final Value<Money> releasedPaise;
  final Value<int> rowid;
  const GoalCycleEntriesCompanion({
    this.cycleStart = const Value.absent(),
    this.goalId = const Value.absent(),
    this.savedBeforePaise = const Value.absent(),
    this.creditedPaise = const Value.absent(),
    this.spentPaise = const Value.absent(),
    this.releasedPaise = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalCycleEntriesCompanion.insert({
    required CalendarDate cycleStart,
    required String goalId,
    required Money savedBeforePaise,
    required Money creditedPaise,
    required Money spentPaise,
    required Money releasedPaise,
    this.rowid = const Value.absent(),
  }) : cycleStart = Value(cycleStart),
       goalId = Value(goalId),
       savedBeforePaise = Value(savedBeforePaise),
       creditedPaise = Value(creditedPaise),
       spentPaise = Value(spentPaise),
       releasedPaise = Value(releasedPaise);
  static Insertable<GoalCycleEntryRow> custom({
    Expression<String>? cycleStart,
    Expression<String>? goalId,
    Expression<int>? savedBeforePaise,
    Expression<int>? creditedPaise,
    Expression<int>? spentPaise,
    Expression<int>? releasedPaise,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cycleStart != null) 'cycle_start': cycleStart,
      if (goalId != null) 'goal_id': goalId,
      if (savedBeforePaise != null) 'saved_before_paise': savedBeforePaise,
      if (creditedPaise != null) 'credited_paise': creditedPaise,
      if (spentPaise != null) 'spent_paise': spentPaise,
      if (releasedPaise != null) 'released_paise': releasedPaise,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalCycleEntriesCompanion copyWith({
    Value<CalendarDate>? cycleStart,
    Value<String>? goalId,
    Value<Money>? savedBeforePaise,
    Value<Money>? creditedPaise,
    Value<Money>? spentPaise,
    Value<Money>? releasedPaise,
    Value<int>? rowid,
  }) {
    return GoalCycleEntriesCompanion(
      cycleStart: cycleStart ?? this.cycleStart,
      goalId: goalId ?? this.goalId,
      savedBeforePaise: savedBeforePaise ?? this.savedBeforePaise,
      creditedPaise: creditedPaise ?? this.creditedPaise,
      spentPaise: spentPaise ?? this.spentPaise,
      releasedPaise: releasedPaise ?? this.releasedPaise,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cycleStart.present) {
      map['cycle_start'] = Variable<String>(
        $GoalCycleEntriesTable.$convertercycleStart.toSql(cycleStart.value),
      );
    }
    if (goalId.present) {
      map['goal_id'] = Variable<String>(goalId.value);
    }
    if (savedBeforePaise.present) {
      map['saved_before_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$convertersavedBeforePaise.toSql(
          savedBeforePaise.value,
        ),
      );
    }
    if (creditedPaise.present) {
      map['credited_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$convertercreditedPaise.toSql(
          creditedPaise.value,
        ),
      );
    }
    if (spentPaise.present) {
      map['spent_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$converterspentPaise.toSql(spentPaise.value),
      );
    }
    if (releasedPaise.present) {
      map['released_paise'] = Variable<int>(
        $GoalCycleEntriesTable.$converterreleasedPaise.toSql(
          releasedPaise.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalCycleEntriesCompanion(')
          ..write('cycleStart: $cycleStart, ')
          ..write('goalId: $goalId, ')
          ..write('savedBeforePaise: $savedBeforePaise, ')
          ..write('creditedPaise: $creditedPaise, ')
          ..write('spentPaise: $spentPaise, ')
          ..write('releasedPaise: $releasedPaise, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CaptureFingerprintsTable extends CaptureFingerprints
    with TableInfo<$CaptureFingerprintsTable, CaptureFingerprintRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CaptureFingerprintsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _textHashMeta = const VerificationMeta(
    'textHash',
  );
  @override
  late final GeneratedColumn<String> textHash = GeneratedColumn<String>(
    'text_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refHashMeta = const VerificationMeta(
    'refHash',
  );
  @override
  late final GeneratedColumn<String> refHash = GeneratedColumn<String>(
    'ref_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keyHashMeta = const VerificationMeta(
    'keyHash',
  );
  @override
  late final GeneratedColumn<String> keyHash = GeneratedColumn<String>(
    'key_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> postedAtUs =
      GeneratedColumn<int>(
        'posted_at_us',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CaptureFingerprintsTable.$converterpostedAtUs);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> amountPaise =
      GeneratedColumn<int>(
        'amount_paise',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<Money>($CaptureFingerprintsTable.$converteramountPaise);
  @override
  late final GeneratedColumnWithTypeConverter<TxnDirection, String> direction =
      GeneratedColumn<String>(
        'direction',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TxnDirection>(
        $CaptureFingerprintsTable.$converterdirection,
      );
  @override
  late final GeneratedColumnWithTypeConverter<CaptureKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CaptureKind>($CaptureFingerprintsTable.$converterkind);
  static const VerificationMeta _accountHintMeta = const VerificationMeta(
    'accountHint',
  );
  @override
  late final GeneratedColumn<String> accountHint = GeneratedColumn<String>(
    'account_hint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ReviewReason?, String>
  reviewReason =
      GeneratedColumn<String>(
        'review_reason',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ReviewReason?>(
        $CaptureFingerprintsTable.$converterreviewReasonn,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    textHash,
    refHash,
    keyHash,
    packageName,
    postedAtUs,
    amountPaise,
    direction,
    kind,
    accountHint,
    transactionId,
    reviewReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'capture_fingerprints';
  @override
  VerificationContext validateIntegrity(
    Insertable<CaptureFingerprintRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('text_hash')) {
      context.handle(
        _textHashMeta,
        textHash.isAcceptableOrUnknown(data['text_hash']!, _textHashMeta),
      );
    } else if (isInserting) {
      context.missing(_textHashMeta);
    }
    if (data.containsKey('ref_hash')) {
      context.handle(
        _refHashMeta,
        refHash.isAcceptableOrUnknown(data['ref_hash']!, _refHashMeta),
      );
    }
    if (data.containsKey('key_hash')) {
      context.handle(
        _keyHashMeta,
        keyHash.isAcceptableOrUnknown(data['key_hash']!, _keyHashMeta),
      );
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packageNameMeta);
    }
    if (data.containsKey('account_hint')) {
      context.handle(
        _accountHintMeta,
        accountHint.isAcceptableOrUnknown(
          data['account_hint']!,
          _accountHintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_accountHintMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CaptureFingerprintRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CaptureFingerprintRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      textHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_hash'],
      )!,
      refHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ref_hash'],
      ),
      keyHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_hash'],
      ),
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      )!,
      postedAtUs: $CaptureFingerprintsTable.$converterpostedAtUs.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}posted_at_us'],
        )!,
      ),
      amountPaise: $CaptureFingerprintsTable.$converteramountPaise.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}amount_paise'],
        )!,
      ),
      direction: $CaptureFingerprintsTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      kind: $CaptureFingerprintsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      accountHint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_hint'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      ),
      reviewReason: $CaptureFingerprintsTable.$converterreviewReasonn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}review_reason'],
        ),
      ),
    );
  }

  @override
  $CaptureFingerprintsTable createAlias(String alias) {
    return $CaptureFingerprintsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterpostedAtUs =
      const UtcMicrosConverter();
  static TypeConverter<Money, int> $converteramountPaise =
      const MoneyConverter();
  static JsonTypeConverter2<TxnDirection, String, String> $converterdirection =
      const EnumNameConverter<TxnDirection>(TxnDirection.values);
  static JsonTypeConverter2<CaptureKind, String, String> $converterkind =
      const EnumNameConverter<CaptureKind>(CaptureKind.values);
  static JsonTypeConverter2<ReviewReason, String, String>
  $converterreviewReason = const EnumNameConverter<ReviewReason>(
    ReviewReason.values,
  );
  static JsonTypeConverter2<ReviewReason?, String?, String?>
  $converterreviewReasonn = JsonTypeConverter2.asNullable(
    $converterreviewReason,
  );
}

class CaptureFingerprintRow extends DataClass
    implements Insertable<CaptureFingerprintRow> {
  /// Row id.
  final int id;

  /// SHA-256 of the normalised notification text.
  final String textHash;

  /// SHA-256 of the UPI / bank reference number.
  final String? refHash;

  /// SHA-256 of the Android notification key.
  final String? keyHash;

  /// Package that posted the notification.
  final String packageName;

  /// Posting instant, microseconds since epoch UTC.
  final DateTime postedAtUs;

  /// Amount read, paise.
  final Money amountPaise;

  /// [TxnDirection] by name.
  final TxnDirection direction;

  /// [CaptureKind] by name.
  final CaptureKind kind;

  /// Encoded account hint (`encodeHint`): institution, card flag, last
  /// digits.
  final String accountHint;

  /// Transaction created or merged into; no foreign key, so deleting a
  /// transaction never fails on its fingerprints.
  final String? transactionId;

  /// [ReviewReason] by name while the transaction waits for review.
  final ReviewReason? reviewReason;
  const CaptureFingerprintRow({
    required this.id,
    required this.textHash,
    this.refHash,
    this.keyHash,
    required this.packageName,
    required this.postedAtUs,
    required this.amountPaise,
    required this.direction,
    required this.kind,
    required this.accountHint,
    this.transactionId,
    this.reviewReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['text_hash'] = Variable<String>(textHash);
    if (!nullToAbsent || refHash != null) {
      map['ref_hash'] = Variable<String>(refHash);
    }
    if (!nullToAbsent || keyHash != null) {
      map['key_hash'] = Variable<String>(keyHash);
    }
    map['package_name'] = Variable<String>(packageName);
    {
      map['posted_at_us'] = Variable<int>(
        $CaptureFingerprintsTable.$converterpostedAtUs.toSql(postedAtUs),
      );
    }
    {
      map['amount_paise'] = Variable<int>(
        $CaptureFingerprintsTable.$converteramountPaise.toSql(amountPaise),
      );
    }
    {
      map['direction'] = Variable<String>(
        $CaptureFingerprintsTable.$converterdirection.toSql(direction),
      );
    }
    {
      map['kind'] = Variable<String>(
        $CaptureFingerprintsTable.$converterkind.toSql(kind),
      );
    }
    map['account_hint'] = Variable<String>(accountHint);
    if (!nullToAbsent || transactionId != null) {
      map['transaction_id'] = Variable<String>(transactionId);
    }
    if (!nullToAbsent || reviewReason != null) {
      map['review_reason'] = Variable<String>(
        $CaptureFingerprintsTable.$converterreviewReasonn.toSql(reviewReason),
      );
    }
    return map;
  }

  CaptureFingerprintsCompanion toCompanion(bool nullToAbsent) {
    return CaptureFingerprintsCompanion(
      id: Value(id),
      textHash: Value(textHash),
      refHash: refHash == null && nullToAbsent
          ? const Value.absent()
          : Value(refHash),
      keyHash: keyHash == null && nullToAbsent
          ? const Value.absent()
          : Value(keyHash),
      packageName: Value(packageName),
      postedAtUs: Value(postedAtUs),
      amountPaise: Value(amountPaise),
      direction: Value(direction),
      kind: Value(kind),
      accountHint: Value(accountHint),
      transactionId: transactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionId),
      reviewReason: reviewReason == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewReason),
    );
  }

  factory CaptureFingerprintRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CaptureFingerprintRow(
      id: serializer.fromJson<int>(json['id']),
      textHash: serializer.fromJson<String>(json['textHash']),
      refHash: serializer.fromJson<String?>(json['refHash']),
      keyHash: serializer.fromJson<String?>(json['keyHash']),
      packageName: serializer.fromJson<String>(json['packageName']),
      postedAtUs: serializer.fromJson<DateTime>(json['postedAtUs']),
      amountPaise: serializer.fromJson<Money>(json['amountPaise']),
      direction: $CaptureFingerprintsTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      kind: $CaptureFingerprintsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      accountHint: serializer.fromJson<String>(json['accountHint']),
      transactionId: serializer.fromJson<String?>(json['transactionId']),
      reviewReason: $CaptureFingerprintsTable.$converterreviewReasonn.fromJson(
        serializer.fromJson<String?>(json['reviewReason']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'textHash': serializer.toJson<String>(textHash),
      'refHash': serializer.toJson<String?>(refHash),
      'keyHash': serializer.toJson<String?>(keyHash),
      'packageName': serializer.toJson<String>(packageName),
      'postedAtUs': serializer.toJson<DateTime>(postedAtUs),
      'amountPaise': serializer.toJson<Money>(amountPaise),
      'direction': serializer.toJson<String>(
        $CaptureFingerprintsTable.$converterdirection.toJson(direction),
      ),
      'kind': serializer.toJson<String>(
        $CaptureFingerprintsTable.$converterkind.toJson(kind),
      ),
      'accountHint': serializer.toJson<String>(accountHint),
      'transactionId': serializer.toJson<String?>(transactionId),
      'reviewReason': serializer.toJson<String?>(
        $CaptureFingerprintsTable.$converterreviewReasonn.toJson(reviewReason),
      ),
    };
  }

  CaptureFingerprintRow copyWith({
    int? id,
    String? textHash,
    Value<String?> refHash = const Value.absent(),
    Value<String?> keyHash = const Value.absent(),
    String? packageName,
    DateTime? postedAtUs,
    Money? amountPaise,
    TxnDirection? direction,
    CaptureKind? kind,
    String? accountHint,
    Value<String?> transactionId = const Value.absent(),
    Value<ReviewReason?> reviewReason = const Value.absent(),
  }) => CaptureFingerprintRow(
    id: id ?? this.id,
    textHash: textHash ?? this.textHash,
    refHash: refHash.present ? refHash.value : this.refHash,
    keyHash: keyHash.present ? keyHash.value : this.keyHash,
    packageName: packageName ?? this.packageName,
    postedAtUs: postedAtUs ?? this.postedAtUs,
    amountPaise: amountPaise ?? this.amountPaise,
    direction: direction ?? this.direction,
    kind: kind ?? this.kind,
    accountHint: accountHint ?? this.accountHint,
    transactionId: transactionId.present
        ? transactionId.value
        : this.transactionId,
    reviewReason: reviewReason.present ? reviewReason.value : this.reviewReason,
  );
  CaptureFingerprintRow copyWithCompanion(CaptureFingerprintsCompanion data) {
    return CaptureFingerprintRow(
      id: data.id.present ? data.id.value : this.id,
      textHash: data.textHash.present ? data.textHash.value : this.textHash,
      refHash: data.refHash.present ? data.refHash.value : this.refHash,
      keyHash: data.keyHash.present ? data.keyHash.value : this.keyHash,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      postedAtUs: data.postedAtUs.present
          ? data.postedAtUs.value
          : this.postedAtUs,
      amountPaise: data.amountPaise.present
          ? data.amountPaise.value
          : this.amountPaise,
      direction: data.direction.present ? data.direction.value : this.direction,
      kind: data.kind.present ? data.kind.value : this.kind,
      accountHint: data.accountHint.present
          ? data.accountHint.value
          : this.accountHint,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      reviewReason: data.reviewReason.present
          ? data.reviewReason.value
          : this.reviewReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CaptureFingerprintRow(')
          ..write('id: $id, ')
          ..write('textHash: $textHash, ')
          ..write('refHash: $refHash, ')
          ..write('keyHash: $keyHash, ')
          ..write('packageName: $packageName, ')
          ..write('postedAtUs: $postedAtUs, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('kind: $kind, ')
          ..write('accountHint: $accountHint, ')
          ..write('transactionId: $transactionId, ')
          ..write('reviewReason: $reviewReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    textHash,
    refHash,
    keyHash,
    packageName,
    postedAtUs,
    amountPaise,
    direction,
    kind,
    accountHint,
    transactionId,
    reviewReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CaptureFingerprintRow &&
          other.id == this.id &&
          other.textHash == this.textHash &&
          other.refHash == this.refHash &&
          other.keyHash == this.keyHash &&
          other.packageName == this.packageName &&
          other.postedAtUs == this.postedAtUs &&
          other.amountPaise == this.amountPaise &&
          other.direction == this.direction &&
          other.kind == this.kind &&
          other.accountHint == this.accountHint &&
          other.transactionId == this.transactionId &&
          other.reviewReason == this.reviewReason);
}

class CaptureFingerprintsCompanion
    extends UpdateCompanion<CaptureFingerprintRow> {
  final Value<int> id;
  final Value<String> textHash;
  final Value<String?> refHash;
  final Value<String?> keyHash;
  final Value<String> packageName;
  final Value<DateTime> postedAtUs;
  final Value<Money> amountPaise;
  final Value<TxnDirection> direction;
  final Value<CaptureKind> kind;
  final Value<String> accountHint;
  final Value<String?> transactionId;
  final Value<ReviewReason?> reviewReason;
  const CaptureFingerprintsCompanion({
    this.id = const Value.absent(),
    this.textHash = const Value.absent(),
    this.refHash = const Value.absent(),
    this.keyHash = const Value.absent(),
    this.packageName = const Value.absent(),
    this.postedAtUs = const Value.absent(),
    this.amountPaise = const Value.absent(),
    this.direction = const Value.absent(),
    this.kind = const Value.absent(),
    this.accountHint = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.reviewReason = const Value.absent(),
  });
  CaptureFingerprintsCompanion.insert({
    this.id = const Value.absent(),
    required String textHash,
    this.refHash = const Value.absent(),
    this.keyHash = const Value.absent(),
    required String packageName,
    required DateTime postedAtUs,
    required Money amountPaise,
    required TxnDirection direction,
    required CaptureKind kind,
    required String accountHint,
    this.transactionId = const Value.absent(),
    this.reviewReason = const Value.absent(),
  }) : textHash = Value(textHash),
       packageName = Value(packageName),
       postedAtUs = Value(postedAtUs),
       amountPaise = Value(amountPaise),
       direction = Value(direction),
       kind = Value(kind),
       accountHint = Value(accountHint);
  static Insertable<CaptureFingerprintRow> custom({
    Expression<int>? id,
    Expression<String>? textHash,
    Expression<String>? refHash,
    Expression<String>? keyHash,
    Expression<String>? packageName,
    Expression<int>? postedAtUs,
    Expression<int>? amountPaise,
    Expression<String>? direction,
    Expression<String>? kind,
    Expression<String>? accountHint,
    Expression<String>? transactionId,
    Expression<String>? reviewReason,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (textHash != null) 'text_hash': textHash,
      if (refHash != null) 'ref_hash': refHash,
      if (keyHash != null) 'key_hash': keyHash,
      if (packageName != null) 'package_name': packageName,
      if (postedAtUs != null) 'posted_at_us': postedAtUs,
      if (amountPaise != null) 'amount_paise': amountPaise,
      if (direction != null) 'direction': direction,
      if (kind != null) 'kind': kind,
      if (accountHint != null) 'account_hint': accountHint,
      if (transactionId != null) 'transaction_id': transactionId,
      if (reviewReason != null) 'review_reason': reviewReason,
    });
  }

  CaptureFingerprintsCompanion copyWith({
    Value<int>? id,
    Value<String>? textHash,
    Value<String?>? refHash,
    Value<String?>? keyHash,
    Value<String>? packageName,
    Value<DateTime>? postedAtUs,
    Value<Money>? amountPaise,
    Value<TxnDirection>? direction,
    Value<CaptureKind>? kind,
    Value<String>? accountHint,
    Value<String?>? transactionId,
    Value<ReviewReason?>? reviewReason,
  }) {
    return CaptureFingerprintsCompanion(
      id: id ?? this.id,
      textHash: textHash ?? this.textHash,
      refHash: refHash ?? this.refHash,
      keyHash: keyHash ?? this.keyHash,
      packageName: packageName ?? this.packageName,
      postedAtUs: postedAtUs ?? this.postedAtUs,
      amountPaise: amountPaise ?? this.amountPaise,
      direction: direction ?? this.direction,
      kind: kind ?? this.kind,
      accountHint: accountHint ?? this.accountHint,
      transactionId: transactionId ?? this.transactionId,
      reviewReason: reviewReason ?? this.reviewReason,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (textHash.present) {
      map['text_hash'] = Variable<String>(textHash.value);
    }
    if (refHash.present) {
      map['ref_hash'] = Variable<String>(refHash.value);
    }
    if (keyHash.present) {
      map['key_hash'] = Variable<String>(keyHash.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (postedAtUs.present) {
      map['posted_at_us'] = Variable<int>(
        $CaptureFingerprintsTable.$converterpostedAtUs.toSql(postedAtUs.value),
      );
    }
    if (amountPaise.present) {
      map['amount_paise'] = Variable<int>(
        $CaptureFingerprintsTable.$converteramountPaise.toSql(
          amountPaise.value,
        ),
      );
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $CaptureFingerprintsTable.$converterdirection.toSql(direction.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $CaptureFingerprintsTable.$converterkind.toSql(kind.value),
      );
    }
    if (accountHint.present) {
      map['account_hint'] = Variable<String>(accountHint.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (reviewReason.present) {
      map['review_reason'] = Variable<String>(
        $CaptureFingerprintsTable.$converterreviewReasonn.toSql(
          reviewReason.value,
        ),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CaptureFingerprintsCompanion(')
          ..write('id: $id, ')
          ..write('textHash: $textHash, ')
          ..write('refHash: $refHash, ')
          ..write('keyHash: $keyHash, ')
          ..write('packageName: $packageName, ')
          ..write('postedAtUs: $postedAtUs, ')
          ..write('amountPaise: $amountPaise, ')
          ..write('direction: $direction, ')
          ..write('kind: $kind, ')
          ..write('accountHint: $accountHint, ')
          ..write('transactionId: $transactionId, ')
          ..write('reviewReason: $reviewReason')
          ..write(')'))
        .toString();
  }
}

abstract class _$KashoDatabase extends GeneratedDatabase {
  _$KashoDatabase(QueryExecutor e) : super(e);
  $KashoDatabaseManager get managers => $KashoDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $FixedCostsTable fixedCosts = $FixedCostsTable(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $DailySnapshotsTable dailySnapshots = $DailySnapshotsTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $MerchantRulesTable merchantRules = $MerchantRulesTable(this);
  late final $CycleClosesTable cycleCloses = $CycleClosesTable(this);
  late final $GoalCycleEntriesTable goalCycleEntries = $GoalCycleEntriesTable(
    this,
  );
  late final $CaptureFingerprintsTable captureFingerprints =
      $CaptureFingerprintsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    accounts,
    goals,
    fixedCosts,
    transactions,
    dailySnapshots,
    settings,
    categories,
    merchantRules,
    cycleCloses,
    goalCycleEntries,
    captureFingerprints,
  ];
}

typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String name,
  required AccountKind kind,
  required Money openingBalancePaise,
  required CalendarDate openedOn,
  Value<int?> billDay,
  Value<int?> dueDay,
  Value<bool> isArchived,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<AccountKind> kind,
  Value<Money> openingBalancePaise,
  Value<CalendarDate> openedOn,
  Value<int?> billDay,
  Value<int?> dueDay,
  Value<bool> isArchived,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$KashoDatabase, $AccountsTable, AccountRow> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FixedCostsTable, List<FixedCostRow>>
  _fixedCostsRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.fixedCosts,
    aliasName: 'accounts__id__fixed_costs__account_id',
  );

  $$FixedCostsTableProcessedTableManager get fixedCostsRefs {
    final manager = $$FixedCostsTableTableManager(
      $_db,
      $_db.fixedCosts,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_fixedCostsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'accounts__id__transactions__account_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$KashoDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AccountKind, AccountKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get openingBalancePaise =>
      $composableBuilder(
        column: $table.openingBalancePaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get openedOn => $composableBuilder(
    column: $table.openedOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get billDay => $composableBuilder(
    column: $table.billDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> fixedCostsRefs(
    Expression<bool> Function($$FixedCostsTableFilterComposer f) f,
  ) {
    final $$FixedCostsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fixedCosts,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FixedCostsTableFilterComposer(
            $db: $db,
            $table: $db.fixedCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$KashoDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openingBalancePaise => $composableBuilder(
    column: $table.openingBalancePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get openedOn => $composableBuilder(
    column: $table.openedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billDay => $composableBuilder(
    column: $table.billDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDay => $composableBuilder(
    column: $table.dueDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $AccountsTable> {
  $$AccountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get openingBalancePaise =>
      $composableBuilder(
        column: $table.openingBalancePaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<CalendarDate, String> get openedOn =>
      $composableBuilder(column: $table.openedOn, builder: (column) => column);

  GeneratedColumn<int> get billDay =>
      $composableBuilder(column: $table.billDay, builder: (column) => column);

  GeneratedColumn<int> get dueDay =>
      $composableBuilder(column: $table.dueDay, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
    column: $table.isArchived,
    builder: (column) => column,
  );

  Expression<T> fixedCostsRefs<T extends Object>(
    Expression<T> Function($$FixedCostsTableAnnotationComposer a) f,
  ) {
    final $$FixedCostsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.fixedCosts,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FixedCostsTableAnnotationComposer(
            $db: $db,
            $table: $db.fixedCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AccountsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $AccountsTable,
          AccountRow,
          $$AccountsTableFilterComposer,
          $$AccountsTableOrderingComposer,
          $$AccountsTableAnnotationComposer,
          $$AccountsTableCreateCompanionBuilder,
          $$AccountsTableUpdateCompanionBuilder,
          (AccountRow, $$AccountsTableReferences),
          AccountRow,
          PrefetchHooks Function({bool fixedCostsRefs, bool transactionsRefs})
        > {
  $$AccountsTableTableManager(_$KashoDatabase db, $AccountsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<AccountKind> kind = const Value.absent(),
                Value<Money> openingBalancePaise = const Value.absent(),
                Value<CalendarDate> openedOn = const Value.absent(),
                Value<int?> billDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion(
                id: id,
                name: name,
                kind: kind,
                openingBalancePaise: openingBalancePaise,
                openedOn: openedOn,
                billDay: billDay,
                dueDay: dueDay,
                isArchived: isArchived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required AccountKind kind,
                required Money openingBalancePaise,
                required CalendarDate openedOn,
                Value<int?> billDay = const Value.absent(),
                Value<int?> dueDay = const Value.absent(),
                Value<bool> isArchived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AccountsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                openingBalancePaise: openingBalancePaise,
                openedOn: openedOn,
                billDay: billDay,
                dueDay: dueDay,
                isArchived: isArchived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AccountsTable, AccountRow>(table),
                  $$AccountsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({fixedCostsRefs = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (fixedCostsRefs) db.fixedCosts,
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (fixedCostsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          FixedCostRow,
                          $FixedCostsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._fixedCostsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).fixedCostsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          AccountRow,
                          $AccountsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AccountsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AccountsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AccountsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $AccountsTable,
      AccountRow,
      $$AccountsTableFilterComposer,
      $$AccountsTableOrderingComposer,
      $$AccountsTableAnnotationComposer,
      $$AccountsTableCreateCompanionBuilder,
      $$AccountsTableUpdateCompanionBuilder,
      (AccountRow, $$AccountsTableReferences),
      AccountRow,
      PrefetchHooks Function({bool fixedCostsRefs, bool transactionsRefs})
    >;
typedef $$GoalsTableCreateCompanionBuilder = GoalsCompanion Function({
  required String id,
  required String name,
  required GoalKind kind,
  required int priority,
  required CalendarDate createdOn,
  Value<Money?> targetMinPaise,
  Value<Money?> targetMaxPaise,
  Value<Money?> recurringAmountPaise,
  Value<CalendarDate?> deadline,
  required SavingStyle savingStyle,
  Value<bool> isSurprise,
  required GoalStatus status,
  Value<String?> emoji,
  Value<String?> sharedGoalId,
  Value<int> rowid,
});
typedef $$GoalsTableUpdateCompanionBuilder = GoalsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<GoalKind> kind,
  Value<int> priority,
  Value<CalendarDate> createdOn,
  Value<Money?> targetMinPaise,
  Value<Money?> targetMaxPaise,
  Value<Money?> recurringAmountPaise,
  Value<CalendarDate?> deadline,
  Value<SavingStyle> savingStyle,
  Value<bool> isSurprise,
  Value<GoalStatus> status,
  Value<String?> emoji,
  Value<String?> sharedGoalId,
  Value<int> rowid,
});

final class $$GoalsTableReferences
    extends BaseReferences<_$KashoDatabase, $GoalsTable, GoalRow> {
  $$GoalsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'goals__id__transactions__goal_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.goalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CycleClosesTable, List<CycleCloseRow>>
  _cycleClosesRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.cycleCloses,
    aliasName: 'goals__id__cycle_closes__leftover_goal_id',
  );

  $$CycleClosesTableProcessedTableManager get cycleClosesRefs {
    final manager = $$CycleClosesTableTableManager(
      $_db,
      $_db.cycleCloses,
    ).filter((f) => f.leftoverGoalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_cycleClosesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GoalCycleEntriesTable, List<GoalCycleEntryRow>>
  _goalCycleEntriesRefsTable(_$KashoDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.goalCycleEntries,
        aliasName: 'goals__id__goal_cycle_entries__goal_id',
      );

  $$GoalCycleEntriesTableProcessedTableManager get goalCycleEntriesRefs {
    final manager = $$GoalCycleEntriesTableTableManager(
      $_db,
      $_db.goalCycleEntries,
    ).filter((f) => f.goalId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _goalCycleEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GoalsTableFilterComposer
    extends Composer<_$KashoDatabase, $GoalsTable> {
  $$GoalsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalKind, GoalKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get createdOn => $composableBuilder(
    column: $table.createdOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Money?, Money, int> get targetMinPaise =>
      $composableBuilder(
        column: $table.targetMinPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money?, Money, int> get targetMaxPaise =>
      $composableBuilder(
        column: $table.targetMaxPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money?, Money, int> get recurringAmountPaise =>
      $composableBuilder(
        column: $table.recurringAmountPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SavingStyle, SavingStyle, String>
  get savingStyle => $composableBuilder(
    column: $table.savingStyle,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get isSurprise => $composableBuilder(
    column: $table.isSurprise,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalStatus, GoalStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sharedGoalId => $composableBuilder(
    column: $table.sharedGoalId,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cycleClosesRefs(
    Expression<bool> Function($$CycleClosesTableFilterComposer f) f,
  ) {
    final $$CycleClosesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cycleCloses,
      getReferencedColumn: (t) => t.leftoverGoalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CycleClosesTableFilterComposer(
            $db: $db,
            $table: $db.cycleCloses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> goalCycleEntriesRefs(
    Expression<bool> Function($$GoalCycleEntriesTableFilterComposer f) f,
  ) {
    final $$GoalCycleEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.goalCycleEntries,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalCycleEntriesTableFilterComposer(
            $db: $db,
            $table: $db.goalCycleEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GoalsTableOrderingComposer
    extends Composer<_$KashoDatabase, $GoalsTable> {
  $$GoalsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdOn => $composableBuilder(
    column: $table.createdOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetMinPaise => $composableBuilder(
    column: $table.targetMinPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetMaxPaise => $composableBuilder(
    column: $table.targetMaxPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recurringAmountPaise => $composableBuilder(
    column: $table.recurringAmountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get savingStyle => $composableBuilder(
    column: $table.savingStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSurprise => $composableBuilder(
    column: $table.isSurprise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sharedGoalId => $composableBuilder(
    column: $table.sharedGoalId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GoalsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $GoalsTable> {
  $$GoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GoalKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get createdOn =>
      $composableBuilder(column: $table.createdOn, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money?, int> get targetMinPaise =>
      $composableBuilder(
        column: $table.targetMinPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money?, int> get targetMaxPaise =>
      $composableBuilder(
        column: $table.targetMaxPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money?, int> get recurringAmountPaise =>
      $composableBuilder(
        column: $table.recurringAmountPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SavingStyle, String> get savingStyle =>
      $composableBuilder(
        column: $table.savingStyle,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get isSurprise => $composableBuilder(
    column: $table.isSurprise,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<GoalStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get emoji =>
      $composableBuilder(column: $table.emoji, builder: (column) => column);

  GeneratedColumn<String> get sharedGoalId => $composableBuilder(
    column: $table.sharedGoalId,
    builder: (column) => column,
  );

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cycleClosesRefs<T extends Object>(
    Expression<T> Function($$CycleClosesTableAnnotationComposer a) f,
  ) {
    final $$CycleClosesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cycleCloses,
      getReferencedColumn: (t) => t.leftoverGoalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CycleClosesTableAnnotationComposer(
            $db: $db,
            $table: $db.cycleCloses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> goalCycleEntriesRefs<T extends Object>(
    Expression<T> Function($$GoalCycleEntriesTableAnnotationComposer a) f,
  ) {
    final $$GoalCycleEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.goalCycleEntries,
      getReferencedColumn: (t) => t.goalId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalCycleEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.goalCycleEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GoalsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $GoalsTable,
          GoalRow,
          $$GoalsTableFilterComposer,
          $$GoalsTableOrderingComposer,
          $$GoalsTableAnnotationComposer,
          $$GoalsTableCreateCompanionBuilder,
          $$GoalsTableUpdateCompanionBuilder,
          (GoalRow, $$GoalsTableReferences),
          GoalRow,
          PrefetchHooks Function({
            bool transactionsRefs,
            bool cycleClosesRefs,
            bool goalCycleEntriesRefs,
          })
        > {
  $$GoalsTableTableManager(_$KashoDatabase db, $GoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<GoalKind> kind = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<CalendarDate> createdOn = const Value.absent(),
                Value<Money?> targetMinPaise = const Value.absent(),
                Value<Money?> targetMaxPaise = const Value.absent(),
                Value<Money?> recurringAmountPaise = const Value.absent(),
                Value<CalendarDate?> deadline = const Value.absent(),
                Value<SavingStyle> savingStyle = const Value.absent(),
                Value<bool> isSurprise = const Value.absent(),
                Value<GoalStatus> status = const Value.absent(),
                Value<String?> emoji = const Value.absent(),
                Value<String?> sharedGoalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion(
                id: id,
                name: name,
                kind: kind,
                priority: priority,
                createdOn: createdOn,
                targetMinPaise: targetMinPaise,
                targetMaxPaise: targetMaxPaise,
                recurringAmountPaise: recurringAmountPaise,
                deadline: deadline,
                savingStyle: savingStyle,
                isSurprise: isSurprise,
                status: status,
                emoji: emoji,
                sharedGoalId: sharedGoalId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required GoalKind kind,
                required int priority,
                required CalendarDate createdOn,
                Value<Money?> targetMinPaise = const Value.absent(),
                Value<Money?> targetMaxPaise = const Value.absent(),
                Value<Money?> recurringAmountPaise = const Value.absent(),
                Value<CalendarDate?> deadline = const Value.absent(),
                required SavingStyle savingStyle,
                Value<bool> isSurprise = const Value.absent(),
                required GoalStatus status,
                Value<String?> emoji = const Value.absent(),
                Value<String?> sharedGoalId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                priority: priority,
                createdOn: createdOn,
                targetMinPaise: targetMinPaise,
                targetMaxPaise: targetMaxPaise,
                recurringAmountPaise: recurringAmountPaise,
                deadline: deadline,
                savingStyle: savingStyle,
                isSurprise: isSurprise,
                status: status,
                emoji: emoji,
                sharedGoalId: sharedGoalId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalsTable, GoalRow>(table),
                  $$GoalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                transactionsRefs = false,
                cycleClosesRefs = false,
                goalCycleEntriesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                    if (cycleClosesRefs) db.cycleCloses,
                    if (goalCycleEntriesRefs) db.goalCycleEntries,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          GoalRow,
                          $GoalsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GoalsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GoalsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'goal_id',
                          typedResults: items,
                        ),
                      if (cycleClosesRefs)
                        await $_getPrefetchedDataByColumns<
                          GoalRow,
                          $GoalsTable,
                          CycleCloseRow,
                          $CycleClosesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GoalsTableReferences
                              ._cycleClosesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GoalsTableReferences(
                                db,
                                table,
                                p0,
                              ).cycleClosesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'leftover_goal_id',
                          typedResults: items,
                        ),
                      if (goalCycleEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          GoalRow,
                          $GoalsTable,
                          GoalCycleEntryRow,
                          $GoalCycleEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GoalsTableReferences
                              ._goalCycleEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GoalsTableReferences(
                                db,
                                table,
                                p0,
                              ).goalCycleEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'goal_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $GoalsTable,
      GoalRow,
      $$GoalsTableFilterComposer,
      $$GoalsTableOrderingComposer,
      $$GoalsTableAnnotationComposer,
      $$GoalsTableCreateCompanionBuilder,
      $$GoalsTableUpdateCompanionBuilder,
      (GoalRow, $$GoalsTableReferences),
      GoalRow,
      PrefetchHooks Function({
        bool transactionsRefs,
        bool cycleClosesRefs,
        bool goalCycleEntriesRefs,
      })
    >;
typedef $$FixedCostsTableCreateCompanionBuilder = FixedCostsCompanion Function({
  required String id,
  required String name,
  required Money minPaise,
  required Money maxPaise,
  required int dueDayOfMonth,
  Value<String?> accountId,
  Value<bool> isActive,
  Value<CalendarDate?> activeFrom,
  Value<int> rowid,
});
typedef $$FixedCostsTableUpdateCompanionBuilder = FixedCostsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<Money> minPaise,
  Value<Money> maxPaise,
  Value<int> dueDayOfMonth,
  Value<String?> accountId,
  Value<bool> isActive,
  Value<CalendarDate?> activeFrom,
  Value<int> rowid,
});

final class $$FixedCostsTableReferences
    extends BaseReferences<_$KashoDatabase, $FixedCostsTable, FixedCostRow> {
  $$FixedCostsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$KashoDatabase db) =>
      db.accounts.createAlias('fixed_costs__account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<String>('account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$TransactionsTable, List<TransactionRow>>
  _transactionsRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.transactions,
    aliasName: 'fixed_costs__id__transactions__fixed_cost_id',
  );

  $$TransactionsTableProcessedTableManager get transactionsRefs {
    final manager = $$TransactionsTableTableManager(
      $_db,
      $_db.transactions,
    ).filter((f) => f.fixedCostId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_transactionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FixedCostsTableFilterComposer
    extends Composer<_$KashoDatabase, $FixedCostsTable> {
  $$FixedCostsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Money, Money, int> get minPaise =>
      $composableBuilder(
        column: $table.minPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get maxPaise =>
      $composableBuilder(
        column: $table.maxPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get activeFrom => $composableBuilder(
    column: $table.activeFrom,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> transactionsRefs(
    Expression<bool> Function($$TransactionsTableFilterComposer f) f,
  ) {
    final $$TransactionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.fixedCostId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableFilterComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FixedCostsTableOrderingComposer
    extends Composer<_$KashoDatabase, $FixedCostsTable> {
  $$FixedCostsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minPaise => $composableBuilder(
    column: $table.minPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxPaise => $composableBuilder(
    column: $table.maxPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeFrom => $composableBuilder(
    column: $table.activeFrom,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FixedCostsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $FixedCostsTable> {
  $$FixedCostsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get minPaise =>
      $composableBuilder(column: $table.minPaise, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get maxPaise =>
      $composableBuilder(column: $table.maxPaise, builder: (column) => column);

  GeneratedColumn<int> get dueDayOfMonth => $composableBuilder(
    column: $table.dueDayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get activeFrom =>
      $composableBuilder(
        column: $table.activeFrom,
        builder: (column) => column,
      );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> transactionsRefs<T extends Object>(
    Expression<T> Function($$TransactionsTableAnnotationComposer a) f,
  ) {
    final $$TransactionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.transactions,
      getReferencedColumn: (t) => t.fixedCostId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TransactionsTableAnnotationComposer(
            $db: $db,
            $table: $db.transactions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FixedCostsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $FixedCostsTable,
          FixedCostRow,
          $$FixedCostsTableFilterComposer,
          $$FixedCostsTableOrderingComposer,
          $$FixedCostsTableAnnotationComposer,
          $$FixedCostsTableCreateCompanionBuilder,
          $$FixedCostsTableUpdateCompanionBuilder,
          (FixedCostRow, $$FixedCostsTableReferences),
          FixedCostRow,
          PrefetchHooks Function({bool accountId, bool transactionsRefs})
        > {
  $$FixedCostsTableTableManager(_$KashoDatabase db, $FixedCostsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FixedCostsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FixedCostsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FixedCostsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<Money> minPaise = const Value.absent(),
                Value<Money> maxPaise = const Value.absent(),
                Value<int> dueDayOfMonth = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<CalendarDate?> activeFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FixedCostsCompanion(
                id: id,
                name: name,
                minPaise: minPaise,
                maxPaise: maxPaise,
                dueDayOfMonth: dueDayOfMonth,
                accountId: accountId,
                isActive: isActive,
                activeFrom: activeFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required Money minPaise,
                required Money maxPaise,
                required int dueDayOfMonth,
                Value<String?> accountId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<CalendarDate?> activeFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FixedCostsCompanion.insert(
                id: id,
                name: name,
                minPaise: minPaise,
                maxPaise: maxPaise,
                dueDayOfMonth: dueDayOfMonth,
                accountId: accountId,
                isActive: isActive,
                activeFrom: activeFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FixedCostsTable, FixedCostRow>(table),
                  $$FixedCostsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({accountId = false, transactionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (transactionsRefs) db.transactions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$FixedCostsTableReferences
                                ._accountIdTable(db),
                            referencedColumn: $$FixedCostsTableReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (transactionsRefs)
                        await $_getPrefetchedDataByColumns<
                          FixedCostRow,
                          $FixedCostsTable,
                          TransactionRow,
                          $TransactionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$FixedCostsTableReferences
                              ._transactionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FixedCostsTableReferences(
                                db,
                                table,
                                p0,
                              ).transactionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'fixed_cost_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FixedCostsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $FixedCostsTable,
      FixedCostRow,
      $$FixedCostsTableFilterComposer,
      $$FixedCostsTableOrderingComposer,
      $$FixedCostsTableAnnotationComposer,
      $$FixedCostsTableCreateCompanionBuilder,
      $$FixedCostsTableUpdateCompanionBuilder,
      (FixedCostRow, $$FixedCostsTableReferences),
      FixedCostRow,
      PrefetchHooks Function({bool accountId, bool transactionsRefs})
    >;
typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      required String accountId,
      required Money amountPaise,
      required TxnDirection direction,
      required TxnType type,
      required CalendarDate date,
      required DateTime timestampUs,
      required TxnSource source,
      required TxnStatus status,
      Value<String?> categoryId,
      Value<String?> merchant,
      Value<String?> note,
      Value<String?> goalId,
      Value<String?> fixedCostId,
      Value<String?> transferPairId,
      Value<String?> refundOfId,
      Value<String?> counterpartyName,
      Value<String?> rawTextHash,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<Money> amountPaise,
      Value<TxnDirection> direction,
      Value<TxnType> type,
      Value<CalendarDate> date,
      Value<DateTime> timestampUs,
      Value<TxnSource> source,
      Value<TxnStatus> status,
      Value<String?> categoryId,
      Value<String?> merchant,
      Value<String?> note,
      Value<String?> goalId,
      Value<String?> fixedCostId,
      Value<String?> transferPairId,
      Value<String?> refundOfId,
      Value<String?> counterpartyName,
      Value<String?> rawTextHash,
      Value<int> rowid,
    });

final class $$TransactionsTableReferences
    extends
        BaseReferences<_$KashoDatabase, $TransactionsTable, TransactionRow> {
  $$TransactionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$KashoDatabase db) =>
      db.accounts.createAlias('transactions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager(
      $_db,
      $_db.accounts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GoalsTable _goalIdTable(_$KashoDatabase db) =>
      db.goals.createAlias('transactions__goal_id__goals__id');

  $$GoalsTableProcessedTableManager? get goalId {
    final $_column = $_itemColumn<String>('goal_id');
    if ($_column == null) return null;
    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_goalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FixedCostsTable _fixedCostIdTable(_$KashoDatabase db) =>
      db.fixedCosts.createAlias('transactions__fixed_cost_id__fixed_costs__id');

  $$FixedCostsTableProcessedTableManager? get fixedCostId {
    final $_column = $_itemColumn<String>('fixed_cost_id');
    if ($_column == null) return null;
    final manager = $$FixedCostsTableTableManager(
      $_db,
      $_db.fixedCosts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_fixedCostIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TransactionsTableFilterComposer
    extends Composer<_$KashoDatabase, $TransactionsTable> {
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

  ColumnWithTypeConverterFilters<Money, Money, int> get amountPaise =>
      $composableBuilder(
        column: $table.amountPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TxnDirection, TxnDirection, String>
  get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<TxnType, TxnType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get timestampUs =>
      $composableBuilder(
        column: $table.timestampUs,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TxnSource, TxnSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TxnStatus, TxnStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferPairId => $composableBuilder(
    column: $table.transferPairId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refundOfId => $composableBuilder(
    column: $table.refundOfId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawTextHash => $composableBuilder(
    column: $table.rawTextHash,
    builder: (column) => ColumnFilters(column),
  );

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableFilterComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableFilterComposer get goalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FixedCostsTableFilterComposer get fixedCostId {
    final $$FixedCostsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fixedCostId,
      referencedTable: $db.fixedCosts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FixedCostsTableFilterComposer(
            $db: $db,
            $table: $db.fixedCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$KashoDatabase, $TransactionsTable> {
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

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timestampUs => $composableBuilder(
    column: $table.timestampUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get merchant => $composableBuilder(
    column: $table.merchant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferPairId => $composableBuilder(
    column: $table.transferPairId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refundOfId => $composableBuilder(
    column: $table.refundOfId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawTextHash => $composableBuilder(
    column: $table.rawTextHash,
    builder: (column) => ColumnOrderings(column),
  );

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableOrderingComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableOrderingComposer get goalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FixedCostsTableOrderingComposer get fixedCostId {
    final $$FixedCostsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fixedCostId,
      referencedTable: $db.fixedCosts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FixedCostsTableOrderingComposer(
            $db: $db,
            $table: $db.fixedCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get amountPaise =>
      $composableBuilder(
        column: $table.amountPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TxnDirection, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TxnType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get timestampUs =>
      $composableBuilder(
        column: $table.timestampUs,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TxnSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TxnStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get merchant =>
      $composableBuilder(column: $table.merchant, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get transferPairId => $composableBuilder(
    column: $table.transferPairId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get refundOfId => $composableBuilder(
    column: $table.refundOfId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get counterpartyName => $composableBuilder(
    column: $table.counterpartyName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawTextHash => $composableBuilder(
    column: $table.rawTextHash,
    builder: (column) => column,
  );

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.accounts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AccountsTableAnnotationComposer(
            $db: $db,
            $table: $db.accounts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableAnnotationComposer get goalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FixedCostsTableAnnotationComposer get fixedCostId {
    final $$FixedCostsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.fixedCostId,
      referencedTable: $db.fixedCosts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FixedCostsTableAnnotationComposer(
            $db: $db,
            $table: $db.fixedCosts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $TransactionsTable,
          TransactionRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TransactionRow, $$TransactionsTableReferences),
          TransactionRow,
          PrefetchHooks Function({
            bool accountId,
            bool goalId,
            bool fixedCostId,
          })
        > {
  $$TransactionsTableTableManager(_$KashoDatabase db, $TransactionsTable table)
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
                Value<String> accountId = const Value.absent(),
                Value<Money> amountPaise = const Value.absent(),
                Value<TxnDirection> direction = const Value.absent(),
                Value<TxnType> type = const Value.absent(),
                Value<CalendarDate> date = const Value.absent(),
                Value<DateTime> timestampUs = const Value.absent(),
                Value<TxnSource> source = const Value.absent(),
                Value<TxnStatus> status = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> goalId = const Value.absent(),
                Value<String?> fixedCostId = const Value.absent(),
                Value<String?> transferPairId = const Value.absent(),
                Value<String?> refundOfId = const Value.absent(),
                Value<String?> counterpartyName = const Value.absent(),
                Value<String?> rawTextHash = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                accountId: accountId,
                amountPaise: amountPaise,
                direction: direction,
                type: type,
                date: date,
                timestampUs: timestampUs,
                source: source,
                status: status,
                categoryId: categoryId,
                merchant: merchant,
                note: note,
                goalId: goalId,
                fixedCostId: fixedCostId,
                transferPairId: transferPairId,
                refundOfId: refundOfId,
                counterpartyName: counterpartyName,
                rawTextHash: rawTextHash,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required Money amountPaise,
                required TxnDirection direction,
                required TxnType type,
                required CalendarDate date,
                required DateTime timestampUs,
                required TxnSource source,
                required TxnStatus status,
                Value<String?> categoryId = const Value.absent(),
                Value<String?> merchant = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> goalId = const Value.absent(),
                Value<String?> fixedCostId = const Value.absent(),
                Value<String?> transferPairId = const Value.absent(),
                Value<String?> refundOfId = const Value.absent(),
                Value<String?> counterpartyName = const Value.absent(),
                Value<String?> rawTextHash = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                accountId: accountId,
                amountPaise: amountPaise,
                direction: direction,
                type: type,
                date: date,
                timestampUs: timestampUs,
                source: source,
                status: status,
                categoryId: categoryId,
                merchant: merchant,
                note: note,
                goalId: goalId,
                fixedCostId: fixedCostId,
                transferPairId: transferPairId,
                refundOfId: refundOfId,
                counterpartyName: counterpartyName,
                rawTextHash: rawTextHash,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TransactionRow>(table),
                  $$TransactionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({accountId = false, goalId = false, fixedCostId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$TransactionsTableReferences
                                ._accountIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (goalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.goalId,
                            referencedTable: $$TransactionsTableReferences
                                ._goalIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._goalIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (fixedCostId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.fixedCostId,
                            referencedTable: $$TransactionsTableReferences
                                ._fixedCostIdTable(db),
                            referencedColumn: $$TransactionsTableReferences
                                ._fixedCostIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $TransactionsTable,
      TransactionRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TransactionRow, $$TransactionsTableReferences),
      TransactionRow,
      PrefetchHooks Function({bool accountId, bool goalId, bool fixedCostId})
    >;
typedef $$DailySnapshotsTableCreateCompanionBuilder =
    DailySnapshotsCompanion Function({
      required CalendarDate date,
      required Money allowancePaise,
      Value<int> rowid,
    });
typedef $$DailySnapshotsTableUpdateCompanionBuilder =
    DailySnapshotsCompanion Function({
      Value<CalendarDate> date,
      Value<Money> allowancePaise,
      Value<int> rowid,
    });

class $$DailySnapshotsTableFilterComposer
    extends Composer<_$KashoDatabase, $DailySnapshotsTable> {
  $$DailySnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String> get date =>
      $composableBuilder(
        column: $table.date,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get allowancePaise =>
      $composableBuilder(
        column: $table.allowancePaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$DailySnapshotsTableOrderingComposer
    extends Composer<_$KashoDatabase, $DailySnapshotsTable> {
  $$DailySnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get allowancePaise => $composableBuilder(
    column: $table.allowancePaise,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DailySnapshotsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $DailySnapshotsTable> {
  $$DailySnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<CalendarDate, String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get allowancePaise =>
      $composableBuilder(
        column: $table.allowancePaise,
        builder: (column) => column,
      );
}

class $$DailySnapshotsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $DailySnapshotsTable,
          DailySnapshotRow,
          $$DailySnapshotsTableFilterComposer,
          $$DailySnapshotsTableOrderingComposer,
          $$DailySnapshotsTableAnnotationComposer,
          $$DailySnapshotsTableCreateCompanionBuilder,
          $$DailySnapshotsTableUpdateCompanionBuilder,
          (
            DailySnapshotRow,
            BaseReferences<
              _$KashoDatabase,
              $DailySnapshotsTable,
              DailySnapshotRow
            >,
          ),
          DailySnapshotRow,
          PrefetchHooks Function()
        > {
  $$DailySnapshotsTableTableManager(
    _$KashoDatabase db,
    $DailySnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailySnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailySnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailySnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<CalendarDate> date = const Value.absent(),
                Value<Money> allowancePaise = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailySnapshotsCompanion(
                date: date,
                allowancePaise: allowancePaise,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required CalendarDate date,
                required Money allowancePaise,
                Value<int> rowid = const Value.absent(),
              }) => DailySnapshotsCompanion.insert(
                date: date,
                allowancePaise: allowancePaise,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailySnapshotsTable, DailySnapshotRow>(table),
                  BaseReferences<
                    _$KashoDatabase,
                    $DailySnapshotsTable,
                    DailySnapshotRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DailySnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $DailySnapshotsTable,
      DailySnapshotRow,
      $$DailySnapshotsTableFilterComposer,
      $$DailySnapshotsTableOrderingComposer,
      $$DailySnapshotsTableAnnotationComposer,
      $$DailySnapshotsTableCreateCompanionBuilder,
      $$DailySnapshotsTableUpdateCompanionBuilder,
      (
        DailySnapshotRow,
        BaseReferences<_$KashoDatabase, $DailySnapshotsTable, DailySnapshotRow>,
      ),
      DailySnapshotRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$KashoDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$KashoDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$KashoDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$KashoDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$KashoDatabase, $SettingsTable, SettingRow>(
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

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$KashoDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String name,
  Value<String?> icon,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> icon,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$KashoDatabase, $CategoriesTable, CategoryRow> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MerchantRulesTable, List<MerchantRuleRow>>
  _merchantRulesRefsTable(_$KashoDatabase db) => MultiTypedResultKey.fromTable(
    db.merchantRules,
    aliasName: 'categories__id__merchant_rules__category_id',
  );

  $$MerchantRulesTableProcessedTableManager get merchantRulesRefs {
    final manager = $$MerchantRulesTableTableManager(
      $_db,
      $_db.merchantRules,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_merchantRulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$KashoDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> merchantRulesRefs(
    Expression<bool> Function($$MerchantRulesTableFilterComposer f) f,
  ) {
    final $$MerchantRulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableFilterComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$KashoDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$KashoDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  Expression<T> merchantRulesRefs<T extends Object>(
    Expression<T> Function($$MerchantRulesTableAnnotationComposer a) f,
  ) {
    final $$MerchantRulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.merchantRules,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MerchantRulesTableAnnotationComposer(
            $db: $db,
            $table: $db.merchantRules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (CategoryRow, $$CategoriesTableReferences),
          CategoryRow,
          PrefetchHooks Function({bool merchantRulesRefs})
        > {
  $$CategoriesTableTableManager(_$KashoDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({merchantRulesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (merchantRulesRefs) db.merchantRules,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (merchantRulesRefs)
                    await $_getPrefetchedDataByColumns<
                      CategoryRow,
                      $CategoriesTable,
                      MerchantRuleRow,
                      $MerchantRulesTable
                    >(
                      currentTable: table,
                      referencedTable: $$CategoriesTableReferences
                          ._merchantRulesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CategoriesTableReferences(
                            db,
                            table,
                            p0,
                          ).merchantRulesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'category_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (CategoryRow, $$CategoriesTableReferences),
      CategoryRow,
      PrefetchHooks Function({bool merchantRulesRefs})
    >;
typedef $$MerchantRulesTableCreateCompanionBuilder =
    MerchantRulesCompanion Function({
      Value<int> id,
      required String pattern,
      required String categoryId,
      Value<bool> learnedFromUser,
    });
typedef $$MerchantRulesTableUpdateCompanionBuilder =
    MerchantRulesCompanion Function({
      Value<int> id,
      Value<String> pattern,
      Value<String> categoryId,
      Value<bool> learnedFromUser,
    });

final class $$MerchantRulesTableReferences
    extends
        BaseReferences<_$KashoDatabase, $MerchantRulesTable, MerchantRuleRow> {
  $$MerchantRulesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$KashoDatabase db) =>
      db.categories.createAlias('merchant_rules__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MerchantRulesTableFilterComposer
    extends Composer<_$KashoDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableFilterComposer({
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

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get learnedFromUser => $composableBuilder(
    column: $table.learnedFromUser,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableOrderingComposer
    extends Composer<_$KashoDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableOrderingComposer({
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

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get learnedFromUser => $composableBuilder(
    column: $table.learnedFromUser,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableAnnotationComposer
    extends Composer<_$KashoDatabase, $MerchantRulesTable> {
  $$MerchantRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<bool> get learnedFromUser => $composableBuilder(
    column: $table.learnedFromUser,
    builder: (column) => column,
  );

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MerchantRulesTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $MerchantRulesTable,
          MerchantRuleRow,
          $$MerchantRulesTableFilterComposer,
          $$MerchantRulesTableOrderingComposer,
          $$MerchantRulesTableAnnotationComposer,
          $$MerchantRulesTableCreateCompanionBuilder,
          $$MerchantRulesTableUpdateCompanionBuilder,
          (MerchantRuleRow, $$MerchantRulesTableReferences),
          MerchantRuleRow,
          PrefetchHooks Function({bool categoryId})
        > {
  $$MerchantRulesTableTableManager(
    _$KashoDatabase db,
    $MerchantRulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MerchantRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MerchantRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MerchantRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<bool> learnedFromUser = const Value.absent(),
              }) => MerchantRulesCompanion(
                id: id,
                pattern: pattern,
                categoryId: categoryId,
                learnedFromUser: learnedFromUser,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String pattern,
                required String categoryId,
                Value<bool> learnedFromUser = const Value.absent(),
              }) => MerchantRulesCompanion.insert(
                id: id,
                pattern: pattern,
                categoryId: categoryId,
                learnedFromUser: learnedFromUser,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MerchantRulesTable, MerchantRuleRow>(table),
                  $$MerchantRulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$MerchantRulesTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$MerchantRulesTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MerchantRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $MerchantRulesTable,
      MerchantRuleRow,
      $$MerchantRulesTableFilterComposer,
      $$MerchantRulesTableOrderingComposer,
      $$MerchantRulesTableAnnotationComposer,
      $$MerchantRulesTableCreateCompanionBuilder,
      $$MerchantRulesTableUpdateCompanionBuilder,
      (MerchantRuleRow, $$MerchantRulesTableReferences),
      MerchantRuleRow,
      PrefetchHooks Function({bool categoryId})
    >;
typedef $$CycleClosesTableCreateCompanionBuilder =
    CycleClosesCompanion Function({
      required CalendarDate cycleStart,
      required CalendarDate cycleEnd,
      required CalendarDate closedOn,
      required Money leftoverPaise,
      Value<String?> leftoverGoalId,
      Value<Money?> leftoverToGoalPaise,
      Value<Money?> carriedOverPaise,
      Value<CalendarDate?> decidedOn,
      Value<int> rowid,
    });
typedef $$CycleClosesTableUpdateCompanionBuilder =
    CycleClosesCompanion Function({
      Value<CalendarDate> cycleStart,
      Value<CalendarDate> cycleEnd,
      Value<CalendarDate> closedOn,
      Value<Money> leftoverPaise,
      Value<String?> leftoverGoalId,
      Value<Money?> leftoverToGoalPaise,
      Value<Money?> carriedOverPaise,
      Value<CalendarDate?> decidedOn,
      Value<int> rowid,
    });

final class $$CycleClosesTableReferences
    extends BaseReferences<_$KashoDatabase, $CycleClosesTable, CycleCloseRow> {
  $$CycleClosesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GoalsTable _leftoverGoalIdTable(_$KashoDatabase db) =>
      db.goals.createAlias('cycle_closes__leftover_goal_id__goals__id');

  $$GoalsTableProcessedTableManager? get leftoverGoalId {
    final $_column = $_itemColumn<String>('leftover_goal_id');
    if ($_column == null) return null;
    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_leftoverGoalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$GoalCycleEntriesTable, List<GoalCycleEntryRow>>
  _goalCycleEntriesRefsTable(_$KashoDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.goalCycleEntries,
        aliasName: 'cycle_closes__cycle_start__goal_cycle_entries__cycle_start',
      );

  $$GoalCycleEntriesTableProcessedTableManager get goalCycleEntriesRefs {
    final manager =
        $$GoalCycleEntriesTableTableManager($_db, $_db.goalCycleEntries).filter(
          (f) => f.cycleStart.cycleStart.sqlEquals(
            $_itemColumn<String>('cycle_start')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _goalCycleEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CycleClosesTableFilterComposer
    extends Composer<_$KashoDatabase, $CycleClosesTable> {
  $$CycleClosesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get cycleStart => $composableBuilder(
    column: $table.cycleStart,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get cycleEnd => $composableBuilder(
    column: $table.cycleEnd,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CalendarDate, CalendarDate, String>
  get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<Money, Money, int> get leftoverPaise =>
      $composableBuilder(
        column: $table.leftoverPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money?, Money, int> get leftoverToGoalPaise =>
      $composableBuilder(
        column: $table.leftoverToGoalPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money?, Money, int> get carriedOverPaise =>
      $composableBuilder(
        column: $table.carriedOverPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<CalendarDate?, CalendarDate, String>
  get decidedOn => $composableBuilder(
    column: $table.decidedOn,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$GoalsTableFilterComposer get leftoverGoalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leftoverGoalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> goalCycleEntriesRefs(
    Expression<bool> Function($$GoalCycleEntriesTableFilterComposer f) f,
  ) {
    final $$GoalCycleEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleStart,
      referencedTable: $db.goalCycleEntries,
      getReferencedColumn: (t) => t.cycleStart,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalCycleEntriesTableFilterComposer(
            $db: $db,
            $table: $db.goalCycleEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CycleClosesTableOrderingComposer
    extends Composer<_$KashoDatabase, $CycleClosesTable> {
  $$CycleClosesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cycleStart => $composableBuilder(
    column: $table.cycleStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cycleEnd => $composableBuilder(
    column: $table.cycleEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closedOn => $composableBuilder(
    column: $table.closedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leftoverPaise => $composableBuilder(
    column: $table.leftoverPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get leftoverToGoalPaise => $composableBuilder(
    column: $table.leftoverToGoalPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get carriedOverPaise => $composableBuilder(
    column: $table.carriedOverPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decidedOn => $composableBuilder(
    column: $table.decidedOn,
    builder: (column) => ColumnOrderings(column),
  );

  $$GoalsTableOrderingComposer get leftoverGoalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leftoverGoalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CycleClosesTableAnnotationComposer
    extends Composer<_$KashoDatabase, $CycleClosesTable> {
  $$CycleClosesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<CalendarDate, String> get cycleStart =>
      $composableBuilder(
        column: $table.cycleStart,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<CalendarDate, String> get cycleEnd =>
      $composableBuilder(column: $table.cycleEnd, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CalendarDate, String> get closedOn =>
      $composableBuilder(column: $table.closedOn, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get leftoverPaise =>
      $composableBuilder(
        column: $table.leftoverPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money?, int> get leftoverToGoalPaise =>
      $composableBuilder(
        column: $table.leftoverToGoalPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money?, int> get carriedOverPaise =>
      $composableBuilder(
        column: $table.carriedOverPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<CalendarDate?, String> get decidedOn =>
      $composableBuilder(column: $table.decidedOn, builder: (column) => column);

  $$GoalsTableAnnotationComposer get leftoverGoalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.leftoverGoalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> goalCycleEntriesRefs<T extends Object>(
    Expression<T> Function($$GoalCycleEntriesTableAnnotationComposer a) f,
  ) {
    final $$GoalCycleEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleStart,
      referencedTable: $db.goalCycleEntries,
      getReferencedColumn: (t) => t.cycleStart,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalCycleEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.goalCycleEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CycleClosesTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $CycleClosesTable,
          CycleCloseRow,
          $$CycleClosesTableFilterComposer,
          $$CycleClosesTableOrderingComposer,
          $$CycleClosesTableAnnotationComposer,
          $$CycleClosesTableCreateCompanionBuilder,
          $$CycleClosesTableUpdateCompanionBuilder,
          (CycleCloseRow, $$CycleClosesTableReferences),
          CycleCloseRow,
          PrefetchHooks Function({
            bool leftoverGoalId,
            bool goalCycleEntriesRefs,
          })
        > {
  $$CycleClosesTableTableManager(_$KashoDatabase db, $CycleClosesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CycleClosesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CycleClosesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CycleClosesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<CalendarDate> cycleStart = const Value.absent(),
                Value<CalendarDate> cycleEnd = const Value.absent(),
                Value<CalendarDate> closedOn = const Value.absent(),
                Value<Money> leftoverPaise = const Value.absent(),
                Value<String?> leftoverGoalId = const Value.absent(),
                Value<Money?> leftoverToGoalPaise = const Value.absent(),
                Value<Money?> carriedOverPaise = const Value.absent(),
                Value<CalendarDate?> decidedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CycleClosesCompanion(
                cycleStart: cycleStart,
                cycleEnd: cycleEnd,
                closedOn: closedOn,
                leftoverPaise: leftoverPaise,
                leftoverGoalId: leftoverGoalId,
                leftoverToGoalPaise: leftoverToGoalPaise,
                carriedOverPaise: carriedOverPaise,
                decidedOn: decidedOn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required CalendarDate cycleStart,
                required CalendarDate cycleEnd,
                required CalendarDate closedOn,
                required Money leftoverPaise,
                Value<String?> leftoverGoalId = const Value.absent(),
                Value<Money?> leftoverToGoalPaise = const Value.absent(),
                Value<Money?> carriedOverPaise = const Value.absent(),
                Value<CalendarDate?> decidedOn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CycleClosesCompanion.insert(
                cycleStart: cycleStart,
                cycleEnd: cycleEnd,
                closedOn: closedOn,
                leftoverPaise: leftoverPaise,
                leftoverGoalId: leftoverGoalId,
                leftoverToGoalPaise: leftoverToGoalPaise,
                carriedOverPaise: carriedOverPaise,
                decidedOn: decidedOn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CycleClosesTable, CycleCloseRow>(table),
                  $$CycleClosesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({leftoverGoalId = false, goalCycleEntriesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (goalCycleEntriesRefs) db.goalCycleEntries,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (leftoverGoalId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.leftoverGoalId,
                            referencedTable: $$CycleClosesTableReferences
                                ._leftoverGoalIdTable(db),
                            referencedColumn: $$CycleClosesTableReferences
                                ._leftoverGoalIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (goalCycleEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          CycleCloseRow,
                          $CycleClosesTable,
                          GoalCycleEntryRow,
                          $GoalCycleEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CycleClosesTableReferences
                              ._goalCycleEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CycleClosesTableReferences(
                                db,
                                table,
                                p0,
                              ).goalCycleEntriesRefs,
                          currentColumn: 'cycle_start',
                          referencedColumn: 'cycle_start',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CycleClosesTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $CycleClosesTable,
      CycleCloseRow,
      $$CycleClosesTableFilterComposer,
      $$CycleClosesTableOrderingComposer,
      $$CycleClosesTableAnnotationComposer,
      $$CycleClosesTableCreateCompanionBuilder,
      $$CycleClosesTableUpdateCompanionBuilder,
      (CycleCloseRow, $$CycleClosesTableReferences),
      CycleCloseRow,
      PrefetchHooks Function({bool leftoverGoalId, bool goalCycleEntriesRefs})
    >;
typedef $$GoalCycleEntriesTableCreateCompanionBuilder =
    GoalCycleEntriesCompanion Function({
      required CalendarDate cycleStart,
      required String goalId,
      required Money savedBeforePaise,
      required Money creditedPaise,
      required Money spentPaise,
      required Money releasedPaise,
      Value<int> rowid,
    });
typedef $$GoalCycleEntriesTableUpdateCompanionBuilder =
    GoalCycleEntriesCompanion Function({
      Value<CalendarDate> cycleStart,
      Value<String> goalId,
      Value<Money> savedBeforePaise,
      Value<Money> creditedPaise,
      Value<Money> spentPaise,
      Value<Money> releasedPaise,
      Value<int> rowid,
    });

final class $$GoalCycleEntriesTableReferences
    extends
        BaseReferences<
          _$KashoDatabase,
          $GoalCycleEntriesTable,
          GoalCycleEntryRow
        > {
  $$GoalCycleEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CycleClosesTable _cycleStartTable(_$KashoDatabase db) =>
      db.cycleCloses.createAlias(
        'goal_cycle_entries__cycle_start__cycle_closes__cycle_start',
      );

  $$CycleClosesTableProcessedTableManager get cycleStart {
    final $_column = $_itemColumn<String>('cycle_start')!;

    final manager = $$CycleClosesTableTableManager(
      $_db,
      $_db.cycleCloses,
    ).filter((f) => f.cycleStart.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cycleStartTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GoalsTable _goalIdTable(_$KashoDatabase db) =>
      db.goals.createAlias('goal_cycle_entries__goal_id__goals__id');

  $$GoalsTableProcessedTableManager get goalId {
    final $_column = $_itemColumn<String>('goal_id')!;

    final manager = $$GoalsTableTableManager(
      $_db,
      $_db.goals,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_goalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GoalCycleEntriesTableFilterComposer
    extends Composer<_$KashoDatabase, $GoalCycleEntriesTable> {
  $$GoalCycleEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<Money, Money, int> get savedBeforePaise =>
      $composableBuilder(
        column: $table.savedBeforePaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get creditedPaise =>
      $composableBuilder(
        column: $table.creditedPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get spentPaise =>
      $composableBuilder(
        column: $table.spentPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get releasedPaise =>
      $composableBuilder(
        column: $table.releasedPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$CycleClosesTableFilterComposer get cycleStart {
    final $$CycleClosesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleStart,
      referencedTable: $db.cycleCloses,
      getReferencedColumn: (t) => t.cycleStart,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CycleClosesTableFilterComposer(
            $db: $db,
            $table: $db.cycleCloses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableFilterComposer get goalId {
    final $$GoalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableFilterComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalCycleEntriesTableOrderingComposer
    extends Composer<_$KashoDatabase, $GoalCycleEntriesTable> {
  $$GoalCycleEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get savedBeforePaise => $composableBuilder(
    column: $table.savedBeforePaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditedPaise => $composableBuilder(
    column: $table.creditedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get spentPaise => $composableBuilder(
    column: $table.spentPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get releasedPaise => $composableBuilder(
    column: $table.releasedPaise,
    builder: (column) => ColumnOrderings(column),
  );

  $$CycleClosesTableOrderingComposer get cycleStart {
    final $$CycleClosesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleStart,
      referencedTable: $db.cycleCloses,
      getReferencedColumn: (t) => t.cycleStart,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CycleClosesTableOrderingComposer(
            $db: $db,
            $table: $db.cycleCloses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableOrderingComposer get goalId {
    final $$GoalsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableOrderingComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalCycleEntriesTableAnnotationComposer
    extends Composer<_$KashoDatabase, $GoalCycleEntriesTable> {
  $$GoalCycleEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<Money, int> get savedBeforePaise =>
      $composableBuilder(
        column: $table.savedBeforePaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money, int> get creditedPaise =>
      $composableBuilder(
        column: $table.creditedPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money, int> get spentPaise =>
      $composableBuilder(
        column: $table.spentPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money, int> get releasedPaise =>
      $composableBuilder(
        column: $table.releasedPaise,
        builder: (column) => column,
      );

  $$CycleClosesTableAnnotationComposer get cycleStart {
    final $$CycleClosesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cycleStart,
      referencedTable: $db.cycleCloses,
      getReferencedColumn: (t) => t.cycleStart,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CycleClosesTableAnnotationComposer(
            $db: $db,
            $table: $db.cycleCloses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GoalsTableAnnotationComposer get goalId {
    final $$GoalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.goalId,
      referencedTable: $db.goals,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GoalsTableAnnotationComposer(
            $db: $db,
            $table: $db.goals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GoalCycleEntriesTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $GoalCycleEntriesTable,
          GoalCycleEntryRow,
          $$GoalCycleEntriesTableFilterComposer,
          $$GoalCycleEntriesTableOrderingComposer,
          $$GoalCycleEntriesTableAnnotationComposer,
          $$GoalCycleEntriesTableCreateCompanionBuilder,
          $$GoalCycleEntriesTableUpdateCompanionBuilder,
          (GoalCycleEntryRow, $$GoalCycleEntriesTableReferences),
          GoalCycleEntryRow,
          PrefetchHooks Function({bool cycleStart, bool goalId})
        > {
  $$GoalCycleEntriesTableTableManager(
    _$KashoDatabase db,
    $GoalCycleEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalCycleEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalCycleEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalCycleEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<CalendarDate> cycleStart = const Value.absent(),
                Value<String> goalId = const Value.absent(),
                Value<Money> savedBeforePaise = const Value.absent(),
                Value<Money> creditedPaise = const Value.absent(),
                Value<Money> spentPaise = const Value.absent(),
                Value<Money> releasedPaise = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalCycleEntriesCompanion(
                cycleStart: cycleStart,
                goalId: goalId,
                savedBeforePaise: savedBeforePaise,
                creditedPaise: creditedPaise,
                spentPaise: spentPaise,
                releasedPaise: releasedPaise,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required CalendarDate cycleStart,
                required String goalId,
                required Money savedBeforePaise,
                required Money creditedPaise,
                required Money spentPaise,
                required Money releasedPaise,
                Value<int> rowid = const Value.absent(),
              }) => GoalCycleEntriesCompanion.insert(
                cycleStart: cycleStart,
                goalId: goalId,
                savedBeforePaise: savedBeforePaise,
                creditedPaise: creditedPaise,
                spentPaise: spentPaise,
                releasedPaise: releasedPaise,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalCycleEntriesTable, GoalCycleEntryRow>(table),
                  $$GoalCycleEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cycleStart = false, goalId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cycleStart) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cycleStart,
                        referencedTable: $$GoalCycleEntriesTableReferences
                            ._cycleStartTable(db),
                        referencedColumn: $$GoalCycleEntriesTableReferences
                            ._cycleStartTable(db)
                            .cycleStart,
                      ) as T;
                    }
                    if (goalId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.goalId,
                        referencedTable: $$GoalCycleEntriesTableReferences
                            ._goalIdTable(db),
                        referencedColumn: $$GoalCycleEntriesTableReferences
                            ._goalIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GoalCycleEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $GoalCycleEntriesTable,
      GoalCycleEntryRow,
      $$GoalCycleEntriesTableFilterComposer,
      $$GoalCycleEntriesTableOrderingComposer,
      $$GoalCycleEntriesTableAnnotationComposer,
      $$GoalCycleEntriesTableCreateCompanionBuilder,
      $$GoalCycleEntriesTableUpdateCompanionBuilder,
      (GoalCycleEntryRow, $$GoalCycleEntriesTableReferences),
      GoalCycleEntryRow,
      PrefetchHooks Function({bool cycleStart, bool goalId})
    >;
typedef $$CaptureFingerprintsTableCreateCompanionBuilder =
    CaptureFingerprintsCompanion Function({
      Value<int> id,
      required String textHash,
      Value<String?> refHash,
      Value<String?> keyHash,
      required String packageName,
      required DateTime postedAtUs,
      required Money amountPaise,
      required TxnDirection direction,
      required CaptureKind kind,
      required String accountHint,
      Value<String?> transactionId,
      Value<ReviewReason?> reviewReason,
    });
typedef $$CaptureFingerprintsTableUpdateCompanionBuilder =
    CaptureFingerprintsCompanion Function({
      Value<int> id,
      Value<String> textHash,
      Value<String?> refHash,
      Value<String?> keyHash,
      Value<String> packageName,
      Value<DateTime> postedAtUs,
      Value<Money> amountPaise,
      Value<TxnDirection> direction,
      Value<CaptureKind> kind,
      Value<String> accountHint,
      Value<String?> transactionId,
      Value<ReviewReason?> reviewReason,
    });

class $$CaptureFingerprintsTableFilterComposer
    extends Composer<_$KashoDatabase, $CaptureFingerprintsTable> {
  $$CaptureFingerprintsTableFilterComposer({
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

  ColumnFilters<String> get textHash => $composableBuilder(
    column: $table.textHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get refHash => $composableBuilder(
    column: $table.refHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyHash => $composableBuilder(
    column: $table.keyHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get postedAtUs =>
      $composableBuilder(
        column: $table.postedAtUs,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<Money, Money, int> get amountPaise =>
      $composableBuilder(
        column: $table.amountPaise,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TxnDirection, TxnDirection, String>
  get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<CaptureKind, CaptureKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get accountHint => $composableBuilder(
    column: $table.accountHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ReviewReason?, ReviewReason, String>
  get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$CaptureFingerprintsTableOrderingComposer
    extends Composer<_$KashoDatabase, $CaptureFingerprintsTable> {
  $$CaptureFingerprintsTableOrderingComposer({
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

  ColumnOrderings<String> get textHash => $composableBuilder(
    column: $table.textHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get refHash => $composableBuilder(
    column: $table.refHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyHash => $composableBuilder(
    column: $table.keyHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get postedAtUs => $composableBuilder(
    column: $table.postedAtUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaise => $composableBuilder(
    column: $table.amountPaise,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountHint => $composableBuilder(
    column: $table.accountHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CaptureFingerprintsTableAnnotationComposer
    extends Composer<_$KashoDatabase, $CaptureFingerprintsTable> {
  $$CaptureFingerprintsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get textHash =>
      $composableBuilder(column: $table.textHash, builder: (column) => column);

  GeneratedColumn<String> get refHash =>
      $composableBuilder(column: $table.refHash, builder: (column) => column);

  GeneratedColumn<String> get keyHash =>
      $composableBuilder(column: $table.keyHash, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get postedAtUs =>
      $composableBuilder(
        column: $table.postedAtUs,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<Money, int> get amountPaise =>
      $composableBuilder(
        column: $table.amountPaise,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TxnDirection, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CaptureKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get accountHint => $composableBuilder(
    column: $table.accountHint,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transactionId => $composableBuilder(
    column: $table.transactionId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ReviewReason?, String> get reviewReason =>
      $composableBuilder(
        column: $table.reviewReason,
        builder: (column) => column,
      );
}

class $$CaptureFingerprintsTableTableManager
    extends
        RootTableManager<
          _$KashoDatabase,
          $CaptureFingerprintsTable,
          CaptureFingerprintRow,
          $$CaptureFingerprintsTableFilterComposer,
          $$CaptureFingerprintsTableOrderingComposer,
          $$CaptureFingerprintsTableAnnotationComposer,
          $$CaptureFingerprintsTableCreateCompanionBuilder,
          $$CaptureFingerprintsTableUpdateCompanionBuilder,
          (
            CaptureFingerprintRow,
            BaseReferences<
              _$KashoDatabase,
              $CaptureFingerprintsTable,
              CaptureFingerprintRow
            >,
          ),
          CaptureFingerprintRow,
          PrefetchHooks Function()
        > {
  $$CaptureFingerprintsTableTableManager(
    _$KashoDatabase db,
    $CaptureFingerprintsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CaptureFingerprintsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CaptureFingerprintsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CaptureFingerprintsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> textHash = const Value.absent(),
                Value<String?> refHash = const Value.absent(),
                Value<String?> keyHash = const Value.absent(),
                Value<String> packageName = const Value.absent(),
                Value<DateTime> postedAtUs = const Value.absent(),
                Value<Money> amountPaise = const Value.absent(),
                Value<TxnDirection> direction = const Value.absent(),
                Value<CaptureKind> kind = const Value.absent(),
                Value<String> accountHint = const Value.absent(),
                Value<String?> transactionId = const Value.absent(),
                Value<ReviewReason?> reviewReason = const Value.absent(),
              }) => CaptureFingerprintsCompanion(
                id: id,
                textHash: textHash,
                refHash: refHash,
                keyHash: keyHash,
                packageName: packageName,
                postedAtUs: postedAtUs,
                amountPaise: amountPaise,
                direction: direction,
                kind: kind,
                accountHint: accountHint,
                transactionId: transactionId,
                reviewReason: reviewReason,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String textHash,
                Value<String?> refHash = const Value.absent(),
                Value<String?> keyHash = const Value.absent(),
                required String packageName,
                required DateTime postedAtUs,
                required Money amountPaise,
                required TxnDirection direction,
                required CaptureKind kind,
                required String accountHint,
                Value<String?> transactionId = const Value.absent(),
                Value<ReviewReason?> reviewReason = const Value.absent(),
              }) => CaptureFingerprintsCompanion.insert(
                id: id,
                textHash: textHash,
                refHash: refHash,
                keyHash: keyHash,
                packageName: packageName,
                postedAtUs: postedAtUs,
                amountPaise: amountPaise,
                direction: direction,
                kind: kind,
                accountHint: accountHint,
                transactionId: transactionId,
                reviewReason: reviewReason,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CaptureFingerprintsTable, CaptureFingerprintRow>(
                    table,
                  ),
                  BaseReferences<
                    _$KashoDatabase,
                    $CaptureFingerprintsTable,
                    CaptureFingerprintRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CaptureFingerprintsTableProcessedTableManager =
    ProcessedTableManager<
      _$KashoDatabase,
      $CaptureFingerprintsTable,
      CaptureFingerprintRow,
      $$CaptureFingerprintsTableFilterComposer,
      $$CaptureFingerprintsTableOrderingComposer,
      $$CaptureFingerprintsTableAnnotationComposer,
      $$CaptureFingerprintsTableCreateCompanionBuilder,
      $$CaptureFingerprintsTableUpdateCompanionBuilder,
      (
        CaptureFingerprintRow,
        BaseReferences<
          _$KashoDatabase,
          $CaptureFingerprintsTable,
          CaptureFingerprintRow
        >,
      ),
      CaptureFingerprintRow,
      PrefetchHooks Function()
    >;

class $KashoDatabaseManager {
  final _$KashoDatabase _db;
  $KashoDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$GoalsTableTableManager get goals =>
      $$GoalsTableTableManager(_db, _db.goals);
  $$FixedCostsTableTableManager get fixedCosts =>
      $$FixedCostsTableTableManager(_db, _db.fixedCosts);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$DailySnapshotsTableTableManager get dailySnapshots =>
      $$DailySnapshotsTableTableManager(_db, _db.dailySnapshots);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$MerchantRulesTableTableManager get merchantRules =>
      $$MerchantRulesTableTableManager(_db, _db.merchantRules);
  $$CycleClosesTableTableManager get cycleCloses =>
      $$CycleClosesTableTableManager(_db, _db.cycleCloses);
  $$GoalCycleEntriesTableTableManager get goalCycleEntries =>
      $$GoalCycleEntriesTableTableManager(_db, _db.goalCycleEntries);
  $$CaptureFingerprintsTableTableManager get captureFingerprints =>
      $$CaptureFingerprintsTableTableManager(_db, _db.captureFingerprints);
}
