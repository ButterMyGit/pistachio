import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/backup_sync_service.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/state/app_providers.dart';

/// Builds a rich, realistic, offline-ready Demo Portfolio and safely stashes /
/// restores the user's real SQLite database when toggling Demo Mode on and off.
class DemoPortfolioService {
  static const String _stashFileName = 'pistachio_pre_demo_stash.sqlite';

  static Future<File> _getStashFile() async {
    final docs = await getApplicationDocumentsDirectory();
    return File(p.join(docs.path, _stashFileName));
  }

  /// Enter Demo Mode:
  /// 1. If the user already has real portfolio data (and isn't already in Demo
  ///    Mode), automatically stash a full SQLite backup of their real database.
  /// 2. Populate a rich 14-month multi-asset demo portfolio (Equities, ETFs
  ///    with look-through sectors, Crypto, Physical Gold, Cash, Dividends, Tags,
  ///    and daily historical prices) so every chart & screen works offline.
  static Future<void> enterDemoMode(WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(appSettingsProvider);
    var hadRealData = settings.hadRealDataBeforeDemo;

    if (!settings.isDemoMode) {
      final existingAccts = await db.getAllAccounts(includeArchived: true);
      final existingActs = await db.getAllActivitiesChronological();
      if (existingAccts.isNotEmpty || existingActs.isNotEmpty) {
        final stash = await _getStashFile();
        if (await stash.exists()) await stash.delete();
        await db.customStatement(
          "VACUUM INTO '${stash.path.replaceAll("'", "''")}'",
        );
        hadRealData = true;
      } else {
        hadRealData = false;
      }
    }

    await seedDemoPortfolio(db);

    await ref.read(appSettingsProvider.notifier).update(
          settings.copyWith(
            isDemoMode: true,
            hadRealDataBeforeDemo: hadRealData,
            hasCompletedOnboarding: true,
            defaultAccountId: 'demo-acct-brokerage',
            lastRefreshIso: DateTime.now().toIso8601String(),
          ),
        );
    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    ref.invalidate(assetComparisonProvider);
  }

  /// Exit Demo Mode:
  /// - If a pre-demo stash exists, seamlessly restore the user's real database
  ///   and delete the stash.
  /// - Otherwise wipe all demo records so the user starts with a clean slate.
  /// Returns `true` if a real portfolio was restored, `false` if wiped clean.
  static Future<bool> exitDemoMode(WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(appSettingsProvider);
    final stash = await _getStashFile();

    var restoredReal = false;
    if (await stash.exists()) {
      await BackupSyncService.restoreSqliteFromFile(db: db, backupFile: stash);
      await stash.delete();
      await ref.read(databaseProvider.notifier).reopen();
      restoredReal = true;
    } else {
      await wipeAllData(db);
    }

    await ref.read(appSettingsProvider.notifier).update(
          settings.copyWith(
            isDemoMode: false,
            hadRealDataBeforeDemo: false,
            clearDefaultAccount: true,
          ),
        );
    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    ref.invalidate(assetComparisonProvider);
    return restoredReal;
  }

  /// Permanently deletes all portfolio data (including any stashed real DB
  /// created while in Demo Mode) and resets Demo Mode state cleanly.
  static Future<void> deleteAllDataPermanently(WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final settings = ref.read(appSettingsProvider);
    await wipeAllData(db);
    try {
      final stash = await _getStashFile();
      if (await stash.exists()) await stash.delete();
    } catch (_) {}
    await ref.read(appSettingsProvider.notifier).update(
          settings.copyWith(
            isDemoMode: false,
            hadRealDataBeforeDemo: false,
            clearDefaultAccount: true,
          ),
        );
    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    ref.invalidate(assetComparisonProvider);
  }

  /// Clears all user tables while preserving the built-in precious metal assets.
  static Future<void> wipeAllData(AppDatabase db) async {
    await db.transaction(() async {
      await db.delete(db.pendingCorporateActions).go();
      await db.delete(db.activityCategories).go();
      await db.delete(db.holdingCategories).go();
      await db.delete(db.accountCategories).go();
      await db.delete(db.activities).go();
      await db.delete(db.categories).go();
      await db.delete(db.accounts).go();
      await db.delete(db.priceQuotes).go();
      await db.delete(db.historicalPrices).go();
      await db.delete(db.fxRates).go();
      await (db.delete(db.assets)
            ..where((a) =>
                a.id.isNotIn(const ['asset-xau', 'asset-xag', 'asset-xpt'])))
          .go();
    });
  }

  /// Populates a deterministic, realistic 14-month demo portfolio anchored to
  /// today's date so every timeframe (`1W`, `1M`, `3M`, `YTD`, `1Y`, `ALL`)
  /// looks crisp and accurate out of the box without requiring network calls.
  static Future<void> seedDemoPortfolio(AppDatabase db) async {
    await wipeAllData(db);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 12);
    DateTime daysAgo(int d) => today.subtract(Duration(days: d));

    // 1. Generate realistic daily price curves for 425 days up to today
    const historyDays = 425;
    final priceSpecs = <String, ({
      double startPrice,
      double endPrice,
      double vol,
      int seed,
    })>{
      'VOO': (startPrice: 448.0, endPrice: 546.80, vol: 0.007, seed: 101),
      'QQQM': (startPrice: 174.0, endPrice: 221.40, vol: 0.011, seed: 202),
      'VTI': (startPrice: 245.0, endPrice: 296.50, vol: 0.007, seed: 303),
      'VXUS': (startPrice: 57.5, endPrice: 64.90, vol: 0.006, seed: 404),
      'SCHD': (startPrice: 74.2, endPrice: 84.60, vol: 0.005, seed: 505),
      'AAPL': (startPrice: 186.0, endPrice: 234.50, vol: 0.012, seed: 606),
      'MSFT': (startPrice: 378.0, endPrice: 442.20, vol: 0.011, seed: 707),
      'NVDA': (startPrice: 68.5, endPrice: 138.40, vol: 0.022, seed: 808),
      'BTC': (startPrice: 51200.0, endPrice: 91400.0, vol: 0.024, seed: 909),
      'ETH': (startPrice: 2580.0, endPrice: 3420.0, vol: 0.026, seed: 1010),
      'SOL': (startPrice: 112.0, endPrice: 204.50, vol: 0.032, seed: 1111),
      'XAU': (startPrice: 2140.0, endPrice: 2745.0, vol: 0.006, seed: 1212),
    };

    final dailyPrices = <String, Map<String, double>>{};
    final prevCloseBySym = <String, double>{};
    final livePriceBySym = <String, double>{};

    for (final entry in priceSpecs.entries) {
      final sym = entry.key;
      final spec = entry.value;
      final rng = math.Random(spec.seed);
      final series = <double>[];
      // Brownian bridge from log(startPrice) -> log(endPrice) so trends look organic
      final logStart = math.log(spec.startPrice);
      final logEnd = math.log(spec.endPrice);
      final walk = List<double>.filled(historyDays + 1, 0.0);
      for (var i = 1; i <= historyDays; i++) {
        // Box-Muller normal sample
        final u1 = (rng.nextDouble()).clamp(1e-6, 1.0);
        final u2 = rng.nextDouble();
        final z = math.sqrt(-2.0 * math.log(u1)) * math.cos(2 * math.pi * u2);
        walk[i] = walk[i - 1] + z * spec.vol;
      }
      final wEnd = walk[historyDays];
      final map = <String, double>{};
      for (var i = 0; i <= historyDays; i++) {
        final t = i / historyDays;
        final bridge = walk[i] - t * wEnd;
        final logP = logStart + t * (logEnd - logStart) + bridge * 0.65;
        final pVal = double.parse(math.exp(logP).toStringAsFixed(2));
        series.add(pVal);
        final dt = daysAgo(historyDays - i);
        map[MarketDataService.dateKeyOf(dt)] = pVal;
      }
      dailyPrices[sym] = map;
      livePriceBySym[sym] = series.last;
      prevCloseBySym[sym] = series[series.length - 2];
    }

    double priceOn(String sym, int dAgo) {
      final key = MarketDataService.dateKeyOf(daysAgo(dAgo));
      return dailyPrices[sym]?[key] ?? livePriceBySym[sym] ?? 100.0;
    }

    // 2. Accounts (4 clean Cashew-styled accounts)
    const acctBrokerage = 'demo-acct-brokerage';
    const acctRoth = 'demo-acct-roth';
    const acctCrypto = 'demo-acct-crypto';
    const acctMetals = 'demo-acct-metals';

    final demoAccounts = [
      AccountsCompanion.insert(
        id: acctBrokerage,
        name: 'Brokerage',
        notes: const Value('Charles Schwab'),
        accountType: Value(AccountType.brokerage.dbValue),
        defaultCurrency: const Value('USD'),
        costBasisMethod: Value(CostBasisMethod.fifo.dbValue),
        colorValue: const Value(0xFF63A355),
        iconName: const Value('investment.png'),
        sortOrder: const Value(0),
      ),
      AccountsCompanion.insert(
        id: acctRoth,
        name: 'Roth IRA',
        notes: const Value('Vanguard'),
        accountType: Value(AccountType.rothIra.dbValue),
        defaultCurrency: const Value('USD'),
        costBasisMethod: Value(CostBasisMethod.fifo.dbValue),
        colorValue: const Value(0xFF26A69A),
        iconName: const Value('plant.png'),
        sortOrder: const Value(1),
      ),
      AccountsCompanion.insert(
        id: acctCrypto,
        name: 'Crypto Vault',
        notes: const Value('Hardware Wallet'),
        accountType: Value(AccountType.selfCustodyWallet.dbValue),
        defaultCurrency: const Value('USD'),
        costBasisMethod: Value(CostBasisMethod.fifo.dbValue),
        colorValue: const Value(0xFFFFA726),
        iconName: const Value('crypto.png'),
        sortOrder: const Value(2),
      ),
      AccountsCompanion.insert(
        id: acctMetals,
        name: 'Gold Bullion',
        notes: const Value('Home Safe'),
        accountType: Value(AccountType.physicalVault.dbValue),
        defaultCurrency: const Value('USD'),
        costBasisMethod: Value(CostBasisMethod.fifo.dbValue),
        colorValue: const Value(0xFFD4AF37),
        iconName: const Value('safe-box.png'),
        sortOrder: const Value(3),
      ),
    ];

    // 3. Assets (with built-in ETF look-through weights & GICS sectors)
    final demoAssets = [
      AssetsCompanion.insert(
        id: 'demo-asset-voo',
        symbol: 'VOO',
        name: 'Vanguard S&P 500 ETF',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.etf.dbValue),
        currency: const Value('USD'),
        sector: const Value('ETF'),
        sectorWeightsJson:
            Value(jsonEncode(MarketDataService.builtInEtfSectorWeights['VOO'])),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-qqqm',
        symbol: 'QQQM',
        name: 'Invesco NASDAQ 100 ETF',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.etf.dbValue),
        currency: const Value('USD'),
        sector: const Value('ETF'),
        sectorWeightsJson: Value(
            jsonEncode(MarketDataService.builtInEtfSectorWeights['QQQM'])),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-vti',
        symbol: 'VTI',
        name: 'Vanguard Total Stock Market ETF',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.etf.dbValue),
        currency: const Value('USD'),
        sector: const Value('ETF'),
        sectorWeightsJson:
            Value(jsonEncode(MarketDataService.builtInEtfSectorWeights['VTI'])),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-vxus',
        symbol: 'VXUS',
        name: 'Vanguard Total Intl Stock ETF',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.etf.dbValue),
        currency: const Value('USD'),
        sector: const Value('ETF'),
        sectorWeightsJson: Value(
            jsonEncode(MarketDataService.builtInEtfSectorWeights['VXUS'])),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-schd',
        symbol: 'SCHD',
        name: 'Schwab US Dividend Equity ETF',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.etf.dbValue),
        currency: const Value('USD'),
        sector: const Value('ETF'),
        sectorWeightsJson: Value(
            jsonEncode(MarketDataService.builtInEtfSectorWeights['SCHD'])),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-aapl',
        symbol: 'AAPL',
        name: 'Apple Inc.',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.stock.dbValue),
        currency: const Value('USD'),
        sector: const Value('Technology'),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-msft',
        symbol: 'MSFT',
        name: 'Microsoft Corporation',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.stock.dbValue),
        currency: const Value('USD'),
        sector: const Value('Technology'),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-nvda',
        symbol: 'NVDA',
        name: 'NVIDIA Corporation',
        assetClass: AssetClass.equity.dbValue,
        subType: Value(AssetSubType.stock.dbValue),
        currency: const Value('USD'),
        sector: const Value('Technology'),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-btc',
        symbol: 'BTC',
        name: 'Bitcoin',
        assetClass: AssetClass.digitalAsset.dbValue,
        subType: Value(AssetSubType.crypto.dbValue),
        currency: const Value('USD'),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-eth',
        symbol: 'ETH',
        name: 'Ethereum',
        assetClass: AssetClass.digitalAsset.dbValue,
        subType: Value(AssetSubType.crypto.dbValue),
        currency: const Value('USD'),
      ),
      AssetsCompanion.insert(
        id: 'demo-asset-sol',
        symbol: 'SOL',
        name: 'Solana',
        assetClass: AssetClass.digitalAsset.dbValue,
        subType: Value(AssetSubType.crypto.dbValue),
        currency: const Value('USD'),
      ),
    ];

    // 4. User-created Tags for Analytics -> Tags breakdown
    const catCore = 'demo-cat-core';
    const catGrowth = 'demo-cat-growth';
    const catHard = 'demo-cat-hard';
    final demoCategories = [
      CategoriesCompanion.insert(
        id: catCore,
        name: 'Core Index',
        colorValue: const Value(0xFF63A355),
        iconName: const Value('charts.png'),
      ),
      CategoriesCompanion.insert(
        id: catGrowth,
        name: 'Tech & Growth',
        colorValue: const Value(0xFF5C6BC0),
        iconName: const Value('rocket.png'),
      ),
      CategoriesCompanion.insert(
        id: catHard,
        name: 'Hard Assets',
        colorValue: const Value(0xFFD4AF37),
        iconName: const Value('treasure.png'),
      ),
    ];

    final demoHoldingCats = [
      HoldingCategoriesCompanion.insert(
          accountId: acctBrokerage,
          assetId: 'demo-asset-voo',
          categoryId: catCore),
      HoldingCategoriesCompanion.insert(
          accountId: acctBrokerage,
          assetId: 'demo-asset-schd',
          categoryId: catCore),
      HoldingCategoriesCompanion.insert(
          accountId: acctBrokerage,
          assetId: 'demo-asset-qqqm',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctBrokerage,
          assetId: 'demo-asset-aapl',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctBrokerage,
          assetId: 'demo-asset-nvda',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctRoth,
          assetId: 'demo-asset-vti',
          categoryId: catCore),
      HoldingCategoriesCompanion.insert(
          accountId: acctRoth,
          assetId: 'demo-asset-vxus',
          categoryId: catCore),
      HoldingCategoriesCompanion.insert(
          accountId: acctRoth,
          assetId: 'demo-asset-msft',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctCrypto,
          assetId: 'demo-asset-btc',
          categoryId: catHard),
      HoldingCategoriesCompanion.insert(
          accountId: acctCrypto,
          assetId: 'demo-asset-eth',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctCrypto,
          assetId: 'demo-asset-sol',
          categoryId: catGrowth),
      HoldingCategoriesCompanion.insert(
          accountId: acctMetals, assetId: 'asset-xau', categoryId: catHard),
    ];

    // 5. Realistic Chronological Ledger (zero-dust cash + DCA + dividends)
    final acts = <ActivitiesCompanion>[];
    var actIdx = 0;

    void addDeposit(String acct, int dAgo, double amount, String note) {
      acts.add(ActivitiesCompanion.insert(
        id: 'demo-act-${++actIdx}',
        accountId: acct,
        activityType: ActivityType.deposit.dbValue,
        timestamp: daysAgo(dAgo).subtract(const Duration(minutes: 5)),
        cashAmount: Value(amount.toStringAsFixed(2)),
        currency: const Value('USD'),
        source: const Value('demo'),
        notes: Value(note),
      ));
    }

    void addBuy(
      String acct,
      String assetId,
      String sym,
      int dAgo,
      double qty, {
      double? overrideUnitPrice,
      String note = '',
      String? metalWeight,
      String? metalUnit,
      String? metalPurity,
    }) {
      final px = overrideUnitPrice ?? priceOn(sym, dAgo);
      final cash = double.parse((qty * px).toStringAsFixed(2));
      acts.add(ActivitiesCompanion.insert(
        id: 'demo-act-${++actIdx}',
        accountId: acct,
        assetId: Value(assetId),
        activityType: ActivityType.buy.dbValue,
        timestamp: daysAgo(dAgo),
        quantity: Value(DecimalUtils.toDbString(
            Decimal.parse(qty.toStringAsFixed(6)))),
        unitPrice: Value(px.toStringAsFixed(2)),
        cashAmount: Value(cash.toStringAsFixed(2)),
        currency: const Value('USD'),
        source: const Value('demo'),
        notes: Value(note),
        metalWeight: Value(metalWeight),
        metalWeightUnit: Value(metalUnit),
        metalPurity: Value(metalPurity),
      ));
    }

    void addDividend(
        String acct, String assetId, int dAgo, double amount, String note) {
      acts.add(ActivitiesCompanion.insert(
        id: 'demo-act-${++actIdx}',
        accountId: acct,
        assetId: Value(assetId),
        activityType: ActivityType.dividend.dbValue,
        timestamp: daysAgo(dAgo),
        cashAmount: Value(amount.toStringAsFixed(2)),
        currency: const Value('USD'),
        source: const Value('demo'),
        notes: Value(note),
      ));
    }

    // Brokerage deposits + phased DCA buys (leaves ~$1,420.50 USD cash)
    final b1Voo = 14.0 * priceOn('VOO', 395);
    final b1Qqq = 22.0 * priceOn('QQQM', 395);
    final b1Schd = 35.0 * priceOn('SCHD', 395);
    addDeposit(acctBrokerage, 395, b1Voo + b1Qqq + b1Schd + 500.0,
        'Initial brokerage transfer');
    addBuy(acctBrokerage, 'demo-asset-voo', 'VOO', 395, 14.0,
        note: 'Core S&P 500 position');
    addBuy(acctBrokerage, 'demo-asset-qqqm', 'QQQM', 395, 22.0,
        note: 'Nasdaq 100 allocation');
    addBuy(acctBrokerage, 'demo-asset-schd', 'SCHD', 395, 35.0,
        note: 'Dividend income core');

    final b2Aapl = 15.0 * priceOn('AAPL', 290);
    final b2Nvda = 28.0 * priceOn('NVDA', 290);
    addDeposit(acctBrokerage, 290, b2Aapl + b2Nvda + 400.0, 'Quarterly funding');
    addBuy(acctBrokerage, 'demo-asset-aapl', 'AAPL', 290, 15.0);
    addBuy(acctBrokerage, 'demo-asset-nvda', 'NVDA', 290, 28.0);

    addDividend(acctBrokerage, 'demo-asset-voo', 260, 24.80, 'Q1 VOO dividend');
    addDividend(
        acctBrokerage, 'demo-asset-schd', 255, 26.40, 'Q1 SCHD dividend');

    final b3Voo = 8.0 * priceOn('VOO', 180);
    final b3Qqq = 10.0 * priceOn('QQQM', 180);
    addDeposit(acctBrokerage, 180, b3Voo + b3Qqq + 250.0, 'Mid-year DCA');
    addBuy(acctBrokerage, 'demo-asset-voo', 'VOO', 180, 8.0);
    addBuy(acctBrokerage, 'demo-asset-qqqm', 'QQQM', 180, 10.0);

    addDividend(acctBrokerage, 'demo-asset-voo', 165, 38.20, 'Q2 VOO dividend');
    addDividend(
        acctBrokerage, 'demo-asset-schd', 160, 27.95, 'Q2 SCHD dividend');

    final b4Nvda = 12.0 * priceOn('NVDA', 72);
    final b4Voo = 5.0 * priceOn('VOO', 32);
    addDeposit(acctBrokerage, 72, b4Nvda + b4Voo + 100.0, 'Auto-invest transfer');
    addBuy(acctBrokerage, 'demo-asset-nvda', 'NVDA', 72, 12.0);
    addDividend(acctBrokerage, 'demo-asset-voo', 62, 41.15, 'Q3 VOO dividend');
    addDividend(acctBrokerage, 'demo-asset-schd', 58, 29.50, 'Q3 SCHD dividend');
    addBuy(acctBrokerage, 'demo-asset-voo', 'VOO', 32, 5.0,
        note: 'Monthly DCA');
    addDividend(
        acctBrokerage, 'demo-asset-aapl', 9, 14.75, 'Quarterly AAPL dividend');

    // Roth IRA contributions + buys
    final r1Vti = 28.0 * priceOn('VTI', 380);
    final r1Vxus = 55.0 * priceOn('VXUS', 380);
    final r1Msft = 6.0 * priceOn('MSFT', 380);
    addDeposit(acctRoth, 380, r1Vti + r1Vxus + r1Msft + 220.0,
        'Annual Roth IRA contribution');
    addBuy(acctRoth, 'demo-asset-vti', 'VTI', 380, 28.0);
    addBuy(acctRoth, 'demo-asset-vxus', 'VXUS', 380, 55.0);
    addBuy(acctRoth, 'demo-asset-msft', 'MSFT', 380, 6.0);

    addDividend(acctRoth, 'demo-asset-vti', 190, 29.40, 'VTI dividend');
    final r2Vti = 12.0 * priceOn('VTI', 110);
    final r2Msft = 4.0 * priceOn('MSFT', 110);
    addDeposit(acctRoth, 110, r2Vti + r2Msft, 'Roth IRA contribution');
    addBuy(acctRoth, 'demo-asset-vti', 'VTI', 110, 12.0);
    addBuy(acctRoth, 'demo-asset-msft', 'MSFT', 110, 4.0);
    addDividend(acctRoth, 'demo-asset-vxus', 22, 34.80, 'VXUS dividend');

    // Crypto Vault
    final c1Btc = 0.085 * priceOn('BTC', 360);
    final c1Eth = 0.95 * priceOn('ETH', 360);
    addDeposit(acctCrypto, 360, c1Btc + c1Eth, 'Crypto purchase funding');
    addBuy(acctCrypto, 'demo-asset-btc', 'BTC', 360, 0.085,
        note: 'Cold storage stack');
    addBuy(acctCrypto, 'demo-asset-eth', 'ETH', 360, 0.95);

    final c2Btc = 0.035 * priceOn('BTC', 140);
    final c2Sol = 14.0 * priceOn('SOL', 140);
    addDeposit(acctCrypto, 140, c2Btc + c2Sol, 'DCA crypto funding');
    addBuy(acctCrypto, 'demo-asset-btc', 'BTC', 140, 0.035);
    addBuy(acctCrypto, 'demo-asset-sol', 'SOL', 140, 14.0);

    final c3Btc = 0.015 * priceOn('BTC', 14);
    addDeposit(acctCrypto, 14, c3Btc, 'Monthly BTC stack');
    addBuy(acctCrypto, 'demo-asset-btc', 'BTC', 14, 0.015,
        note: 'Recurring BTC buy');

    // Physical Gold Bullion (weight + purity tracking!)
    final g1 = 1.0 * (priceOn('XAU', 320) + 55.0);
    final g2 = 1.0 * (priceOn('XAU', 150) + 45.0);
    final g3 = 0.5 * (priceOn('XAU', 45) + 30.0);
    addDeposit(acctMetals, 320, g1, 'Bullion purchase');
    addBuy(
      acctMetals,
      'asset-xau',
      'XAU',
      320,
      1.0,
      overrideUnitPrice: g1,
      note: '1 oz American Gold Eagle (22k)',
      metalWeight: '1.0909',
      metalUnit: MetalWeightUnit.troyOz.dbValue,
      metalPurity: '0.9167',
    );
    addDeposit(acctMetals, 150, g2, 'Bullion purchase');
    addBuy(
      acctMetals,
      'asset-xau',
      'XAU',
      150,
      1.0,
      overrideUnitPrice: g2,
      note: '1 oz Canadian Gold Maple (.9999)',
      metalWeight: '1.0',
      metalUnit: MetalWeightUnit.troyOz.dbValue,
      metalPurity: '0.9999',
    );
    addDeposit(acctMetals, 45, g3, 'Bullion purchase');
    addBuy(
      acctMetals,
      'asset-xau',
      'XAU',
      45,
      0.5,
      overrideUnitPrice: g3 / 0.5,
      note: '1/2 oz Gold Krugerrand',
      metalWeight: '0.5455',
      metalUnit: MetalWeightUnit.troyOz.dbValue,
      metalPurity: '0.9167',
    );

    // 6. Commit everything in ONE fast atomic SQLite transaction
    await db.transaction(() async {
      for (final a in demoAccounts) {
        await db.into(db.accounts).insertOnConflictUpdate(a);
      }
      for (final a in demoAssets) {
        await db.into(db.assets).insertOnConflictUpdate(a);
      }
      for (final c in demoCategories) {
        await db.into(db.categories).insertOnConflictUpdate(c);
      }
      for (final hc in demoHoldingCats) {
        await db.into(db.holdingCategories).insertOnConflictUpdate(hc);
      }
      await db.batch((batch) {
        batch.insertAllOnConflictUpdate(db.activities, acts);
        for (final sym in livePriceBySym.keys) {
          final live = livePriceBySym[sym]!;
          final prev = prevCloseBySym[sym] ?? live;
          final pct = prev > 0 ? ((live - prev) / prev) * 100.0 : 0.0;
          batch.insert(
            db.priceQuotes,
            PriceQuotesCompanion.insert(
              symbol: sym,
              currency: const Value('USD'),
              price: live.toStringAsFixed(2),
              previousClose: Value(prev.toStringAsFixed(2)),
              changePercent: Value(pct.toStringAsFixed(2)),
              source: const Value('demo'),
              updatedAt: Value(now),
            ),
            mode: InsertMode.insertOrReplace,
          );
          final map = dailyPrices[sym]!;
          for (final h in map.entries) {
            batch.insert(
              db.historicalPrices,
              HistoricalPricesCompanion.insert(
                symbol: sym,
                dateKey: h.key,
                closePrice: h.value.toStringAsFixed(2),
                currency: const Value('USD'),
                source: const Value('demo'),
              ),
              mode: InsertMode.insertOrReplace,
            );
          }
        }
      });
    });
  }
}
