import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/pokemon_card_sheet.dart';

void main() {
  testWidgets('Add Pokémon Card sheet opens and renders cleanly with a Collectibles account',
      (tester) async {
    final now = DateTime(2026, 11, 30);
    final fakeAccounts = [
      Account(
        id: 'acc-pkm',
        name: 'Pokémon',
        accountType: AccountType.collectiblesBinder.dbValue,
        defaultCurrency: 'USD',
        iconName: 'folder.png',
        colorValue: 0xFFAB47BC,
        costBasisMethod: CostBasisMethod.fifo.dbValue,
        dividendBehavior: DividendBehavior.values.first.dbValue,
        defaultDrip: false,
        defaultTaxRate: '0',
        notes: '',
        isArchived: false,
        sortOrder: 0,
        createdAt: now,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountsStreamProvider.overrideWith((_) => Stream.value(fakeAccounts)),
        ],
        child: MaterialApp(
          theme: CashewThemeBuilder.build(
            brightness: Brightness.light,
            accentColor: PistachioPalettes.pistachioGreen,
          ),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () =>
                    showAddPokemonCardSheet(ctx, initialAccountId: 'acc-pkm'),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Add Pokémon Item'), findsOneWidget);
    expect(find.text('Single Card'), findsOneWidget);
    expect(find.text('Sealed (ETB / Box)'), findsOneWidget);
    expect(find.text('Find'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
