import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/services/demo_portfolio_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/onboarding_screen.dart';
import 'package:pistachio/ui/screens/pin_lock_screen.dart';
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

  test('PokemonCardService filters out digital-only TCG Pocket cards', () {
    expect(PokemonCardService.isDigitalPocketCard('A1-001'), isTrue);
    expect(PokemonCardService.isDigitalPocketCard('A2b-042'), isTrue);
    expect(PokemonCardService.isDigitalPocketCard('B2a-010'), isTrue);
    expect(PokemonCardService.isDigitalPocketCard('P-A-012'), isTrue);
    expect(
      PokemonCardService.isDigitalPocketCard(
        'custom-123',
        imageUrl: 'https://assets.tcgdex.net/en/tcgp/A1/001',
      ),
      isTrue,
    );
    expect(PokemonCardService.isDigitalPocketCard('smp-SM241'), isFalse);
    expect(PokemonCardService.isDigitalPocketCard('sv08-191'), isFalse);
    expect(PokemonCardService.isDigitalPocketCard('swsh7-215'), isFalse);
  });

  testWidgets('PinLockScreen renders 10-digit keypad for 4-digit PIN setup',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: CashewThemeBuilder.build(
            brightness: Brightness.light,
            accentColor: PistachioPalettes.pistachioGreen,
          ),
          home: const PinLockScreen(mode: PinScreenMode.setup),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create 4-Digit PIN'), findsOneWidget);
    for (var d = 0; d <= 9; d++) {
      expect(find.text('$d'), findsOneWidget);
    }
    await tester.tap(find.text('1'));
    await tester.tap(find.text('2'));
    await tester.tap(find.text('3'));
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm 4-Digit PIN'), findsOneWidget);
  });
}
