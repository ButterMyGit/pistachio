import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/services/corporate_actions_service.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.baseCurrency = 'USD',
    this.themeMode = ThemeMode.system,
    this.accentColorValue = 0xFF63A355,
    this.materialYou = true,
    this.amoledDark = false,
    this.privacyMode = false,
    this.biometricLock = false,
    this.lastRefreshIso,
  });

  final String baseCurrency;
  final ThemeMode themeMode;
  final int accentColorValue;
  final bool materialYou;
  final bool amoledDark;
  final bool privacyMode;
  final bool biometricLock;
  final String? lastRefreshIso;

  Color get accentColor => Color(accentColorValue);

  AppSettings copyWith({
    String? baseCurrency,
    ThemeMode? themeMode,
    int? accentColorValue,
    bool? materialYou,
    bool? amoledDark,
    bool? privacyMode,
    bool? biometricLock,
    String? lastRefreshIso,
  }) {
    return AppSettings(
      baseCurrency: baseCurrency ?? this.baseCurrency,
      themeMode: themeMode ?? this.themeMode,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      materialYou: materialYou ?? this.materialYou,
      amoledDark: amoledDark ?? this.amoledDark,
      privacyMode: privacyMode ?? this.privacyMode,
      biometricLock: biometricLock ?? this.biometricLock,
      lastRefreshIso: lastRefreshIso ?? this.lastRefreshIso,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeIdx = prefs.getInt('themeMode') ?? 0;
    state = AppSettings(
      baseCurrency: prefs.getString('baseCurrency') ?? 'USD',
      themeMode: ThemeMode.values[modeIdx.clamp(0, 2)],
      accentColorValue:
          prefs.getInt('accentColorValue') ?? PistachioPalettes.pistachioGreen.toARGB32(),
      materialYou: prefs.getBool('materialYou') ?? true,
      amoledDark: prefs.getBool('amoledDark') ?? false,
      privacyMode: prefs.getBool('privacyMode') ?? false,
      biometricLock: prefs.getBool('biometricLock') ?? false,
      lastRefreshIso: prefs.getString('lastRefreshIso'),
    );
  }

  Future<void> update(AppSettings next) async {
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baseCurrency', next.baseCurrency);
    await prefs.setInt('themeMode', next.themeMode.index);
    await prefs.setInt('accentColorValue', next.accentColorValue);
    await prefs.setBool('materialYou', next.materialYou);
    await prefs.setBool('amoledDark', next.amoledDark);
    await prefs.setBool('privacyMode', next.privacyMode);
    await prefs.setBool('biometricLock', next.biometricLock);
    if (next.lastRefreshIso != null) {
      await prefs.setString('lastRefreshIso', next.lastRefreshIso!);
    }
  }

  Future<void> togglePrivacy() => update(state.copyWith(privacyMode: !state.privacyMode));
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>(
  (ref) => AppSettingsNotifier(),
);

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

/// Manages the active Drift database instance so restoring a backup can cleanly reopen it.
class DatabaseNotifier extends StateNotifier<AppDatabase> {
  DatabaseNotifier() : super(AppDatabase());

  Future<void> reopen() async {
    state = AppDatabase();
  }

  @override
  void dispose() {
    state.close();
    super.dispose();
  }
}

final databaseProvider =
    StateNotifierProvider<DatabaseNotifier, AppDatabase>((ref) {
  return DatabaseNotifier();
});

final accountsStreamProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(databaseProvider).watchAccounts();
});

final assetsStreamProvider = StreamProvider<List<Asset>>((ref) {
  return ref.watch(databaseProvider).watchAssets();
});

final activitiesStreamProvider = StreamProvider<List<Activity>>((ref) {
  return ref.watch(databaseProvider).watchActivities();
});

final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchCategories();
});

final priceQuotesStreamProvider = StreamProvider<List<PriceQuote>>((ref) {
  return ref.watch(databaseProvider).watchPriceQuotes();
});

final liveFxStreamProvider = StreamProvider<List<FxRate>>((ref) {
  return ref.watch(databaseProvider).watchLiveFxRates();
});

final pendingActionsStreamProvider =
    StreamProvider<List<PendingCorporateAction>>((ref) {
  return ref.watch(databaseProvider).watchPendingActions();
});

final accountCategoriesStreamProvider =
    StreamProvider<List<AccountCategory>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.accountCategories).watch();
});

final holdingCategoriesStreamProvider =
    StreamProvider<List<HoldingCategory>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.holdingCategories).watch();
});

final activityCategoriesStreamProvider =
    StreamProvider<List<ActivityCategory>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.activityCategories).watch();
});

final quotesMapProvider = Provider<Map<String, PriceQuote>>((ref) {
  final quotes = ref.watch(priceQuotesStreamProvider).valueOrNull ?? [];
  return {for (final q in quotes) q.symbol.toUpperCase(): q};
});

final liveFxMapProvider = Provider<Map<String, Decimal>>((ref) {
  final rows = ref.watch(liveFxStreamProvider).valueOrNull ?? [];
  final map = <String, Decimal>{};
  for (final r in rows) {
    final dec = DecimalUtils.tryParse(r.rate);
    if (dec != null && dec > Decimal.zero) {
      map['${r.baseCurrency.toUpperCase()}_${r.quoteCurrency.toUpperCase()}'] =
          dec;
    }
  }
  return map;
});

final portfolioProvider = Provider<PortfolioSnapshot>((ref) {
  final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
  final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
  final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
  final quotes = ref.watch(quotesMapProvider);
  final fx = ref.watch(liveFxMapProvider);
  final baseCurrency = ref.watch(appSettingsProvider).baseCurrency;

  return AccountingEngine.computePortfolio(
    accounts: accounts,
    assets: assets,
    activities: activities,
    quotesBySymbol: quotes,
    liveFxRates: fx,
    baseCurrency: baseCurrency,
  );
});

final netWorthRangeProvider =
    StateProvider<NetWorthRange>((ref) => NetWorthRange.oneYear);

final netWorthSeriesProvider = FutureProvider<NetWorthSeriesResult>((ref) async {
  final db = ref.watch(databaseProvider);
  final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
  final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
  final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
  final quotes = ref.watch(quotesMapProvider);
  final liveFx = ref.watch(liveFxMapProvider);
  final baseCurrency = ref.watch(appSettingsProvider).baseCurrency;
  final range = ref.watch(netWorthRangeProvider);

  final histPricesRows = await db.select(db.historicalPrices).get();
  final histPrices = <String, Map<String, Decimal>>{};
  for (final row in histPricesRows) {
    final dec = DecimalUtils.tryParse(row.closePrice);
    if (dec != null && dec > Decimal.zero) {
      histPrices
          .putIfAbsent(row.symbol.toUpperCase(), () => {})[row.dateKey] = dec;
    }
  }

  final allFxRows = await db.select(db.fxRates).get();
  final histFxRows = allFxRows.where((r) => r.dateKey != 'LIVE');
  final histFx = <String, Map<String, Decimal>>{};
  for (final row in histFxRows) {
    if (row.quoteCurrency.toUpperCase() != baseCurrency.toUpperCase()) continue;
    final dec = DecimalUtils.tryParse(row.rate);
    if (dec != null && dec > Decimal.zero) {
      histFx
          .putIfAbsent(row.baseCurrency.toUpperCase(), () => {})[row.dateKey] =
          dec;
    }
  }

  return NetWorthEngine.reconstruct(
    accounts: accounts,
    assets: assets,
    activities: activities,
    historicalPricesBySymbol: histPrices,
    liveQuotesBySymbol: quotes,
    historicalFxToBase: histFx,
    liveFxRates: liveFx,
    baseCurrency: baseCurrency,
    range: range,
  );
});

class RefreshState {
  const RefreshState({this.isRefreshing = false, this.statusMessage});
  final bool isRefreshing;
  final String? statusMessage;
}

class MarketRefreshNotifier extends StateNotifier<RefreshState> {
  MarketRefreshNotifier(this.ref) : super(const RefreshState());
  final Ref ref;

  Future<String> refreshAll() async {
    if (state.isRefreshing) return 'Already refreshing...';
    state = const RefreshState(isRefreshing: true, statusMessage: 'Updating prices & FX...');
    try {
      final db = ref.read(databaseProvider);
      final settings = ref.read(appSettingsProvider);
      final storage = ref.read(secureStorageProvider);
      final avKey = await storage.read(key: 'api_alphavantage');
      final fhKey = await storage.read(key: 'api_finnhub');
      final mpKey = await storage.read(key: 'api_metalprice');

      final acts = await db.getAllActivitiesChronological();
      final earliest = acts.isNotEmpty ? acts.first.timestamp : null;

      final service = MarketDataService(
        alphaVantageKey: avKey,
        finnhubKey: fhKey,
        metalpriceApiKey: mpKey,
      );

      final report = await service.refreshAll(
        db: db,
        baseCurrency: settings.baseCurrency,
        earliestActivityDate: earliest,
      );

      final liveFx = ref.read(liveFxMapProvider);
      final corpResult = await CorporateActionsService.syncEvents(
        db: db,
        dividends: report.dividendsFound,
        splits: report.splitsFound,
        liveFxRates: liveFx,
        baseCurrency: settings.baseCurrency,
      );

      await ref.read(appSettingsProvider.notifier).update(
            settings.copyWith(lastRefreshIso: DateTime.now().toIso8601String()),
          );
      ref.invalidate(netWorthSeriesProvider);

      final msg =
          'Updated ${report.updatedSymbols.length} assets, ${report.fxPairsUpdated} FX pairs'
          '${corpResult.autoPostedCount > 0 ? ', ${corpResult.autoPostedCount} auto-dividends posted' : ''}'
          '${corpResult.queuedPendingCount > 0 ? ', ${corpResult.queuedPendingCount} pending actions' : ''}.';
      state = RefreshState(isRefreshing: false, statusMessage: msg);
      return msg;
    } catch (e) {
      final msg = 'Refresh error: $e';
      state = RefreshState(isRefreshing: false, statusMessage: msg);
      return msg;
    }
  }
}

final marketRefreshProvider =
    StateNotifierProvider<MarketRefreshNotifier, RefreshState>(
  (ref) => MarketRefreshNotifier(ref),
);
