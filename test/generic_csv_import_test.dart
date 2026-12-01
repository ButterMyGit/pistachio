import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/services/pokemon_card_service.dart';

void main() {
  test('Generic CSV replaceAccountActivities and collectible dedupe prevent duplicate holdings', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    const acctId = 'collectibles-test-1';
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: acctId,
            name: 'Collectibles',
            accountType: Value(AccountType.collectiblesBinder.dbValue),
          ),
        );

    // Pre-existing manual card with PSA_8 underscore symbol
    final existingMeta = const PokemonCardMeta(
      cardId: 'swsh8-251',
      cardName: 'Mew V',
      setName: 'Fusion Strike',
      number: '251',
      isGraded: true,
      grader: 'PSA',
      grade: '8',
    ).toJsonString();

    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'existing-mew',
            symbol: 'PKM:SWSH8-251:HOLOFOIL:PSA_8',
            name: 'Mew V #251 · PSA 8',
            assetClass: AssetClass.collectible.dbValue,
            subType: Value(AssetSubType.pokemonCard.dbValue),
            sectorWeightsJson: Value(existingMeta),
          ),
        );
    await db.into(db.activities).insert(
          ActivitiesCompanion.insert(
            id: 'old-buy',
            accountId: acctId,
            assetId: const Value('existing-mew'),
            activityType: ActivityType.buy.dbValue,
            timestamp: DateTime(2026, 1, 1),
            quantity: const Value('1'),
            unitPrice: const Value('100.00'),
            cashAmount: const Value('100.00'),
          ),
        );

    // CSV importing same card with non-underscore PSA8 symbol + replaceAccountActivities: true
    final csv = [
      'Date,Type,Symbol,Name,Quantity,Unit Price,Amount,Currency,Fee,Notes,Market Price,Metadata',
      '2026-05-01,deposit,,,,,110.00,USD,0.00,Deposit,,',
      '2026-05-01,buy,PKM:SWSH8-251:HOLOFOIL:PSA8,Mew V #251 (PSA 8),1,110.00,110.00,USD,0.00,Imported slab,84.51,"${existingMeta.replaceAll('"', '""')}"',
    ].join('\n');

    final preview = CsvImporters.parseGenericCsv(
      csvContent: csv,
      accountId: acctId,
      mapping: const GenericCsvMapping(
        dateCol: 0,
        typeCol: 1,
        symbolCol: 2,
        nameCol: 3,
        quantityCol: 4,
        priceCol: 5,
        amountCol: 6,
        currencyCol: 7,
        feeCol: 8,
        notesCol: 9,
        marketPriceCol: 10,
        metadataCol: 11,
        defaultCurrency: 'USD',
        defaultAssetClass: AssetClass.collectible,
      ),
    );

    await ImportUtils.commitRows(
      db: db,
      accountId: acctId,
      rows: preview.rows,
      replaceAccountActivities: true,
    );

    final accounts = await db.getAllAccounts();
    final assets = await db.select(db.assets).get();
    final activities = await db.getAllActivitiesChronological();
    final quotes = await db.select(db.priceQuotes).get();
    final quotesBySym = {for (final q in quotes) q.symbol.toUpperCase(): q};

    // Must reuse existing asset (no duplicate asset row!)
    final mewAssets = assets.where((a) => a.symbol.contains('SWSH8-251')).toList();
    expect(mewAssets.length, 1);

    final portfolio = AccountingEngine.computePortfolio(
      accounts: accounts,
      assets: assets,
      activities: activities,
      quotesBySymbol: quotesBySym,
      liveFxRates: const {},
      baseCurrency: 'USD',
    );
    final acct = portfolio.accountById(acctId)!;
    expect(acct.holdings.length, 1);
    expect(acct.holdings.first.quantity, Decimal.one);
    expect(acct.holdings.first.marketValueBase, Decimal.parse('84.51'));
  });
}
