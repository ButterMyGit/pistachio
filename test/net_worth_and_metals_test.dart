import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';

void main() {
  group('Precious Metals Weight & Purity Calculations', () {
    test('22k Gold Eagle 1 oz gross converts to exact 0.9167 fine troy oz & melt value', () {
      final fineOz = PreciousMetals.toFineTroyOunces(
        weight: Decimal.one,
        unit: MetalWeightUnit.troyOz,
        purity: Decimal.parse('0.9167'),
      );
      expect(fineOz, Decimal.parse('0.9167'));

      final melt = PreciousMetals.meltValue(
        weight: Decimal.one,
        unit: MetalWeightUnit.troyOz,
        purity: Decimal.parse('0.9167'),
        spotPricePerTroyOz: Decimal.parse('2700.00'),
      );
      expect(melt, Decimal.parse('2475.09'));
    });

    test('100g .9999 fine gold bar converts accurately from grams to fine troy oz', () {
      final fineOz = PreciousMetals.toFineTroyOunces(
        weight: Decimal.fromInt(100),
        unit: MetalWeightUnit.gram,
        purity: Decimal.parse('0.9999'),
      );
      // 100 / 31.1034768 * 0.9999 = 3.21475314...
      expect(fineOz.toDouble(), closeTo(3.21475314, 0.00001));
    });
  });

  group('Historical Net Worth Reconstruction', () {
    test('replays chronological buys against historical closes and computes TWR', () {
      final acct = Account(
        id: 'a1',
        name: 'Brokerage',
        accountType: 'brokerage',
        defaultCurrency: 'USD',
        iconName: 'investment.png',
        colorValue: 0xFF63A355,
        costBasisMethod: 'fifo',
        dividendBehavior: 'pending_queue',
        defaultDrip: false,
        defaultTaxRate: '0',
        notes: '',
        sortOrder: 0,
        isArchived: false,
        createdAt: DateTime(2025, 1, 1),
      );
      final spy = Asset(
        id: 'spy',
        symbol: 'SPY',
        name: 'SPDR S&P 500',
        assetClass: 'equity',
        subType: 'etf',
        currency: 'USD',
        exchange: 'NYSE',
        sector: 'ETF',
        sectorWeightsJson: null,
        manualSectorOverride: false,
        metalCode: null,
        defaultPurity: '0.9999',
        defaultWeightUnit: 'troy_oz',
        coingeckoId: null,
        krakenSymbol: null,
        defaultTaxRate: null,
        notes: '',
        createdAt: DateTime(2025, 1, 1),
      );

      final acts = [
        Activity(
          id: '1',
          accountId: 'a1',
          counterpartyAccountId: null,
          assetId: null,
          counterpartyAssetId: null,
          activityType: ActivityType.deposit.dbValue,
          timestamp: DateTime(2025, 1, 1),
          quantity: '0',
          counterpartyQuantity: '0',
          unitPrice: '0',
          cashAmount: '1000.00',
          currency: 'USD',
          counterpartyCurrency: null,
          fxRateToBase: '1',
          fee: '0',
          tax: '0',
          taxRate: null,
          isDrip: false,
          metalWeight: null,
          metalWeightUnit: null,
          metalPurity: null,
          specificLotIdsJson: null,
          externalRef: null,
          dedupeHash: null,
          source: 'manual',
          notes: '',
          createdAt: DateTime(2025, 1, 1),
        ),
        Activity(
          id: '2',
          accountId: 'a1',
          counterpartyAccountId: null,
          assetId: 'spy',
          counterpartyAssetId: null,
          activityType: ActivityType.buy.dbValue,
          timestamp: DateTime(2025, 1, 1),
          quantity: '2',
          counterpartyQuantity: '0',
          unitPrice: '500.00',
          cashAmount: '1000.00',
          currency: 'USD',
          counterpartyCurrency: null,
          fxRateToBase: '1',
          fee: '0',
          tax: '0',
          taxRate: null,
          isDrip: false,
          metalWeight: null,
          metalWeightUnit: null,
          metalPurity: null,
          specificLotIdsJson: null,
          externalRef: null,
          dedupeHash: null,
          source: 'manual',
          notes: '',
          createdAt: DateTime(2025, 1, 1),
        ),
      ];

      final res = NetWorthEngine.reconstruct(
        accounts: [acct],
        assets: [spy],
        activities: acts,
        historicalPricesBySymbol: {
          'SPY': {
            '2025-01-01': Decimal.parse('500'),
            '2025-01-02': Decimal.parse('525'),
            '2025-01-03': Decimal.parse('550'),
          },
        },
        liveQuotesBySymbol: {
          'SPY': PriceQuote(
            symbol: 'SPY',
            currency: 'USD',
            price: '550',
            previousClose: '525',
            changePercent: '4.76',
            source: 'test',
            updatedAt: DateTime(2025, 1, 3),
          ),
        },
        historicalFxToBase: {},
        liveFxRates: {},
        baseCurrency: 'USD',
        range: NetWorthRange.all,
        nowOverride: DateTime(2025, 1, 3),
      );

      expect(res.points.length, 3);
      expect(res.points[0].netWorthBase, Decimal.parse('1000.00'));
      expect(res.points[1].netWorthBase, Decimal.parse('1050.00'));
      expect(res.points[2].netWorthBase, Decimal.parse('1100.00'));
      expect(res.points[2].netInvestedBase, Decimal.parse('1000.00'));
      expect(res.twrPercent, Decimal.parse('10.00'));
    });
  });
}
