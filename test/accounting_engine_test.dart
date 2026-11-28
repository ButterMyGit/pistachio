import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';

Account _acct({
  required String id,
  String name = 'Schwab',
  String currency = 'USD',
  CostBasisMethod method = CostBasisMethod.fifo,
}) =>
    Account(
      id: id,
      name: name,
      accountType: 'brokerage',
      defaultCurrency: currency,
      iconName: 'investment.png',
      colorValue: 0xFF63A355,
      costBasisMethod: method.dbValue,
      dividendBehavior: 'pending_queue',
      defaultDrip: false,
      defaultTaxRate: '0',
      notes: '',
      sortOrder: 0,
      isArchived: false,
      createdAt: DateTime(2025, 1, 1),
    );

Asset _asset({
  required String id,
  required String symbol,
  AssetClass cls = AssetClass.equity,
  String currency = 'USD',
  String sector = 'Technology',
  Map<String, double>? etfWeights,
}) =>
    Asset(
      id: id,
      symbol: symbol,
      name: symbol,
      assetClass: cls.dbValue,
      subType: cls == AssetClass.preciousMetal ? 'metal' : 'stock',
      currency: currency,
      exchange: 'NYSE',
      sector: sector,
      sectorWeightsJson: etfWeights != null ? jsonEncode(etfWeights) : null,
      manualSectorOverride: false,
      metalCode: cls == AssetClass.preciousMetal ? symbol : null,
      defaultPurity: '0.9999',
      defaultWeightUnit: 'troy_oz',
      coingeckoId: null,
      krakenSymbol: null,
      defaultTaxRate: null,
      notes: '',
      createdAt: DateTime(2025, 1, 1),
    );

Activity _act({
  required String id,
  required String accountId,
  required ActivityType type,
  required DateTime ts,
  String? counterpartyAccountId,
  String? assetId,
  String? counterpartyAssetId,
  String qty = '0',
  String counterQty = '0',
  String price = '0',
  String cash = '0',
  String currency = 'USD',
  String? counterpartyCurrency,
  String fx = '1',
  String fee = '0',
  String tax = '0',
  bool isDrip = false,
  String? specificLotIdsJson,
}) =>
    Activity(
      id: id,
      accountId: accountId,
      counterpartyAccountId: counterpartyAccountId,
      assetId: assetId,
      counterpartyAssetId: counterpartyAssetId,
      activityType: type.dbValue,
      timestamp: ts,
      quantity: qty,
      counterpartyQuantity: counterQty,
      unitPrice: price,
      cashAmount: cash,
      currency: currency,
      counterpartyCurrency: counterpartyCurrency,
      fxRateToBase: fx,
      fee: fee,
      tax: tax,
      taxRate: null,
      isDrip: isDrip,
      metalWeight: null,
      metalWeightUnit: null,
      metalPurity: null,
      specificLotIdsJson: specificLotIdsJson,
      externalRef: null,
      dedupeHash: null,
      source: 'manual',
      notes: '',
      createdAt: ts,
    );

PriceQuote _quote(String sym, String price, {String currency = 'USD'}) =>
    PriceQuote(
      symbol: sym,
      currency: currency,
      price: price,
      previousClose: price,
      changePercent: '0',
      source: 'test',
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  group('Zero-Dust Exact Double-Entry Accounting', () {
    test('fractional share buy debits authoritative quantized cash with zero ghost dust', () {
      final acct = _acct(id: 'a1');
      final voo = _asset(id: 'voo', symbol: 'VOO');

      // 0.19214879 * 520.43 = 99.9999947797 — broker settles exact $100.00!
      final acts = [
        _act(
          id: '1',
          accountId: 'a1',
          type: ActivityType.deposit,
          ts: DateTime(2025, 1, 1),
          cash: '100.00',
        ),
        _act(
          id: '2',
          accountId: 'a1',
          type: ActivityType.buy,
          ts: DateTime(2025, 1, 2),
          assetId: 'voo',
          qty: '0.19214879',
          price: '520.43',
          cash: '100.00',
        ),
      ];

      final snap = AccountingEngine.computePortfolio(
        accounts: [acct],
        assets: [voo],
        activities: acts,
        quotesBySymbol: {'VOO': _quote('VOO', '550.00')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );

      // Cash balance MUST be completely empty (exact $0.00, no $0.000005 dust!)
      expect(snap.accounts.first.cashBalances, isEmpty);
      expect(snap.totalCashBase, Decimal.zero);
      expect(snap.holdings.single.quantity, Decimal.parse('0.19214879'));
      expect(snap.holdings.single.costBasisBase, Decimal.parse('100.00'));
    });

    test(r'non-negative cash guard blocks $0.01 overdraft and calculates exact shortfall', () {
      final existing = [
        _act(
          id: '1',
          accountId: 'a1',
          type: ActivityType.deposit,
          ts: DateTime(2025, 1, 1),
          cash: '100.00',
        ),
      ];
      final candidate = _act(
        id: '2',
        accountId: 'a1',
        type: ActivityType.buy,
        ts: DateTime(2025, 1, 2),
        assetId: 'voo',
        qty: '0.2',
        price: '500.05',
        cash: '100.01',
      );

      final res = AccountingEngine.validateActivityCashImpact(
        existingActivities: existing,
        candidate: candidate,
      );

      expect(res.isValid, isFalse);
      expect(res.shortfall, Decimal.parse('0.01'));
    });

    test('FIFO vs Average Cost vs Specific Lot realized gains', () {
      final asset = _asset(id: 'aapl', symbol: 'AAPL');
      List<Activity> baseActs({String? specificIds}) => [
            _act(
              id: 'dep',
              accountId: 'a1',
              type: ActivityType.deposit,
              ts: DateTime(2025, 1, 1),
              cash: '1000.00',
            ),
            _act(
              id: 'lot1',
              accountId: 'a1',
              type: ActivityType.buy,
              ts: DateTime(2025, 1, 2),
              assetId: 'aapl',
              qty: '2',
              price: '100',
              cash: '200.00',
            ),
            _act(
              id: 'lot2',
              accountId: 'a1',
              type: ActivityType.buy,
              ts: DateTime(2025, 2, 1),
              assetId: 'aapl',
              qty: '2',
              price: '200',
              cash: '400.00',
            ),
            _act(
              id: 'sell1',
              accountId: 'a1',
              type: ActivityType.sell,
              ts: DateTime(2025, 3, 1),
              assetId: 'aapl',
              qty: '2',
              price: '250',
              cash: '500.00',
              specificLotIdsJson: specificIds,
            ),
          ];

      // FIFO sells lot1 (cost 200) -> realized gain = +300
      final fifo = AccountingEngine.computePortfolio(
        accounts: [_acct(id: 'a1', method: CostBasisMethod.fifo)],
        assets: [asset],
        activities: baseActs(),
        quotesBySymbol: {'AAPL': _quote('AAPL', '250')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );
      expect(fifo.totalRealizedGainBase, Decimal.parse('300.00'));

      // Average Cost sells 2 @ avg 150 (cost 300) -> realized gain = +200
      final avg = AccountingEngine.computePortfolio(
        accounts: [_acct(id: 'a1', method: CostBasisMethod.averageCost)],
        assets: [asset],
        activities: baseActs(),
        quotesBySymbol: {'AAPL': _quote('AAPL', '250')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );
      expect(avg.totalRealizedGainBase, Decimal.parse('200.00'));

      // Specific Lot picking lot2 (cost 400) -> realized gain = +100
      final spec = AccountingEngine.computePortfolio(
        accounts: [_acct(id: 'a1', method: CostBasisMethod.specificLot)],
        assets: [asset],
        activities: baseActs(specificIds: '["lot2"]'),
        quotesBySymbol: {'AAPL': _quote('AAPL', '250')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );
      expect(spec.totalRealizedGainBase, Decimal.parse('100.00'));
    });

    test('stock split preserves exact cost basis & separates FX impact from asset P&L', () {
      final acct = _acct(id: 'a1', currency: 'EUR');
      final sap = _asset(id: 'sap', symbol: 'SAP', currency: 'EUR');

      // Buy 1 share @ 100 EUR when EUR/USD = 1.10 -> cost basis = $110.00
      // 4:1 split -> 4 shares @ 25 EUR -> cost basis still $110.00!
      // Price moves to 30 EUR (120 EUR total), live EUR/USD = 1.20 -> value = $144.00
      // Total gain = $34.00:
      //   Asset return = (120 - 100) EUR * 1.20 = $24.00
      //   FX impact = 100 EUR * (1.20 - 1.10) = $10.00
      final acts = [
        _act(
          id: '1',
          accountId: 'a1',
          type: ActivityType.deposit,
          ts: DateTime(2025, 1, 1),
          cash: '100.00',
          currency: 'EUR',
          fx: '1.10',
        ),
        _act(
          id: '2',
          accountId: 'a1',
          type: ActivityType.buy,
          ts: DateTime(2025, 1, 2),
          assetId: 'sap',
          qty: '1',
          price: '100',
          cash: '100.00',
          currency: 'EUR',
          fx: '1.10',
        ),
        _act(
          id: '3',
          accountId: 'a1',
          type: ActivityType.split,
          ts: DateTime(2025, 2, 1),
          assetId: 'sap',
          qty: '4',
          currency: 'EUR',
        ),
      ];

      final snap = AccountingEngine.computePortfolio(
        accounts: [acct],
        assets: [sap],
        activities: acts,
        quotesBySymbol: {'SAP': _quote('SAP', '30', currency: 'EUR')},
        liveFxRates: {'EUR_USD': Decimal.parse('1.20')},
        baseCurrency: 'USD',
      );

      final pos = snap.holdings.single;
      expect(pos.quantity, Decimal.fromInt(4));
      expect(pos.costBasisBase, Decimal.parse('110.00'));
      expect(pos.marketValueBase, Decimal.parse('144.00'));
      expect(pos.unrealizedGainBase, Decimal.parse('34.00'));
      expect(pos.assetReturnBase, Decimal.parse('24.00'));
      expect(pos.fxImpactBase, Decimal.parse('10.00'));
      expect(pos.assetReturnBase + pos.fxImpactBase, pos.unrealizedGainBase);
    });

    test('ETF look-through sector breakdown distributes value across GICS sectors', () {
      final acct = _acct(id: 'a1');
      final voo = _asset(
        id: 'voo',
        symbol: 'VOO',
        etfWeights: {'Technology': 50.0, 'Healthcare': 30.0, 'Energy': 20.0},
      );
      final acts = [
        _act(
          id: '1',
          accountId: 'a1',
          type: ActivityType.deposit,
          ts: DateTime(2025, 1, 1),
          cash: '1000.00',
        ),
        _act(
          id: '2',
          accountId: 'a1',
          type: ActivityType.buy,
          ts: DateTime(2025, 1, 2),
          assetId: 'voo',
          qty: '2',
          price: '500',
          cash: '1000.00',
        ),
      ];

      final snap = AccountingEngine.computePortfolio(
        accounts: [acct],
        assets: [voo],
        activities: acts,
        quotesBySymbol: {'VOO': _quote('VOO', '500')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );

      expect(snap.sectorBreakdownEquities['Technology'], Decimal.parse('500.00'));
      expect(snap.sectorBreakdownEquities['Healthcare'], Decimal.parse('300.00'));
      expect(snap.sectorBreakdownEquities['Energy'], Decimal.parse('200.00'));
    });

    test('internal asset transfer preserves original tax lots', () {
      final schwab = _acct(id: 'a1', name: 'Schwab');
      final roth = _acct(id: 'a2', name: 'Fidelity');
      final msft = _asset(id: 'msft', symbol: 'MSFT');

      final acts = [
        _act(
          id: '1',
          accountId: 'a1',
          type: ActivityType.deposit,
          ts: DateTime(2025, 1, 1),
          cash: '400.00',
        ),
        _act(
          id: '2',
          accountId: 'a1',
          type: ActivityType.buy,
          ts: DateTime(2025, 1, 2),
          assetId: 'msft',
          qty: '1',
          price: '400',
          cash: '400.00',
        ),
        _act(
          id: '3',
          accountId: 'a1',
          counterpartyAccountId: 'a2',
          type: ActivityType.transferInternal,
          ts: DateTime(2025, 6, 1),
          assetId: 'msft',
          qty: '1',
        ),
      ];

      final snap = AccountingEngine.computePortfolio(
        accounts: [schwab, roth],
        assets: [msft],
        activities: acts,
        quotesBySymbol: {'MSFT': _quote('MSFT', '450')},
        liveFxRates: {},
        baseCurrency: 'USD',
      );

      expect(snap.accountById('a1')!.holdings, isEmpty);
      final moved = snap.accountById('a2')!.holdings.single;
      expect(moved.costBasisBase, Decimal.parse('400.00'));
      expect(moved.openLots.single.acquiredAt, DateTime(2025, 1, 2));
    });
  });
}
