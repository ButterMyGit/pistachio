import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get accountType => text().withDefault(const Constant('brokerage'))();
  TextColumn get defaultCurrency => text().withDefault(const Constant('USD'))();
  TextColumn get iconName => text().withDefault(const Constant('investment.png'))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF63A355))();
  TextColumn get costBasisMethod => text().withDefault(const Constant('fifo'))();
  TextColumn get dividendBehavior =>
      text().withDefault(const Constant('pending_queue'))();
  BoolColumn get defaultDrip => boolean().withDefault(const Constant(false))();
  TextColumn get defaultTaxRate => text().withDefault(const Constant('0'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconName => text().withDefault(const Constant('price-tag.png'))();
  IntColumn get colorValue => integer().withDefault(const Constant(0xFF42A5F5))();
  TextColumn get scope => text().withDefault(const Constant('all'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class AccountCategories extends Table {
  TextColumn get accountId => text().references(Accounts, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId =>
      text().references(Categories, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {accountId, categoryId};
}

class Assets extends Table {
  TextColumn get id => text()();
  TextColumn get symbol => text()();
  TextColumn get name => text()();
  TextColumn get assetClass => text()(); // equity, precious_metal, digital_asset, cash
  TextColumn get subType => text().withDefault(const Constant('stock'))();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get exchange => text().withDefault(const Constant(''))();
  TextColumn get sector => text().withDefault(const Constant(''))();
  TextColumn get sectorWeightsJson => text().nullable()(); // JSON map for ETF look-through
  BoolColumn get manualSectorOverride => boolean().withDefault(const Constant(false))();
  TextColumn get metalCode => text().nullable()(); // XAU, XAG, XPT, XPD
  TextColumn get defaultPurity => text().withDefault(const Constant('0.9999'))();
  TextColumn get defaultWeightUnit => text().withDefault(const Constant('troy_oz'))();
  TextColumn get coingeckoId => text().nullable()();
  TextColumn get krakenSymbol => text().nullable()();
  TextColumn get defaultTaxRate => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class HoldingCategories extends Table {
  TextColumn get accountId => text().references(Accounts, #id, onDelete: KeyAction.cascade)();
  TextColumn get assetId => text().references(Assets, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId =>
      text().references(Categories, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {accountId, assetId, categoryId};
}

/// Exact-decimal double-entry activity ledger.
/// All quantities, prices, cash amounts, fees, taxes, and FX rates are stored
/// as normalized exact decimal strings (never IEEE-754 REAL).
class Activities extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id, onDelete: KeyAction.cascade)();
  TextColumn get counterpartyAccountId =>
      text().nullable().references(Accounts, #id, onDelete: KeyAction.setNull)();
  TextColumn get assetId =>
      text().nullable().references(Assets, #id, onDelete: KeyAction.setNull)();
  TextColumn get counterpartyAssetId =>
      text().nullable().references(Assets, #id, onDelete: KeyAction.setNull)();
  TextColumn get activityType => text()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get quantity => text().withDefault(const Constant('0'))();
  TextColumn get counterpartyQuantity => text().withDefault(const Constant('0'))();
  TextColumn get unitPrice => text().withDefault(const Constant('0'))();
  /// Authoritative cash settlement leg quantized to [currency]'s minor units.
  TextColumn get cashAmount => text().withDefault(const Constant('0'))();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get counterpartyCurrency => text().nullable()();
  TextColumn get fxRateToBase => text().withDefault(const Constant('1'))();
  TextColumn get fee => text().withDefault(const Constant('0'))();
  TextColumn get tax => text().withDefault(const Constant('0'))();
  TextColumn get taxRate => text().nullable()();
  BoolColumn get isDrip => boolean().withDefault(const Constant(false))();
  TextColumn get metalWeight => text().nullable()();
  TextColumn get metalWeightUnit => text().nullable()();
  TextColumn get metalPurity => text().nullable()();
  TextColumn get specificLotIdsJson => text().nullable()();
  TextColumn get externalRef => text().nullable()();
  TextColumn get dedupeHash => text().nullable()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class ActivityCategories extends Table {
  TextColumn get activityId =>
      text().references(Activities, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId =>
      text().references(Categories, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {activityId, categoryId};
}

class PriceQuotes extends Table {
  TextColumn get symbol => text()();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get price => text()();
  TextColumn get previousClose => text().withDefault(const Constant('0'))();
  TextColumn get changePercent => text().withDefault(const Constant('0'))();
  TextColumn get source => text().withDefault(const Constant('yahoo'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {symbol};
}

class HistoricalPrices extends Table {
  TextColumn get symbol => text()();
  TextColumn get dateKey => text()(); // YYYY-MM-DD
  TextColumn get closePrice => text()();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get source => text().withDefault(const Constant('yahoo'))();

  @override
  Set<Column> get primaryKey => {symbol, dateKey};
}

class FxRates extends Table {
  TextColumn get baseCurrency => text()();
  TextColumn get quoteCurrency => text()();
  TextColumn get dateKey => text()(); // 'LIVE' or YYYY-MM-DD
  TextColumn get rate => text()(); // 1 baseCurrency = rate quoteCurrency
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {baseCurrency, quoteCurrency, dateKey};
}

class PendingCorporateActions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id, onDelete: KeyAction.cascade)();
  TextColumn get assetId => text().references(Assets, #id, onDelete: KeyAction.cascade)();
  TextColumn get actionType => text()(); // dividend, split
  DateTimeColumn get exDate => dateTime()();
  DateTimeColumn get payDate => dateTime()();
  TextColumn get amountPerShare => text().withDefault(const Constant('0'))();
  TextColumn get splitRatio => text().withDefault(const Constant('1'))();
  TextColumn get heldQuantityOnExDate => text().withDefault(const Constant('0'))();
  TextColumn get estimatedGross => text().withDefault(const Constant('0'))();
  TextColumn get estimatedTax => text().withDefault(const Constant('0'))();
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get externalKey => text().unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class CsvTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get columnMappingJson => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    AccountCategories,
    Assets,
    HoldingCategories,
    Activities,
    ActivityCategories,
    PriceQuotes,
    HistoricalPrices,
    FxRates,
    PendingCorporateActions,
    CsvTemplates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedDefaults();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seedDefaults() async {
    final defaultCategories = [
      CategoriesCompanion.insert(
        id: 'cat-core',
        name: 'Core Index',
        iconName: const Value('charts.png'),
        colorValue: const Value(0xFF63A355),
      ),
      CategoriesCompanion.insert(
        id: 'cat-income',
        name: 'Dividend Income',
        iconName: const Value('money-bag.png'),
        colorValue: const Value(0xFF26A69A),
      ),
      CategoriesCompanion.insert(
        id: 'cat-growth',
        name: 'Growth',
        iconName: const Value('plant.png'),
        colorValue: const Value(0xFF42A5F5),
      ),
      CategoriesCompanion.insert(
        id: 'cat-hedge',
        name: 'Hard Asset Hedge',
        iconName: const Value('diamond.png'),
        colorValue: const Value(0xFFD4AF37),
      ),
      CategoriesCompanion.insert(
        id: 'cat-crypto',
        name: 'Digital Sovereign',
        iconName: const Value('crypto.png'),
        colorValue: const Value(0xFFFFA726),
      ),
      CategoriesCompanion.insert(
        id: 'cat-speculative',
        name: 'Speculative',
        iconName: const Value('lightning-bolt.png'),
        colorValue: const Value(0xFFAB47BC),
      ),
      CategoriesCompanion.insert(
        id: 'cat-retirement',
        name: 'Retirement',
        iconName: const Value('tree.png'),
        colorValue: const Value(0xFF5C6BC0),
      ),
    ];
    for (final cat in defaultCategories) {
      await into(categories).insertOnConflictUpdate(cat);
    }

    // Seed built-in Precious Metals assets for easy quick-add
    final defaultMetals = [
      AssetsCompanion.insert(
        id: 'asset-xau',
        symbol: 'XAU',
        name: 'Physical Gold',
        assetClass: 'precious_metal',
        subType: const Value('metal'),
        currency: const Value('USD'),
        metalCode: const Value('XAU'),
        defaultPurity: const Value('0.9999'),
        defaultWeightUnit: const Value('troy_oz'),
      ),
      AssetsCompanion.insert(
        id: 'asset-xag',
        symbol: 'XAG',
        name: 'Physical Silver',
        assetClass: 'precious_metal',
        subType: const Value('metal'),
        currency: const Value('USD'),
        metalCode: const Value('XAG'),
        defaultPurity: const Value('0.999'),
        defaultWeightUnit: const Value('troy_oz'),
      ),
      AssetsCompanion.insert(
        id: 'asset-xpt',
        symbol: 'XPT',
        name: 'Physical Platinum',
        assetClass: 'precious_metal',
        subType: const Value('metal'),
        currency: const Value('USD'),
        metalCode: const Value('XPT'),
        defaultPurity: const Value('0.9995'),
        defaultWeightUnit: const Value('troy_oz'),
      ),
    ];
    for (final m in defaultMetals) {
      await into(assets).insertOnConflictUpdate(m);
    }
  }

  // Convenience queries
  Stream<List<Account>> watchAccounts() => (select(accounts)
        ..where((a) => a.isArchived.equals(false))
        ..orderBy([(a) => OrderingTerm.asc(a.sortOrder), (a) => OrderingTerm.asc(a.createdAt)]))
      .watch();

  Future<List<Account>> getAllAccounts({bool includeArchived = false}) {
    final q = select(accounts);
    if (!includeArchived) q.where((a) => a.isArchived.equals(false));
    q.orderBy([(a) => OrderingTerm.asc(a.sortOrder), (a) => OrderingTerm.asc(a.createdAt)]);
    return q.get();
  }

  Stream<List<Asset>> watchAssets() =>
      (select(assets)..orderBy([(a) => OrderingTerm.asc(a.symbol)])).watch();

  Future<Asset?> findAssetBySymbol(String symbol, {String? assetClass}) {
    final q = select(assets)..where((a) => a.symbol.upper().equals(symbol.trim().toUpperCase()));
    if (assetClass != null) {
      q.where((a) => a.assetClass.equals(assetClass));
    }
    return q.getSingleOrNull();
  }

  Stream<List<Activity>> watchActivities() => (select(activities)
        ..orderBy([
          (a) => OrderingTerm.desc(a.timestamp),
          (a) => OrderingTerm.desc(a.createdAt),
        ]))
      .watch();

  Future<List<Activity>> getAllActivitiesChronological() => (select(activities)
        ..orderBy([
          (a) => OrderingTerm.asc(a.timestamp),
          (a) => OrderingTerm.asc(a.createdAt),
        ]))
      .get();

  Stream<List<Category>> watchCategories() =>
      (select(categories)..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();

  Stream<List<PriceQuote>> watchPriceQuotes() => select(priceQuotes).watch();

  Stream<List<FxRate>> watchLiveFxRates() =>
      (select(fxRates)..where((r) => r.dateKey.equals('LIVE'))).watch();

  Stream<List<PendingCorporateAction>> watchPendingActions() =>
      (select(pendingCorporateActions)
            ..where((p) => p.status.equals('pending'))
            ..orderBy([(p) => OrderingTerm.asc(p.payDate)]))
          .watch();

  Future<bool> hasDedupeHash(String hash) async {
    final row = await (select(activities)
          ..where((a) => a.dedupeHash.equals(hash))
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<Set<String>> getAllDedupeHashes() async {
    final rows = await (select(activities)
          ..where((a) => a.dedupeHash.isNotNull()))
        .get();
    return rows.map((r) => r.dedupeHash!).toSet();
  }

  static Future<File> getDatabaseFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, 'pistachio.sqlite'));
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final file = await getDatabaseFile();
      return NativeDatabase.createInBackground(file);
    });
  }
}
