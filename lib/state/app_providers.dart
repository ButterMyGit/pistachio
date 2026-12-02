import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/corporate_actions_service.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  static const List<String> defaultHomeOrder = [
    'net_worth',
    'pending',
    'accounts',
    'asset_classes',
    'recent_transactions',
  ];

  static const List<String> defaultAnalyticsOrder = [
    'net_worth_history',
    'metrics',
    'asset_comparison',
    'portfolio_breakdown',
  ];

  const AppSettings({
    this.isLoaded = false,
    this.baseCurrency = 'USD',
    this.themeMode = ThemeMode.system,
    this.accentColorValue = 0xFF63A355,
    this.materialYou = true,
    this.amoledDark = false,
    this.privacyMode = false,
    this.biometricLock = false,
    this.lockTimeoutSeconds = 300,
    this.lastRefreshIso,
    this.defaultAccountId,
    this.homeSectionOrder = defaultHomeOrder,
    this.hiddenHomeSections = const {},
    this.analyticsSectionOrder = defaultAnalyticsOrder,
    this.hiddenAnalyticsSections = const {},
    this.enablePokemonTracking = false,
    this.hasCompletedOnboarding = false,
    this.isDemoMode = false,
    this.hadRealDataBeforeDemo = false,
  });

  final bool isLoaded;
  final String baseCurrency;
  final ThemeMode themeMode;
  final int accentColorValue;
  final bool materialYou;
  final bool amoledDark;
  final bool privacyMode;
  final bool biometricLock;
  final int lockTimeoutSeconds;
  final String? lastRefreshIso;
  final String? defaultAccountId;
  final List<String> homeSectionOrder;
  final Set<String> hiddenHomeSections;
  final List<String> analyticsSectionOrder;
  final Set<String> hiddenAnalyticsSections;
  final bool enablePokemonTracking;
  final bool hasCompletedOnboarding;
  final bool isDemoMode;
  final bool hadRealDataBeforeDemo;

  Color get accentColor => Color(accentColorValue);

  AppSettings copyWith({
    bool? isLoaded,
    String? baseCurrency,
    ThemeMode? themeMode,
    int? accentColorValue,
    bool? materialYou,
    bool? amoledDark,
    bool? privacyMode,
    bool? biometricLock,
    int? lockTimeoutSeconds,
    String? lastRefreshIso,
    String? defaultAccountId,
    bool clearDefaultAccount = false,
    List<String>? homeSectionOrder,
    Set<String>? hiddenHomeSections,
    List<String>? analyticsSectionOrder,
    Set<String>? hiddenAnalyticsSections,
    bool? enablePokemonTracking,
    bool? hasCompletedOnboarding,
    bool? isDemoMode,
    bool? hadRealDataBeforeDemo,
  }) {
    return AppSettings(
      isLoaded: isLoaded ?? this.isLoaded,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      themeMode: themeMode ?? this.themeMode,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      materialYou: materialYou ?? this.materialYou,
      amoledDark: amoledDark ?? this.amoledDark,
      privacyMode: privacyMode ?? this.privacyMode,
      biometricLock: biometricLock ?? this.biometricLock,
      lockTimeoutSeconds: lockTimeoutSeconds ?? this.lockTimeoutSeconds,
      lastRefreshIso: lastRefreshIso ?? this.lastRefreshIso,
      defaultAccountId: clearDefaultAccount
          ? null
          : (defaultAccountId ?? this.defaultAccountId),
      homeSectionOrder: homeSectionOrder ?? this.homeSectionOrder,
      hiddenHomeSections: hiddenHomeSections ?? this.hiddenHomeSections,
      analyticsSectionOrder:
          analyticsSectionOrder ?? this.analyticsSectionOrder,
      hiddenAnalyticsSections:
          hiddenAnalyticsSections ?? this.hiddenAnalyticsSections,
      enablePokemonTracking:
          enablePokemonTracking ?? this.enablePokemonTracking,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      hadRealDataBeforeDemo:
          hadRealDataBeforeDemo ?? this.hadRealDataBeforeDemo,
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
      isLoaded: true,
      baseCurrency: prefs.getString('baseCurrency') ?? 'USD',
      themeMode: ThemeMode.values[modeIdx.clamp(0, 2)],
      accentColorValue: prefs.getInt('accentColorValue') ??
          PistachioPalettes.pistachioGreen.toARGB32(),
      materialYou: prefs.getBool('materialYou') ?? true,
      amoledDark: prefs.getBool('amoledDark') ?? false,
      privacyMode: prefs.getBool('privacyMode') ?? false,
      biometricLock: prefs.getBool('biometricLock') ?? false,
      lockTimeoutSeconds: prefs.getInt('lockTimeoutSeconds') ?? 300,
      lastRefreshIso: prefs.getString('lastRefreshIso'),
      defaultAccountId: prefs.getString('defaultAccountId'),
      homeSectionOrder:
          prefs.getStringList('homeSectionOrder') ?? AppSettings.defaultHomeOrder,
      hiddenHomeSections:
          (prefs.getStringList('hiddenHomeSections') ?? const []).toSet(),
      analyticsSectionOrder: prefs.getStringList('analyticsSectionOrder') ??
          AppSettings.defaultAnalyticsOrder,
      hiddenAnalyticsSections:
          (prefs.getStringList('hiddenAnalyticsSections') ?? const []).toSet(),
      enablePokemonTracking: prefs.getBool('enablePokemonTracking') ?? false,
      hasCompletedOnboarding: prefs.getBool('hasCompletedOnboarding') ?? false,
      isDemoMode: prefs.getBool('isDemoMode') ?? false,
      hadRealDataBeforeDemo: prefs.getBool('hadRealDataBeforeDemo') ?? false,
    );
  }

  Future<void> update(AppSettings next) async {
    state = next.copyWith(isLoaded: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('baseCurrency', next.baseCurrency);
    await prefs.setInt('themeMode', next.themeMode.index);
    await prefs.setInt('accentColorValue', next.accentColorValue);
    await prefs.setBool('materialYou', next.materialYou);
    await prefs.setBool('amoledDark', next.amoledDark);
    await prefs.setBool('privacyMode', next.privacyMode);
    await prefs.setBool('biometricLock', next.biometricLock);
    await prefs.setInt('lockTimeoutSeconds', next.lockTimeoutSeconds);
    await prefs.setStringList('homeSectionOrder', next.homeSectionOrder);
    await prefs.setStringList(
        'hiddenHomeSections', next.hiddenHomeSections.toList());
    await prefs.setStringList(
        'analyticsSectionOrder', next.analyticsSectionOrder);
    await prefs.setStringList(
        'hiddenAnalyticsSections', next.hiddenAnalyticsSections.toList());
    await prefs.setBool('enablePokemonTracking', next.enablePokemonTracking);
    await prefs.setBool('hasCompletedOnboarding', next.hasCompletedOnboarding);
    await prefs.setBool('isDemoMode', next.isDemoMode);
    await prefs.setBool('hadRealDataBeforeDemo', next.hadRealDataBeforeDemo);
    if (next.lastRefreshIso != null) {
      await prefs.setString('lastRefreshIso', next.lastRefreshIso!);
    }
    if (next.defaultAccountId != null) {
      await prefs.setString('defaultAccountId', next.defaultAccountId!);
    } else {
      await prefs.remove('defaultAccountId');
    }
  }

  Future<void> setDefaultAccount(String? accountId) => update(
        accountId == null
            ? state.copyWith(clearDefaultAccount: true)
            : state.copyWith(defaultAccountId: accountId),
      );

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

/// Per-account historical value curve in the portfolio's base currency (e.g. USD).
final accountNetWorthSeriesProvider = FutureProvider.family<
    NetWorthSeriesResult,
    ({String accountId, NetWorthRange range})>((ref, args) async {
  final db = ref.watch(databaseProvider);
  final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
  final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
  final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
  final quotes = ref.watch(quotesMapProvider);
  final liveFx = ref.watch(liveFxMapProvider);
  final baseCurrency = ref.watch(appSettingsProvider).baseCurrency;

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
    range: args.range,
    filterAccountId: args.accountId,
  );
});

class RefreshState {
  const RefreshState({
    this.isRefreshing = false,
    this.isFromPull = false,
    this.statusMessage,
  });
  final bool isRefreshing;
  final bool isFromPull;
  final String? statusMessage;
}

class MarketRefreshNotifier extends StateNotifier<RefreshState> {
  MarketRefreshNotifier(this.ref) : super(const RefreshState());
  final Ref ref;

  Future<String> refreshAll({bool fromPull = false}) async {
    if (state.isRefreshing) return 'Already refreshing...';
    state = RefreshState(
      isRefreshing: true,
      isFromPull: fromPull,
      statusMessage: 'Updating prices & FX...',
    );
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

      var pokemonUpdated = 0;
      if (settings.enablePokemonTracking) {
        final pkmTcgKey = await storage.read(key: 'api_pokemontcg');
        final justTcgKey = await storage.read(key: 'api_justtcg');
        final priceTrackerKey = await storage.read(key: 'api_pokemonpricetracker');
        final pkmService = PokemonCardService(
          pokemonTcgApiKey: pkmTcgKey,
          justTcgApiKey: justTcgKey,
          priceTrackerApiKey: priceTrackerKey,
        );
        pokemonUpdated = await pkmService.refreshPokemonCards(db: db);
      }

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
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);

      final msg =
          'Updated ${report.updatedSymbols.length} assets, ${report.fxPairsUpdated} FX pairs'
          '${pokemonUpdated > 0 ? ', $pokemonUpdated Pokémon cards' : ''}'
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

/// Normalized percentage-return time series per held symbol for the Analytics
/// Asset Performance Comparison chart.
class AssetPerfSeries {
  const AssetPerfSeries({
    required this.symbol,
    required this.displayLabel,
    required this.name,
    required this.assetClass,
    required this.marketValueBase,
    required this.points, // (date, percentChangeFromStart)
    required this.totalReturnPercent,
    this.imageUrl,
  });

  final String symbol;
  final String displayLabel;
  final String name;
  final AssetClass assetClass;
  final double marketValueBase;
  final String? imageUrl;
  final List<({DateTime date, double pct})> points;
  final double totalReturnPercent;
}

/// Independent timeframe selector for the Analytics Asset Performance Comparison card.
final compareRangeProvider =
    StateProvider<NetWorthRange>((ref) => NetWorthRange.oneYear);

final assetComparisonProvider =
    FutureProvider<Map<String, AssetPerfSeries>>((ref) async {
  final db = ref.watch(databaseProvider);
  final portfolio = ref.watch(portfolioProvider);
  final range = ref.watch(compareRangeProvider);
  final quotes = ref.watch(quotesMapProvider);

  // Deduplicate held assets by canonical symbol (aggregating market value across
  // accounts and keeping earliest lot date + avg cost so collectibles / Pokémon
  // cards & sealed items also compare cleanly without name collisions!).
  final heldBySym = <String, ({
    String baseLabel,
    String variantHint,
    String name,
    AssetClass assetClass,
    String? imageUrl,
    double marketValueBase,
    DateTime? acqDate,
    double avgCost,
  })>{};
  for (final h in portfolio.holdings) {
    final sym = h.asset.symbol.toUpperCase();
    final cls = AssetClass.fromDb(h.asset.assetClass);
    final pkm = PokemonCardMeta.tryParse(h.asset.sectorWeightsJson);
    final baseLabel = pkm != null ? pkm.shortTitle : sym;
    final variantHint = pkm != null
        ? (pkm.isGraded && pkm.grader != null && pkm.grade != null
            ? '${pkm.grader} ${pkm.grade}'
            : pkm.isSealed
                ? (pkm.sealedKind ?? 'Sealed')
                : pkm.condition)
        : '';
    DateTime? earliest;
    for (final lot in h.openLots) {
      if (earliest == null || lot.acquiredAt.isBefore(earliest)) {
        earliest = lot.acquiredAt;
      }
    }
    final prev = heldBySym[sym];
    if (prev == null) {
      heldBySym[sym] = (
        baseLabel: baseLabel,
        variantHint: variantHint,
        name: pkm != null ? '${pkm.setName} · ${pkm.variantLabel}' : h.asset.name,
        assetClass: cls,
        imageUrl: pkm?.resolvedImageUrl,
        marketValueBase: h.marketValueBase.toDouble(),
        acqDate: earliest,
        avgCost: h.averageCostNative.toDouble(),
      );
    } else {
      final mergedEarliest = (earliest != null &&
              (prev.acqDate == null || earliest.isBefore(prev.acqDate!)))
          ? earliest
          : prev.acqDate;
      heldBySym[sym] = (
        baseLabel: prev.baseLabel,
        variantHint: prev.variantHint,
        name: prev.name,
        assetClass: prev.assetClass,
        imageUrl: prev.imageUrl,
        marketValueBase: prev.marketValueBase + h.marketValueBase.toDouble(),
        acqDate: mergedEarliest,
        avgCost: prev.avgCost,
      );
    }
  }
  if (heldBySym.isEmpty) return const {};

  // Disambiguate displayLabel if two distinct holdings share the same card title
  // (e.g. a Raw Near Mint copy and a PSA 10 slab of the same card).
  final labelCounts = <String, int>{};
  for (final info in heldBySym.values) {
    labelCounts[info.baseLabel] = (labelCounts[info.baseLabel] ?? 0) + 1;
  }

  final allHist = await db.select(db.historicalPrices).get();
  final bySym = <String, Map<String, double>>{};
  for (final r in allHist) {
    if (r.source == 'cost_basis') continue;
    final sym = r.symbol.toUpperCase();
    if (!heldBySym.containsKey(sym)) continue;
    final val = double.tryParse(r.closePrice);
    if (val != null && val > 0) {
      bySym.putIfAbsent(sym, () => {})[r.dateKey] = val;
    }
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = switch (range) {
    NetWorthRange.all => DateTime(2020, 1, 1),
    NetWorthRange.ytd => DateTime(today.year, 1, 1),
    _ => today.subtract(Duration(days: range.days)),
  };
  final startKey = MarketDataService.dateKeyOf(start);
  final todayKey = MarketDataService.dateKeyOf(today);

  final result = <String, AssetPerfSeries>{};
  for (final entry in heldBySym.entries) {
    final sym = entry.key;
    final info = entry.value;
    final hist = Map<String, double>.from(bySym[sym] ?? {});
    if (hist.isEmpty && info.acqDate != null && info.avgCost > 0) {
      final acqKey = MarketDataService.dateKeyOf(info.acqDate!);
      hist[acqKey] = info.avgCost;
    }
    final liveQ = quotes[sym];
    if (liveQ != null) {
      final lp = double.tryParse(liveQ.price);
      if (lp != null && lp > 0) hist[todayKey] = lp;
    }
    final keys = hist.keys.where((k) => k.compareTo(startKey) >= 0).toList()
      ..sort();
    // If an item was bought before rangeStart and only has purchase + today price,
    // still anchor it at rangeStart using its prior known price!
    if (keys.length < 2 && hist.length >= 2) {
      final allKeys = hist.keys.toList()..sort();
      final before = allKeys.where((k) => k.compareTo(startKey) < 0).toList();
      if (before.isNotEmpty && keys.isNotEmpty) {
        hist[startKey] = hist[before.last]!;
        keys.insert(0, startKey);
      }
    }
    if (keys.length < 2) continue;

    final basePrice = hist[keys.first]!;
    if (basePrice <= 0) continue;

    final pts = <({DateTime date, double pct})>[];
    for (final k in keys) {
      final dt = DateTime.tryParse(k);
      if (dt == null) continue;
      final pct = ((hist[k]! - basePrice) / basePrice) * 100.0;
      pts.add((date: dt, pct: pct));
    }
    if (pts.length >= 2) {
      final displayLabel = (labelCounts[info.baseLabel] ?? 1) > 1 &&
              info.variantHint.isNotEmpty
          ? '${info.baseLabel} (${info.variantHint})'
          : info.baseLabel;
      result[sym] = AssetPerfSeries(
        symbol: sym,
        displayLabel: displayLabel,
        name: info.name,
        assetClass: info.assetClass,
        marketValueBase: info.marketValueBase,
        imageUrl: info.imageUrl,
        points: pts,
        totalReturnPercent: pts.last.pct,
      );
    }
  }
  return result;
});

/// Active bottom-navigation tab index (0=Home, 1=Transactions, 2=Analytics, 3=More).
final navTabIndexProvider = StateProvider<int>((ref) => 0);

/// Optional account filter for the Transactions tab (set when tapping "See All" on an Account page).
final transactionsAccountFilterProvider = StateProvider<String?>((ref) => null);

/// One-shot signal telling Transactions to switch to "All Months" when jumping from an Account page.
final transactionsShowAllMonthsProvider = StateProvider<bool>((ref) => false);
