import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/services/demo_portfolio_service.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('DemoPortfolioService seeds a valid multi-asset portfolio with history',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await DemoPortfolioService.seedDemoPortfolio(db);

    final accounts = await db.getAllAccounts();
    final assets = await db.select(db.assets).get();
    final activities = await db.getAllActivitiesChronological();
    final quotes = await db.select(db.priceQuotes).get();
    final histRows = await db.select(db.historicalPrices).get();

    expect(accounts.length, 4);
    expect(activities.length, greaterThan(20));
    expect(quotes.length, 12);
    expect(histRows.length, greaterThan(4000));

    final quotesMap = {for (final q in quotes) q.symbol.toUpperCase(): q};
    final snap = AccountingEngine.computePortfolio(
      accounts: accounts,
      assets: assets,
      activities: activities,
      quotesBySymbol: quotesMap,
      liveFxRates: const {},
      baseCurrency: 'USD',
    );

    expect(snap.totalNetWorthBase > Decimal.fromInt(40000), isTrue);
    expect(snap.holdings.length, greaterThanOrEqualTo(10));
    expect(snap.sectorBreakdownEquities.isNotEmpty, isTrue);

    final histMap = <String, Map<String, Decimal>>{};
    for (final r in histRows) {
      final p = Decimal.tryParse(r.closePrice);
      if (p != null) {
        histMap.putIfAbsent(r.symbol.toUpperCase(), () => {})[r.dateKey] = p;
      }
    }
    final series = NetWorthEngine.reconstruct(
      accounts: accounts,
      assets: assets,
      activities: activities,
      historicalPricesBySymbol: histMap,
      liveQuotesBySymbol: quotesMap,
      historicalFxToBase: const {},
      liveFxRates: const {},
      baseCurrency: 'USD',
      range: NetWorthRange.oneYear,
    );
    expect(series.points.length, greaterThan(300));
    expect(series.twrPercent > Decimal.zero, isTrue);

    await DemoPortfolioService.wipeAllData(db);
    expect(await db.getAllAccounts(), isEmpty);
    expect(await db.getAllActivitiesChronological(), isEmpty);
  });

  testWidgets('OnboardingScreen renders welcome flow and is skippable',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    var finished = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: CashewThemeBuilder.build(
            brightness: Brightness.light,
            accentColor: PistachioPalettes.pistachioGreen,
          ),
          home: OnboardingScreen(
            onFinished: () => finished = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Pistachio'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
  });
}
