// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AccountsTable extends Accounts with TableInfo<$AccountsTable, Account> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountTypeMeta =
      const VerificationMeta('accountType');
  @override
  late final GeneratedColumn<String> accountType = GeneratedColumn<String>(
      'account_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('brokerage'));
  static const VerificationMeta _defaultCurrencyMeta =
      const VerificationMeta('defaultCurrency');
  @override
  late final GeneratedColumn<String> defaultCurrency = GeneratedColumn<String>(
      'default_currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _iconNameMeta =
      const VerificationMeta('iconName');
  @override
  late final GeneratedColumn<String> iconName = GeneratedColumn<String>(
      'icon_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('investment.png'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0xFF63A355));
  static const VerificationMeta _costBasisMethodMeta =
      const VerificationMeta('costBasisMethod');
  @override
  late final GeneratedColumn<String> costBasisMethod = GeneratedColumn<String>(
      'cost_basis_method', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('fifo'));
  static const VerificationMeta _dividendBehaviorMeta =
      const VerificationMeta('dividendBehavior');
  @override
  late final GeneratedColumn<String> dividendBehavior = GeneratedColumn<String>(
      'dividend_behavior', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending_queue'));
  static const VerificationMeta _defaultDripMeta =
      const VerificationMeta('defaultDrip');
  @override
  late final GeneratedColumn<bool> defaultDrip = GeneratedColumn<bool>(
      'default_drip', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("default_drip" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _defaultTaxRateMeta =
      const VerificationMeta('defaultTaxRate');
  @override
  late final GeneratedColumn<String> defaultTaxRate = GeneratedColumn<String>(
      'default_tax_rate', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _sortOrderMeta =
      const VerificationMeta('sortOrder');
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
      'sort_order', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        accountType,
        defaultCurrency,
        iconName,
        colorValue,
        costBasisMethod,
        dividendBehavior,
        defaultDrip,
        defaultTaxRate,
        notes,
        sortOrder,
        isArchived,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accounts';
  @override
  VerificationContext validateIntegrity(Insertable<Account> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('account_type')) {
      context.handle(
          _accountTypeMeta,
          accountType.isAcceptableOrUnknown(
              data['account_type']!, _accountTypeMeta));
    }
    if (data.containsKey('default_currency')) {
      context.handle(
          _defaultCurrencyMeta,
          defaultCurrency.isAcceptableOrUnknown(
              data['default_currency']!, _defaultCurrencyMeta));
    }
    if (data.containsKey('icon_name')) {
      context.handle(_iconNameMeta,
          iconName.isAcceptableOrUnknown(data['icon_name']!, _iconNameMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('cost_basis_method')) {
      context.handle(
          _costBasisMethodMeta,
          costBasisMethod.isAcceptableOrUnknown(
              data['cost_basis_method']!, _costBasisMethodMeta));
    }
    if (data.containsKey('dividend_behavior')) {
      context.handle(
          _dividendBehaviorMeta,
          dividendBehavior.isAcceptableOrUnknown(
              data['dividend_behavior']!, _dividendBehaviorMeta));
    }
    if (data.containsKey('default_drip')) {
      context.handle(
          _defaultDripMeta,
          defaultDrip.isAcceptableOrUnknown(
              data['default_drip']!, _defaultDripMeta));
    }
    if (data.containsKey('default_tax_rate')) {
      context.handle(
          _defaultTaxRateMeta,
          defaultTaxRate.isAcceptableOrUnknown(
              data['default_tax_rate']!, _defaultTaxRateMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('sort_order')) {
      context.handle(_sortOrderMeta,
          sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Account map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Account(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      accountType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_type'])!,
      defaultCurrency: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_currency'])!,
      iconName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_name'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      costBasisMethod: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}cost_basis_method'])!,
      dividendBehavior: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}dividend_behavior'])!,
      defaultDrip: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}default_drip'])!,
      defaultTaxRate: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_tax_rate'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      sortOrder: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sort_order'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $AccountsTable createAlias(String alias) {
    return $AccountsTable(attachedDatabase, alias);
  }
}

class Account extends DataClass implements Insertable<Account> {
  final String id;
  final String name;
  final String accountType;
  final String defaultCurrency;
  final String iconName;
  final int colorValue;
  final String costBasisMethod;
  final String dividendBehavior;
  final bool defaultDrip;
  final String defaultTaxRate;
  final String notes;
  final int sortOrder;
  final bool isArchived;
  final DateTime createdAt;
  const Account(
      {required this.id,
      required this.name,
      required this.accountType,
      required this.defaultCurrency,
      required this.iconName,
      required this.colorValue,
      required this.costBasisMethod,
      required this.dividendBehavior,
      required this.defaultDrip,
      required this.defaultTaxRate,
      required this.notes,
      required this.sortOrder,
      required this.isArchived,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['account_type'] = Variable<String>(accountType);
    map['default_currency'] = Variable<String>(defaultCurrency);
    map['icon_name'] = Variable<String>(iconName);
    map['color_value'] = Variable<int>(colorValue);
    map['cost_basis_method'] = Variable<String>(costBasisMethod);
    map['dividend_behavior'] = Variable<String>(dividendBehavior);
    map['default_drip'] = Variable<bool>(defaultDrip);
    map['default_tax_rate'] = Variable<String>(defaultTaxRate);
    map['notes'] = Variable<String>(notes);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_archived'] = Variable<bool>(isArchived);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AccountsCompanion toCompanion(bool nullToAbsent) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      accountType: Value(accountType),
      defaultCurrency: Value(defaultCurrency),
      iconName: Value(iconName),
      colorValue: Value(colorValue),
      costBasisMethod: Value(costBasisMethod),
      dividendBehavior: Value(dividendBehavior),
      defaultDrip: Value(defaultDrip),
      defaultTaxRate: Value(defaultTaxRate),
      notes: Value(notes),
      sortOrder: Value(sortOrder),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
    );
  }

  factory Account.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Account(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      accountType: serializer.fromJson<String>(json['accountType']),
      defaultCurrency: serializer.fromJson<String>(json['defaultCurrency']),
      iconName: serializer.fromJson<String>(json['iconName']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      costBasisMethod: serializer.fromJson<String>(json['costBasisMethod']),
      dividendBehavior: serializer.fromJson<String>(json['dividendBehavior']),
      defaultDrip: serializer.fromJson<bool>(json['defaultDrip']),
      defaultTaxRate: serializer.fromJson<String>(json['defaultTaxRate']),
      notes: serializer.fromJson<String>(json['notes']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'accountType': serializer.toJson<String>(accountType),
      'defaultCurrency': serializer.toJson<String>(defaultCurrency),
      'iconName': serializer.toJson<String>(iconName),
      'colorValue': serializer.toJson<int>(colorValue),
      'costBasisMethod': serializer.toJson<String>(costBasisMethod),
      'dividendBehavior': serializer.toJson<String>(dividendBehavior),
      'defaultDrip': serializer.toJson<bool>(defaultDrip),
      'defaultTaxRate': serializer.toJson<String>(defaultTaxRate),
      'notes': serializer.toJson<String>(notes),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isArchived': serializer.toJson<bool>(isArchived),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Account copyWith(
          {String? id,
          String? name,
          String? accountType,
          String? defaultCurrency,
          String? iconName,
          int? colorValue,
          String? costBasisMethod,
          String? dividendBehavior,
          bool? defaultDrip,
          String? defaultTaxRate,
          String? notes,
          int? sortOrder,
          bool? isArchived,
          DateTime? createdAt}) =>
      Account(
        id: id ?? this.id,
        name: name ?? this.name,
        accountType: accountType ?? this.accountType,
        defaultCurrency: defaultCurrency ?? this.defaultCurrency,
        iconName: iconName ?? this.iconName,
        colorValue: colorValue ?? this.colorValue,
        costBasisMethod: costBasisMethod ?? this.costBasisMethod,
        dividendBehavior: dividendBehavior ?? this.dividendBehavior,
        defaultDrip: defaultDrip ?? this.defaultDrip,
        defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
        notes: notes ?? this.notes,
        sortOrder: sortOrder ?? this.sortOrder,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
  Account copyWithCompanion(AccountsCompanion data) {
    return Account(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      accountType:
          data.accountType.present ? data.accountType.value : this.accountType,
      defaultCurrency: data.defaultCurrency.present
          ? data.defaultCurrency.value
          : this.defaultCurrency,
      iconName: data.iconName.present ? data.iconName.value : this.iconName,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      costBasisMethod: data.costBasisMethod.present
          ? data.costBasisMethod.value
          : this.costBasisMethod,
      dividendBehavior: data.dividendBehavior.present
          ? data.dividendBehavior.value
          : this.dividendBehavior,
      defaultDrip:
          data.defaultDrip.present ? data.defaultDrip.value : this.defaultDrip,
      defaultTaxRate: data.defaultTaxRate.present
          ? data.defaultTaxRate.value
          : this.defaultTaxRate,
      notes: data.notes.present ? data.notes.value : this.notes,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Account(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('accountType: $accountType, ')
          ..write('defaultCurrency: $defaultCurrency, ')
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('costBasisMethod: $costBasisMethod, ')
          ..write('dividendBehavior: $dividendBehavior, ')
          ..write('defaultDrip: $defaultDrip, ')
          ..write('defaultTaxRate: $defaultTaxRate, ')
          ..write('notes: $notes, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      accountType,
      defaultCurrency,
      iconName,
      colorValue,
      costBasisMethod,
      dividendBehavior,
      defaultDrip,
      defaultTaxRate,
      notes,
      sortOrder,
      isArchived,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == this.id &&
          other.name == this.name &&
          other.accountType == this.accountType &&
          other.defaultCurrency == this.defaultCurrency &&
          other.iconName == this.iconName &&
          other.colorValue == this.colorValue &&
          other.costBasisMethod == this.costBasisMethod &&
          other.dividendBehavior == this.dividendBehavior &&
          other.defaultDrip == this.defaultDrip &&
          other.defaultTaxRate == this.defaultTaxRate &&
          other.notes == this.notes &&
          other.sortOrder == this.sortOrder &&
          other.isArchived == this.isArchived &&
          other.createdAt == this.createdAt);
}

class AccountsCompanion extends UpdateCompanion<Account> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> accountType;
  final Value<String> defaultCurrency;
  final Value<String> iconName;
  final Value<int> colorValue;
  final Value<String> costBasisMethod;
  final Value<String> dividendBehavior;
  final Value<bool> defaultDrip;
  final Value<String> defaultTaxRate;
  final Value<String> notes;
  final Value<int> sortOrder;
  final Value<bool> isArchived;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const AccountsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.accountType = const Value.absent(),
    this.defaultCurrency = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.costBasisMethod = const Value.absent(),
    this.dividendBehavior = const Value.absent(),
    this.defaultDrip = const Value.absent(),
    this.defaultTaxRate = const Value.absent(),
    this.notes = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountsCompanion.insert({
    required String id,
    required String name,
    this.accountType = const Value.absent(),
    this.defaultCurrency = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.costBasisMethod = const Value.absent(),
    this.dividendBehavior = const Value.absent(),
    this.defaultDrip = const Value.absent(),
    this.defaultTaxRate = const Value.absent(),
    this.notes = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name);
  static Insertable<Account> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? accountType,
    Expression<String>? defaultCurrency,
    Expression<String>? iconName,
    Expression<int>? colorValue,
    Expression<String>? costBasisMethod,
    Expression<String>? dividendBehavior,
    Expression<bool>? defaultDrip,
    Expression<String>? defaultTaxRate,
    Expression<String>? notes,
    Expression<int>? sortOrder,
    Expression<bool>? isArchived,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (accountType != null) 'account_type': accountType,
      if (defaultCurrency != null) 'default_currency': defaultCurrency,
      if (iconName != null) 'icon_name': iconName,
      if (colorValue != null) 'color_value': colorValue,
      if (costBasisMethod != null) 'cost_basis_method': costBasisMethod,
      if (dividendBehavior != null) 'dividend_behavior': dividendBehavior,
      if (defaultDrip != null) 'default_drip': defaultDrip,
      if (defaultTaxRate != null) 'default_tax_rate': defaultTaxRate,
      if (notes != null) 'notes': notes,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isArchived != null) 'is_archived': isArchived,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? accountType,
      Value<String>? defaultCurrency,
      Value<String>? iconName,
      Value<int>? colorValue,
      Value<String>? costBasisMethod,
      Value<String>? dividendBehavior,
      Value<bool>? defaultDrip,
      Value<String>? defaultTaxRate,
      Value<String>? notes,
      Value<int>? sortOrder,
      Value<bool>? isArchived,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return AccountsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      accountType: accountType ?? this.accountType,
      defaultCurrency: defaultCurrency ?? this.defaultCurrency,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      costBasisMethod: costBasisMethod ?? this.costBasisMethod,
      dividendBehavior: dividendBehavior ?? this.dividendBehavior,
      defaultDrip: defaultDrip ?? this.defaultDrip,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      notes: notes ?? this.notes,
      sortOrder: sortOrder ?? this.sortOrder,
      isArchived: isArchived ?? this.isArchived,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (accountType.present) {
      map['account_type'] = Variable<String>(accountType.value);
    }
    if (defaultCurrency.present) {
      map['default_currency'] = Variable<String>(defaultCurrency.value);
    }
    if (iconName.present) {
      map['icon_name'] = Variable<String>(iconName.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (costBasisMethod.present) {
      map['cost_basis_method'] = Variable<String>(costBasisMethod.value);
    }
    if (dividendBehavior.present) {
      map['dividend_behavior'] = Variable<String>(dividendBehavior.value);
    }
    if (defaultDrip.present) {
      map['default_drip'] = Variable<bool>(defaultDrip.value);
    }
    if (defaultTaxRate.present) {
      map['default_tax_rate'] = Variable<String>(defaultTaxRate.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
          ..write('accountType: $accountType, ')
          ..write('defaultCurrency: $defaultCurrency, ')
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('costBasisMethod: $costBasisMethod, ')
          ..write('dividendBehavior: $dividendBehavior, ')
          ..write('defaultDrip: $defaultDrip, ')
          ..write('defaultTaxRate: $defaultTaxRate, ')
          ..write('notes: $notes, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isArchived: $isArchived, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _iconNameMeta =
      const VerificationMeta('iconName');
  @override
  late final GeneratedColumn<String> iconName = GeneratedColumn<String>(
      'icon_name', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('price-tag.png'));
  static const VerificationMeta _colorValueMeta =
      const VerificationMeta('colorValue');
  @override
  late final GeneratedColumn<int> colorValue = GeneratedColumn<int>(
      'color_value', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0xFF42A5F5));
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
      'scope', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('all'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, iconName, colorValue, scope, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(Insertable<Category> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon_name')) {
      context.handle(_iconNameMeta,
          iconName.isAcceptableOrUnknown(data['icon_name']!, _iconNameMeta));
    }
    if (data.containsKey('color_value')) {
      context.handle(
          _colorValueMeta,
          colorValue.isAcceptableOrUnknown(
              data['color_value']!, _colorValueMeta));
    }
    if (data.containsKey('scope')) {
      context.handle(
          _scopeMeta, scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      iconName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}icon_name'])!,
      colorValue: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}color_value'])!,
      scope: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}scope'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  final String id;
  final String name;
  final String iconName;
  final int colorValue;
  final String scope;
  final DateTime createdAt;
  const Category(
      {required this.id,
      required this.name,
      required this.iconName,
      required this.colorValue,
      required this.scope,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['icon_name'] = Variable<String>(iconName);
    map['color_value'] = Variable<int>(colorValue);
    map['scope'] = Variable<String>(scope);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      iconName: Value(iconName),
      colorValue: Value(colorValue),
      scope: Value(scope),
      createdAt: Value(createdAt),
    );
  }

  factory Category.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      iconName: serializer.fromJson<String>(json['iconName']),
      colorValue: serializer.fromJson<int>(json['colorValue']),
      scope: serializer.fromJson<String>(json['scope']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'iconName': serializer.toJson<String>(iconName),
      'colorValue': serializer.toJson<int>(colorValue),
      'scope': serializer.toJson<String>(scope),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Category copyWith(
          {String? id,
          String? name,
          String? iconName,
          int? colorValue,
          String? scope,
          DateTime? createdAt}) =>
      Category(
        id: id ?? this.id,
        name: name ?? this.name,
        iconName: iconName ?? this.iconName,
        colorValue: colorValue ?? this.colorValue,
        scope: scope ?? this.scope,
        createdAt: createdAt ?? this.createdAt,
      );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      iconName: data.iconName.present ? data.iconName.value : this.iconName,
      colorValue:
          data.colorValue.present ? data.colorValue.value : this.colorValue,
      scope: data.scope.present ? data.scope.value : this.scope,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('scope: $scope, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, iconName, colorValue, scope, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == this.id &&
          other.name == this.name &&
          other.iconName == this.iconName &&
          other.colorValue == this.colorValue &&
          other.scope == this.scope &&
          other.createdAt == this.createdAt);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> iconName;
  final Value<int> colorValue;
  final Value<String> scope;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.scope = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required String id,
    required String name,
    this.iconName = const Value.absent(),
    this.colorValue = const Value.absent(),
    this.scope = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name);
  static Insertable<Category> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? iconName,
    Expression<int>? colorValue,
    Expression<String>? scope,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (iconName != null) 'icon_name': iconName,
      if (colorValue != null) 'color_value': colorValue,
      if (scope != null) 'scope': scope,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? iconName,
      Value<int>? colorValue,
      Value<String>? scope,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      scope: scope ?? this.scope,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (iconName.present) {
      map['icon_name'] = Variable<String>(iconName.value);
    }
    if (colorValue.present) {
      map['color_value'] = Variable<int>(colorValue.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
          ..write('iconName: $iconName, ')
          ..write('colorValue: $colorValue, ')
          ..write('scope: $scope, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountCategoriesTable extends AccountCategories
    with TableInfo<$AccountCategoriesTable, AccountCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES accounts (id) ON DELETE CASCADE'));
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES categories (id) ON DELETE CASCADE'));
  @override
  List<GeneratedColumn> get $columns => [accountId, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account_categories';
  @override
  VerificationContext validateIntegrity(Insertable<AccountCategory> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, categoryId};
  @override
  AccountCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountCategory(
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
    );
  }

  @override
  $AccountCategoriesTable createAlias(String alias) {
    return $AccountCategoriesTable(attachedDatabase, alias);
  }
}

class AccountCategory extends DataClass implements Insertable<AccountCategory> {
  final String accountId;
  final String categoryId;
  const AccountCategory({required this.accountId, required this.categoryId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['category_id'] = Variable<String>(categoryId);
    return map;
  }

  AccountCategoriesCompanion toCompanion(bool nullToAbsent) {
    return AccountCategoriesCompanion(
      accountId: Value(accountId),
      categoryId: Value(categoryId),
    );
  }

  factory AccountCategory.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountCategory(
      accountId: serializer.fromJson<String>(json['accountId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'categoryId': serializer.toJson<String>(categoryId),
    };
  }

  AccountCategory copyWith({String? accountId, String? categoryId}) =>
      AccountCategory(
        accountId: accountId ?? this.accountId,
        categoryId: categoryId ?? this.categoryId,
      );
  AccountCategory copyWithCompanion(AccountCategoriesCompanion data) {
    return AccountCategory(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountCategory(')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountCategory &&
          other.accountId == this.accountId &&
          other.categoryId == this.categoryId);
}

class AccountCategoriesCompanion extends UpdateCompanion<AccountCategory> {
  final Value<String> accountId;
  final Value<String> categoryId;
  final Value<int> rowid;
  const AccountCategoriesCompanion({
    this.accountId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountCategoriesCompanion.insert({
    required String accountId,
    required String categoryId,
    this.rowid = const Value.absent(),
  })  : accountId = Value(accountId),
        categoryId = Value(categoryId);
  static Insertable<AccountCategory> custom({
    Expression<String>? accountId,
    Expression<String>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountCategoriesCompanion copyWith(
      {Value<String>? accountId,
      Value<String>? categoryId,
      Value<int>? rowid}) {
    return AccountCategoriesCompanion(
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountCategoriesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AssetsTable extends Assets with TableInfo<$AssetsTable, Asset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AssetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
      'symbol', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _assetClassMeta =
      const VerificationMeta('assetClass');
  @override
  late final GeneratedColumn<String> assetClass = GeneratedColumn<String>(
      'asset_class', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _subTypeMeta =
      const VerificationMeta('subType');
  @override
  late final GeneratedColumn<String> subType = GeneratedColumn<String>(
      'sub_type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('stock'));
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _exchangeMeta =
      const VerificationMeta('exchange');
  @override
  late final GeneratedColumn<String> exchange = GeneratedColumn<String>(
      'exchange', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _sectorMeta = const VerificationMeta('sector');
  @override
  late final GeneratedColumn<String> sector = GeneratedColumn<String>(
      'sector', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _sectorWeightsJsonMeta =
      const VerificationMeta('sectorWeightsJson');
  @override
  late final GeneratedColumn<String> sectorWeightsJson =
      GeneratedColumn<String>('sector_weights_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _manualSectorOverrideMeta =
      const VerificationMeta('manualSectorOverride');
  @override
  late final GeneratedColumn<bool> manualSectorOverride = GeneratedColumn<bool>(
      'manual_sector_override', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("manual_sector_override" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _metalCodeMeta =
      const VerificationMeta('metalCode');
  @override
  late final GeneratedColumn<String> metalCode = GeneratedColumn<String>(
      'metal_code', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _defaultPurityMeta =
      const VerificationMeta('defaultPurity');
  @override
  late final GeneratedColumn<String> defaultPurity = GeneratedColumn<String>(
      'default_purity', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0.9999'));
  static const VerificationMeta _defaultWeightUnitMeta =
      const VerificationMeta('defaultWeightUnit');
  @override
  late final GeneratedColumn<String> defaultWeightUnit =
      GeneratedColumn<String>('default_weight_unit', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('troy_oz'));
  static const VerificationMeta _coingeckoIdMeta =
      const VerificationMeta('coingeckoId');
  @override
  late final GeneratedColumn<String> coingeckoId = GeneratedColumn<String>(
      'coingecko_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _krakenSymbolMeta =
      const VerificationMeta('krakenSymbol');
  @override
  late final GeneratedColumn<String> krakenSymbol = GeneratedColumn<String>(
      'kraken_symbol', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _defaultTaxRateMeta =
      const VerificationMeta('defaultTaxRate');
  @override
  late final GeneratedColumn<String> defaultTaxRate = GeneratedColumn<String>(
      'default_tax_rate', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        symbol,
        name,
        assetClass,
        subType,
        currency,
        exchange,
        sector,
        sectorWeightsJson,
        manualSectorOverride,
        metalCode,
        defaultPurity,
        defaultWeightUnit,
        coingeckoId,
        krakenSymbol,
        defaultTaxRate,
        notes,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assets';
  @override
  VerificationContext validateIntegrity(Insertable<Asset> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('symbol')) {
      context.handle(_symbolMeta,
          symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta));
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('asset_class')) {
      context.handle(
          _assetClassMeta,
          assetClass.isAcceptableOrUnknown(
              data['asset_class']!, _assetClassMeta));
    } else if (isInserting) {
      context.missing(_assetClassMeta);
    }
    if (data.containsKey('sub_type')) {
      context.handle(_subTypeMeta,
          subType.isAcceptableOrUnknown(data['sub_type']!, _subTypeMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('exchange')) {
      context.handle(_exchangeMeta,
          exchange.isAcceptableOrUnknown(data['exchange']!, _exchangeMeta));
    }
    if (data.containsKey('sector')) {
      context.handle(_sectorMeta,
          sector.isAcceptableOrUnknown(data['sector']!, _sectorMeta));
    }
    if (data.containsKey('sector_weights_json')) {
      context.handle(
          _sectorWeightsJsonMeta,
          sectorWeightsJson.isAcceptableOrUnknown(
              data['sector_weights_json']!, _sectorWeightsJsonMeta));
    }
    if (data.containsKey('manual_sector_override')) {
      context.handle(
          _manualSectorOverrideMeta,
          manualSectorOverride.isAcceptableOrUnknown(
              data['manual_sector_override']!, _manualSectorOverrideMeta));
    }
    if (data.containsKey('metal_code')) {
      context.handle(_metalCodeMeta,
          metalCode.isAcceptableOrUnknown(data['metal_code']!, _metalCodeMeta));
    }
    if (data.containsKey('default_purity')) {
      context.handle(
          _defaultPurityMeta,
          defaultPurity.isAcceptableOrUnknown(
              data['default_purity']!, _defaultPurityMeta));
    }
    if (data.containsKey('default_weight_unit')) {
      context.handle(
          _defaultWeightUnitMeta,
          defaultWeightUnit.isAcceptableOrUnknown(
              data['default_weight_unit']!, _defaultWeightUnitMeta));
    }
    if (data.containsKey('coingecko_id')) {
      context.handle(
          _coingeckoIdMeta,
          coingeckoId.isAcceptableOrUnknown(
              data['coingecko_id']!, _coingeckoIdMeta));
    }
    if (data.containsKey('kraken_symbol')) {
      context.handle(
          _krakenSymbolMeta,
          krakenSymbol.isAcceptableOrUnknown(
              data['kraken_symbol']!, _krakenSymbolMeta));
    }
    if (data.containsKey('default_tax_rate')) {
      context.handle(
          _defaultTaxRateMeta,
          defaultTaxRate.isAcceptableOrUnknown(
              data['default_tax_rate']!, _defaultTaxRateMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Asset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Asset(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      symbol: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}symbol'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      assetClass: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_class'])!,
      subType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sub_type'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      exchange: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}exchange'])!,
      sector: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}sector'])!,
      sectorWeightsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}sector_weights_json']),
      manualSectorOverride: attachedDatabase.typeMapping.read(
          DriftSqlType.bool, data['${effectivePrefix}manual_sector_override'])!,
      metalCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}metal_code']),
      defaultPurity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}default_purity'])!,
      defaultWeightUnit: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_weight_unit'])!,
      coingeckoId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}coingecko_id']),
      krakenSymbol: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kraken_symbol']),
      defaultTaxRate: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}default_tax_rate']),
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $AssetsTable createAlias(String alias) {
    return $AssetsTable(attachedDatabase, alias);
  }
}

class Asset extends DataClass implements Insertable<Asset> {
  final String id;
  final String symbol;
  final String name;
  final String assetClass;
  final String subType;
  final String currency;
  final String exchange;
  final String sector;
  final String? sectorWeightsJson;
  final bool manualSectorOverride;
  final String? metalCode;
  final String defaultPurity;
  final String defaultWeightUnit;
  final String? coingeckoId;
  final String? krakenSymbol;
  final String? defaultTaxRate;
  final String notes;
  final DateTime createdAt;
  const Asset(
      {required this.id,
      required this.symbol,
      required this.name,
      required this.assetClass,
      required this.subType,
      required this.currency,
      required this.exchange,
      required this.sector,
      this.sectorWeightsJson,
      required this.manualSectorOverride,
      this.metalCode,
      required this.defaultPurity,
      required this.defaultWeightUnit,
      this.coingeckoId,
      this.krakenSymbol,
      this.defaultTaxRate,
      required this.notes,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['symbol'] = Variable<String>(symbol);
    map['name'] = Variable<String>(name);
    map['asset_class'] = Variable<String>(assetClass);
    map['sub_type'] = Variable<String>(subType);
    map['currency'] = Variable<String>(currency);
    map['exchange'] = Variable<String>(exchange);
    map['sector'] = Variable<String>(sector);
    if (!nullToAbsent || sectorWeightsJson != null) {
      map['sector_weights_json'] = Variable<String>(sectorWeightsJson);
    }
    map['manual_sector_override'] = Variable<bool>(manualSectorOverride);
    if (!nullToAbsent || metalCode != null) {
      map['metal_code'] = Variable<String>(metalCode);
    }
    map['default_purity'] = Variable<String>(defaultPurity);
    map['default_weight_unit'] = Variable<String>(defaultWeightUnit);
    if (!nullToAbsent || coingeckoId != null) {
      map['coingecko_id'] = Variable<String>(coingeckoId);
    }
    if (!nullToAbsent || krakenSymbol != null) {
      map['kraken_symbol'] = Variable<String>(krakenSymbol);
    }
    if (!nullToAbsent || defaultTaxRate != null) {
      map['default_tax_rate'] = Variable<String>(defaultTaxRate);
    }
    map['notes'] = Variable<String>(notes);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AssetsCompanion toCompanion(bool nullToAbsent) {
    return AssetsCompanion(
      id: Value(id),
      symbol: Value(symbol),
      name: Value(name),
      assetClass: Value(assetClass),
      subType: Value(subType),
      currency: Value(currency),
      exchange: Value(exchange),
      sector: Value(sector),
      sectorWeightsJson: sectorWeightsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(sectorWeightsJson),
      manualSectorOverride: Value(manualSectorOverride),
      metalCode: metalCode == null && nullToAbsent
          ? const Value.absent()
          : Value(metalCode),
      defaultPurity: Value(defaultPurity),
      defaultWeightUnit: Value(defaultWeightUnit),
      coingeckoId: coingeckoId == null && nullToAbsent
          ? const Value.absent()
          : Value(coingeckoId),
      krakenSymbol: krakenSymbol == null && nullToAbsent
          ? const Value.absent()
          : Value(krakenSymbol),
      defaultTaxRate: defaultTaxRate == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultTaxRate),
      notes: Value(notes),
      createdAt: Value(createdAt),
    );
  }

  factory Asset.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Asset(
      id: serializer.fromJson<String>(json['id']),
      symbol: serializer.fromJson<String>(json['symbol']),
      name: serializer.fromJson<String>(json['name']),
      assetClass: serializer.fromJson<String>(json['assetClass']),
      subType: serializer.fromJson<String>(json['subType']),
      currency: serializer.fromJson<String>(json['currency']),
      exchange: serializer.fromJson<String>(json['exchange']),
      sector: serializer.fromJson<String>(json['sector']),
      sectorWeightsJson:
          serializer.fromJson<String?>(json['sectorWeightsJson']),
      manualSectorOverride:
          serializer.fromJson<bool>(json['manualSectorOverride']),
      metalCode: serializer.fromJson<String?>(json['metalCode']),
      defaultPurity: serializer.fromJson<String>(json['defaultPurity']),
      defaultWeightUnit: serializer.fromJson<String>(json['defaultWeightUnit']),
      coingeckoId: serializer.fromJson<String?>(json['coingeckoId']),
      krakenSymbol: serializer.fromJson<String?>(json['krakenSymbol']),
      defaultTaxRate: serializer.fromJson<String?>(json['defaultTaxRate']),
      notes: serializer.fromJson<String>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'symbol': serializer.toJson<String>(symbol),
      'name': serializer.toJson<String>(name),
      'assetClass': serializer.toJson<String>(assetClass),
      'subType': serializer.toJson<String>(subType),
      'currency': serializer.toJson<String>(currency),
      'exchange': serializer.toJson<String>(exchange),
      'sector': serializer.toJson<String>(sector),
      'sectorWeightsJson': serializer.toJson<String?>(sectorWeightsJson),
      'manualSectorOverride': serializer.toJson<bool>(manualSectorOverride),
      'metalCode': serializer.toJson<String?>(metalCode),
      'defaultPurity': serializer.toJson<String>(defaultPurity),
      'defaultWeightUnit': serializer.toJson<String>(defaultWeightUnit),
      'coingeckoId': serializer.toJson<String?>(coingeckoId),
      'krakenSymbol': serializer.toJson<String?>(krakenSymbol),
      'defaultTaxRate': serializer.toJson<String?>(defaultTaxRate),
      'notes': serializer.toJson<String>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Asset copyWith(
          {String? id,
          String? symbol,
          String? name,
          String? assetClass,
          String? subType,
          String? currency,
          String? exchange,
          String? sector,
          Value<String?> sectorWeightsJson = const Value.absent(),
          bool? manualSectorOverride,
          Value<String?> metalCode = const Value.absent(),
          String? defaultPurity,
          String? defaultWeightUnit,
          Value<String?> coingeckoId = const Value.absent(),
          Value<String?> krakenSymbol = const Value.absent(),
          Value<String?> defaultTaxRate = const Value.absent(),
          String? notes,
          DateTime? createdAt}) =>
      Asset(
        id: id ?? this.id,
        symbol: symbol ?? this.symbol,
        name: name ?? this.name,
        assetClass: assetClass ?? this.assetClass,
        subType: subType ?? this.subType,
        currency: currency ?? this.currency,
        exchange: exchange ?? this.exchange,
        sector: sector ?? this.sector,
        sectorWeightsJson: sectorWeightsJson.present
            ? sectorWeightsJson.value
            : this.sectorWeightsJson,
        manualSectorOverride: manualSectorOverride ?? this.manualSectorOverride,
        metalCode: metalCode.present ? metalCode.value : this.metalCode,
        defaultPurity: defaultPurity ?? this.defaultPurity,
        defaultWeightUnit: defaultWeightUnit ?? this.defaultWeightUnit,
        coingeckoId: coingeckoId.present ? coingeckoId.value : this.coingeckoId,
        krakenSymbol:
            krakenSymbol.present ? krakenSymbol.value : this.krakenSymbol,
        defaultTaxRate:
            defaultTaxRate.present ? defaultTaxRate.value : this.defaultTaxRate,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );
  Asset copyWithCompanion(AssetsCompanion data) {
    return Asset(
      id: data.id.present ? data.id.value : this.id,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      name: data.name.present ? data.name.value : this.name,
      assetClass:
          data.assetClass.present ? data.assetClass.value : this.assetClass,
      subType: data.subType.present ? data.subType.value : this.subType,
      currency: data.currency.present ? data.currency.value : this.currency,
      exchange: data.exchange.present ? data.exchange.value : this.exchange,
      sector: data.sector.present ? data.sector.value : this.sector,
      sectorWeightsJson: data.sectorWeightsJson.present
          ? data.sectorWeightsJson.value
          : this.sectorWeightsJson,
      manualSectorOverride: data.manualSectorOverride.present
          ? data.manualSectorOverride.value
          : this.manualSectorOverride,
      metalCode: data.metalCode.present ? data.metalCode.value : this.metalCode,
      defaultPurity: data.defaultPurity.present
          ? data.defaultPurity.value
          : this.defaultPurity,
      defaultWeightUnit: data.defaultWeightUnit.present
          ? data.defaultWeightUnit.value
          : this.defaultWeightUnit,
      coingeckoId:
          data.coingeckoId.present ? data.coingeckoId.value : this.coingeckoId,
      krakenSymbol: data.krakenSymbol.present
          ? data.krakenSymbol.value
          : this.krakenSymbol,
      defaultTaxRate: data.defaultTaxRate.present
          ? data.defaultTaxRate.value
          : this.defaultTaxRate,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Asset(')
          ..write('id: $id, ')
          ..write('symbol: $symbol, ')
          ..write('name: $name, ')
          ..write('assetClass: $assetClass, ')
          ..write('subType: $subType, ')
          ..write('currency: $currency, ')
          ..write('exchange: $exchange, ')
          ..write('sector: $sector, ')
          ..write('sectorWeightsJson: $sectorWeightsJson, ')
          ..write('manualSectorOverride: $manualSectorOverride, ')
          ..write('metalCode: $metalCode, ')
          ..write('defaultPurity: $defaultPurity, ')
          ..write('defaultWeightUnit: $defaultWeightUnit, ')
          ..write('coingeckoId: $coingeckoId, ')
          ..write('krakenSymbol: $krakenSymbol, ')
          ..write('defaultTaxRate: $defaultTaxRate, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      symbol,
      name,
      assetClass,
      subType,
      currency,
      exchange,
      sector,
      sectorWeightsJson,
      manualSectorOverride,
      metalCode,
      defaultPurity,
      defaultWeightUnit,
      coingeckoId,
      krakenSymbol,
      defaultTaxRate,
      notes,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Asset &&
          other.id == this.id &&
          other.symbol == this.symbol &&
          other.name == this.name &&
          other.assetClass == this.assetClass &&
          other.subType == this.subType &&
          other.currency == this.currency &&
          other.exchange == this.exchange &&
          other.sector == this.sector &&
          other.sectorWeightsJson == this.sectorWeightsJson &&
          other.manualSectorOverride == this.manualSectorOverride &&
          other.metalCode == this.metalCode &&
          other.defaultPurity == this.defaultPurity &&
          other.defaultWeightUnit == this.defaultWeightUnit &&
          other.coingeckoId == this.coingeckoId &&
          other.krakenSymbol == this.krakenSymbol &&
          other.defaultTaxRate == this.defaultTaxRate &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt);
}

class AssetsCompanion extends UpdateCompanion<Asset> {
  final Value<String> id;
  final Value<String> symbol;
  final Value<String> name;
  final Value<String> assetClass;
  final Value<String> subType;
  final Value<String> currency;
  final Value<String> exchange;
  final Value<String> sector;
  final Value<String?> sectorWeightsJson;
  final Value<bool> manualSectorOverride;
  final Value<String?> metalCode;
  final Value<String> defaultPurity;
  final Value<String> defaultWeightUnit;
  final Value<String?> coingeckoId;
  final Value<String?> krakenSymbol;
  final Value<String?> defaultTaxRate;
  final Value<String> notes;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const AssetsCompanion({
    this.id = const Value.absent(),
    this.symbol = const Value.absent(),
    this.name = const Value.absent(),
    this.assetClass = const Value.absent(),
    this.subType = const Value.absent(),
    this.currency = const Value.absent(),
    this.exchange = const Value.absent(),
    this.sector = const Value.absent(),
    this.sectorWeightsJson = const Value.absent(),
    this.manualSectorOverride = const Value.absent(),
    this.metalCode = const Value.absent(),
    this.defaultPurity = const Value.absent(),
    this.defaultWeightUnit = const Value.absent(),
    this.coingeckoId = const Value.absent(),
    this.krakenSymbol = const Value.absent(),
    this.defaultTaxRate = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssetsCompanion.insert({
    required String id,
    required String symbol,
    required String name,
    required String assetClass,
    this.subType = const Value.absent(),
    this.currency = const Value.absent(),
    this.exchange = const Value.absent(),
    this.sector = const Value.absent(),
    this.sectorWeightsJson = const Value.absent(),
    this.manualSectorOverride = const Value.absent(),
    this.metalCode = const Value.absent(),
    this.defaultPurity = const Value.absent(),
    this.defaultWeightUnit = const Value.absent(),
    this.coingeckoId = const Value.absent(),
    this.krakenSymbol = const Value.absent(),
    this.defaultTaxRate = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        symbol = Value(symbol),
        name = Value(name),
        assetClass = Value(assetClass);
  static Insertable<Asset> custom({
    Expression<String>? id,
    Expression<String>? symbol,
    Expression<String>? name,
    Expression<String>? assetClass,
    Expression<String>? subType,
    Expression<String>? currency,
    Expression<String>? exchange,
    Expression<String>? sector,
    Expression<String>? sectorWeightsJson,
    Expression<bool>? manualSectorOverride,
    Expression<String>? metalCode,
    Expression<String>? defaultPurity,
    Expression<String>? defaultWeightUnit,
    Expression<String>? coingeckoId,
    Expression<String>? krakenSymbol,
    Expression<String>? defaultTaxRate,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (symbol != null) 'symbol': symbol,
      if (name != null) 'name': name,
      if (assetClass != null) 'asset_class': assetClass,
      if (subType != null) 'sub_type': subType,
      if (currency != null) 'currency': currency,
      if (exchange != null) 'exchange': exchange,
      if (sector != null) 'sector': sector,
      if (sectorWeightsJson != null) 'sector_weights_json': sectorWeightsJson,
      if (manualSectorOverride != null)
        'manual_sector_override': manualSectorOverride,
      if (metalCode != null) 'metal_code': metalCode,
      if (defaultPurity != null) 'default_purity': defaultPurity,
      if (defaultWeightUnit != null) 'default_weight_unit': defaultWeightUnit,
      if (coingeckoId != null) 'coingecko_id': coingeckoId,
      if (krakenSymbol != null) 'kraken_symbol': krakenSymbol,
      if (defaultTaxRate != null) 'default_tax_rate': defaultTaxRate,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssetsCompanion copyWith(
      {Value<String>? id,
      Value<String>? symbol,
      Value<String>? name,
      Value<String>? assetClass,
      Value<String>? subType,
      Value<String>? currency,
      Value<String>? exchange,
      Value<String>? sector,
      Value<String?>? sectorWeightsJson,
      Value<bool>? manualSectorOverride,
      Value<String?>? metalCode,
      Value<String>? defaultPurity,
      Value<String>? defaultWeightUnit,
      Value<String?>? coingeckoId,
      Value<String?>? krakenSymbol,
      Value<String?>? defaultTaxRate,
      Value<String>? notes,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return AssetsCompanion(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      assetClass: assetClass ?? this.assetClass,
      subType: subType ?? this.subType,
      currency: currency ?? this.currency,
      exchange: exchange ?? this.exchange,
      sector: sector ?? this.sector,
      sectorWeightsJson: sectorWeightsJson ?? this.sectorWeightsJson,
      manualSectorOverride: manualSectorOverride ?? this.manualSectorOverride,
      metalCode: metalCode ?? this.metalCode,
      defaultPurity: defaultPurity ?? this.defaultPurity,
      defaultWeightUnit: defaultWeightUnit ?? this.defaultWeightUnit,
      coingeckoId: coingeckoId ?? this.coingeckoId,
      krakenSymbol: krakenSymbol ?? this.krakenSymbol,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      notes: notes ?? this.notes,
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
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (assetClass.present) {
      map['asset_class'] = Variable<String>(assetClass.value);
    }
    if (subType.present) {
      map['sub_type'] = Variable<String>(subType.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (exchange.present) {
      map['exchange'] = Variable<String>(exchange.value);
    }
    if (sector.present) {
      map['sector'] = Variable<String>(sector.value);
    }
    if (sectorWeightsJson.present) {
      map['sector_weights_json'] = Variable<String>(sectorWeightsJson.value);
    }
    if (manualSectorOverride.present) {
      map['manual_sector_override'] =
          Variable<bool>(manualSectorOverride.value);
    }
    if (metalCode.present) {
      map['metal_code'] = Variable<String>(metalCode.value);
    }
    if (defaultPurity.present) {
      map['default_purity'] = Variable<String>(defaultPurity.value);
    }
    if (defaultWeightUnit.present) {
      map['default_weight_unit'] = Variable<String>(defaultWeightUnit.value);
    }
    if (coingeckoId.present) {
      map['coingecko_id'] = Variable<String>(coingeckoId.value);
    }
    if (krakenSymbol.present) {
      map['kraken_symbol'] = Variable<String>(krakenSymbol.value);
    }
    if (defaultTaxRate.present) {
      map['default_tax_rate'] = Variable<String>(defaultTaxRate.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssetsCompanion(')
          ..write('id: $id, ')
          ..write('symbol: $symbol, ')
          ..write('name: $name, ')
          ..write('assetClass: $assetClass, ')
          ..write('subType: $subType, ')
          ..write('currency: $currency, ')
          ..write('exchange: $exchange, ')
          ..write('sector: $sector, ')
          ..write('sectorWeightsJson: $sectorWeightsJson, ')
          ..write('manualSectorOverride: $manualSectorOverride, ')
          ..write('metalCode: $metalCode, ')
          ..write('defaultPurity: $defaultPurity, ')
          ..write('defaultWeightUnit: $defaultWeightUnit, ')
          ..write('coingeckoId: $coingeckoId, ')
          ..write('krakenSymbol: $krakenSymbol, ')
          ..write('defaultTaxRate: $defaultTaxRate, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HoldingCategoriesTable extends HoldingCategories
    with TableInfo<$HoldingCategoriesTable, HoldingCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HoldingCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES accounts (id) ON DELETE CASCADE'));
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES assets (id) ON DELETE CASCADE'));
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES categories (id) ON DELETE CASCADE'));
  @override
  List<GeneratedColumn> get $columns => [accountId, assetId, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'holding_categories';
  @override
  VerificationContext validateIntegrity(Insertable<HoldingCategory> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, assetId, categoryId};
  @override
  HoldingCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HoldingCategory(
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
    );
  }

  @override
  $HoldingCategoriesTable createAlias(String alias) {
    return $HoldingCategoriesTable(attachedDatabase, alias);
  }
}

class HoldingCategory extends DataClass implements Insertable<HoldingCategory> {
  final String accountId;
  final String assetId;
  final String categoryId;
  const HoldingCategory(
      {required this.accountId,
      required this.assetId,
      required this.categoryId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['asset_id'] = Variable<String>(assetId);
    map['category_id'] = Variable<String>(categoryId);
    return map;
  }

  HoldingCategoriesCompanion toCompanion(bool nullToAbsent) {
    return HoldingCategoriesCompanion(
      accountId: Value(accountId),
      assetId: Value(assetId),
      categoryId: Value(categoryId),
    );
  }

  factory HoldingCategory.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HoldingCategory(
      accountId: serializer.fromJson<String>(json['accountId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'assetId': serializer.toJson<String>(assetId),
      'categoryId': serializer.toJson<String>(categoryId),
    };
  }

  HoldingCategory copyWith(
          {String? accountId, String? assetId, String? categoryId}) =>
      HoldingCategory(
        accountId: accountId ?? this.accountId,
        assetId: assetId ?? this.assetId,
        categoryId: categoryId ?? this.categoryId,
      );
  HoldingCategory copyWithCompanion(HoldingCategoriesCompanion data) {
    return HoldingCategory(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HoldingCategory(')
          ..write('accountId: $accountId, ')
          ..write('assetId: $assetId, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, assetId, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HoldingCategory &&
          other.accountId == this.accountId &&
          other.assetId == this.assetId &&
          other.categoryId == this.categoryId);
}

class HoldingCategoriesCompanion extends UpdateCompanion<HoldingCategory> {
  final Value<String> accountId;
  final Value<String> assetId;
  final Value<String> categoryId;
  final Value<int> rowid;
  const HoldingCategoriesCompanion({
    this.accountId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HoldingCategoriesCompanion.insert({
    required String accountId,
    required String assetId,
    required String categoryId,
    this.rowid = const Value.absent(),
  })  : accountId = Value(accountId),
        assetId = Value(assetId),
        categoryId = Value(categoryId);
  static Insertable<HoldingCategory> custom({
    Expression<String>? accountId,
    Expression<String>? assetId,
    Expression<String>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (assetId != null) 'asset_id': assetId,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HoldingCategoriesCompanion copyWith(
      {Value<String>? accountId,
      Value<String>? assetId,
      Value<String>? categoryId,
      Value<int>? rowid}) {
    return HoldingCategoriesCompanion(
      accountId: accountId ?? this.accountId,
      assetId: assetId ?? this.assetId,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HoldingCategoriesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('assetId: $assetId, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActivitiesTable extends Activities
    with TableInfo<$ActivitiesTable, Activity> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES accounts (id) ON DELETE CASCADE'));
  static const VerificationMeta _counterpartyAccountIdMeta =
      const VerificationMeta('counterpartyAccountId');
  @override
  late final GeneratedColumn<String> counterpartyAccountId =
      GeneratedColumn<String>('counterparty_account_id', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'REFERENCES accounts (id) ON DELETE SET NULL'));
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, true,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES assets (id) ON DELETE SET NULL'));
  static const VerificationMeta _counterpartyAssetIdMeta =
      const VerificationMeta('counterpartyAssetId');
  @override
  late final GeneratedColumn<String> counterpartyAssetId =
      GeneratedColumn<String>('counterparty_asset_id', aliasedName, true,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultConstraints: GeneratedColumn.constraintIsAlways(
              'REFERENCES assets (id) ON DELETE SET NULL'));
  static const VerificationMeta _activityTypeMeta =
      const VerificationMeta('activityType');
  @override
  late final GeneratedColumn<String> activityType = GeneratedColumn<String>(
      'activity_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _quantityMeta =
      const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<String> quantity = GeneratedColumn<String>(
      'quantity', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _counterpartyQuantityMeta =
      const VerificationMeta('counterpartyQuantity');
  @override
  late final GeneratedColumn<String> counterpartyQuantity =
      GeneratedColumn<String>('counterparty_quantity', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('0'));
  static const VerificationMeta _unitPriceMeta =
      const VerificationMeta('unitPrice');
  @override
  late final GeneratedColumn<String> unitPrice = GeneratedColumn<String>(
      'unit_price', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _cashAmountMeta =
      const VerificationMeta('cashAmount');
  @override
  late final GeneratedColumn<String> cashAmount = GeneratedColumn<String>(
      'cash_amount', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _counterpartyCurrencyMeta =
      const VerificationMeta('counterpartyCurrency');
  @override
  late final GeneratedColumn<String> counterpartyCurrency =
      GeneratedColumn<String>('counterparty_currency', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _fxRateToBaseMeta =
      const VerificationMeta('fxRateToBase');
  @override
  late final GeneratedColumn<String> fxRateToBase = GeneratedColumn<String>(
      'fx_rate_to_base', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('1'));
  static const VerificationMeta _feeMeta = const VerificationMeta('fee');
  @override
  late final GeneratedColumn<String> fee = GeneratedColumn<String>(
      'fee', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _taxMeta = const VerificationMeta('tax');
  @override
  late final GeneratedColumn<String> tax = GeneratedColumn<String>(
      'tax', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _taxRateMeta =
      const VerificationMeta('taxRate');
  @override
  late final GeneratedColumn<String> taxRate = GeneratedColumn<String>(
      'tax_rate', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _isDripMeta = const VerificationMeta('isDrip');
  @override
  late final GeneratedColumn<bool> isDrip = GeneratedColumn<bool>(
      'is_drip', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_drip" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _metalWeightMeta =
      const VerificationMeta('metalWeight');
  @override
  late final GeneratedColumn<String> metalWeight = GeneratedColumn<String>(
      'metal_weight', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _metalWeightUnitMeta =
      const VerificationMeta('metalWeightUnit');
  @override
  late final GeneratedColumn<String> metalWeightUnit = GeneratedColumn<String>(
      'metal_weight_unit', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _metalPurityMeta =
      const VerificationMeta('metalPurity');
  @override
  late final GeneratedColumn<String> metalPurity = GeneratedColumn<String>(
      'metal_purity', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _specificLotIdsJsonMeta =
      const VerificationMeta('specificLotIdsJson');
  @override
  late final GeneratedColumn<String> specificLotIdsJson =
      GeneratedColumn<String>('specific_lot_ids_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _externalRefMeta =
      const VerificationMeta('externalRef');
  @override
  late final GeneratedColumn<String> externalRef = GeneratedColumn<String>(
      'external_ref', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dedupeHashMeta =
      const VerificationMeta('dedupeHash');
  @override
  late final GeneratedColumn<String> dedupeHash = GeneratedColumn<String>(
      'dedupe_hash', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('manual'));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        accountId,
        counterpartyAccountId,
        assetId,
        counterpartyAssetId,
        activityType,
        timestamp,
        quantity,
        counterpartyQuantity,
        unitPrice,
        cashAmount,
        currency,
        counterpartyCurrency,
        fxRateToBase,
        fee,
        tax,
        taxRate,
        isDrip,
        metalWeight,
        metalWeightUnit,
        metalPurity,
        specificLotIdsJson,
        externalRef,
        dedupeHash,
        source,
        notes,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activities';
  @override
  VerificationContext validateIntegrity(Insertable<Activity> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('counterparty_account_id')) {
      context.handle(
          _counterpartyAccountIdMeta,
          counterpartyAccountId.isAcceptableOrUnknown(
              data['counterparty_account_id']!, _counterpartyAccountIdMeta));
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    }
    if (data.containsKey('counterparty_asset_id')) {
      context.handle(
          _counterpartyAssetIdMeta,
          counterpartyAssetId.isAcceptableOrUnknown(
              data['counterparty_asset_id']!, _counterpartyAssetIdMeta));
    }
    if (data.containsKey('activity_type')) {
      context.handle(
          _activityTypeMeta,
          activityType.isAcceptableOrUnknown(
              data['activity_type']!, _activityTypeMeta));
    } else if (isInserting) {
      context.missing(_activityTypeMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta,
          quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    }
    if (data.containsKey('counterparty_quantity')) {
      context.handle(
          _counterpartyQuantityMeta,
          counterpartyQuantity.isAcceptableOrUnknown(
              data['counterparty_quantity']!, _counterpartyQuantityMeta));
    }
    if (data.containsKey('unit_price')) {
      context.handle(_unitPriceMeta,
          unitPrice.isAcceptableOrUnknown(data['unit_price']!, _unitPriceMeta));
    }
    if (data.containsKey('cash_amount')) {
      context.handle(
          _cashAmountMeta,
          cashAmount.isAcceptableOrUnknown(
              data['cash_amount']!, _cashAmountMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('counterparty_currency')) {
      context.handle(
          _counterpartyCurrencyMeta,
          counterpartyCurrency.isAcceptableOrUnknown(
              data['counterparty_currency']!, _counterpartyCurrencyMeta));
    }
    if (data.containsKey('fx_rate_to_base')) {
      context.handle(
          _fxRateToBaseMeta,
          fxRateToBase.isAcceptableOrUnknown(
              data['fx_rate_to_base']!, _fxRateToBaseMeta));
    }
    if (data.containsKey('fee')) {
      context.handle(
          _feeMeta, fee.isAcceptableOrUnknown(data['fee']!, _feeMeta));
    }
    if (data.containsKey('tax')) {
      context.handle(
          _taxMeta, tax.isAcceptableOrUnknown(data['tax']!, _taxMeta));
    }
    if (data.containsKey('tax_rate')) {
      context.handle(_taxRateMeta,
          taxRate.isAcceptableOrUnknown(data['tax_rate']!, _taxRateMeta));
    }
    if (data.containsKey('is_drip')) {
      context.handle(_isDripMeta,
          isDrip.isAcceptableOrUnknown(data['is_drip']!, _isDripMeta));
    }
    if (data.containsKey('metal_weight')) {
      context.handle(
          _metalWeightMeta,
          metalWeight.isAcceptableOrUnknown(
              data['metal_weight']!, _metalWeightMeta));
    }
    if (data.containsKey('metal_weight_unit')) {
      context.handle(
          _metalWeightUnitMeta,
          metalWeightUnit.isAcceptableOrUnknown(
              data['metal_weight_unit']!, _metalWeightUnitMeta));
    }
    if (data.containsKey('metal_purity')) {
      context.handle(
          _metalPurityMeta,
          metalPurity.isAcceptableOrUnknown(
              data['metal_purity']!, _metalPurityMeta));
    }
    if (data.containsKey('specific_lot_ids_json')) {
      context.handle(
          _specificLotIdsJsonMeta,
          specificLotIdsJson.isAcceptableOrUnknown(
              data['specific_lot_ids_json']!, _specificLotIdsJsonMeta));
    }
    if (data.containsKey('external_ref')) {
      context.handle(
          _externalRefMeta,
          externalRef.isAcceptableOrUnknown(
              data['external_ref']!, _externalRefMeta));
    }
    if (data.containsKey('dedupe_hash')) {
      context.handle(
          _dedupeHashMeta,
          dedupeHash.isAcceptableOrUnknown(
              data['dedupe_hash']!, _dedupeHashMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Activity map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Activity(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      counterpartyAccountId: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}counterparty_account_id']),
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id']),
      counterpartyAssetId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}counterparty_asset_id']),
      activityType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}activity_type'])!,
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}timestamp'])!,
      quantity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}quantity'])!,
      counterpartyQuantity: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}counterparty_quantity'])!,
      unitPrice: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_price'])!,
      cashAmount: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cash_amount'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      counterpartyCurrency: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}counterparty_currency']),
      fxRateToBase: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}fx_rate_to_base'])!,
      fee: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}fee'])!,
      tax: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tax'])!,
      taxRate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tax_rate']),
      isDrip: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_drip'])!,
      metalWeight: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}metal_weight']),
      metalWeightUnit: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}metal_weight_unit']),
      metalPurity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}metal_purity']),
      specificLotIdsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}specific_lot_ids_json']),
      externalRef: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}external_ref']),
      dedupeHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}dedupe_hash']),
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $ActivitiesTable createAlias(String alias) {
    return $ActivitiesTable(attachedDatabase, alias);
  }
}

class Activity extends DataClass implements Insertable<Activity> {
  final String id;
  final String accountId;
  final String? counterpartyAccountId;
  final String? assetId;
  final String? counterpartyAssetId;
  final String activityType;
  final DateTime timestamp;
  final String quantity;
  final String counterpartyQuantity;
  final String unitPrice;

  /// Authoritative cash settlement leg quantized to [currency]'s minor units.
  final String cashAmount;
  final String currency;
  final String? counterpartyCurrency;
  final String fxRateToBase;
  final String fee;
  final String tax;
  final String? taxRate;
  final bool isDrip;
  final String? metalWeight;
  final String? metalWeightUnit;
  final String? metalPurity;
  final String? specificLotIdsJson;
  final String? externalRef;
  final String? dedupeHash;
  final String source;
  final String notes;
  final DateTime createdAt;
  const Activity(
      {required this.id,
      required this.accountId,
      this.counterpartyAccountId,
      this.assetId,
      this.counterpartyAssetId,
      required this.activityType,
      required this.timestamp,
      required this.quantity,
      required this.counterpartyQuantity,
      required this.unitPrice,
      required this.cashAmount,
      required this.currency,
      this.counterpartyCurrency,
      required this.fxRateToBase,
      required this.fee,
      required this.tax,
      this.taxRate,
      required this.isDrip,
      this.metalWeight,
      this.metalWeightUnit,
      this.metalPurity,
      this.specificLotIdsJson,
      this.externalRef,
      this.dedupeHash,
      required this.source,
      required this.notes,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || counterpartyAccountId != null) {
      map['counterparty_account_id'] = Variable<String>(counterpartyAccountId);
    }
    if (!nullToAbsent || assetId != null) {
      map['asset_id'] = Variable<String>(assetId);
    }
    if (!nullToAbsent || counterpartyAssetId != null) {
      map['counterparty_asset_id'] = Variable<String>(counterpartyAssetId);
    }
    map['activity_type'] = Variable<String>(activityType);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['quantity'] = Variable<String>(quantity);
    map['counterparty_quantity'] = Variable<String>(counterpartyQuantity);
    map['unit_price'] = Variable<String>(unitPrice);
    map['cash_amount'] = Variable<String>(cashAmount);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || counterpartyCurrency != null) {
      map['counterparty_currency'] = Variable<String>(counterpartyCurrency);
    }
    map['fx_rate_to_base'] = Variable<String>(fxRateToBase);
    map['fee'] = Variable<String>(fee);
    map['tax'] = Variable<String>(tax);
    if (!nullToAbsent || taxRate != null) {
      map['tax_rate'] = Variable<String>(taxRate);
    }
    map['is_drip'] = Variable<bool>(isDrip);
    if (!nullToAbsent || metalWeight != null) {
      map['metal_weight'] = Variable<String>(metalWeight);
    }
    if (!nullToAbsent || metalWeightUnit != null) {
      map['metal_weight_unit'] = Variable<String>(metalWeightUnit);
    }
    if (!nullToAbsent || metalPurity != null) {
      map['metal_purity'] = Variable<String>(metalPurity);
    }
    if (!nullToAbsent || specificLotIdsJson != null) {
      map['specific_lot_ids_json'] = Variable<String>(specificLotIdsJson);
    }
    if (!nullToAbsent || externalRef != null) {
      map['external_ref'] = Variable<String>(externalRef);
    }
    if (!nullToAbsent || dedupeHash != null) {
      map['dedupe_hash'] = Variable<String>(dedupeHash);
    }
    map['source'] = Variable<String>(source);
    map['notes'] = Variable<String>(notes);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ActivitiesCompanion toCompanion(bool nullToAbsent) {
    return ActivitiesCompanion(
      id: Value(id),
      accountId: Value(accountId),
      counterpartyAccountId: counterpartyAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyAccountId),
      assetId: assetId == null && nullToAbsent
          ? const Value.absent()
          : Value(assetId),
      counterpartyAssetId: counterpartyAssetId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyAssetId),
      activityType: Value(activityType),
      timestamp: Value(timestamp),
      quantity: Value(quantity),
      counterpartyQuantity: Value(counterpartyQuantity),
      unitPrice: Value(unitPrice),
      cashAmount: Value(cashAmount),
      currency: Value(currency),
      counterpartyCurrency: counterpartyCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyCurrency),
      fxRateToBase: Value(fxRateToBase),
      fee: Value(fee),
      tax: Value(tax),
      taxRate: taxRate == null && nullToAbsent
          ? const Value.absent()
          : Value(taxRate),
      isDrip: Value(isDrip),
      metalWeight: metalWeight == null && nullToAbsent
          ? const Value.absent()
          : Value(metalWeight),
      metalWeightUnit: metalWeightUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(metalWeightUnit),
      metalPurity: metalPurity == null && nullToAbsent
          ? const Value.absent()
          : Value(metalPurity),
      specificLotIdsJson: specificLotIdsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(specificLotIdsJson),
      externalRef: externalRef == null && nullToAbsent
          ? const Value.absent()
          : Value(externalRef),
      dedupeHash: dedupeHash == null && nullToAbsent
          ? const Value.absent()
          : Value(dedupeHash),
      source: Value(source),
      notes: Value(notes),
      createdAt: Value(createdAt),
    );
  }

  factory Activity.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Activity(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      counterpartyAccountId:
          serializer.fromJson<String?>(json['counterpartyAccountId']),
      assetId: serializer.fromJson<String?>(json['assetId']),
      counterpartyAssetId:
          serializer.fromJson<String?>(json['counterpartyAssetId']),
      activityType: serializer.fromJson<String>(json['activityType']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      quantity: serializer.fromJson<String>(json['quantity']),
      counterpartyQuantity:
          serializer.fromJson<String>(json['counterpartyQuantity']),
      unitPrice: serializer.fromJson<String>(json['unitPrice']),
      cashAmount: serializer.fromJson<String>(json['cashAmount']),
      currency: serializer.fromJson<String>(json['currency']),
      counterpartyCurrency:
          serializer.fromJson<String?>(json['counterpartyCurrency']),
      fxRateToBase: serializer.fromJson<String>(json['fxRateToBase']),
      fee: serializer.fromJson<String>(json['fee']),
      tax: serializer.fromJson<String>(json['tax']),
      taxRate: serializer.fromJson<String?>(json['taxRate']),
      isDrip: serializer.fromJson<bool>(json['isDrip']),
      metalWeight: serializer.fromJson<String?>(json['metalWeight']),
      metalWeightUnit: serializer.fromJson<String?>(json['metalWeightUnit']),
      metalPurity: serializer.fromJson<String?>(json['metalPurity']),
      specificLotIdsJson:
          serializer.fromJson<String?>(json['specificLotIdsJson']),
      externalRef: serializer.fromJson<String?>(json['externalRef']),
      dedupeHash: serializer.fromJson<String?>(json['dedupeHash']),
      source: serializer.fromJson<String>(json['source']),
      notes: serializer.fromJson<String>(json['notes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'counterpartyAccountId':
          serializer.toJson<String?>(counterpartyAccountId),
      'assetId': serializer.toJson<String?>(assetId),
      'counterpartyAssetId': serializer.toJson<String?>(counterpartyAssetId),
      'activityType': serializer.toJson<String>(activityType),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'quantity': serializer.toJson<String>(quantity),
      'counterpartyQuantity': serializer.toJson<String>(counterpartyQuantity),
      'unitPrice': serializer.toJson<String>(unitPrice),
      'cashAmount': serializer.toJson<String>(cashAmount),
      'currency': serializer.toJson<String>(currency),
      'counterpartyCurrency': serializer.toJson<String?>(counterpartyCurrency),
      'fxRateToBase': serializer.toJson<String>(fxRateToBase),
      'fee': serializer.toJson<String>(fee),
      'tax': serializer.toJson<String>(tax),
      'taxRate': serializer.toJson<String?>(taxRate),
      'isDrip': serializer.toJson<bool>(isDrip),
      'metalWeight': serializer.toJson<String?>(metalWeight),
      'metalWeightUnit': serializer.toJson<String?>(metalWeightUnit),
      'metalPurity': serializer.toJson<String?>(metalPurity),
      'specificLotIdsJson': serializer.toJson<String?>(specificLotIdsJson),
      'externalRef': serializer.toJson<String?>(externalRef),
      'dedupeHash': serializer.toJson<String?>(dedupeHash),
      'source': serializer.toJson<String>(source),
      'notes': serializer.toJson<String>(notes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Activity copyWith(
          {String? id,
          String? accountId,
          Value<String?> counterpartyAccountId = const Value.absent(),
          Value<String?> assetId = const Value.absent(),
          Value<String?> counterpartyAssetId = const Value.absent(),
          String? activityType,
          DateTime? timestamp,
          String? quantity,
          String? counterpartyQuantity,
          String? unitPrice,
          String? cashAmount,
          String? currency,
          Value<String?> counterpartyCurrency = const Value.absent(),
          String? fxRateToBase,
          String? fee,
          String? tax,
          Value<String?> taxRate = const Value.absent(),
          bool? isDrip,
          Value<String?> metalWeight = const Value.absent(),
          Value<String?> metalWeightUnit = const Value.absent(),
          Value<String?> metalPurity = const Value.absent(),
          Value<String?> specificLotIdsJson = const Value.absent(),
          Value<String?> externalRef = const Value.absent(),
          Value<String?> dedupeHash = const Value.absent(),
          String? source,
          String? notes,
          DateTime? createdAt}) =>
      Activity(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        counterpartyAccountId: counterpartyAccountId.present
            ? counterpartyAccountId.value
            : this.counterpartyAccountId,
        assetId: assetId.present ? assetId.value : this.assetId,
        counterpartyAssetId: counterpartyAssetId.present
            ? counterpartyAssetId.value
            : this.counterpartyAssetId,
        activityType: activityType ?? this.activityType,
        timestamp: timestamp ?? this.timestamp,
        quantity: quantity ?? this.quantity,
        counterpartyQuantity: counterpartyQuantity ?? this.counterpartyQuantity,
        unitPrice: unitPrice ?? this.unitPrice,
        cashAmount: cashAmount ?? this.cashAmount,
        currency: currency ?? this.currency,
        counterpartyCurrency: counterpartyCurrency.present
            ? counterpartyCurrency.value
            : this.counterpartyCurrency,
        fxRateToBase: fxRateToBase ?? this.fxRateToBase,
        fee: fee ?? this.fee,
        tax: tax ?? this.tax,
        taxRate: taxRate.present ? taxRate.value : this.taxRate,
        isDrip: isDrip ?? this.isDrip,
        metalWeight: metalWeight.present ? metalWeight.value : this.metalWeight,
        metalWeightUnit: metalWeightUnit.present
            ? metalWeightUnit.value
            : this.metalWeightUnit,
        metalPurity: metalPurity.present ? metalPurity.value : this.metalPurity,
        specificLotIdsJson: specificLotIdsJson.present
            ? specificLotIdsJson.value
            : this.specificLotIdsJson,
        externalRef: externalRef.present ? externalRef.value : this.externalRef,
        dedupeHash: dedupeHash.present ? dedupeHash.value : this.dedupeHash,
        source: source ?? this.source,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );
  Activity copyWithCompanion(ActivitiesCompanion data) {
    return Activity(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      counterpartyAccountId: data.counterpartyAccountId.present
          ? data.counterpartyAccountId.value
          : this.counterpartyAccountId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      counterpartyAssetId: data.counterpartyAssetId.present
          ? data.counterpartyAssetId.value
          : this.counterpartyAssetId,
      activityType: data.activityType.present
          ? data.activityType.value
          : this.activityType,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      counterpartyQuantity: data.counterpartyQuantity.present
          ? data.counterpartyQuantity.value
          : this.counterpartyQuantity,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      cashAmount:
          data.cashAmount.present ? data.cashAmount.value : this.cashAmount,
      currency: data.currency.present ? data.currency.value : this.currency,
      counterpartyCurrency: data.counterpartyCurrency.present
          ? data.counterpartyCurrency.value
          : this.counterpartyCurrency,
      fxRateToBase: data.fxRateToBase.present
          ? data.fxRateToBase.value
          : this.fxRateToBase,
      fee: data.fee.present ? data.fee.value : this.fee,
      tax: data.tax.present ? data.tax.value : this.tax,
      taxRate: data.taxRate.present ? data.taxRate.value : this.taxRate,
      isDrip: data.isDrip.present ? data.isDrip.value : this.isDrip,
      metalWeight:
          data.metalWeight.present ? data.metalWeight.value : this.metalWeight,
      metalWeightUnit: data.metalWeightUnit.present
          ? data.metalWeightUnit.value
          : this.metalWeightUnit,
      metalPurity:
          data.metalPurity.present ? data.metalPurity.value : this.metalPurity,
      specificLotIdsJson: data.specificLotIdsJson.present
          ? data.specificLotIdsJson.value
          : this.specificLotIdsJson,
      externalRef:
          data.externalRef.present ? data.externalRef.value : this.externalRef,
      dedupeHash:
          data.dedupeHash.present ? data.dedupeHash.value : this.dedupeHash,
      source: data.source.present ? data.source.value : this.source,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Activity(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('counterpartyAccountId: $counterpartyAccountId, ')
          ..write('assetId: $assetId, ')
          ..write('counterpartyAssetId: $counterpartyAssetId, ')
          ..write('activityType: $activityType, ')
          ..write('timestamp: $timestamp, ')
          ..write('quantity: $quantity, ')
          ..write('counterpartyQuantity: $counterpartyQuantity, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('cashAmount: $cashAmount, ')
          ..write('currency: $currency, ')
          ..write('counterpartyCurrency: $counterpartyCurrency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('fee: $fee, ')
          ..write('tax: $tax, ')
          ..write('taxRate: $taxRate, ')
          ..write('isDrip: $isDrip, ')
          ..write('metalWeight: $metalWeight, ')
          ..write('metalWeightUnit: $metalWeightUnit, ')
          ..write('metalPurity: $metalPurity, ')
          ..write('specificLotIdsJson: $specificLotIdsJson, ')
          ..write('externalRef: $externalRef, ')
          ..write('dedupeHash: $dedupeHash, ')
          ..write('source: $source, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        accountId,
        counterpartyAccountId,
        assetId,
        counterpartyAssetId,
        activityType,
        timestamp,
        quantity,
        counterpartyQuantity,
        unitPrice,
        cashAmount,
        currency,
        counterpartyCurrency,
        fxRateToBase,
        fee,
        tax,
        taxRate,
        isDrip,
        metalWeight,
        metalWeightUnit,
        metalPurity,
        specificLotIdsJson,
        externalRef,
        dedupeHash,
        source,
        notes,
        createdAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Activity &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.counterpartyAccountId == this.counterpartyAccountId &&
          other.assetId == this.assetId &&
          other.counterpartyAssetId == this.counterpartyAssetId &&
          other.activityType == this.activityType &&
          other.timestamp == this.timestamp &&
          other.quantity == this.quantity &&
          other.counterpartyQuantity == this.counterpartyQuantity &&
          other.unitPrice == this.unitPrice &&
          other.cashAmount == this.cashAmount &&
          other.currency == this.currency &&
          other.counterpartyCurrency == this.counterpartyCurrency &&
          other.fxRateToBase == this.fxRateToBase &&
          other.fee == this.fee &&
          other.tax == this.tax &&
          other.taxRate == this.taxRate &&
          other.isDrip == this.isDrip &&
          other.metalWeight == this.metalWeight &&
          other.metalWeightUnit == this.metalWeightUnit &&
          other.metalPurity == this.metalPurity &&
          other.specificLotIdsJson == this.specificLotIdsJson &&
          other.externalRef == this.externalRef &&
          other.dedupeHash == this.dedupeHash &&
          other.source == this.source &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt);
}

class ActivitiesCompanion extends UpdateCompanion<Activity> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String?> counterpartyAccountId;
  final Value<String?> assetId;
  final Value<String?> counterpartyAssetId;
  final Value<String> activityType;
  final Value<DateTime> timestamp;
  final Value<String> quantity;
  final Value<String> counterpartyQuantity;
  final Value<String> unitPrice;
  final Value<String> cashAmount;
  final Value<String> currency;
  final Value<String?> counterpartyCurrency;
  final Value<String> fxRateToBase;
  final Value<String> fee;
  final Value<String> tax;
  final Value<String?> taxRate;
  final Value<bool> isDrip;
  final Value<String?> metalWeight;
  final Value<String?> metalWeightUnit;
  final Value<String?> metalPurity;
  final Value<String?> specificLotIdsJson;
  final Value<String?> externalRef;
  final Value<String?> dedupeHash;
  final Value<String> source;
  final Value<String> notes;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ActivitiesCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.counterpartyAccountId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.counterpartyAssetId = const Value.absent(),
    this.activityType = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.quantity = const Value.absent(),
    this.counterpartyQuantity = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.cashAmount = const Value.absent(),
    this.currency = const Value.absent(),
    this.counterpartyCurrency = const Value.absent(),
    this.fxRateToBase = const Value.absent(),
    this.fee = const Value.absent(),
    this.tax = const Value.absent(),
    this.taxRate = const Value.absent(),
    this.isDrip = const Value.absent(),
    this.metalWeight = const Value.absent(),
    this.metalWeightUnit = const Value.absent(),
    this.metalPurity = const Value.absent(),
    this.specificLotIdsJson = const Value.absent(),
    this.externalRef = const Value.absent(),
    this.dedupeHash = const Value.absent(),
    this.source = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivitiesCompanion.insert({
    required String id,
    required String accountId,
    this.counterpartyAccountId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.counterpartyAssetId = const Value.absent(),
    required String activityType,
    required DateTime timestamp,
    this.quantity = const Value.absent(),
    this.counterpartyQuantity = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.cashAmount = const Value.absent(),
    this.currency = const Value.absent(),
    this.counterpartyCurrency = const Value.absent(),
    this.fxRateToBase = const Value.absent(),
    this.fee = const Value.absent(),
    this.tax = const Value.absent(),
    this.taxRate = const Value.absent(),
    this.isDrip = const Value.absent(),
    this.metalWeight = const Value.absent(),
    this.metalWeightUnit = const Value.absent(),
    this.metalPurity = const Value.absent(),
    this.specificLotIdsJson = const Value.absent(),
    this.externalRef = const Value.absent(),
    this.dedupeHash = const Value.absent(),
    this.source = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        accountId = Value(accountId),
        activityType = Value(activityType),
        timestamp = Value(timestamp);
  static Insertable<Activity> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? counterpartyAccountId,
    Expression<String>? assetId,
    Expression<String>? counterpartyAssetId,
    Expression<String>? activityType,
    Expression<DateTime>? timestamp,
    Expression<String>? quantity,
    Expression<String>? counterpartyQuantity,
    Expression<String>? unitPrice,
    Expression<String>? cashAmount,
    Expression<String>? currency,
    Expression<String>? counterpartyCurrency,
    Expression<String>? fxRateToBase,
    Expression<String>? fee,
    Expression<String>? tax,
    Expression<String>? taxRate,
    Expression<bool>? isDrip,
    Expression<String>? metalWeight,
    Expression<String>? metalWeightUnit,
    Expression<String>? metalPurity,
    Expression<String>? specificLotIdsJson,
    Expression<String>? externalRef,
    Expression<String>? dedupeHash,
    Expression<String>? source,
    Expression<String>? notes,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (counterpartyAccountId != null)
        'counterparty_account_id': counterpartyAccountId,
      if (assetId != null) 'asset_id': assetId,
      if (counterpartyAssetId != null)
        'counterparty_asset_id': counterpartyAssetId,
      if (activityType != null) 'activity_type': activityType,
      if (timestamp != null) 'timestamp': timestamp,
      if (quantity != null) 'quantity': quantity,
      if (counterpartyQuantity != null)
        'counterparty_quantity': counterpartyQuantity,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (cashAmount != null) 'cash_amount': cashAmount,
      if (currency != null) 'currency': currency,
      if (counterpartyCurrency != null)
        'counterparty_currency': counterpartyCurrency,
      if (fxRateToBase != null) 'fx_rate_to_base': fxRateToBase,
      if (fee != null) 'fee': fee,
      if (tax != null) 'tax': tax,
      if (taxRate != null) 'tax_rate': taxRate,
      if (isDrip != null) 'is_drip': isDrip,
      if (metalWeight != null) 'metal_weight': metalWeight,
      if (metalWeightUnit != null) 'metal_weight_unit': metalWeightUnit,
      if (metalPurity != null) 'metal_purity': metalPurity,
      if (specificLotIdsJson != null)
        'specific_lot_ids_json': specificLotIdsJson,
      if (externalRef != null) 'external_ref': externalRef,
      if (dedupeHash != null) 'dedupe_hash': dedupeHash,
      if (source != null) 'source': source,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivitiesCompanion copyWith(
      {Value<String>? id,
      Value<String>? accountId,
      Value<String?>? counterpartyAccountId,
      Value<String?>? assetId,
      Value<String?>? counterpartyAssetId,
      Value<String>? activityType,
      Value<DateTime>? timestamp,
      Value<String>? quantity,
      Value<String>? counterpartyQuantity,
      Value<String>? unitPrice,
      Value<String>? cashAmount,
      Value<String>? currency,
      Value<String?>? counterpartyCurrency,
      Value<String>? fxRateToBase,
      Value<String>? fee,
      Value<String>? tax,
      Value<String?>? taxRate,
      Value<bool>? isDrip,
      Value<String?>? metalWeight,
      Value<String?>? metalWeightUnit,
      Value<String?>? metalPurity,
      Value<String?>? specificLotIdsJson,
      Value<String?>? externalRef,
      Value<String?>? dedupeHash,
      Value<String>? source,
      Value<String>? notes,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return ActivitiesCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      counterpartyAccountId:
          counterpartyAccountId ?? this.counterpartyAccountId,
      assetId: assetId ?? this.assetId,
      counterpartyAssetId: counterpartyAssetId ?? this.counterpartyAssetId,
      activityType: activityType ?? this.activityType,
      timestamp: timestamp ?? this.timestamp,
      quantity: quantity ?? this.quantity,
      counterpartyQuantity: counterpartyQuantity ?? this.counterpartyQuantity,
      unitPrice: unitPrice ?? this.unitPrice,
      cashAmount: cashAmount ?? this.cashAmount,
      currency: currency ?? this.currency,
      counterpartyCurrency: counterpartyCurrency ?? this.counterpartyCurrency,
      fxRateToBase: fxRateToBase ?? this.fxRateToBase,
      fee: fee ?? this.fee,
      tax: tax ?? this.tax,
      taxRate: taxRate ?? this.taxRate,
      isDrip: isDrip ?? this.isDrip,
      metalWeight: metalWeight ?? this.metalWeight,
      metalWeightUnit: metalWeightUnit ?? this.metalWeightUnit,
      metalPurity: metalPurity ?? this.metalPurity,
      specificLotIdsJson: specificLotIdsJson ?? this.specificLotIdsJson,
      externalRef: externalRef ?? this.externalRef,
      dedupeHash: dedupeHash ?? this.dedupeHash,
      source: source ?? this.source,
      notes: notes ?? this.notes,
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
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (counterpartyAccountId.present) {
      map['counterparty_account_id'] =
          Variable<String>(counterpartyAccountId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (counterpartyAssetId.present) {
      map['counterparty_asset_id'] =
          Variable<String>(counterpartyAssetId.value);
    }
    if (activityType.present) {
      map['activity_type'] = Variable<String>(activityType.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<String>(quantity.value);
    }
    if (counterpartyQuantity.present) {
      map['counterparty_quantity'] =
          Variable<String>(counterpartyQuantity.value);
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<String>(unitPrice.value);
    }
    if (cashAmount.present) {
      map['cash_amount'] = Variable<String>(cashAmount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (counterpartyCurrency.present) {
      map['counterparty_currency'] =
          Variable<String>(counterpartyCurrency.value);
    }
    if (fxRateToBase.present) {
      map['fx_rate_to_base'] = Variable<String>(fxRateToBase.value);
    }
    if (fee.present) {
      map['fee'] = Variable<String>(fee.value);
    }
    if (tax.present) {
      map['tax'] = Variable<String>(tax.value);
    }
    if (taxRate.present) {
      map['tax_rate'] = Variable<String>(taxRate.value);
    }
    if (isDrip.present) {
      map['is_drip'] = Variable<bool>(isDrip.value);
    }
    if (metalWeight.present) {
      map['metal_weight'] = Variable<String>(metalWeight.value);
    }
    if (metalWeightUnit.present) {
      map['metal_weight_unit'] = Variable<String>(metalWeightUnit.value);
    }
    if (metalPurity.present) {
      map['metal_purity'] = Variable<String>(metalPurity.value);
    }
    if (specificLotIdsJson.present) {
      map['specific_lot_ids_json'] = Variable<String>(specificLotIdsJson.value);
    }
    if (externalRef.present) {
      map['external_ref'] = Variable<String>(externalRef.value);
    }
    if (dedupeHash.present) {
      map['dedupe_hash'] = Variable<String>(dedupeHash.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivitiesCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('counterpartyAccountId: $counterpartyAccountId, ')
          ..write('assetId: $assetId, ')
          ..write('counterpartyAssetId: $counterpartyAssetId, ')
          ..write('activityType: $activityType, ')
          ..write('timestamp: $timestamp, ')
          ..write('quantity: $quantity, ')
          ..write('counterpartyQuantity: $counterpartyQuantity, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('cashAmount: $cashAmount, ')
          ..write('currency: $currency, ')
          ..write('counterpartyCurrency: $counterpartyCurrency, ')
          ..write('fxRateToBase: $fxRateToBase, ')
          ..write('fee: $fee, ')
          ..write('tax: $tax, ')
          ..write('taxRate: $taxRate, ')
          ..write('isDrip: $isDrip, ')
          ..write('metalWeight: $metalWeight, ')
          ..write('metalWeightUnit: $metalWeightUnit, ')
          ..write('metalPurity: $metalPurity, ')
          ..write('specificLotIdsJson: $specificLotIdsJson, ')
          ..write('externalRef: $externalRef, ')
          ..write('dedupeHash: $dedupeHash, ')
          ..write('source: $source, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActivityCategoriesTable extends ActivityCategories
    with TableInfo<$ActivityCategoriesTable, ActivityCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _activityIdMeta =
      const VerificationMeta('activityId');
  @override
  late final GeneratedColumn<String> activityId = GeneratedColumn<String>(
      'activity_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES activities (id) ON DELETE CASCADE'));
  static const VerificationMeta _categoryIdMeta =
      const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
      'category_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES categories (id) ON DELETE CASCADE'));
  @override
  List<GeneratedColumn> get $columns => [activityId, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_categories';
  @override
  VerificationContext validateIntegrity(Insertable<ActivityCategory> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('activity_id')) {
      context.handle(
          _activityIdMeta,
          activityId.isAcceptableOrUnknown(
              data['activity_id']!, _activityIdMeta));
    } else if (isInserting) {
      context.missing(_activityIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
          _categoryIdMeta,
          categoryId.isAcceptableOrUnknown(
              data['category_id']!, _categoryIdMeta));
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {activityId, categoryId};
  @override
  ActivityCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityCategory(
      activityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}activity_id'])!,
      categoryId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category_id'])!,
    );
  }

  @override
  $ActivityCategoriesTable createAlias(String alias) {
    return $ActivityCategoriesTable(attachedDatabase, alias);
  }
}

class ActivityCategory extends DataClass
    implements Insertable<ActivityCategory> {
  final String activityId;
  final String categoryId;
  const ActivityCategory({required this.activityId, required this.categoryId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['activity_id'] = Variable<String>(activityId);
    map['category_id'] = Variable<String>(categoryId);
    return map;
  }

  ActivityCategoriesCompanion toCompanion(bool nullToAbsent) {
    return ActivityCategoriesCompanion(
      activityId: Value(activityId),
      categoryId: Value(categoryId),
    );
  }

  factory ActivityCategory.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityCategory(
      activityId: serializer.fromJson<String>(json['activityId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'activityId': serializer.toJson<String>(activityId),
      'categoryId': serializer.toJson<String>(categoryId),
    };
  }

  ActivityCategory copyWith({String? activityId, String? categoryId}) =>
      ActivityCategory(
        activityId: activityId ?? this.activityId,
        categoryId: categoryId ?? this.categoryId,
      );
  ActivityCategory copyWithCompanion(ActivityCategoriesCompanion data) {
    return ActivityCategory(
      activityId:
          data.activityId.present ? data.activityId.value : this.activityId,
      categoryId:
          data.categoryId.present ? data.categoryId.value : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityCategory(')
          ..write('activityId: $activityId, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(activityId, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityCategory &&
          other.activityId == this.activityId &&
          other.categoryId == this.categoryId);
}

class ActivityCategoriesCompanion extends UpdateCompanion<ActivityCategory> {
  final Value<String> activityId;
  final Value<String> categoryId;
  final Value<int> rowid;
  const ActivityCategoriesCompanion({
    this.activityId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivityCategoriesCompanion.insert({
    required String activityId,
    required String categoryId,
    this.rowid = const Value.absent(),
  })  : activityId = Value(activityId),
        categoryId = Value(categoryId);
  static Insertable<ActivityCategory> custom({
    Expression<String>? activityId,
    Expression<String>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (activityId != null) 'activity_id': activityId,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivityCategoriesCompanion copyWith(
      {Value<String>? activityId,
      Value<String>? categoryId,
      Value<int>? rowid}) {
    return ActivityCategoriesCompanion(
      activityId: activityId ?? this.activityId,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (activityId.present) {
      map['activity_id'] = Variable<String>(activityId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityCategoriesCompanion(')
          ..write('activityId: $activityId, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PriceQuotesTable extends PriceQuotes
    with TableInfo<$PriceQuotesTable, PriceQuote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PriceQuotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
      'symbol', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<String> price = GeneratedColumn<String>(
      'price', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _previousCloseMeta =
      const VerificationMeta('previousClose');
  @override
  late final GeneratedColumn<String> previousClose = GeneratedColumn<String>(
      'previous_close', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _changePercentMeta =
      const VerificationMeta('changePercent');
  @override
  late final GeneratedColumn<String> changePercent = GeneratedColumn<String>(
      'change_percent', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('yahoo'));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        symbol,
        currency,
        price,
        previousClose,
        changePercent,
        source,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'price_quotes';
  @override
  VerificationContext validateIntegrity(Insertable<PriceQuote> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('symbol')) {
      context.handle(_symbolMeta,
          symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta));
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('price')) {
      context.handle(
          _priceMeta, price.isAcceptableOrUnknown(data['price']!, _priceMeta));
    } else if (isInserting) {
      context.missing(_priceMeta);
    }
    if (data.containsKey('previous_close')) {
      context.handle(
          _previousCloseMeta,
          previousClose.isAcceptableOrUnknown(
              data['previous_close']!, _previousCloseMeta));
    }
    if (data.containsKey('change_percent')) {
      context.handle(
          _changePercentMeta,
          changePercent.isAcceptableOrUnknown(
              data['change_percent']!, _changePercentMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {symbol};
  @override
  PriceQuote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PriceQuote(
      symbol: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}symbol'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      price: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}price'])!,
      previousClose: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}previous_close'])!,
      changePercent: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}change_percent'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $PriceQuotesTable createAlias(String alias) {
    return $PriceQuotesTable(attachedDatabase, alias);
  }
}

class PriceQuote extends DataClass implements Insertable<PriceQuote> {
  final String symbol;
  final String currency;
  final String price;
  final String previousClose;
  final String changePercent;
  final String source;
  final DateTime updatedAt;
  const PriceQuote(
      {required this.symbol,
      required this.currency,
      required this.price,
      required this.previousClose,
      required this.changePercent,
      required this.source,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['symbol'] = Variable<String>(symbol);
    map['currency'] = Variable<String>(currency);
    map['price'] = Variable<String>(price);
    map['previous_close'] = Variable<String>(previousClose);
    map['change_percent'] = Variable<String>(changePercent);
    map['source'] = Variable<String>(source);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PriceQuotesCompanion toCompanion(bool nullToAbsent) {
    return PriceQuotesCompanion(
      symbol: Value(symbol),
      currency: Value(currency),
      price: Value(price),
      previousClose: Value(previousClose),
      changePercent: Value(changePercent),
      source: Value(source),
      updatedAt: Value(updatedAt),
    );
  }

  factory PriceQuote.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PriceQuote(
      symbol: serializer.fromJson<String>(json['symbol']),
      currency: serializer.fromJson<String>(json['currency']),
      price: serializer.fromJson<String>(json['price']),
      previousClose: serializer.fromJson<String>(json['previousClose']),
      changePercent: serializer.fromJson<String>(json['changePercent']),
      source: serializer.fromJson<String>(json['source']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'symbol': serializer.toJson<String>(symbol),
      'currency': serializer.toJson<String>(currency),
      'price': serializer.toJson<String>(price),
      'previousClose': serializer.toJson<String>(previousClose),
      'changePercent': serializer.toJson<String>(changePercent),
      'source': serializer.toJson<String>(source),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PriceQuote copyWith(
          {String? symbol,
          String? currency,
          String? price,
          String? previousClose,
          String? changePercent,
          String? source,
          DateTime? updatedAt}) =>
      PriceQuote(
        symbol: symbol ?? this.symbol,
        currency: currency ?? this.currency,
        price: price ?? this.price,
        previousClose: previousClose ?? this.previousClose,
        changePercent: changePercent ?? this.changePercent,
        source: source ?? this.source,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  PriceQuote copyWithCompanion(PriceQuotesCompanion data) {
    return PriceQuote(
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      currency: data.currency.present ? data.currency.value : this.currency,
      price: data.price.present ? data.price.value : this.price,
      previousClose: data.previousClose.present
          ? data.previousClose.value
          : this.previousClose,
      changePercent: data.changePercent.present
          ? data.changePercent.value
          : this.changePercent,
      source: data.source.present ? data.source.value : this.source,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PriceQuote(')
          ..write('symbol: $symbol, ')
          ..write('currency: $currency, ')
          ..write('price: $price, ')
          ..write('previousClose: $previousClose, ')
          ..write('changePercent: $changePercent, ')
          ..write('source: $source, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      symbol, currency, price, previousClose, changePercent, source, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PriceQuote &&
          other.symbol == this.symbol &&
          other.currency == this.currency &&
          other.price == this.price &&
          other.previousClose == this.previousClose &&
          other.changePercent == this.changePercent &&
          other.source == this.source &&
          other.updatedAt == this.updatedAt);
}

class PriceQuotesCompanion extends UpdateCompanion<PriceQuote> {
  final Value<String> symbol;
  final Value<String> currency;
  final Value<String> price;
  final Value<String> previousClose;
  final Value<String> changePercent;
  final Value<String> source;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PriceQuotesCompanion({
    this.symbol = const Value.absent(),
    this.currency = const Value.absent(),
    this.price = const Value.absent(),
    this.previousClose = const Value.absent(),
    this.changePercent = const Value.absent(),
    this.source = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PriceQuotesCompanion.insert({
    required String symbol,
    this.currency = const Value.absent(),
    required String price,
    this.previousClose = const Value.absent(),
    this.changePercent = const Value.absent(),
    this.source = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : symbol = Value(symbol),
        price = Value(price);
  static Insertable<PriceQuote> custom({
    Expression<String>? symbol,
    Expression<String>? currency,
    Expression<String>? price,
    Expression<String>? previousClose,
    Expression<String>? changePercent,
    Expression<String>? source,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (symbol != null) 'symbol': symbol,
      if (currency != null) 'currency': currency,
      if (price != null) 'price': price,
      if (previousClose != null) 'previous_close': previousClose,
      if (changePercent != null) 'change_percent': changePercent,
      if (source != null) 'source': source,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PriceQuotesCompanion copyWith(
      {Value<String>? symbol,
      Value<String>? currency,
      Value<String>? price,
      Value<String>? previousClose,
      Value<String>? changePercent,
      Value<String>? source,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return PriceQuotesCompanion(
      symbol: symbol ?? this.symbol,
      currency: currency ?? this.currency,
      price: price ?? this.price,
      previousClose: previousClose ?? this.previousClose,
      changePercent: changePercent ?? this.changePercent,
      source: source ?? this.source,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (price.present) {
      map['price'] = Variable<String>(price.value);
    }
    if (previousClose.present) {
      map['previous_close'] = Variable<String>(previousClose.value);
    }
    if (changePercent.present) {
      map['change_percent'] = Variable<String>(changePercent.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PriceQuotesCompanion(')
          ..write('symbol: $symbol, ')
          ..write('currency: $currency, ')
          ..write('price: $price, ')
          ..write('previousClose: $previousClose, ')
          ..write('changePercent: $changePercent, ')
          ..write('source: $source, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HistoricalPricesTable extends HistoricalPrices
    with TableInfo<$HistoricalPricesTable, HistoricalPrice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HistoricalPricesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
      'symbol', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateKeyMeta =
      const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
      'date_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _closePriceMeta =
      const VerificationMeta('closePrice');
  @override
  late final GeneratedColumn<String> closePrice = GeneratedColumn<String>(
      'close_price', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('yahoo'));
  @override
  List<GeneratedColumn> get $columns =>
      [symbol, dateKey, closePrice, currency, source];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'historical_prices';
  @override
  VerificationContext validateIntegrity(Insertable<HistoricalPrice> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('symbol')) {
      context.handle(_symbolMeta,
          symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta));
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta,
          dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('close_price')) {
      context.handle(
          _closePriceMeta,
          closePrice.isAcceptableOrUnknown(
              data['close_price']!, _closePriceMeta));
    } else if (isInserting) {
      context.missing(_closePriceMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {symbol, dateKey};
  @override
  HistoricalPrice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HistoricalPrice(
      symbol: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}symbol'])!,
      dateKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date_key'])!,
      closePrice: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}close_price'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
    );
  }

  @override
  $HistoricalPricesTable createAlias(String alias) {
    return $HistoricalPricesTable(attachedDatabase, alias);
  }
}

class HistoricalPrice extends DataClass implements Insertable<HistoricalPrice> {
  final String symbol;
  final String dateKey;
  final String closePrice;
  final String currency;
  final String source;
  const HistoricalPrice(
      {required this.symbol,
      required this.dateKey,
      required this.closePrice,
      required this.currency,
      required this.source});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['symbol'] = Variable<String>(symbol);
    map['date_key'] = Variable<String>(dateKey);
    map['close_price'] = Variable<String>(closePrice);
    map['currency'] = Variable<String>(currency);
    map['source'] = Variable<String>(source);
    return map;
  }

  HistoricalPricesCompanion toCompanion(bool nullToAbsent) {
    return HistoricalPricesCompanion(
      symbol: Value(symbol),
      dateKey: Value(dateKey),
      closePrice: Value(closePrice),
      currency: Value(currency),
      source: Value(source),
    );
  }

  factory HistoricalPrice.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HistoricalPrice(
      symbol: serializer.fromJson<String>(json['symbol']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      closePrice: serializer.fromJson<String>(json['closePrice']),
      currency: serializer.fromJson<String>(json['currency']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'symbol': serializer.toJson<String>(symbol),
      'dateKey': serializer.toJson<String>(dateKey),
      'closePrice': serializer.toJson<String>(closePrice),
      'currency': serializer.toJson<String>(currency),
      'source': serializer.toJson<String>(source),
    };
  }

  HistoricalPrice copyWith(
          {String? symbol,
          String? dateKey,
          String? closePrice,
          String? currency,
          String? source}) =>
      HistoricalPrice(
        symbol: symbol ?? this.symbol,
        dateKey: dateKey ?? this.dateKey,
        closePrice: closePrice ?? this.closePrice,
        currency: currency ?? this.currency,
        source: source ?? this.source,
      );
  HistoricalPrice copyWithCompanion(HistoricalPricesCompanion data) {
    return HistoricalPrice(
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      closePrice:
          data.closePrice.present ? data.closePrice.value : this.closePrice,
      currency: data.currency.present ? data.currency.value : this.currency,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HistoricalPrice(')
          ..write('symbol: $symbol, ')
          ..write('dateKey: $dateKey, ')
          ..write('closePrice: $closePrice, ')
          ..write('currency: $currency, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(symbol, dateKey, closePrice, currency, source);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HistoricalPrice &&
          other.symbol == this.symbol &&
          other.dateKey == this.dateKey &&
          other.closePrice == this.closePrice &&
          other.currency == this.currency &&
          other.source == this.source);
}

class HistoricalPricesCompanion extends UpdateCompanion<HistoricalPrice> {
  final Value<String> symbol;
  final Value<String> dateKey;
  final Value<String> closePrice;
  final Value<String> currency;
  final Value<String> source;
  final Value<int> rowid;
  const HistoricalPricesCompanion({
    this.symbol = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.closePrice = const Value.absent(),
    this.currency = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HistoricalPricesCompanion.insert({
    required String symbol,
    required String dateKey,
    required String closePrice,
    this.currency = const Value.absent(),
    this.source = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : symbol = Value(symbol),
        dateKey = Value(dateKey),
        closePrice = Value(closePrice);
  static Insertable<HistoricalPrice> custom({
    Expression<String>? symbol,
    Expression<String>? dateKey,
    Expression<String>? closePrice,
    Expression<String>? currency,
    Expression<String>? source,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (symbol != null) 'symbol': symbol,
      if (dateKey != null) 'date_key': dateKey,
      if (closePrice != null) 'close_price': closePrice,
      if (currency != null) 'currency': currency,
      if (source != null) 'source': source,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HistoricalPricesCompanion copyWith(
      {Value<String>? symbol,
      Value<String>? dateKey,
      Value<String>? closePrice,
      Value<String>? currency,
      Value<String>? source,
      Value<int>? rowid}) {
    return HistoricalPricesCompanion(
      symbol: symbol ?? this.symbol,
      dateKey: dateKey ?? this.dateKey,
      closePrice: closePrice ?? this.closePrice,
      currency: currency ?? this.currency,
      source: source ?? this.source,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (closePrice.present) {
      map['close_price'] = Variable<String>(closePrice.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HistoricalPricesCompanion(')
          ..write('symbol: $symbol, ')
          ..write('dateKey: $dateKey, ')
          ..write('closePrice: $closePrice, ')
          ..write('currency: $currency, ')
          ..write('source: $source, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FxRatesTable extends FxRates with TableInfo<$FxRatesTable, FxRate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FxRatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _baseCurrencyMeta =
      const VerificationMeta('baseCurrency');
  @override
  late final GeneratedColumn<String> baseCurrency = GeneratedColumn<String>(
      'base_currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _quoteCurrencyMeta =
      const VerificationMeta('quoteCurrency');
  @override
  late final GeneratedColumn<String> quoteCurrency = GeneratedColumn<String>(
      'quote_currency', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateKeyMeta =
      const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
      'date_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _rateMeta = const VerificationMeta('rate');
  @override
  late final GeneratedColumn<String> rate = GeneratedColumn<String>(
      'rate', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [baseCurrency, quoteCurrency, dateKey, rate, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fx_rates';
  @override
  VerificationContext validateIntegrity(Insertable<FxRate> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('base_currency')) {
      context.handle(
          _baseCurrencyMeta,
          baseCurrency.isAcceptableOrUnknown(
              data['base_currency']!, _baseCurrencyMeta));
    } else if (isInserting) {
      context.missing(_baseCurrencyMeta);
    }
    if (data.containsKey('quote_currency')) {
      context.handle(
          _quoteCurrencyMeta,
          quoteCurrency.isAcceptableOrUnknown(
              data['quote_currency']!, _quoteCurrencyMeta));
    } else if (isInserting) {
      context.missing(_quoteCurrencyMeta);
    }
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta,
          dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('rate')) {
      context.handle(
          _rateMeta, rate.isAcceptableOrUnknown(data['rate']!, _rateMeta));
    } else if (isInserting) {
      context.missing(_rateMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey =>
      {baseCurrency, quoteCurrency, dateKey};
  @override
  FxRate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FxRate(
      baseCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}base_currency'])!,
      quoteCurrency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}quote_currency'])!,
      dateKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date_key'])!,
      rate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rate'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FxRatesTable createAlias(String alias) {
    return $FxRatesTable(attachedDatabase, alias);
  }
}

class FxRate extends DataClass implements Insertable<FxRate> {
  final String baseCurrency;
  final String quoteCurrency;
  final String dateKey;
  final String rate;
  final DateTime updatedAt;
  const FxRate(
      {required this.baseCurrency,
      required this.quoteCurrency,
      required this.dateKey,
      required this.rate,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['base_currency'] = Variable<String>(baseCurrency);
    map['quote_currency'] = Variable<String>(quoteCurrency);
    map['date_key'] = Variable<String>(dateKey);
    map['rate'] = Variable<String>(rate);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FxRatesCompanion toCompanion(bool nullToAbsent) {
    return FxRatesCompanion(
      baseCurrency: Value(baseCurrency),
      quoteCurrency: Value(quoteCurrency),
      dateKey: Value(dateKey),
      rate: Value(rate),
      updatedAt: Value(updatedAt),
    );
  }

  factory FxRate.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FxRate(
      baseCurrency: serializer.fromJson<String>(json['baseCurrency']),
      quoteCurrency: serializer.fromJson<String>(json['quoteCurrency']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      rate: serializer.fromJson<String>(json['rate']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'baseCurrency': serializer.toJson<String>(baseCurrency),
      'quoteCurrency': serializer.toJson<String>(quoteCurrency),
      'dateKey': serializer.toJson<String>(dateKey),
      'rate': serializer.toJson<String>(rate),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FxRate copyWith(
          {String? baseCurrency,
          String? quoteCurrency,
          String? dateKey,
          String? rate,
          DateTime? updatedAt}) =>
      FxRate(
        baseCurrency: baseCurrency ?? this.baseCurrency,
        quoteCurrency: quoteCurrency ?? this.quoteCurrency,
        dateKey: dateKey ?? this.dateKey,
        rate: rate ?? this.rate,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  FxRate copyWithCompanion(FxRatesCompanion data) {
    return FxRate(
      baseCurrency: data.baseCurrency.present
          ? data.baseCurrency.value
          : this.baseCurrency,
      quoteCurrency: data.quoteCurrency.present
          ? data.quoteCurrency.value
          : this.quoteCurrency,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      rate: data.rate.present ? data.rate.value : this.rate,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FxRate(')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('quoteCurrency: $quoteCurrency, ')
          ..write('dateKey: $dateKey, ')
          ..write('rate: $rate, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(baseCurrency, quoteCurrency, dateKey, rate, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FxRate &&
          other.baseCurrency == this.baseCurrency &&
          other.quoteCurrency == this.quoteCurrency &&
          other.dateKey == this.dateKey &&
          other.rate == this.rate &&
          other.updatedAt == this.updatedAt);
}

class FxRatesCompanion extends UpdateCompanion<FxRate> {
  final Value<String> baseCurrency;
  final Value<String> quoteCurrency;
  final Value<String> dateKey;
  final Value<String> rate;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FxRatesCompanion({
    this.baseCurrency = const Value.absent(),
    this.quoteCurrency = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.rate = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FxRatesCompanion.insert({
    required String baseCurrency,
    required String quoteCurrency,
    required String dateKey,
    required String rate,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : baseCurrency = Value(baseCurrency),
        quoteCurrency = Value(quoteCurrency),
        dateKey = Value(dateKey),
        rate = Value(rate);
  static Insertable<FxRate> custom({
    Expression<String>? baseCurrency,
    Expression<String>? quoteCurrency,
    Expression<String>? dateKey,
    Expression<String>? rate,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (baseCurrency != null) 'base_currency': baseCurrency,
      if (quoteCurrency != null) 'quote_currency': quoteCurrency,
      if (dateKey != null) 'date_key': dateKey,
      if (rate != null) 'rate': rate,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FxRatesCompanion copyWith(
      {Value<String>? baseCurrency,
      Value<String>? quoteCurrency,
      Value<String>? dateKey,
      Value<String>? rate,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return FxRatesCompanion(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      quoteCurrency: quoteCurrency ?? this.quoteCurrency,
      dateKey: dateKey ?? this.dateKey,
      rate: rate ?? this.rate,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (baseCurrency.present) {
      map['base_currency'] = Variable<String>(baseCurrency.value);
    }
    if (quoteCurrency.present) {
      map['quote_currency'] = Variable<String>(quoteCurrency.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (rate.present) {
      map['rate'] = Variable<String>(rate.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FxRatesCompanion(')
          ..write('baseCurrency: $baseCurrency, ')
          ..write('quoteCurrency: $quoteCurrency, ')
          ..write('dateKey: $dateKey, ')
          ..write('rate: $rate, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingCorporateActionsTable extends PendingCorporateActions
    with TableInfo<$PendingCorporateActionsTable, PendingCorporateAction> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingCorporateActionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _accountIdMeta =
      const VerificationMeta('accountId');
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
      'account_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES accounts (id) ON DELETE CASCADE'));
  static const VerificationMeta _assetIdMeta =
      const VerificationMeta('assetId');
  @override
  late final GeneratedColumn<String> assetId = GeneratedColumn<String>(
      'asset_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES assets (id) ON DELETE CASCADE'));
  static const VerificationMeta _actionTypeMeta =
      const VerificationMeta('actionType');
  @override
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
      'action_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _exDateMeta = const VerificationMeta('exDate');
  @override
  late final GeneratedColumn<DateTime> exDate = GeneratedColumn<DateTime>(
      'ex_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _payDateMeta =
      const VerificationMeta('payDate');
  @override
  late final GeneratedColumn<DateTime> payDate = GeneratedColumn<DateTime>(
      'pay_date', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _amountPerShareMeta =
      const VerificationMeta('amountPerShare');
  @override
  late final GeneratedColumn<String> amountPerShare = GeneratedColumn<String>(
      'amount_per_share', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _splitRatioMeta =
      const VerificationMeta('splitRatio');
  @override
  late final GeneratedColumn<String> splitRatio = GeneratedColumn<String>(
      'split_ratio', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('1'));
  static const VerificationMeta _heldQuantityOnExDateMeta =
      const VerificationMeta('heldQuantityOnExDate');
  @override
  late final GeneratedColumn<String> heldQuantityOnExDate =
      GeneratedColumn<String>('held_quantity_on_ex_date', aliasedName, false,
          type: DriftSqlType.string,
          requiredDuringInsert: false,
          defaultValue: const Constant('0'));
  static const VerificationMeta _estimatedGrossMeta =
      const VerificationMeta('estimatedGross');
  @override
  late final GeneratedColumn<String> estimatedGross = GeneratedColumn<String>(
      'estimated_gross', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _estimatedTaxMeta =
      const VerificationMeta('estimatedTax');
  @override
  late final GeneratedColumn<String> estimatedTax = GeneratedColumn<String>(
      'estimated_tax', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('0'));
  static const VerificationMeta _currencyMeta =
      const VerificationMeta('currency');
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
      'currency', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('USD'));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('pending'));
  static const VerificationMeta _externalKeyMeta =
      const VerificationMeta('externalKey');
  @override
  late final GeneratedColumn<String> externalKey = GeneratedColumn<String>(
      'external_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        accountId,
        assetId,
        actionType,
        exDate,
        payDate,
        amountPerShare,
        splitRatio,
        heldQuantityOnExDate,
        estimatedGross,
        estimatedTax,
        currency,
        status,
        externalKey,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_corporate_actions';
  @override
  VerificationContext validateIntegrity(
      Insertable<PendingCorporateAction> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(_accountIdMeta,
          accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta));
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('asset_id')) {
      context.handle(_assetIdMeta,
          assetId.isAcceptableOrUnknown(data['asset_id']!, _assetIdMeta));
    } else if (isInserting) {
      context.missing(_assetIdMeta);
    }
    if (data.containsKey('action_type')) {
      context.handle(
          _actionTypeMeta,
          actionType.isAcceptableOrUnknown(
              data['action_type']!, _actionTypeMeta));
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('ex_date')) {
      context.handle(_exDateMeta,
          exDate.isAcceptableOrUnknown(data['ex_date']!, _exDateMeta));
    } else if (isInserting) {
      context.missing(_exDateMeta);
    }
    if (data.containsKey('pay_date')) {
      context.handle(_payDateMeta,
          payDate.isAcceptableOrUnknown(data['pay_date']!, _payDateMeta));
    } else if (isInserting) {
      context.missing(_payDateMeta);
    }
    if (data.containsKey('amount_per_share')) {
      context.handle(
          _amountPerShareMeta,
          amountPerShare.isAcceptableOrUnknown(
              data['amount_per_share']!, _amountPerShareMeta));
    }
    if (data.containsKey('split_ratio')) {
      context.handle(
          _splitRatioMeta,
          splitRatio.isAcceptableOrUnknown(
              data['split_ratio']!, _splitRatioMeta));
    }
    if (data.containsKey('held_quantity_on_ex_date')) {
      context.handle(
          _heldQuantityOnExDateMeta,
          heldQuantityOnExDate.isAcceptableOrUnknown(
              data['held_quantity_on_ex_date']!, _heldQuantityOnExDateMeta));
    }
    if (data.containsKey('estimated_gross')) {
      context.handle(
          _estimatedGrossMeta,
          estimatedGross.isAcceptableOrUnknown(
              data['estimated_gross']!, _estimatedGrossMeta));
    }
    if (data.containsKey('estimated_tax')) {
      context.handle(
          _estimatedTaxMeta,
          estimatedTax.isAcceptableOrUnknown(
              data['estimated_tax']!, _estimatedTaxMeta));
    }
    if (data.containsKey('currency')) {
      context.handle(_currencyMeta,
          currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('external_key')) {
      context.handle(
          _externalKeyMeta,
          externalKey.isAcceptableOrUnknown(
              data['external_key']!, _externalKeyMeta));
    } else if (isInserting) {
      context.missing(_externalKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingCorporateAction map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingCorporateAction(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      accountId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}account_id'])!,
      assetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}asset_id'])!,
      actionType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action_type'])!,
      exDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}ex_date'])!,
      payDate: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}pay_date'])!,
      amountPerShare: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}amount_per_share'])!,
      splitRatio: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}split_ratio'])!,
      heldQuantityOnExDate: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}held_quantity_on_ex_date'])!,
      estimatedGross: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}estimated_gross'])!,
      estimatedTax: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}estimated_tax'])!,
      currency: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}currency'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      externalKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}external_key'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $PendingCorporateActionsTable createAlias(String alias) {
    return $PendingCorporateActionsTable(attachedDatabase, alias);
  }
}

class PendingCorporateAction extends DataClass
    implements Insertable<PendingCorporateAction> {
  final String id;
  final String accountId;
  final String assetId;
  final String actionType;
  final DateTime exDate;
  final DateTime payDate;
  final String amountPerShare;
  final String splitRatio;
  final String heldQuantityOnExDate;
  final String estimatedGross;
  final String estimatedTax;
  final String currency;
  final String status;
  final String externalKey;
  final DateTime createdAt;
  const PendingCorporateAction(
      {required this.id,
      required this.accountId,
      required this.assetId,
      required this.actionType,
      required this.exDate,
      required this.payDate,
      required this.amountPerShare,
      required this.splitRatio,
      required this.heldQuantityOnExDate,
      required this.estimatedGross,
      required this.estimatedTax,
      required this.currency,
      required this.status,
      required this.externalKey,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['asset_id'] = Variable<String>(assetId);
    map['action_type'] = Variable<String>(actionType);
    map['ex_date'] = Variable<DateTime>(exDate);
    map['pay_date'] = Variable<DateTime>(payDate);
    map['amount_per_share'] = Variable<String>(amountPerShare);
    map['split_ratio'] = Variable<String>(splitRatio);
    map['held_quantity_on_ex_date'] = Variable<String>(heldQuantityOnExDate);
    map['estimated_gross'] = Variable<String>(estimatedGross);
    map['estimated_tax'] = Variable<String>(estimatedTax);
    map['currency'] = Variable<String>(currency);
    map['status'] = Variable<String>(status);
    map['external_key'] = Variable<String>(externalKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PendingCorporateActionsCompanion toCompanion(bool nullToAbsent) {
    return PendingCorporateActionsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      assetId: Value(assetId),
      actionType: Value(actionType),
      exDate: Value(exDate),
      payDate: Value(payDate),
      amountPerShare: Value(amountPerShare),
      splitRatio: Value(splitRatio),
      heldQuantityOnExDate: Value(heldQuantityOnExDate),
      estimatedGross: Value(estimatedGross),
      estimatedTax: Value(estimatedTax),
      currency: Value(currency),
      status: Value(status),
      externalKey: Value(externalKey),
      createdAt: Value(createdAt),
    );
  }

  factory PendingCorporateAction.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingCorporateAction(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['accountId']),
      assetId: serializer.fromJson<String>(json['assetId']),
      actionType: serializer.fromJson<String>(json['actionType']),
      exDate: serializer.fromJson<DateTime>(json['exDate']),
      payDate: serializer.fromJson<DateTime>(json['payDate']),
      amountPerShare: serializer.fromJson<String>(json['amountPerShare']),
      splitRatio: serializer.fromJson<String>(json['splitRatio']),
      heldQuantityOnExDate:
          serializer.fromJson<String>(json['heldQuantityOnExDate']),
      estimatedGross: serializer.fromJson<String>(json['estimatedGross']),
      estimatedTax: serializer.fromJson<String>(json['estimatedTax']),
      currency: serializer.fromJson<String>(json['currency']),
      status: serializer.fromJson<String>(json['status']),
      externalKey: serializer.fromJson<String>(json['externalKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'accountId': serializer.toJson<String>(accountId),
      'assetId': serializer.toJson<String>(assetId),
      'actionType': serializer.toJson<String>(actionType),
      'exDate': serializer.toJson<DateTime>(exDate),
      'payDate': serializer.toJson<DateTime>(payDate),
      'amountPerShare': serializer.toJson<String>(amountPerShare),
      'splitRatio': serializer.toJson<String>(splitRatio),
      'heldQuantityOnExDate': serializer.toJson<String>(heldQuantityOnExDate),
      'estimatedGross': serializer.toJson<String>(estimatedGross),
      'estimatedTax': serializer.toJson<String>(estimatedTax),
      'currency': serializer.toJson<String>(currency),
      'status': serializer.toJson<String>(status),
      'externalKey': serializer.toJson<String>(externalKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PendingCorporateAction copyWith(
          {String? id,
          String? accountId,
          String? assetId,
          String? actionType,
          DateTime? exDate,
          DateTime? payDate,
          String? amountPerShare,
          String? splitRatio,
          String? heldQuantityOnExDate,
          String? estimatedGross,
          String? estimatedTax,
          String? currency,
          String? status,
          String? externalKey,
          DateTime? createdAt}) =>
      PendingCorporateAction(
        id: id ?? this.id,
        accountId: accountId ?? this.accountId,
        assetId: assetId ?? this.assetId,
        actionType: actionType ?? this.actionType,
        exDate: exDate ?? this.exDate,
        payDate: payDate ?? this.payDate,
        amountPerShare: amountPerShare ?? this.amountPerShare,
        splitRatio: splitRatio ?? this.splitRatio,
        heldQuantityOnExDate: heldQuantityOnExDate ?? this.heldQuantityOnExDate,
        estimatedGross: estimatedGross ?? this.estimatedGross,
        estimatedTax: estimatedTax ?? this.estimatedTax,
        currency: currency ?? this.currency,
        status: status ?? this.status,
        externalKey: externalKey ?? this.externalKey,
        createdAt: createdAt ?? this.createdAt,
      );
  PendingCorporateAction copyWithCompanion(
      PendingCorporateActionsCompanion data) {
    return PendingCorporateAction(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      assetId: data.assetId.present ? data.assetId.value : this.assetId,
      actionType:
          data.actionType.present ? data.actionType.value : this.actionType,
      exDate: data.exDate.present ? data.exDate.value : this.exDate,
      payDate: data.payDate.present ? data.payDate.value : this.payDate,
      amountPerShare: data.amountPerShare.present
          ? data.amountPerShare.value
          : this.amountPerShare,
      splitRatio:
          data.splitRatio.present ? data.splitRatio.value : this.splitRatio,
      heldQuantityOnExDate: data.heldQuantityOnExDate.present
          ? data.heldQuantityOnExDate.value
          : this.heldQuantityOnExDate,
      estimatedGross: data.estimatedGross.present
          ? data.estimatedGross.value
          : this.estimatedGross,
      estimatedTax: data.estimatedTax.present
          ? data.estimatedTax.value
          : this.estimatedTax,
      currency: data.currency.present ? data.currency.value : this.currency,
      status: data.status.present ? data.status.value : this.status,
      externalKey:
          data.externalKey.present ? data.externalKey.value : this.externalKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingCorporateAction(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('assetId: $assetId, ')
          ..write('actionType: $actionType, ')
          ..write('exDate: $exDate, ')
          ..write('payDate: $payDate, ')
          ..write('amountPerShare: $amountPerShare, ')
          ..write('splitRatio: $splitRatio, ')
          ..write('heldQuantityOnExDate: $heldQuantityOnExDate, ')
          ..write('estimatedGross: $estimatedGross, ')
          ..write('estimatedTax: $estimatedTax, ')
          ..write('currency: $currency, ')
          ..write('status: $status, ')
          ..write('externalKey: $externalKey, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      accountId,
      assetId,
      actionType,
      exDate,
      payDate,
      amountPerShare,
      splitRatio,
      heldQuantityOnExDate,
      estimatedGross,
      estimatedTax,
      currency,
      status,
      externalKey,
      createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingCorporateAction &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.assetId == this.assetId &&
          other.actionType == this.actionType &&
          other.exDate == this.exDate &&
          other.payDate == this.payDate &&
          other.amountPerShare == this.amountPerShare &&
          other.splitRatio == this.splitRatio &&
          other.heldQuantityOnExDate == this.heldQuantityOnExDate &&
          other.estimatedGross == this.estimatedGross &&
          other.estimatedTax == this.estimatedTax &&
          other.currency == this.currency &&
          other.status == this.status &&
          other.externalKey == this.externalKey &&
          other.createdAt == this.createdAt);
}

class PendingCorporateActionsCompanion
    extends UpdateCompanion<PendingCorporateAction> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> assetId;
  final Value<String> actionType;
  final Value<DateTime> exDate;
  final Value<DateTime> payDate;
  final Value<String> amountPerShare;
  final Value<String> splitRatio;
  final Value<String> heldQuantityOnExDate;
  final Value<String> estimatedGross;
  final Value<String> estimatedTax;
  final Value<String> currency;
  final Value<String> status;
  final Value<String> externalKey;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PendingCorporateActionsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.assetId = const Value.absent(),
    this.actionType = const Value.absent(),
    this.exDate = const Value.absent(),
    this.payDate = const Value.absent(),
    this.amountPerShare = const Value.absent(),
    this.splitRatio = const Value.absent(),
    this.heldQuantityOnExDate = const Value.absent(),
    this.estimatedGross = const Value.absent(),
    this.estimatedTax = const Value.absent(),
    this.currency = const Value.absent(),
    this.status = const Value.absent(),
    this.externalKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingCorporateActionsCompanion.insert({
    required String id,
    required String accountId,
    required String assetId,
    required String actionType,
    required DateTime exDate,
    required DateTime payDate,
    this.amountPerShare = const Value.absent(),
    this.splitRatio = const Value.absent(),
    this.heldQuantityOnExDate = const Value.absent(),
    this.estimatedGross = const Value.absent(),
    this.estimatedTax = const Value.absent(),
    this.currency = const Value.absent(),
    this.status = const Value.absent(),
    required String externalKey,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        accountId = Value(accountId),
        assetId = Value(assetId),
        actionType = Value(actionType),
        exDate = Value(exDate),
        payDate = Value(payDate),
        externalKey = Value(externalKey);
  static Insertable<PendingCorporateAction> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? assetId,
    Expression<String>? actionType,
    Expression<DateTime>? exDate,
    Expression<DateTime>? payDate,
    Expression<String>? amountPerShare,
    Expression<String>? splitRatio,
    Expression<String>? heldQuantityOnExDate,
    Expression<String>? estimatedGross,
    Expression<String>? estimatedTax,
    Expression<String>? currency,
    Expression<String>? status,
    Expression<String>? externalKey,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (assetId != null) 'asset_id': assetId,
      if (actionType != null) 'action_type': actionType,
      if (exDate != null) 'ex_date': exDate,
      if (payDate != null) 'pay_date': payDate,
      if (amountPerShare != null) 'amount_per_share': amountPerShare,
      if (splitRatio != null) 'split_ratio': splitRatio,
      if (heldQuantityOnExDate != null)
        'held_quantity_on_ex_date': heldQuantityOnExDate,
      if (estimatedGross != null) 'estimated_gross': estimatedGross,
      if (estimatedTax != null) 'estimated_tax': estimatedTax,
      if (currency != null) 'currency': currency,
      if (status != null) 'status': status,
      if (externalKey != null) 'external_key': externalKey,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingCorporateActionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? accountId,
      Value<String>? assetId,
      Value<String>? actionType,
      Value<DateTime>? exDate,
      Value<DateTime>? payDate,
      Value<String>? amountPerShare,
      Value<String>? splitRatio,
      Value<String>? heldQuantityOnExDate,
      Value<String>? estimatedGross,
      Value<String>? estimatedTax,
      Value<String>? currency,
      Value<String>? status,
      Value<String>? externalKey,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return PendingCorporateActionsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      assetId: assetId ?? this.assetId,
      actionType: actionType ?? this.actionType,
      exDate: exDate ?? this.exDate,
      payDate: payDate ?? this.payDate,
      amountPerShare: amountPerShare ?? this.amountPerShare,
      splitRatio: splitRatio ?? this.splitRatio,
      heldQuantityOnExDate: heldQuantityOnExDate ?? this.heldQuantityOnExDate,
      estimatedGross: estimatedGross ?? this.estimatedGross,
      estimatedTax: estimatedTax ?? this.estimatedTax,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      externalKey: externalKey ?? this.externalKey,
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
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (assetId.present) {
      map['asset_id'] = Variable<String>(assetId.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (exDate.present) {
      map['ex_date'] = Variable<DateTime>(exDate.value);
    }
    if (payDate.present) {
      map['pay_date'] = Variable<DateTime>(payDate.value);
    }
    if (amountPerShare.present) {
      map['amount_per_share'] = Variable<String>(amountPerShare.value);
    }
    if (splitRatio.present) {
      map['split_ratio'] = Variable<String>(splitRatio.value);
    }
    if (heldQuantityOnExDate.present) {
      map['held_quantity_on_ex_date'] =
          Variable<String>(heldQuantityOnExDate.value);
    }
    if (estimatedGross.present) {
      map['estimated_gross'] = Variable<String>(estimatedGross.value);
    }
    if (estimatedTax.present) {
      map['estimated_tax'] = Variable<String>(estimatedTax.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (externalKey.present) {
      map['external_key'] = Variable<String>(externalKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingCorporateActionsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('assetId: $assetId, ')
          ..write('actionType: $actionType, ')
          ..write('exDate: $exDate, ')
          ..write('payDate: $payDate, ')
          ..write('amountPerShare: $amountPerShare, ')
          ..write('splitRatio: $splitRatio, ')
          ..write('heldQuantityOnExDate: $heldQuantityOnExDate, ')
          ..write('estimatedGross: $estimatedGross, ')
          ..write('estimatedTax: $estimatedTax, ')
          ..write('currency: $currency, ')
          ..write('status: $status, ')
          ..write('externalKey: $externalKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CsvTemplatesTable extends CsvTemplates
    with TableInfo<$CsvTemplatesTable, CsvTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CsvTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _columnMappingJsonMeta =
      const VerificationMeta('columnMappingJson');
  @override
  late final GeneratedColumn<String> columnMappingJson =
      GeneratedColumn<String>('column_mapping_json', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, columnMappingJson, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'csv_templates';
  @override
  VerificationContext validateIntegrity(Insertable<CsvTemplate> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('column_mapping_json')) {
      context.handle(
          _columnMappingJsonMeta,
          columnMappingJson.isAcceptableOrUnknown(
              data['column_mapping_json']!, _columnMappingJsonMeta));
    } else if (isInserting) {
      context.missing(_columnMappingJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CsvTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CsvTemplate(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      columnMappingJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}column_mapping_json'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $CsvTemplatesTable createAlias(String alias) {
    return $CsvTemplatesTable(attachedDatabase, alias);
  }
}

class CsvTemplate extends DataClass implements Insertable<CsvTemplate> {
  final String id;
  final String name;
  final String columnMappingJson;
  final DateTime createdAt;
  const CsvTemplate(
      {required this.id,
      required this.name,
      required this.columnMappingJson,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['column_mapping_json'] = Variable<String>(columnMappingJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CsvTemplatesCompanion toCompanion(bool nullToAbsent) {
    return CsvTemplatesCompanion(
      id: Value(id),
      name: Value(name),
      columnMappingJson: Value(columnMappingJson),
      createdAt: Value(createdAt),
    );
  }

  factory CsvTemplate.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CsvTemplate(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      columnMappingJson: serializer.fromJson<String>(json['columnMappingJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'columnMappingJson': serializer.toJson<String>(columnMappingJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CsvTemplate copyWith(
          {String? id,
          String? name,
          String? columnMappingJson,
          DateTime? createdAt}) =>
      CsvTemplate(
        id: id ?? this.id,
        name: name ?? this.name,
        columnMappingJson: columnMappingJson ?? this.columnMappingJson,
        createdAt: createdAt ?? this.createdAt,
      );
  CsvTemplate copyWithCompanion(CsvTemplatesCompanion data) {
    return CsvTemplate(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      columnMappingJson: data.columnMappingJson.present
          ? data.columnMappingJson.value
          : this.columnMappingJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CsvTemplate(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('columnMappingJson: $columnMappingJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, columnMappingJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CsvTemplate &&
          other.id == this.id &&
          other.name == this.name &&
          other.columnMappingJson == this.columnMappingJson &&
          other.createdAt == this.createdAt);
}

class CsvTemplatesCompanion extends UpdateCompanion<CsvTemplate> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> columnMappingJson;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CsvTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.columnMappingJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CsvTemplatesCompanion.insert({
    required String id,
    required String name,
    required String columnMappingJson,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        columnMappingJson = Value(columnMappingJson);
  static Insertable<CsvTemplate> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? columnMappingJson,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (columnMappingJson != null) 'column_mapping_json': columnMappingJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CsvTemplatesCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<String>? columnMappingJson,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return CsvTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      columnMappingJson: columnMappingJson ?? this.columnMappingJson,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (columnMappingJson.present) {
      map['column_mapping_json'] = Variable<String>(columnMappingJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CsvTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('columnMappingJson: $columnMappingJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AccountsTable accounts = $AccountsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $AccountCategoriesTable accountCategories =
      $AccountCategoriesTable(this);
  late final $AssetsTable assets = $AssetsTable(this);
  late final $HoldingCategoriesTable holdingCategories =
      $HoldingCategoriesTable(this);
  late final $ActivitiesTable activities = $ActivitiesTable(this);
  late final $ActivityCategoriesTable activityCategories =
      $ActivityCategoriesTable(this);
  late final $PriceQuotesTable priceQuotes = $PriceQuotesTable(this);
  late final $HistoricalPricesTable historicalPrices =
      $HistoricalPricesTable(this);
  late final $FxRatesTable fxRates = $FxRatesTable(this);
  late final $PendingCorporateActionsTable pendingCorporateActions =
      $PendingCorporateActionsTable(this);
  late final $CsvTemplatesTable csvTemplates = $CsvTemplatesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        accounts,
        categories,
        accountCategories,
        assets,
        holdingCategories,
        activities,
        activityCategories,
        priceQuotes,
        historicalPrices,
        fxRates,
        pendingCorporateActions,
        csvTemplates
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('accounts',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('account_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('categories',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('account_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('accounts',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('holding_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('assets',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('holding_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('categories',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('holding_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('accounts',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activities', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('accounts',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activities', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('assets',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activities', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('assets',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activities', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('activities',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activity_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('categories',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('activity_categories', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('accounts',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('pending_corporate_actions', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('assets',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('pending_corporate_actions', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$AccountsTableCreateCompanionBuilder = AccountsCompanion Function({
  required String id,
  required String name,
  Value<String> accountType,
  Value<String> defaultCurrency,
  Value<String> iconName,
  Value<int> colorValue,
  Value<String> costBasisMethod,
  Value<String> dividendBehavior,
  Value<bool> defaultDrip,
  Value<String> defaultTaxRate,
  Value<String> notes,
  Value<int> sortOrder,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$AccountsTableUpdateCompanionBuilder = AccountsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> accountType,
  Value<String> defaultCurrency,
  Value<String> iconName,
  Value<int> colorValue,
  Value<String> costBasisMethod,
  Value<String> dividendBehavior,
  Value<bool> defaultDrip,
  Value<String> defaultTaxRate,
  Value<String> notes,
  Value<int> sortOrder,
  Value<bool> isArchived,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$AccountsTableReferences
    extends BaseReferences<_$AppDatabase, $AccountsTable, Account> {
  $$AccountsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AccountCategoriesTable, List<AccountCategory>>
      _accountCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.accountCategories,
              aliasName: 'accounts__id__account_categories__account_id');

  $$AccountCategoriesTableProcessedTableManager get accountCategoriesRefs {
    final manager = $$AccountCategoriesTableTableManager(
            $_db, $_db.accountCategories)
        .filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_accountCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$HoldingCategoriesTable, List<HoldingCategory>>
      _holdingCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.holdingCategories,
              aliasName: 'accounts__id__holding_categories__account_id');

  $$HoldingCategoriesTableProcessedTableManager get holdingCategoriesRefs {
    final manager = $$HoldingCategoriesTableTableManager(
            $_db, $_db.holdingCategories)
        .filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_holdingCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PendingCorporateActionsTable,
      List<PendingCorporateAction>> _pendingCorporateActionsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.pendingCorporateActions,
          aliasName: 'accounts__id__pending_corporate_actions__account_id');

  $$PendingCorporateActionsTableProcessedTableManager
      get pendingCorporateActionsRefs {
    final manager = $$PendingCorporateActionsTableTableManager(
            $_db, $_db.pendingCorporateActions)
        .filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_pendingCorporateActionsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$AccountsTableFilterComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultCurrency => $composableBuilder(
      column: $table.defaultCurrency,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get costBasisMethod => $composableBuilder(
      column: $table.costBasisMethod,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dividendBehavior => $composableBuilder(
      column: $table.dividendBehavior,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get defaultDrip => $composableBuilder(
      column: $table.defaultDrip, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> accountCategoriesRefs(
      Expression<bool> Function($$AccountCategoriesTableFilterComposer f) f) {
    final $$AccountCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.accountCategories,
        getReferencedColumn: (t) => t.accountId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.accountCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> holdingCategoriesRefs(
      Expression<bool> Function($$HoldingCategoriesTableFilterComposer f) f) {
    final $$HoldingCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.holdingCategories,
        getReferencedColumn: (t) => t.accountId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HoldingCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.holdingCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> pendingCorporateActionsRefs(
      Expression<bool> Function($$PendingCorporateActionsTableFilterComposer f)
          f) {
    final $$PendingCorporateActionsTableFilterComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.pendingCorporateActions,
            getReferencedColumn: (t) => t.accountId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PendingCorporateActionsTableFilterComposer(
                  $db: $db,
                  $table: $db.pendingCorporateActions,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$AccountsTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
  $$AccountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultCurrency => $composableBuilder(
      column: $table.defaultCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get costBasisMethod => $composableBuilder(
      column: $table.costBasisMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dividendBehavior => $composableBuilder(
      column: $table.dividendBehavior,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get defaultDrip => $composableBuilder(
      column: $table.defaultDrip, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sortOrder => $composableBuilder(
      column: $table.sortOrder, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$AccountsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountsTable> {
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

  GeneratedColumn<String> get accountType => $composableBuilder(
      column: $table.accountType, builder: (column) => column);

  GeneratedColumn<String> get defaultCurrency => $composableBuilder(
      column: $table.defaultCurrency, builder: (column) => column);

  GeneratedColumn<String> get iconName =>
      $composableBuilder(column: $table.iconName, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<String> get costBasisMethod => $composableBuilder(
      column: $table.costBasisMethod, builder: (column) => column);

  GeneratedColumn<String> get dividendBehavior => $composableBuilder(
      column: $table.dividendBehavior, builder: (column) => column);

  GeneratedColumn<bool> get defaultDrip => $composableBuilder(
      column: $table.defaultDrip, builder: (column) => column);

  GeneratedColumn<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> accountCategoriesRefs<T extends Object>(
      Expression<T> Function($$AccountCategoriesTableAnnotationComposer a) f) {
    final $$AccountCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.accountCategories,
            getReferencedColumn: (t) => t.accountId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$AccountCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.accountCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> holdingCategoriesRefs<T extends Object>(
      Expression<T> Function($$HoldingCategoriesTableAnnotationComposer a) f) {
    final $$HoldingCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.holdingCategories,
            getReferencedColumn: (t) => t.accountId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$HoldingCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.holdingCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> pendingCorporateActionsRefs<T extends Object>(
      Expression<T> Function($$PendingCorporateActionsTableAnnotationComposer a)
          f) {
    final $$PendingCorporateActionsTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.pendingCorporateActions,
            getReferencedColumn: (t) => t.accountId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PendingCorporateActionsTableAnnotationComposer(
                  $db: $db,
                  $table: $db.pendingCorporateActions,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$AccountsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AccountsTable,
    Account,
    $$AccountsTableFilterComposer,
    $$AccountsTableOrderingComposer,
    $$AccountsTableAnnotationComposer,
    $$AccountsTableCreateCompanionBuilder,
    $$AccountsTableUpdateCompanionBuilder,
    (Account, $$AccountsTableReferences),
    Account,
    PrefetchHooks Function(
        {bool accountCategoriesRefs,
        bool holdingCategoriesRefs,
        bool pendingCorporateActionsRefs})> {
  $$AccountsTableTableManager(_$AppDatabase db, $AccountsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> accountType = const Value.absent(),
            Value<String> defaultCurrency = const Value.absent(),
            Value<String> iconName = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> costBasisMethod = const Value.absent(),
            Value<String> dividendBehavior = const Value.absent(),
            Value<bool> defaultDrip = const Value.absent(),
            Value<String> defaultTaxRate = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountsCompanion(
            id: id,
            name: name,
            accountType: accountType,
            defaultCurrency: defaultCurrency,
            iconName: iconName,
            colorValue: colorValue,
            costBasisMethod: costBasisMethod,
            dividendBehavior: dividendBehavior,
            defaultDrip: defaultDrip,
            defaultTaxRate: defaultTaxRate,
            notes: notes,
            sortOrder: sortOrder,
            isArchived: isArchived,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String> accountType = const Value.absent(),
            Value<String> defaultCurrency = const Value.absent(),
            Value<String> iconName = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> costBasisMethod = const Value.absent(),
            Value<String> dividendBehavior = const Value.absent(),
            Value<bool> defaultDrip = const Value.absent(),
            Value<String> defaultTaxRate = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<int> sortOrder = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountsCompanion.insert(
            id: id,
            name: name,
            accountType: accountType,
            defaultCurrency: defaultCurrency,
            iconName: iconName,
            colorValue: colorValue,
            costBasisMethod: costBasisMethod,
            dividendBehavior: dividendBehavior,
            defaultDrip: defaultDrip,
            defaultTaxRate: defaultTaxRate,
            notes: notes,
            sortOrder: sortOrder,
            isArchived: isArchived,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AccountsTable, Account>(table),
                    $$AccountsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {accountCategoriesRefs = false,
              holdingCategoriesRefs = false,
              pendingCorporateActionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (accountCategoriesRefs) db.accountCategories,
                if (holdingCategoriesRefs) db.holdingCategories,
                if (pendingCorporateActionsRefs) db.pendingCorporateActions
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (accountCategoriesRefs)
                    await $_getPrefetchedDataByColumns<Account, $AccountsTable,
                            AccountCategory, $AccountCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$AccountsTableReferences
                            ._accountCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AccountsTableReferences(db, table, p0)
                                .accountCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'account_id',
                        typedResults: items),
                  if (holdingCategoriesRefs)
                    await $_getPrefetchedDataByColumns<Account, $AccountsTable,
                            HoldingCategory, $HoldingCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$AccountsTableReferences
                            ._holdingCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AccountsTableReferences(db, table, p0)
                                .holdingCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'account_id',
                        typedResults: items),
                  if (pendingCorporateActionsRefs)
                    await $_getPrefetchedDataByColumns<
                            Account,
                            $AccountsTable,
                            PendingCorporateAction,
                            $PendingCorporateActionsTable>(
                        currentTable: table,
                        referencedTable: $$AccountsTableReferences
                            ._pendingCorporateActionsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AccountsTableReferences(db, table, p0)
                                .pendingCorporateActionsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'account_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$AccountsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AccountsTable,
    Account,
    $$AccountsTableFilterComposer,
    $$AccountsTableOrderingComposer,
    $$AccountsTableAnnotationComposer,
    $$AccountsTableCreateCompanionBuilder,
    $$AccountsTableUpdateCompanionBuilder,
    (Account, $$AccountsTableReferences),
    Account,
    PrefetchHooks Function(
        {bool accountCategoriesRefs,
        bool holdingCategoriesRefs,
        bool pendingCorporateActionsRefs})>;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required String id,
  required String name,
  Value<String> iconName,
  Value<int> colorValue,
  Value<String> scope,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> iconName,
  Value<int> colorValue,
  Value<String> scope,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$AccountCategoriesTable, List<AccountCategory>>
      _accountCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.accountCategories,
              aliasName: 'categories__id__account_categories__category_id');

  $$AccountCategoriesTableProcessedTableManager get accountCategoriesRefs {
    final manager = $$AccountCategoriesTableTableManager(
            $_db, $_db.accountCategories)
        .filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_accountCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$HoldingCategoriesTable, List<HoldingCategory>>
      _holdingCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.holdingCategories,
              aliasName: 'categories__id__holding_categories__category_id');

  $$HoldingCategoriesTableProcessedTableManager get holdingCategoriesRefs {
    final manager = $$HoldingCategoriesTableTableManager(
            $_db, $_db.holdingCategories)
        .filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_holdingCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ActivityCategoriesTable, List<ActivityCategory>>
      _activityCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.activityCategories,
              aliasName: 'categories__id__activity_categories__category_id');

  $$ActivityCategoriesTableProcessedTableManager get activityCategoriesRefs {
    final manager = $$ActivityCategoriesTableTableManager(
            $_db, $_db.activityCategories)
        .filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_activityCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get scope => $composableBuilder(
      column: $table.scope, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> accountCategoriesRefs(
      Expression<bool> Function($$AccountCategoriesTableFilterComposer f) f) {
    final $$AccountCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.accountCategories,
        getReferencedColumn: (t) => t.categoryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.accountCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> holdingCategoriesRefs(
      Expression<bool> Function($$HoldingCategoriesTableFilterComposer f) f) {
    final $$HoldingCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.holdingCategories,
        getReferencedColumn: (t) => t.categoryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HoldingCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.holdingCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> activityCategoriesRefs(
      Expression<bool> Function($$ActivityCategoriesTableFilterComposer f) f) {
    final $$ActivityCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.activityCategories,
        getReferencedColumn: (t) => t.categoryId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivityCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.activityCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get iconName => $composableBuilder(
      column: $table.iconName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get scope => $composableBuilder(
      column: $table.scope, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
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

  GeneratedColumn<String> get iconName =>
      $composableBuilder(column: $table.iconName, builder: (column) => column);

  GeneratedColumn<int> get colorValue => $composableBuilder(
      column: $table.colorValue, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> accountCategoriesRefs<T extends Object>(
      Expression<T> Function($$AccountCategoriesTableAnnotationComposer a) f) {
    final $$AccountCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.accountCategories,
            getReferencedColumn: (t) => t.categoryId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$AccountCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.accountCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> holdingCategoriesRefs<T extends Object>(
      Expression<T> Function($$HoldingCategoriesTableAnnotationComposer a) f) {
    final $$HoldingCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.holdingCategories,
            getReferencedColumn: (t) => t.categoryId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$HoldingCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.holdingCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> activityCategoriesRefs<T extends Object>(
      Expression<T> Function($$ActivityCategoriesTableAnnotationComposer a) f) {
    final $$ActivityCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.activityCategories,
            getReferencedColumn: (t) => t.categoryId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$ActivityCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.activityCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$CategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CategoriesTable,
    Category,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (Category, $$CategoriesTableReferences),
    Category,
    PrefetchHooks Function(
        {bool accountCategoriesRefs,
        bool holdingCategoriesRefs,
        bool activityCategoriesRefs})> {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> iconName = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> scope = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion(
            id: id,
            name: name,
            iconName: iconName,
            colorValue: colorValue,
            scope: scope,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<String> iconName = const Value.absent(),
            Value<int> colorValue = const Value.absent(),
            Value<String> scope = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CategoriesCompanion.insert(
            id: id,
            name: name,
            iconName: iconName,
            colorValue: colorValue,
            scope: scope,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CategoriesTable, Category>(table),
                    $$CategoriesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {accountCategoriesRefs = false,
              holdingCategoriesRefs = false,
              activityCategoriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (accountCategoriesRefs) db.accountCategories,
                if (holdingCategoriesRefs) db.holdingCategories,
                if (activityCategoriesRefs) db.activityCategories
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (accountCategoriesRefs)
                    await $_getPrefetchedDataByColumns<
                            Category,
                            $CategoriesTable,
                            AccountCategory,
                            $AccountCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$CategoriesTableReferences
                            ._accountCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$CategoriesTableReferences(db, table, p0)
                                .accountCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'category_id',
                        typedResults: items),
                  if (holdingCategoriesRefs)
                    await $_getPrefetchedDataByColumns<
                            Category,
                            $CategoriesTable,
                            HoldingCategory,
                            $HoldingCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$CategoriesTableReferences
                            ._holdingCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$CategoriesTableReferences(db, table, p0)
                                .holdingCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'category_id',
                        typedResults: items),
                  if (activityCategoriesRefs)
                    await $_getPrefetchedDataByColumns<
                            Category,
                            $CategoriesTable,
                            ActivityCategory,
                            $ActivityCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$CategoriesTableReferences
                            ._activityCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$CategoriesTableReferences(db, table, p0)
                                .activityCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'category_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$CategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CategoriesTable,
    Category,
    $$CategoriesTableFilterComposer,
    $$CategoriesTableOrderingComposer,
    $$CategoriesTableAnnotationComposer,
    $$CategoriesTableCreateCompanionBuilder,
    $$CategoriesTableUpdateCompanionBuilder,
    (Category, $$CategoriesTableReferences),
    Category,
    PrefetchHooks Function(
        {bool accountCategoriesRefs,
        bool holdingCategoriesRefs,
        bool activityCategoriesRefs})>;
typedef $$AccountCategoriesTableCreateCompanionBuilder
    = AccountCategoriesCompanion Function({
  required String accountId,
  required String categoryId,
  Value<int> rowid,
});
typedef $$AccountCategoriesTableUpdateCompanionBuilder
    = AccountCategoriesCompanion Function({
  Value<String> accountId,
  Value<String> categoryId,
  Value<int> rowid,
});

final class $$AccountCategoriesTableReferences extends BaseReferences<
    _$AppDatabase, $AccountCategoriesTable, AccountCategory> {
  $$AccountCategoriesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('account_categories__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) => db.categories
      .createAlias('account_categories__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager($_db, $_db.categories)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$AccountCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $AccountCategoriesTable> {
  $$AccountCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableFilterComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableFilterComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AccountCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $AccountCategoriesTable> {
  $$AccountCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableOrderingComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableOrderingComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AccountCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AccountCategoriesTable> {
  $$AccountCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableAnnotationComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableAnnotationComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$AccountCategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AccountCategoriesTable,
    AccountCategory,
    $$AccountCategoriesTableFilterComposer,
    $$AccountCategoriesTableOrderingComposer,
    $$AccountCategoriesTableAnnotationComposer,
    $$AccountCategoriesTableCreateCompanionBuilder,
    $$AccountCategoriesTableUpdateCompanionBuilder,
    (AccountCategory, $$AccountCategoriesTableReferences),
    AccountCategory,
    PrefetchHooks Function({bool accountId, bool categoryId})> {
  $$AccountCategoriesTableTableManager(
      _$AppDatabase db, $AccountCategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AccountCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AccountCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AccountCategoriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> accountId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountCategoriesCompanion(
            accountId: accountId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String accountId,
            required String categoryId,
            Value<int> rowid = const Value.absent(),
          }) =>
              AccountCategoriesCompanion.insert(
            accountId: accountId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AccountCategoriesTable, AccountCategory>(
                        table),
                    $$AccountCategoriesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({accountId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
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
                      dynamic>>(state) {
                if (accountId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.accountId,
                    referencedTable:
                        $$AccountCategoriesTableReferences._accountIdTable(db),
                    referencedColumn: $$AccountCategoriesTableReferences
                        ._accountIdTable(db)
                        .id,
                  ) as T;
                }
                if (categoryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.categoryId,
                    referencedTable:
                        $$AccountCategoriesTableReferences._categoryIdTable(db),
                    referencedColumn: $$AccountCategoriesTableReferences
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
        ));
}

typedef $$AccountCategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AccountCategoriesTable,
    AccountCategory,
    $$AccountCategoriesTableFilterComposer,
    $$AccountCategoriesTableOrderingComposer,
    $$AccountCategoriesTableAnnotationComposer,
    $$AccountCategoriesTableCreateCompanionBuilder,
    $$AccountCategoriesTableUpdateCompanionBuilder,
    (AccountCategory, $$AccountCategoriesTableReferences),
    AccountCategory,
    PrefetchHooks Function({bool accountId, bool categoryId})>;
typedef $$AssetsTableCreateCompanionBuilder = AssetsCompanion Function({
  required String id,
  required String symbol,
  required String name,
  required String assetClass,
  Value<String> subType,
  Value<String> currency,
  Value<String> exchange,
  Value<String> sector,
  Value<String?> sectorWeightsJson,
  Value<bool> manualSectorOverride,
  Value<String?> metalCode,
  Value<String> defaultPurity,
  Value<String> defaultWeightUnit,
  Value<String?> coingeckoId,
  Value<String?> krakenSymbol,
  Value<String?> defaultTaxRate,
  Value<String> notes,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$AssetsTableUpdateCompanionBuilder = AssetsCompanion Function({
  Value<String> id,
  Value<String> symbol,
  Value<String> name,
  Value<String> assetClass,
  Value<String> subType,
  Value<String> currency,
  Value<String> exchange,
  Value<String> sector,
  Value<String?> sectorWeightsJson,
  Value<bool> manualSectorOverride,
  Value<String?> metalCode,
  Value<String> defaultPurity,
  Value<String> defaultWeightUnit,
  Value<String?> coingeckoId,
  Value<String?> krakenSymbol,
  Value<String?> defaultTaxRate,
  Value<String> notes,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$AssetsTableReferences
    extends BaseReferences<_$AppDatabase, $AssetsTable, Asset> {
  $$AssetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$HoldingCategoriesTable, List<HoldingCategory>>
      _holdingCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.holdingCategories,
              aliasName: 'assets__id__holding_categories__asset_id');

  $$HoldingCategoriesTableProcessedTableManager get holdingCategoriesRefs {
    final manager =
        $$HoldingCategoriesTableTableManager($_db, $_db.holdingCategories)
            .filter((f) => f.assetId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_holdingCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PendingCorporateActionsTable,
      List<PendingCorporateAction>> _pendingCorporateActionsRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.pendingCorporateActions,
          aliasName: 'assets__id__pending_corporate_actions__asset_id');

  $$PendingCorporateActionsTableProcessedTableManager
      get pendingCorporateActionsRefs {
    final manager = $$PendingCorporateActionsTableTableManager(
            $_db, $_db.pendingCorporateActions)
        .filter((f) => f.assetId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_pendingCorporateActionsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$AssetsTableFilterComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get subType => $composableBuilder(
      column: $table.subType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exchange => $composableBuilder(
      column: $table.exchange, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sector => $composableBuilder(
      column: $table.sector, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sectorWeightsJson => $composableBuilder(
      column: $table.sectorWeightsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get manualSectorOverride => $composableBuilder(
      column: $table.manualSectorOverride,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get metalCode => $composableBuilder(
      column: $table.metalCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultPurity => $composableBuilder(
      column: $table.defaultPurity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultWeightUnit => $composableBuilder(
      column: $table.defaultWeightUnit,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get coingeckoId => $composableBuilder(
      column: $table.coingeckoId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get krakenSymbol => $composableBuilder(
      column: $table.krakenSymbol, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> holdingCategoriesRefs(
      Expression<bool> Function($$HoldingCategoriesTableFilterComposer f) f) {
    final $$HoldingCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.holdingCategories,
        getReferencedColumn: (t) => t.assetId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$HoldingCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.holdingCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> pendingCorporateActionsRefs(
      Expression<bool> Function($$PendingCorporateActionsTableFilterComposer f)
          f) {
    final $$PendingCorporateActionsTableFilterComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.pendingCorporateActions,
            getReferencedColumn: (t) => t.assetId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PendingCorporateActionsTableFilterComposer(
                  $db: $db,
                  $table: $db.pendingCorporateActions,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$AssetsTableOrderingComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get subType => $composableBuilder(
      column: $table.subType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exchange => $composableBuilder(
      column: $table.exchange, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sector => $composableBuilder(
      column: $table.sector, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sectorWeightsJson => $composableBuilder(
      column: $table.sectorWeightsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get manualSectorOverride => $composableBuilder(
      column: $table.manualSectorOverride,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get metalCode => $composableBuilder(
      column: $table.metalCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultPurity => $composableBuilder(
      column: $table.defaultPurity,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultWeightUnit => $composableBuilder(
      column: $table.defaultWeightUnit,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get coingeckoId => $composableBuilder(
      column: $table.coingeckoId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get krakenSymbol => $composableBuilder(
      column: $table.krakenSymbol,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$AssetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AssetsTable> {
  $$AssetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get assetClass => $composableBuilder(
      column: $table.assetClass, builder: (column) => column);

  GeneratedColumn<String> get subType =>
      $composableBuilder(column: $table.subType, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get exchange =>
      $composableBuilder(column: $table.exchange, builder: (column) => column);

  GeneratedColumn<String> get sector =>
      $composableBuilder(column: $table.sector, builder: (column) => column);

  GeneratedColumn<String> get sectorWeightsJson => $composableBuilder(
      column: $table.sectorWeightsJson, builder: (column) => column);

  GeneratedColumn<bool> get manualSectorOverride => $composableBuilder(
      column: $table.manualSectorOverride, builder: (column) => column);

  GeneratedColumn<String> get metalCode =>
      $composableBuilder(column: $table.metalCode, builder: (column) => column);

  GeneratedColumn<String> get defaultPurity => $composableBuilder(
      column: $table.defaultPurity, builder: (column) => column);

  GeneratedColumn<String> get defaultWeightUnit => $composableBuilder(
      column: $table.defaultWeightUnit, builder: (column) => column);

  GeneratedColumn<String> get coingeckoId => $composableBuilder(
      column: $table.coingeckoId, builder: (column) => column);

  GeneratedColumn<String> get krakenSymbol => $composableBuilder(
      column: $table.krakenSymbol, builder: (column) => column);

  GeneratedColumn<String> get defaultTaxRate => $composableBuilder(
      column: $table.defaultTaxRate, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> holdingCategoriesRefs<T extends Object>(
      Expression<T> Function($$HoldingCategoriesTableAnnotationComposer a) f) {
    final $$HoldingCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.holdingCategories,
            getReferencedColumn: (t) => t.assetId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$HoldingCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.holdingCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }

  Expression<T> pendingCorporateActionsRefs<T extends Object>(
      Expression<T> Function($$PendingCorporateActionsTableAnnotationComposer a)
          f) {
    final $$PendingCorporateActionsTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.pendingCorporateActions,
            getReferencedColumn: (t) => t.assetId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$PendingCorporateActionsTableAnnotationComposer(
                  $db: $db,
                  $table: $db.pendingCorporateActions,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$AssetsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AssetsTable,
    Asset,
    $$AssetsTableFilterComposer,
    $$AssetsTableOrderingComposer,
    $$AssetsTableAnnotationComposer,
    $$AssetsTableCreateCompanionBuilder,
    $$AssetsTableUpdateCompanionBuilder,
    (Asset, $$AssetsTableReferences),
    Asset,
    PrefetchHooks Function(
        {bool holdingCategoriesRefs, bool pendingCorporateActionsRefs})> {
  $$AssetsTableTableManager(_$AppDatabase db, $AssetsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AssetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AssetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AssetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> symbol = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> assetClass = const Value.absent(),
            Value<String> subType = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> exchange = const Value.absent(),
            Value<String> sector = const Value.absent(),
            Value<String?> sectorWeightsJson = const Value.absent(),
            Value<bool> manualSectorOverride = const Value.absent(),
            Value<String?> metalCode = const Value.absent(),
            Value<String> defaultPurity = const Value.absent(),
            Value<String> defaultWeightUnit = const Value.absent(),
            Value<String?> coingeckoId = const Value.absent(),
            Value<String?> krakenSymbol = const Value.absent(),
            Value<String?> defaultTaxRate = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetsCompanion(
            id: id,
            symbol: symbol,
            name: name,
            assetClass: assetClass,
            subType: subType,
            currency: currency,
            exchange: exchange,
            sector: sector,
            sectorWeightsJson: sectorWeightsJson,
            manualSectorOverride: manualSectorOverride,
            metalCode: metalCode,
            defaultPurity: defaultPurity,
            defaultWeightUnit: defaultWeightUnit,
            coingeckoId: coingeckoId,
            krakenSymbol: krakenSymbol,
            defaultTaxRate: defaultTaxRate,
            notes: notes,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String symbol,
            required String name,
            required String assetClass,
            Value<String> subType = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> exchange = const Value.absent(),
            Value<String> sector = const Value.absent(),
            Value<String?> sectorWeightsJson = const Value.absent(),
            Value<bool> manualSectorOverride = const Value.absent(),
            Value<String?> metalCode = const Value.absent(),
            Value<String> defaultPurity = const Value.absent(),
            Value<String> defaultWeightUnit = const Value.absent(),
            Value<String?> coingeckoId = const Value.absent(),
            Value<String?> krakenSymbol = const Value.absent(),
            Value<String?> defaultTaxRate = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AssetsCompanion.insert(
            id: id,
            symbol: symbol,
            name: name,
            assetClass: assetClass,
            subType: subType,
            currency: currency,
            exchange: exchange,
            sector: sector,
            sectorWeightsJson: sectorWeightsJson,
            manualSectorOverride: manualSectorOverride,
            metalCode: metalCode,
            defaultPurity: defaultPurity,
            defaultWeightUnit: defaultWeightUnit,
            coingeckoId: coingeckoId,
            krakenSymbol: krakenSymbol,
            defaultTaxRate: defaultTaxRate,
            notes: notes,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AssetsTable, Asset>(table),
                    $$AssetsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {holdingCategoriesRefs = false,
              pendingCorporateActionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (holdingCategoriesRefs) db.holdingCategories,
                if (pendingCorporateActionsRefs) db.pendingCorporateActions
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (holdingCategoriesRefs)
                    await $_getPrefetchedDataByColumns<Asset, $AssetsTable,
                            HoldingCategory, $HoldingCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$AssetsTableReferences
                            ._holdingCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AssetsTableReferences(db, table, p0)
                                .holdingCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'asset_id',
                        typedResults: items),
                  if (pendingCorporateActionsRefs)
                    await $_getPrefetchedDataByColumns<
                            Asset,
                            $AssetsTable,
                            PendingCorporateAction,
                            $PendingCorporateActionsTable>(
                        currentTable: table,
                        referencedTable: $$AssetsTableReferences
                            ._pendingCorporateActionsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$AssetsTableReferences(db, table, p0)
                                .pendingCorporateActionsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'asset_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$AssetsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AssetsTable,
    Asset,
    $$AssetsTableFilterComposer,
    $$AssetsTableOrderingComposer,
    $$AssetsTableAnnotationComposer,
    $$AssetsTableCreateCompanionBuilder,
    $$AssetsTableUpdateCompanionBuilder,
    (Asset, $$AssetsTableReferences),
    Asset,
    PrefetchHooks Function(
        {bool holdingCategoriesRefs, bool pendingCorporateActionsRefs})>;
typedef $$HoldingCategoriesTableCreateCompanionBuilder
    = HoldingCategoriesCompanion Function({
  required String accountId,
  required String assetId,
  required String categoryId,
  Value<int> rowid,
});
typedef $$HoldingCategoriesTableUpdateCompanionBuilder
    = HoldingCategoriesCompanion Function({
  Value<String> accountId,
  Value<String> assetId,
  Value<String> categoryId,
  Value<int> rowid,
});

final class $$HoldingCategoriesTableReferences extends BaseReferences<
    _$AppDatabase, $HoldingCategoriesTable, HoldingCategory> {
  $$HoldingCategoriesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('holding_categories__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AssetsTable _assetIdTable(_$AppDatabase db) =>
      db.assets.createAlias('holding_categories__asset_id__assets__id');

  $$AssetsTableProcessedTableManager get assetId {
    final $_column = $_itemColumn<String>('asset_id')!;

    final manager = $$AssetsTableTableManager($_db, $_db.assets)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_assetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) => db.categories
      .createAlias('holding_categories__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager($_db, $_db.categories)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$HoldingCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $HoldingCategoriesTable> {
  $$HoldingCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableFilterComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableFilterComposer get assetId {
    final $$AssetsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableFilterComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableFilterComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HoldingCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $HoldingCategoriesTable> {
  $$HoldingCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableOrderingComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableOrderingComposer get assetId {
    final $$AssetsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableOrderingComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableOrderingComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HoldingCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HoldingCategoriesTable> {
  $$HoldingCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableAnnotationComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableAnnotationComposer get assetId {
    final $$AssetsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableAnnotationComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableAnnotationComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$HoldingCategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $HoldingCategoriesTable,
    HoldingCategory,
    $$HoldingCategoriesTableFilterComposer,
    $$HoldingCategoriesTableOrderingComposer,
    $$HoldingCategoriesTableAnnotationComposer,
    $$HoldingCategoriesTableCreateCompanionBuilder,
    $$HoldingCategoriesTableUpdateCompanionBuilder,
    (HoldingCategory, $$HoldingCategoriesTableReferences),
    HoldingCategory,
    PrefetchHooks Function({bool accountId, bool assetId, bool categoryId})> {
  $$HoldingCategoriesTableTableManager(
      _$AppDatabase db, $HoldingCategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HoldingCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HoldingCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HoldingCategoriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> accountId = const Value.absent(),
            Value<String> assetId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              HoldingCategoriesCompanion(
            accountId: accountId,
            assetId: assetId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String accountId,
            required String assetId,
            required String categoryId,
            Value<int> rowid = const Value.absent(),
          }) =>
              HoldingCategoriesCompanion.insert(
            accountId: accountId,
            assetId: assetId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$HoldingCategoriesTable, HoldingCategory>(
                        table),
                    $$HoldingCategoriesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {accountId = false, assetId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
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
                      dynamic>>(state) {
                if (accountId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.accountId,
                    referencedTable:
                        $$HoldingCategoriesTableReferences._accountIdTable(db),
                    referencedColumn: $$HoldingCategoriesTableReferences
                        ._accountIdTable(db)
                        .id,
                  ) as T;
                }
                if (assetId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.assetId,
                    referencedTable:
                        $$HoldingCategoriesTableReferences._assetIdTable(db),
                    referencedColumn:
                        $$HoldingCategoriesTableReferences._assetIdTable(db).id,
                  ) as T;
                }
                if (categoryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.categoryId,
                    referencedTable:
                        $$HoldingCategoriesTableReferences._categoryIdTable(db),
                    referencedColumn: $$HoldingCategoriesTableReferences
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
        ));
}

typedef $$HoldingCategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $HoldingCategoriesTable,
    HoldingCategory,
    $$HoldingCategoriesTableFilterComposer,
    $$HoldingCategoriesTableOrderingComposer,
    $$HoldingCategoriesTableAnnotationComposer,
    $$HoldingCategoriesTableCreateCompanionBuilder,
    $$HoldingCategoriesTableUpdateCompanionBuilder,
    (HoldingCategory, $$HoldingCategoriesTableReferences),
    HoldingCategory,
    PrefetchHooks Function({bool accountId, bool assetId, bool categoryId})>;
typedef $$ActivitiesTableCreateCompanionBuilder = ActivitiesCompanion Function({
  required String id,
  required String accountId,
  Value<String?> counterpartyAccountId,
  Value<String?> assetId,
  Value<String?> counterpartyAssetId,
  required String activityType,
  required DateTime timestamp,
  Value<String> quantity,
  Value<String> counterpartyQuantity,
  Value<String> unitPrice,
  Value<String> cashAmount,
  Value<String> currency,
  Value<String?> counterpartyCurrency,
  Value<String> fxRateToBase,
  Value<String> fee,
  Value<String> tax,
  Value<String?> taxRate,
  Value<bool> isDrip,
  Value<String?> metalWeight,
  Value<String?> metalWeightUnit,
  Value<String?> metalPurity,
  Value<String?> specificLotIdsJson,
  Value<String?> externalRef,
  Value<String?> dedupeHash,
  Value<String> source,
  Value<String> notes,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$ActivitiesTableUpdateCompanionBuilder = ActivitiesCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String?> counterpartyAccountId,
  Value<String?> assetId,
  Value<String?> counterpartyAssetId,
  Value<String> activityType,
  Value<DateTime> timestamp,
  Value<String> quantity,
  Value<String> counterpartyQuantity,
  Value<String> unitPrice,
  Value<String> cashAmount,
  Value<String> currency,
  Value<String?> counterpartyCurrency,
  Value<String> fxRateToBase,
  Value<String> fee,
  Value<String> tax,
  Value<String?> taxRate,
  Value<bool> isDrip,
  Value<String?> metalWeight,
  Value<String?> metalWeightUnit,
  Value<String?> metalPurity,
  Value<String?> specificLotIdsJson,
  Value<String?> externalRef,
  Value<String?> dedupeHash,
  Value<String> source,
  Value<String> notes,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$ActivitiesTableReferences
    extends BaseReferences<_$AppDatabase, $ActivitiesTable, Activity> {
  $$ActivitiesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) =>
      db.accounts.createAlias('activities__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AccountsTable _counterpartyAccountIdTable(_$AppDatabase db) =>
      db.accounts
          .createAlias('activities__counterparty_account_id__accounts__id');

  $$AccountsTableProcessedTableManager? get counterpartyAccountId {
    final $_column = $_itemColumn<String>('counterparty_account_id');
    if ($_column == null) return null;
    final manager = $$AccountsTableTableManager($_db, $_db.accounts)
        .filter((f) => f.id.sqlEquals($_column));
    final item =
        $_typedResult.readTableOrNull(_counterpartyAccountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AssetsTable _assetIdTable(_$AppDatabase db) =>
      db.assets.createAlias('activities__asset_id__assets__id');

  $$AssetsTableProcessedTableManager? get assetId {
    final $_column = $_itemColumn<String>('asset_id');
    if ($_column == null) return null;
    final manager = $$AssetsTableTableManager($_db, $_db.assets)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_assetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AssetsTable _counterpartyAssetIdTable(_$AppDatabase db) =>
      db.assets.createAlias('activities__counterparty_asset_id__assets__id');

  $$AssetsTableProcessedTableManager? get counterpartyAssetId {
    final $_column = $_itemColumn<String>('counterparty_asset_id');
    if ($_column == null) return null;
    final manager = $$AssetsTableTableManager($_db, $_db.assets)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_counterpartyAssetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ActivityCategoriesTable, List<ActivityCategory>>
      _activityCategoriesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.activityCategories,
              aliasName: 'activities__id__activity_categories__activity_id');

  $$ActivityCategoriesTableProcessedTableManager get activityCategoriesRefs {
    final manager = $$ActivityCategoriesTableTableManager(
            $_db, $_db.activityCategories)
        .filter((f) => f.activityId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_activityCategoriesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ActivitiesTableFilterComposer
    extends Composer<_$AppDatabase, $ActivitiesTable> {
  $$ActivitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get activityType => $composableBuilder(
      column: $table.activityType, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get counterpartyQuantity => $composableBuilder(
      column: $table.counterpartyQuantity,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitPrice => $composableBuilder(
      column: $table.unitPrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cashAmount => $composableBuilder(
      column: $table.cashAmount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get counterpartyCurrency => $composableBuilder(
      column: $table.counterpartyCurrency,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fxRateToBase => $composableBuilder(
      column: $table.fxRateToBase, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get fee => $composableBuilder(
      column: $table.fee, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tax => $composableBuilder(
      column: $table.tax, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get taxRate => $composableBuilder(
      column: $table.taxRate, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDrip => $composableBuilder(
      column: $table.isDrip, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get metalWeight => $composableBuilder(
      column: $table.metalWeight, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get metalWeightUnit => $composableBuilder(
      column: $table.metalWeightUnit,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get metalPurity => $composableBuilder(
      column: $table.metalPurity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get specificLotIdsJson => $composableBuilder(
      column: $table.specificLotIdsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dedupeHash => $composableBuilder(
      column: $table.dedupeHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableFilterComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AccountsTableFilterComposer get counterpartyAccountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAccountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableFilterComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableFilterComposer get assetId {
    final $$AssetsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableFilterComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableFilterComposer get counterpartyAssetId {
    final $$AssetsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAssetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableFilterComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<bool> activityCategoriesRefs(
      Expression<bool> Function($$ActivityCategoriesTableFilterComposer f) f) {
    final $$ActivityCategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.activityCategories,
        getReferencedColumn: (t) => t.activityId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivityCategoriesTableFilterComposer(
              $db: $db,
              $table: $db.activityCategories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$ActivitiesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivitiesTable> {
  $$ActivitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get activityType => $composableBuilder(
      column: $table.activityType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get counterpartyQuantity => $composableBuilder(
      column: $table.counterpartyQuantity,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitPrice => $composableBuilder(
      column: $table.unitPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cashAmount => $composableBuilder(
      column: $table.cashAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get counterpartyCurrency => $composableBuilder(
      column: $table.counterpartyCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fxRateToBase => $composableBuilder(
      column: $table.fxRateToBase,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get fee => $composableBuilder(
      column: $table.fee, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tax => $composableBuilder(
      column: $table.tax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get taxRate => $composableBuilder(
      column: $table.taxRate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDrip => $composableBuilder(
      column: $table.isDrip, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get metalWeight => $composableBuilder(
      column: $table.metalWeight, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get metalWeightUnit => $composableBuilder(
      column: $table.metalWeightUnit,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get metalPurity => $composableBuilder(
      column: $table.metalPurity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get specificLotIdsJson => $composableBuilder(
      column: $table.specificLotIdsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dedupeHash => $composableBuilder(
      column: $table.dedupeHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableOrderingComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AccountsTableOrderingComposer get counterpartyAccountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAccountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableOrderingComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableOrderingComposer get assetId {
    final $$AssetsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableOrderingComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableOrderingComposer get counterpartyAssetId {
    final $$AssetsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAssetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableOrderingComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivitiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivitiesTable> {
  $$ActivitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get activityType => $composableBuilder(
      column: $table.activityType, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get counterpartyQuantity => $composableBuilder(
      column: $table.counterpartyQuantity, builder: (column) => column);

  GeneratedColumn<String> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<String> get cashAmount => $composableBuilder(
      column: $table.cashAmount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get counterpartyCurrency => $composableBuilder(
      column: $table.counterpartyCurrency, builder: (column) => column);

  GeneratedColumn<String> get fxRateToBase => $composableBuilder(
      column: $table.fxRateToBase, builder: (column) => column);

  GeneratedColumn<String> get fee =>
      $composableBuilder(column: $table.fee, builder: (column) => column);

  GeneratedColumn<String> get tax =>
      $composableBuilder(column: $table.tax, builder: (column) => column);

  GeneratedColumn<String> get taxRate =>
      $composableBuilder(column: $table.taxRate, builder: (column) => column);

  GeneratedColumn<bool> get isDrip =>
      $composableBuilder(column: $table.isDrip, builder: (column) => column);

  GeneratedColumn<String> get metalWeight => $composableBuilder(
      column: $table.metalWeight, builder: (column) => column);

  GeneratedColumn<String> get metalWeightUnit => $composableBuilder(
      column: $table.metalWeightUnit, builder: (column) => column);

  GeneratedColumn<String> get metalPurity => $composableBuilder(
      column: $table.metalPurity, builder: (column) => column);

  GeneratedColumn<String> get specificLotIdsJson => $composableBuilder(
      column: $table.specificLotIdsJson, builder: (column) => column);

  GeneratedColumn<String> get externalRef => $composableBuilder(
      column: $table.externalRef, builder: (column) => column);

  GeneratedColumn<String> get dedupeHash => $composableBuilder(
      column: $table.dedupeHash, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableAnnotationComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AccountsTableAnnotationComposer get counterpartyAccountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAccountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableAnnotationComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableAnnotationComposer get assetId {
    final $$AssetsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableAnnotationComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableAnnotationComposer get counterpartyAssetId {
    final $$AssetsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.counterpartyAssetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableAnnotationComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  Expression<T> activityCategoriesRefs<T extends Object>(
      Expression<T> Function($$ActivityCategoriesTableAnnotationComposer a) f) {
    final $$ActivityCategoriesTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.activityCategories,
            getReferencedColumn: (t) => t.activityId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$ActivityCategoriesTableAnnotationComposer(
                  $db: $db,
                  $table: $db.activityCategories,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$ActivitiesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ActivitiesTable,
    Activity,
    $$ActivitiesTableFilterComposer,
    $$ActivitiesTableOrderingComposer,
    $$ActivitiesTableAnnotationComposer,
    $$ActivitiesTableCreateCompanionBuilder,
    $$ActivitiesTableUpdateCompanionBuilder,
    (Activity, $$ActivitiesTableReferences),
    Activity,
    PrefetchHooks Function(
        {bool accountId,
        bool counterpartyAccountId,
        bool assetId,
        bool counterpartyAssetId,
        bool activityCategoriesRefs})> {
  $$ActivitiesTableTableManager(_$AppDatabase db, $ActivitiesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<String?> counterpartyAccountId = const Value.absent(),
            Value<String?> assetId = const Value.absent(),
            Value<String?> counterpartyAssetId = const Value.absent(),
            Value<String> activityType = const Value.absent(),
            Value<DateTime> timestamp = const Value.absent(),
            Value<String> quantity = const Value.absent(),
            Value<String> counterpartyQuantity = const Value.absent(),
            Value<String> unitPrice = const Value.absent(),
            Value<String> cashAmount = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String?> counterpartyCurrency = const Value.absent(),
            Value<String> fxRateToBase = const Value.absent(),
            Value<String> fee = const Value.absent(),
            Value<String> tax = const Value.absent(),
            Value<String?> taxRate = const Value.absent(),
            Value<bool> isDrip = const Value.absent(),
            Value<String?> metalWeight = const Value.absent(),
            Value<String?> metalWeightUnit = const Value.absent(),
            Value<String?> metalPurity = const Value.absent(),
            Value<String?> specificLotIdsJson = const Value.absent(),
            Value<String?> externalRef = const Value.absent(),
            Value<String?> dedupeHash = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ActivitiesCompanion(
            id: id,
            accountId: accountId,
            counterpartyAccountId: counterpartyAccountId,
            assetId: assetId,
            counterpartyAssetId: counterpartyAssetId,
            activityType: activityType,
            timestamp: timestamp,
            quantity: quantity,
            counterpartyQuantity: counterpartyQuantity,
            unitPrice: unitPrice,
            cashAmount: cashAmount,
            currency: currency,
            counterpartyCurrency: counterpartyCurrency,
            fxRateToBase: fxRateToBase,
            fee: fee,
            tax: tax,
            taxRate: taxRate,
            isDrip: isDrip,
            metalWeight: metalWeight,
            metalWeightUnit: metalWeightUnit,
            metalPurity: metalPurity,
            specificLotIdsJson: specificLotIdsJson,
            externalRef: externalRef,
            dedupeHash: dedupeHash,
            source: source,
            notes: notes,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String accountId,
            Value<String?> counterpartyAccountId = const Value.absent(),
            Value<String?> assetId = const Value.absent(),
            Value<String?> counterpartyAssetId = const Value.absent(),
            required String activityType,
            required DateTime timestamp,
            Value<String> quantity = const Value.absent(),
            Value<String> counterpartyQuantity = const Value.absent(),
            Value<String> unitPrice = const Value.absent(),
            Value<String> cashAmount = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String?> counterpartyCurrency = const Value.absent(),
            Value<String> fxRateToBase = const Value.absent(),
            Value<String> fee = const Value.absent(),
            Value<String> tax = const Value.absent(),
            Value<String?> taxRate = const Value.absent(),
            Value<bool> isDrip = const Value.absent(),
            Value<String?> metalWeight = const Value.absent(),
            Value<String?> metalWeightUnit = const Value.absent(),
            Value<String?> metalPurity = const Value.absent(),
            Value<String?> specificLotIdsJson = const Value.absent(),
            Value<String?> externalRef = const Value.absent(),
            Value<String?> dedupeHash = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<String> notes = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ActivitiesCompanion.insert(
            id: id,
            accountId: accountId,
            counterpartyAccountId: counterpartyAccountId,
            assetId: assetId,
            counterpartyAssetId: counterpartyAssetId,
            activityType: activityType,
            timestamp: timestamp,
            quantity: quantity,
            counterpartyQuantity: counterpartyQuantity,
            unitPrice: unitPrice,
            cashAmount: cashAmount,
            currency: currency,
            counterpartyCurrency: counterpartyCurrency,
            fxRateToBase: fxRateToBase,
            fee: fee,
            tax: tax,
            taxRate: taxRate,
            isDrip: isDrip,
            metalWeight: metalWeight,
            metalWeightUnit: metalWeightUnit,
            metalPurity: metalPurity,
            specificLotIdsJson: specificLotIdsJson,
            externalRef: externalRef,
            dedupeHash: dedupeHash,
            source: source,
            notes: notes,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ActivitiesTable, Activity>(table),
                    $$ActivitiesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {accountId = false,
              counterpartyAccountId = false,
              assetId = false,
              counterpartyAssetId = false,
              activityCategoriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (activityCategoriesRefs) db.activityCategories
              ],
              addJoins: <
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
                      dynamic>>(state) {
                if (accountId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.accountId,
                    referencedTable:
                        $$ActivitiesTableReferences._accountIdTable(db),
                    referencedColumn:
                        $$ActivitiesTableReferences._accountIdTable(db).id,
                  ) as T;
                }
                if (counterpartyAccountId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.counterpartyAccountId,
                    referencedTable: $$ActivitiesTableReferences
                        ._counterpartyAccountIdTable(db),
                    referencedColumn: $$ActivitiesTableReferences
                        ._counterpartyAccountIdTable(db)
                        .id,
                  ) as T;
                }
                if (assetId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.assetId,
                    referencedTable:
                        $$ActivitiesTableReferences._assetIdTable(db),
                    referencedColumn:
                        $$ActivitiesTableReferences._assetIdTable(db).id,
                  ) as T;
                }
                if (counterpartyAssetId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.counterpartyAssetId,
                    referencedTable: $$ActivitiesTableReferences
                        ._counterpartyAssetIdTable(db),
                    referencedColumn: $$ActivitiesTableReferences
                        ._counterpartyAssetIdTable(db)
                        .id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (activityCategoriesRefs)
                    await $_getPrefetchedDataByColumns<
                            Activity,
                            $ActivitiesTable,
                            ActivityCategory,
                            $ActivityCategoriesTable>(
                        currentTable: table,
                        referencedTable: $$ActivitiesTableReferences
                            ._activityCategoriesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$ActivitiesTableReferences(db, table, p0)
                                .activityCategoriesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'activity_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$ActivitiesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ActivitiesTable,
    Activity,
    $$ActivitiesTableFilterComposer,
    $$ActivitiesTableOrderingComposer,
    $$ActivitiesTableAnnotationComposer,
    $$ActivitiesTableCreateCompanionBuilder,
    $$ActivitiesTableUpdateCompanionBuilder,
    (Activity, $$ActivitiesTableReferences),
    Activity,
    PrefetchHooks Function(
        {bool accountId,
        bool counterpartyAccountId,
        bool assetId,
        bool counterpartyAssetId,
        bool activityCategoriesRefs})>;
typedef $$ActivityCategoriesTableCreateCompanionBuilder
    = ActivityCategoriesCompanion Function({
  required String activityId,
  required String categoryId,
  Value<int> rowid,
});
typedef $$ActivityCategoriesTableUpdateCompanionBuilder
    = ActivityCategoriesCompanion Function({
  Value<String> activityId,
  Value<String> categoryId,
  Value<int> rowid,
});

final class $$ActivityCategoriesTableReferences extends BaseReferences<
    _$AppDatabase, $ActivityCategoriesTable, ActivityCategory> {
  $$ActivityCategoriesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $ActivitiesTable _activityIdTable(_$AppDatabase db) => db.activities
      .createAlias('activity_categories__activity_id__activities__id');

  $$ActivitiesTableProcessedTableManager get activityId {
    final $_column = $_itemColumn<String>('activity_id')!;

    final manager = $$ActivitiesTableTableManager($_db, $_db.activities)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_activityIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) => db.categories
      .createAlias('activity_categories__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager($_db, $_db.categories)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ActivityCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityCategoriesTable> {
  $$ActivityCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ActivitiesTableFilterComposer get activityId {
    final $$ActivitiesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.activityId,
        referencedTable: $db.activities,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivitiesTableFilterComposer(
              $db: $db,
              $table: $db.activities,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableFilterComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityCategoriesTable> {
  $$ActivityCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ActivitiesTableOrderingComposer get activityId {
    final $$ActivitiesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.activityId,
        referencedTable: $db.activities,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivitiesTableOrderingComposer(
              $db: $db,
              $table: $db.activities,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableOrderingComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityCategoriesTable> {
  $$ActivityCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$ActivitiesTableAnnotationComposer get activityId {
    final $$ActivitiesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.activityId,
        referencedTable: $db.activities,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ActivitiesTableAnnotationComposer(
              $db: $db,
              $table: $db.activities,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.categoryId,
        referencedTable: $db.categories,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$CategoriesTableAnnotationComposer(
              $db: $db,
              $table: $db.categories,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ActivityCategoriesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ActivityCategoriesTable,
    ActivityCategory,
    $$ActivityCategoriesTableFilterComposer,
    $$ActivityCategoriesTableOrderingComposer,
    $$ActivityCategoriesTableAnnotationComposer,
    $$ActivityCategoriesTableCreateCompanionBuilder,
    $$ActivityCategoriesTableUpdateCompanionBuilder,
    (ActivityCategory, $$ActivityCategoriesTableReferences),
    ActivityCategory,
    PrefetchHooks Function({bool activityId, bool categoryId})> {
  $$ActivityCategoriesTableTableManager(
      _$AppDatabase db, $ActivityCategoriesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityCategoriesTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> activityId = const Value.absent(),
            Value<String> categoryId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ActivityCategoriesCompanion(
            activityId: activityId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String activityId,
            required String categoryId,
            Value<int> rowid = const Value.absent(),
          }) =>
              ActivityCategoriesCompanion.insert(
            activityId: activityId,
            categoryId: categoryId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ActivityCategoriesTable, ActivityCategory>(
                        table),
                    $$ActivityCategoriesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({activityId = false, categoryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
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
                      dynamic>>(state) {
                if (activityId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.activityId,
                    referencedTable: $$ActivityCategoriesTableReferences
                        ._activityIdTable(db),
                    referencedColumn: $$ActivityCategoriesTableReferences
                        ._activityIdTable(db)
                        .id,
                  ) as T;
                }
                if (categoryId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.categoryId,
                    referencedTable: $$ActivityCategoriesTableReferences
                        ._categoryIdTable(db),
                    referencedColumn: $$ActivityCategoriesTableReferences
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
        ));
}

typedef $$ActivityCategoriesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ActivityCategoriesTable,
    ActivityCategory,
    $$ActivityCategoriesTableFilterComposer,
    $$ActivityCategoriesTableOrderingComposer,
    $$ActivityCategoriesTableAnnotationComposer,
    $$ActivityCategoriesTableCreateCompanionBuilder,
    $$ActivityCategoriesTableUpdateCompanionBuilder,
    (ActivityCategory, $$ActivityCategoriesTableReferences),
    ActivityCategory,
    PrefetchHooks Function({bool activityId, bool categoryId})>;
typedef $$PriceQuotesTableCreateCompanionBuilder = PriceQuotesCompanion
    Function({
  required String symbol,
  Value<String> currency,
  required String price,
  Value<String> previousClose,
  Value<String> changePercent,
  Value<String> source,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$PriceQuotesTableUpdateCompanionBuilder = PriceQuotesCompanion
    Function({
  Value<String> symbol,
  Value<String> currency,
  Value<String> price,
  Value<String> previousClose,
  Value<String> changePercent,
  Value<String> source,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$PriceQuotesTableFilterComposer
    extends Composer<_$AppDatabase, $PriceQuotesTable> {
  $$PriceQuotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get price => $composableBuilder(
      column: $table.price, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get previousClose => $composableBuilder(
      column: $table.previousClose, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get changePercent => $composableBuilder(
      column: $table.changePercent, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$PriceQuotesTableOrderingComposer
    extends Composer<_$AppDatabase, $PriceQuotesTable> {
  $$PriceQuotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get price => $composableBuilder(
      column: $table.price, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get previousClose => $composableBuilder(
      column: $table.previousClose,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get changePercent => $composableBuilder(
      column: $table.changePercent,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$PriceQuotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PriceQuotesTable> {
  $$PriceQuotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<String> get previousClose => $composableBuilder(
      column: $table.previousClose, builder: (column) => column);

  GeneratedColumn<String> get changePercent => $composableBuilder(
      column: $table.changePercent, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PriceQuotesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PriceQuotesTable,
    PriceQuote,
    $$PriceQuotesTableFilterComposer,
    $$PriceQuotesTableOrderingComposer,
    $$PriceQuotesTableAnnotationComposer,
    $$PriceQuotesTableCreateCompanionBuilder,
    $$PriceQuotesTableUpdateCompanionBuilder,
    (PriceQuote, BaseReferences<_$AppDatabase, $PriceQuotesTable, PriceQuote>),
    PriceQuote,
    PrefetchHooks Function()> {
  $$PriceQuotesTableTableManager(_$AppDatabase db, $PriceQuotesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PriceQuotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PriceQuotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PriceQuotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> symbol = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> price = const Value.absent(),
            Value<String> previousClose = const Value.absent(),
            Value<String> changePercent = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PriceQuotesCompanion(
            symbol: symbol,
            currency: currency,
            price: price,
            previousClose: previousClose,
            changePercent: changePercent,
            source: source,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String symbol,
            Value<String> currency = const Value.absent(),
            required String price,
            Value<String> previousClose = const Value.absent(),
            Value<String> changePercent = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PriceQuotesCompanion.insert(
            symbol: symbol,
            currency: currency,
            price: price,
            previousClose: previousClose,
            changePercent: changePercent,
            source: source,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$PriceQuotesTable, PriceQuote>(table),
                    BaseReferences<_$AppDatabase, $PriceQuotesTable,
                        PriceQuote>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PriceQuotesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $PriceQuotesTable,
    PriceQuote,
    $$PriceQuotesTableFilterComposer,
    $$PriceQuotesTableOrderingComposer,
    $$PriceQuotesTableAnnotationComposer,
    $$PriceQuotesTableCreateCompanionBuilder,
    $$PriceQuotesTableUpdateCompanionBuilder,
    (PriceQuote, BaseReferences<_$AppDatabase, $PriceQuotesTable, PriceQuote>),
    PriceQuote,
    PrefetchHooks Function()>;
typedef $$HistoricalPricesTableCreateCompanionBuilder
    = HistoricalPricesCompanion Function({
  required String symbol,
  required String dateKey,
  required String closePrice,
  Value<String> currency,
  Value<String> source,
  Value<int> rowid,
});
typedef $$HistoricalPricesTableUpdateCompanionBuilder
    = HistoricalPricesCompanion Function({
  Value<String> symbol,
  Value<String> dateKey,
  Value<String> closePrice,
  Value<String> currency,
  Value<String> source,
  Value<int> rowid,
});

class $$HistoricalPricesTableFilterComposer
    extends Composer<_$AppDatabase, $HistoricalPricesTable> {
  $$HistoricalPricesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get closePrice => $composableBuilder(
      column: $table.closePrice, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));
}

class $$HistoricalPricesTableOrderingComposer
    extends Composer<_$AppDatabase, $HistoricalPricesTable> {
  $$HistoricalPricesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get symbol => $composableBuilder(
      column: $table.symbol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get closePrice => $composableBuilder(
      column: $table.closePrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));
}

class $$HistoricalPricesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HistoricalPricesTable> {
  $$HistoricalPricesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get closePrice => $composableBuilder(
      column: $table.closePrice, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$HistoricalPricesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $HistoricalPricesTable,
    HistoricalPrice,
    $$HistoricalPricesTableFilterComposer,
    $$HistoricalPricesTableOrderingComposer,
    $$HistoricalPricesTableAnnotationComposer,
    $$HistoricalPricesTableCreateCompanionBuilder,
    $$HistoricalPricesTableUpdateCompanionBuilder,
    (
      HistoricalPrice,
      BaseReferences<_$AppDatabase, $HistoricalPricesTable, HistoricalPrice>
    ),
    HistoricalPrice,
    PrefetchHooks Function()> {
  $$HistoricalPricesTableTableManager(
      _$AppDatabase db, $HistoricalPricesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HistoricalPricesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HistoricalPricesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HistoricalPricesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> symbol = const Value.absent(),
            Value<String> dateKey = const Value.absent(),
            Value<String> closePrice = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              HistoricalPricesCompanion(
            symbol: symbol,
            dateKey: dateKey,
            closePrice: closePrice,
            currency: currency,
            source: source,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String symbol,
            required String dateKey,
            required String closePrice,
            Value<String> currency = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              HistoricalPricesCompanion.insert(
            symbol: symbol,
            dateKey: dateKey,
            closePrice: closePrice,
            currency: currency,
            source: source,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$HistoricalPricesTable, HistoricalPrice>(table),
                    BaseReferences<_$AppDatabase, $HistoricalPricesTable,
                        HistoricalPrice>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$HistoricalPricesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $HistoricalPricesTable,
    HistoricalPrice,
    $$HistoricalPricesTableFilterComposer,
    $$HistoricalPricesTableOrderingComposer,
    $$HistoricalPricesTableAnnotationComposer,
    $$HistoricalPricesTableCreateCompanionBuilder,
    $$HistoricalPricesTableUpdateCompanionBuilder,
    (
      HistoricalPrice,
      BaseReferences<_$AppDatabase, $HistoricalPricesTable, HistoricalPrice>
    ),
    HistoricalPrice,
    PrefetchHooks Function()>;
typedef $$FxRatesTableCreateCompanionBuilder = FxRatesCompanion Function({
  required String baseCurrency,
  required String quoteCurrency,
  required String dateKey,
  required String rate,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$FxRatesTableUpdateCompanionBuilder = FxRatesCompanion Function({
  Value<String> baseCurrency,
  Value<String> quoteCurrency,
  Value<String> dateKey,
  Value<String> rate,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$FxRatesTableFilterComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rate => $composableBuilder(
      column: $table.rate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$FxRatesTableOrderingComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateKey => $composableBuilder(
      column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rate => $composableBuilder(
      column: $table.rate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$FxRatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FxRatesTable> {
  $$FxRatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get baseCurrency => $composableBuilder(
      column: $table.baseCurrency, builder: (column) => column);

  GeneratedColumn<String> get quoteCurrency => $composableBuilder(
      column: $table.quoteCurrency, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FxRatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $FxRatesTable,
    FxRate,
    $$FxRatesTableFilterComposer,
    $$FxRatesTableOrderingComposer,
    $$FxRatesTableAnnotationComposer,
    $$FxRatesTableCreateCompanionBuilder,
    $$FxRatesTableUpdateCompanionBuilder,
    (FxRate, BaseReferences<_$AppDatabase, $FxRatesTable, FxRate>),
    FxRate,
    PrefetchHooks Function()> {
  $$FxRatesTableTableManager(_$AppDatabase db, $FxRatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FxRatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FxRatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FxRatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> baseCurrency = const Value.absent(),
            Value<String> quoteCurrency = const Value.absent(),
            Value<String> dateKey = const Value.absent(),
            Value<String> rate = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FxRatesCompanion(
            baseCurrency: baseCurrency,
            quoteCurrency: quoteCurrency,
            dateKey: dateKey,
            rate: rate,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String baseCurrency,
            required String quoteCurrency,
            required String dateKey,
            required String rate,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FxRatesCompanion.insert(
            baseCurrency: baseCurrency,
            quoteCurrency: quoteCurrency,
            dateKey: dateKey,
            rate: rate,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$FxRatesTable, FxRate>(table),
                    BaseReferences<_$AppDatabase, $FxRatesTable, FxRate>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$FxRatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $FxRatesTable,
    FxRate,
    $$FxRatesTableFilterComposer,
    $$FxRatesTableOrderingComposer,
    $$FxRatesTableAnnotationComposer,
    $$FxRatesTableCreateCompanionBuilder,
    $$FxRatesTableUpdateCompanionBuilder,
    (FxRate, BaseReferences<_$AppDatabase, $FxRatesTable, FxRate>),
    FxRate,
    PrefetchHooks Function()>;
typedef $$PendingCorporateActionsTableCreateCompanionBuilder
    = PendingCorporateActionsCompanion Function({
  required String id,
  required String accountId,
  required String assetId,
  required String actionType,
  required DateTime exDate,
  required DateTime payDate,
  Value<String> amountPerShare,
  Value<String> splitRatio,
  Value<String> heldQuantityOnExDate,
  Value<String> estimatedGross,
  Value<String> estimatedTax,
  Value<String> currency,
  Value<String> status,
  required String externalKey,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$PendingCorporateActionsTableUpdateCompanionBuilder
    = PendingCorporateActionsCompanion Function({
  Value<String> id,
  Value<String> accountId,
  Value<String> assetId,
  Value<String> actionType,
  Value<DateTime> exDate,
  Value<DateTime> payDate,
  Value<String> amountPerShare,
  Value<String> splitRatio,
  Value<String> heldQuantityOnExDate,
  Value<String> estimatedGross,
  Value<String> estimatedTax,
  Value<String> currency,
  Value<String> status,
  Value<String> externalKey,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$PendingCorporateActionsTableReferences extends BaseReferences<
    _$AppDatabase, $PendingCorporateActionsTable, PendingCorporateAction> {
  $$PendingCorporateActionsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $AccountsTable _accountIdTable(_$AppDatabase db) => db.accounts
      .createAlias('pending_corporate_actions__account_id__accounts__id');

  $$AccountsTableProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $$AccountsTableTableManager($_db, $_db.accounts)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $AssetsTable _assetIdTable(_$AppDatabase db) =>
      db.assets.createAlias('pending_corporate_actions__asset_id__assets__id');

  $$AssetsTableProcessedTableManager get assetId {
    final $_column = $_itemColumn<String>('asset_id')!;

    final manager = $$AssetsTableTableManager($_db, $_db.assets)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_assetIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PendingCorporateActionsTableFilterComposer
    extends Composer<_$AppDatabase, $PendingCorporateActionsTable> {
  $$PendingCorporateActionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get exDate => $composableBuilder(
      column: $table.exDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get payDate => $composableBuilder(
      column: $table.payDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get amountPerShare => $composableBuilder(
      column: $table.amountPerShare,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get splitRatio => $composableBuilder(
      column: $table.splitRatio, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get heldQuantityOnExDate => $composableBuilder(
      column: $table.heldQuantityOnExDate,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get estimatedGross => $composableBuilder(
      column: $table.estimatedGross,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get estimatedTax => $composableBuilder(
      column: $table.estimatedTax, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get externalKey => $composableBuilder(
      column: $table.externalKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$AccountsTableFilterComposer get accountId {
    final $$AccountsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableFilterComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableFilterComposer get assetId {
    final $$AssetsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableFilterComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PendingCorporateActionsTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingCorporateActionsTable> {
  $$PendingCorporateActionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get exDate => $composableBuilder(
      column: $table.exDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get payDate => $composableBuilder(
      column: $table.payDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get amountPerShare => $composableBuilder(
      column: $table.amountPerShare,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get splitRatio => $composableBuilder(
      column: $table.splitRatio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get heldQuantityOnExDate => $composableBuilder(
      column: $table.heldQuantityOnExDate,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get estimatedGross => $composableBuilder(
      column: $table.estimatedGross,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get estimatedTax => $composableBuilder(
      column: $table.estimatedTax,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get currency => $composableBuilder(
      column: $table.currency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get externalKey => $composableBuilder(
      column: $table.externalKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$AccountsTableOrderingComposer get accountId {
    final $$AccountsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableOrderingComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableOrderingComposer get assetId {
    final $$AssetsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableOrderingComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PendingCorporateActionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingCorporateActionsTable> {
  $$PendingCorporateActionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => column);

  GeneratedColumn<DateTime> get exDate =>
      $composableBuilder(column: $table.exDate, builder: (column) => column);

  GeneratedColumn<DateTime> get payDate =>
      $composableBuilder(column: $table.payDate, builder: (column) => column);

  GeneratedColumn<String> get amountPerShare => $composableBuilder(
      column: $table.amountPerShare, builder: (column) => column);

  GeneratedColumn<String> get splitRatio => $composableBuilder(
      column: $table.splitRatio, builder: (column) => column);

  GeneratedColumn<String> get heldQuantityOnExDate => $composableBuilder(
      column: $table.heldQuantityOnExDate, builder: (column) => column);

  GeneratedColumn<String> get estimatedGross => $composableBuilder(
      column: $table.estimatedGross, builder: (column) => column);

  GeneratedColumn<String> get estimatedTax => $composableBuilder(
      column: $table.estimatedTax, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get externalKey => $composableBuilder(
      column: $table.externalKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$AccountsTableAnnotationComposer get accountId {
    final $$AccountsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.accountId,
        referencedTable: $db.accounts,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AccountsTableAnnotationComposer(
              $db: $db,
              $table: $db.accounts,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$AssetsTableAnnotationComposer get assetId {
    final $$AssetsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.assetId,
        referencedTable: $db.assets,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$AssetsTableAnnotationComposer(
              $db: $db,
              $table: $db.assets,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$PendingCorporateActionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $PendingCorporateActionsTable,
    PendingCorporateAction,
    $$PendingCorporateActionsTableFilterComposer,
    $$PendingCorporateActionsTableOrderingComposer,
    $$PendingCorporateActionsTableAnnotationComposer,
    $$PendingCorporateActionsTableCreateCompanionBuilder,
    $$PendingCorporateActionsTableUpdateCompanionBuilder,
    (PendingCorporateAction, $$PendingCorporateActionsTableReferences),
    PendingCorporateAction,
    PrefetchHooks Function({bool accountId, bool assetId})> {
  $$PendingCorporateActionsTableTableManager(
      _$AppDatabase db, $PendingCorporateActionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingCorporateActionsTableFilterComposer(
                  $db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingCorporateActionsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingCorporateActionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> accountId = const Value.absent(),
            Value<String> assetId = const Value.absent(),
            Value<String> actionType = const Value.absent(),
            Value<DateTime> exDate = const Value.absent(),
            Value<DateTime> payDate = const Value.absent(),
            Value<String> amountPerShare = const Value.absent(),
            Value<String> splitRatio = const Value.absent(),
            Value<String> heldQuantityOnExDate = const Value.absent(),
            Value<String> estimatedGross = const Value.absent(),
            Value<String> estimatedTax = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> externalKey = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PendingCorporateActionsCompanion(
            id: id,
            accountId: accountId,
            assetId: assetId,
            actionType: actionType,
            exDate: exDate,
            payDate: payDate,
            amountPerShare: amountPerShare,
            splitRatio: splitRatio,
            heldQuantityOnExDate: heldQuantityOnExDate,
            estimatedGross: estimatedGross,
            estimatedTax: estimatedTax,
            currency: currency,
            status: status,
            externalKey: externalKey,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String accountId,
            required String assetId,
            required String actionType,
            required DateTime exDate,
            required DateTime payDate,
            Value<String> amountPerShare = const Value.absent(),
            Value<String> splitRatio = const Value.absent(),
            Value<String> heldQuantityOnExDate = const Value.absent(),
            Value<String> estimatedGross = const Value.absent(),
            Value<String> estimatedTax = const Value.absent(),
            Value<String> currency = const Value.absent(),
            Value<String> status = const Value.absent(),
            required String externalKey,
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PendingCorporateActionsCompanion.insert(
            id: id,
            accountId: accountId,
            assetId: assetId,
            actionType: actionType,
            exDate: exDate,
            payDate: payDate,
            amountPerShare: amountPerShare,
            splitRatio: splitRatio,
            heldQuantityOnExDate: heldQuantityOnExDate,
            estimatedGross: estimatedGross,
            estimatedTax: estimatedTax,
            currency: currency,
            status: status,
            externalKey: externalKey,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$PendingCorporateActionsTable,
                        PendingCorporateAction>(table),
                    $$PendingCorporateActionsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({accountId = false, assetId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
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
                      dynamic>>(state) {
                if (accountId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.accountId,
                    referencedTable: $$PendingCorporateActionsTableReferences
                        ._accountIdTable(db),
                    referencedColumn: $$PendingCorporateActionsTableReferences
                        ._accountIdTable(db)
                        .id,
                  ) as T;
                }
                if (assetId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.assetId,
                    referencedTable: $$PendingCorporateActionsTableReferences
                        ._assetIdTable(db),
                    referencedColumn: $$PendingCorporateActionsTableReferences
                        ._assetIdTable(db)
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
        ));
}

typedef $$PendingCorporateActionsTableProcessedTableManager
    = ProcessedTableManager<
        _$AppDatabase,
        $PendingCorporateActionsTable,
        PendingCorporateAction,
        $$PendingCorporateActionsTableFilterComposer,
        $$PendingCorporateActionsTableOrderingComposer,
        $$PendingCorporateActionsTableAnnotationComposer,
        $$PendingCorporateActionsTableCreateCompanionBuilder,
        $$PendingCorporateActionsTableUpdateCompanionBuilder,
        (PendingCorporateAction, $$PendingCorporateActionsTableReferences),
        PendingCorporateAction,
        PrefetchHooks Function({bool accountId, bool assetId})>;
typedef $$CsvTemplatesTableCreateCompanionBuilder = CsvTemplatesCompanion
    Function({
  required String id,
  required String name,
  required String columnMappingJson,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$CsvTemplatesTableUpdateCompanionBuilder = CsvTemplatesCompanion
    Function({
  Value<String> id,
  Value<String> name,
  Value<String> columnMappingJson,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$CsvTemplatesTableFilterComposer
    extends Composer<_$AppDatabase, $CsvTemplatesTable> {
  $$CsvTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get columnMappingJson => $composableBuilder(
      column: $table.columnMappingJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$CsvTemplatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CsvTemplatesTable> {
  $$CsvTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get columnMappingJson => $composableBuilder(
      column: $table.columnMappingJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$CsvTemplatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CsvTemplatesTable> {
  $$CsvTemplatesTableAnnotationComposer({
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

  GeneratedColumn<String> get columnMappingJson => $composableBuilder(
      column: $table.columnMappingJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CsvTemplatesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $CsvTemplatesTable,
    CsvTemplate,
    $$CsvTemplatesTableFilterComposer,
    $$CsvTemplatesTableOrderingComposer,
    $$CsvTemplatesTableAnnotationComposer,
    $$CsvTemplatesTableCreateCompanionBuilder,
    $$CsvTemplatesTableUpdateCompanionBuilder,
    (
      CsvTemplate,
      BaseReferences<_$AppDatabase, $CsvTemplatesTable, CsvTemplate>
    ),
    CsvTemplate,
    PrefetchHooks Function()> {
  $$CsvTemplatesTableTableManager(_$AppDatabase db, $CsvTemplatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CsvTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CsvTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CsvTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> columnMappingJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CsvTemplatesCompanion(
            id: id,
            name: name,
            columnMappingJson: columnMappingJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required String columnMappingJson,
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CsvTemplatesCompanion.insert(
            id: id,
            name: name,
            columnMappingJson: columnMappingJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CsvTemplatesTable, CsvTemplate>(table),
                    BaseReferences<_$AppDatabase, $CsvTemplatesTable,
                        CsvTemplate>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CsvTemplatesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $CsvTemplatesTable,
    CsvTemplate,
    $$CsvTemplatesTableFilterComposer,
    $$CsvTemplatesTableOrderingComposer,
    $$CsvTemplatesTableAnnotationComposer,
    $$CsvTemplatesTableCreateCompanionBuilder,
    $$CsvTemplatesTableUpdateCompanionBuilder,
    (
      CsvTemplate,
      BaseReferences<_$AppDatabase, $CsvTemplatesTable, CsvTemplate>
    ),
    CsvTemplate,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$AccountCategoriesTableTableManager get accountCategories =>
      $$AccountCategoriesTableTableManager(_db, _db.accountCategories);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db, _db.assets);
  $$HoldingCategoriesTableTableManager get holdingCategories =>
      $$HoldingCategoriesTableTableManager(_db, _db.holdingCategories);
  $$ActivitiesTableTableManager get activities =>
      $$ActivitiesTableTableManager(_db, _db.activities);
  $$ActivityCategoriesTableTableManager get activityCategories =>
      $$ActivityCategoriesTableTableManager(_db, _db.activityCategories);
  $$PriceQuotesTableTableManager get priceQuotes =>
      $$PriceQuotesTableTableManager(_db, _db.priceQuotes);
  $$HistoricalPricesTableTableManager get historicalPrices =>
      $$HistoricalPricesTableTableManager(_db, _db.historicalPrices);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db, _db.fxRates);
  $$PendingCorporateActionsTableTableManager get pendingCorporateActions =>
      $$PendingCorporateActionsTableTableManager(
          _db, _db.pendingCorporateActions);
  $$CsvTemplatesTableTableManager get csvTemplates =>
      $$CsvTemplatesTableTableManager(_db, _db.csvTemplates);
}
