import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:rational/rational.dart';

/// Represents an open tax lot with exact rational unit cost to eliminate
/// cumulative rounding drift across stock splits and partial fractional sells.
class TaxLot {
  TaxLot({
    required this.lotId,
    required this.accountId,
    required this.assetId,
    required this.acquiredAt,
    required this.remainingQuantity,
    required this.unitCostNative,
    required this.fxRateAtAcquisition,
    required this.currency,
    this.metalGrossWeight,
    this.metalWeightUnit,
    this.metalPurity,
  });

  final String lotId;
  final String accountId;
  final String assetId;
  final DateTime acquiredAt;
  Decimal remainingQuantity;
  Rational unitCostNative;
  Decimal fxRateAtAcquisition;
  final String currency;
  Decimal? metalGrossWeight;
  MetalWeightUnit? metalWeightUnit;
  Decimal? metalPurity;

  Decimal get costBasisNative => DecimalUtils.rationalToDecimal(
        remainingQuantity.toRational() * unitCostNative,
        scale: 8,
      );

  Decimal get costBasisBase => DecimalUtils.rationalToDecimal(
        remainingQuantity.toRational() *
            unitCostNative *
            fxRateAtAcquisition.toRational(),
        scale: 8,
      );

  TaxLot cloneForAccount(String targetAccountId, Decimal qty) {
    Decimal? proportionalGross;
    if (metalGrossWeight != null && remainingQuantity > Decimal.zero) {
      final ratio = qty.toRational() / remainingQuantity.toRational();
      proportionalGross = DecimalUtils.rationalToDecimal(
        metalGrossWeight!.toRational() * ratio,
        scale: 8,
      );
    }
    return TaxLot(
      lotId: lotId,
      accountId: targetAccountId,
      assetId: assetId,
      acquiredAt: acquiredAt,
      remainingQuantity: qty,
      unitCostNative: unitCostNative,
      fxRateAtAcquisition: fxRateAtAcquisition,
      currency: currency,
      metalGrossWeight: proportionalGross,
      metalWeightUnit: metalWeightUnit,
      metalPurity: metalPurity,
    );
  }
}

class HoldingPosition {
  const HoldingPosition({
    required this.accountId,
    required this.asset,
    required this.quantity,
    required this.openLots,
    required this.averageCostNative,
    required this.costBasisNative,
    required this.costBasisBase,
    required this.marketPriceNative,
    required this.liveFxToBase,
    required this.marketValueNative,
    required this.marketValueBase,
    required this.unrealizedGainNative,
    required this.unrealizedGainBase,
    required this.assetReturnBase,
    required this.fxImpactBase,
    required this.realizedGainBase,
    required this.dividendsBase,
    required this.dayChangeBase,
    required this.dayChangePercent,
    this.totalMetalGrossWeightOz,
    this.metalMeltValueNative,
    this.metalMeltValueBase,
    this.metalPremiumPaidNative,
  });

  final String accountId;
  final Asset asset;
  final Decimal quantity;
  final List<TaxLot> openLots;
  final Decimal averageCostNative;
  final Decimal costBasisNative;
  final Decimal costBasisBase;
  final Decimal marketPriceNative;
  final Decimal liveFxToBase;
  final Decimal marketValueNative;
  final Decimal marketValueBase;
  final Decimal unrealizedGainNative;
  final Decimal unrealizedGainBase;
  final Decimal assetReturnBase;
  final Decimal fxImpactBase;
  final Decimal realizedGainBase;
  final Decimal dividendsBase;
  final Decimal dayChangeBase;
  final Decimal dayChangePercent;
  final Decimal? totalMetalGrossWeightOz;
  final Decimal? metalMeltValueNative;
  final Decimal? metalMeltValueBase;
  final Decimal? metalPremiumPaidNative;

  Decimal get totalReturnBase =>
      unrealizedGainBase + realizedGainBase + dividendsBase;

  Decimal get unrealizedGainPercent =>
      DecimalUtils.percent(unrealizedGainBase, costBasisBase);
}

class AccountSummary {
  const AccountSummary({
    required this.account,
    required this.cashBalances,
    required this.holdings,
    required this.totalCashBase,
    required this.totalHoldingsBase,
    required this.totalValueBase,
    required this.totalCostBasisBase,
    required this.unrealizedGainBase,
    required this.realizedGainBase,
    required this.dividendsBase,
    required this.dayChangeBase,
    required this.activityCount,
  });

  final Account account;
  final Map<String, Decimal> cashBalances; // currency -> exact quantized Decimal
  final List<HoldingPosition> holdings;
  final Decimal totalCashBase;
  final Decimal totalHoldingsBase;
  final Decimal totalValueBase;
  final Decimal totalCostBasisBase;
  final Decimal unrealizedGainBase;
  final Decimal realizedGainBase;
  final Decimal dividendsBase;
  final Decimal dayChangeBase;
  final int activityCount;

  Decimal get unrealizedGainPercent =>
      DecimalUtils.percent(unrealizedGainBase, totalCostBasisBase);
}

class PortfolioSnapshot {
  const PortfolioSnapshot({
    required this.baseCurrency,
    required this.accounts,
    required this.holdings,
    required this.totalNetWorthBase,
    required this.totalCashBase,
    required this.totalInvestmentsBase,
    required this.totalCostBasisBase,
    required this.totalUnrealizedGainBase,
    required this.totalAssetReturnBase,
    required this.totalFxImpactBase,
    required this.totalRealizedGainBase,
    required this.totalDividendsBase,
    required this.totalFeesBase,
    required this.totalTaxesBase,
    required this.dayChangeBase,
    required this.dayChangePercent,
    required this.assetClassBreakdown,
    required this.currencyBreakdown,
    required this.sectorBreakdownEquities,
    required this.sectorBreakdownFull,
  });

  final String baseCurrency;
  final List<AccountSummary> accounts;
  final List<HoldingPosition> holdings;
  final Decimal totalNetWorthBase;
  final Decimal totalCashBase;
  final Decimal totalInvestmentsBase;
  final Decimal totalCostBasisBase;
  final Decimal totalUnrealizedGainBase;
  final Decimal totalAssetReturnBase;
  final Decimal totalFxImpactBase;
  final Decimal totalRealizedGainBase;
  final Decimal totalDividendsBase;
  final Decimal totalFeesBase;
  final Decimal totalTaxesBase;
  final Decimal dayChangeBase;
  final Decimal dayChangePercent;
  final Map<AssetClass, Decimal> assetClassBreakdown;
  final Map<String, Decimal> currencyBreakdown;
  final Map<String, Decimal> sectorBreakdownEquities;
  final Map<String, Decimal> sectorBreakdownFull;

  Decimal get totalReturnBase =>
      totalUnrealizedGainBase + totalRealizedGainBase + totalDividendsBase;

  Decimal get totalReturnPercent =>
      DecimalUtils.percent(totalUnrealizedGainBase, totalCostBasisBase);

  AccountSummary? accountById(String id) {
    for (final a in accounts) {
      if (a.account.id == id) return a;
    }
    return null;
  }
}

class CashValidationResult {
  const CashValidationResult({
    required this.isValid,
    required this.currency,
    required this.availableCash,
    required this.resultingCash,
    required this.shortfall,
    this.message,
  });

  final bool isValid;
  final String currency;
  final Decimal availableCash;
  final Decimal resultingCash;
  final Decimal shortfall;
  final String? message;
}

class AccountingEngine {
  /// Causal ordering for activities sharing the exact same timestamp
  /// (e.g. brokerage CSV rows with date-only timestamps: deposits/inflows before
  /// buys/BTO, buys before splits/transfers/sells/STC, outflows/fees last).
  static int compareActivities(Activity a, Activity b) {
    final t = a.timestamp.compareTo(b.timestamp);
    if (t != 0) return t;
    final pa = _sameTimestampPriority(ActivityType.fromDb(a.activityType));
    final pb = _sameTimestampPriority(ActivityType.fromDb(b.activityType));
    if (pa != pb) return pa.compareTo(pb);
    final c = a.createdAt.compareTo(b.createdAt);
    if (c != 0) return c;
    return a.id.compareTo(b.id);
  }

  static int _sameTimestampPriority(ActivityType type) {
    switch (type) {
      case ActivityType.deposit:
      case ActivityType.credit:
      case ActivityType.interest:
      case ActivityType.transferExternalIn:
        return 0;
      case ActivityType.dividend:
        return 1;
      case ActivityType.buy:
      case ActivityType.fundConversion:
        return 2;
      case ActivityType.split:
        return 3;
      case ActivityType.transferInternal:
        return 4;
      case ActivityType.sell:
      case ActivityType.transferExternalOut:
        return 5;
      case ActivityType.fee:
      case ActivityType.tax:
      case ActivityType.withdrawal:
        return 6;
    }
  }

  /// Lookup FX multiplier converting 1 [fromCurrency] into [toCurrency].
  static Decimal resolveFxRate(
    String fromCurrency,
    String toCurrency,
    Map<String, Decimal> fxRates,
  ) {
    final from = fromCurrency.trim().toUpperCase();
    final to = toCurrency.trim().toUpperCase();
    if (from == to) return Decimal.one;

    final directKey = '${from}_$to';
    if (fxRates.containsKey(directKey) && fxRates[directKey]! > Decimal.zero) {
      return fxRates[directKey]!;
    }
    final inverseKey = '${to}_$from';
    if (fxRates.containsKey(inverseKey) && fxRates[inverseKey]! > Decimal.zero) {
      return DecimalUtils.div(Decimal.one, fxRates[inverseKey]!, scale: 8);
    }
    // Triangulate through USD if both pairs exist
    if (from != 'USD' && to != 'USD') {
      final fromToUsd = _directOrInverse(from, 'USD', fxRates);
      final usdToTarget = _directOrInverse('USD', to, fxRates);
      if (fromToUsd != null && usdToTarget != null) {
        return DecimalUtils.quantize(fromToUsd * usdToTarget, 8);
      }
    }
    return Decimal.one;
  }

  static Decimal? _directOrInverse(
    String from,
    String to,
    Map<String, Decimal> fxRates,
  ) {
    final d = fxRates['${from}_$to'];
    if (d != null && d > Decimal.zero) return d;
    final inv = fxRates['${to}_$from'];
    if (inv != null && inv > Decimal.zero) {
      return DecimalUtils.div(Decimal.one, inv, scale: 8);
    }
    return null;
  }

  /// Replay the full chronological ledger and compute exact portfolio state.
  static PortfolioSnapshot computePortfolio({
    required List<Account> accounts,
    required List<Asset> assets,
    required List<Activity> activities,
    required Map<String, PriceQuote> quotesBySymbol,
    required Map<String, Decimal> liveFxRates,
    required String baseCurrency,
    DateTime? asOf,
  }) {
    final base = baseCurrency.trim().toUpperCase();
    final accountMap = {for (final a in accounts) a.id: a};
    final assetMap = {for (final a in assets) a.id: a};

    // Sort strictly chronologically, using causal priority when timestamps tie
    // (e.g. same-day deposit before buy, same-day buy/BTO before sell/STC).
    final sorted = List<Activity>.from(activities);
    if (asOf != null) {
      sorted.removeWhere((a) => a.timestamp.isAfter(asOf));
    }
    sorted.sort(compareActivities);

    // Cash balances: accountId -> currency -> exact quantized Decimal
    final cashMap = <String, Map<String, Decimal>>{
      for (final a in accounts) a.id: <String, Decimal>{},
    };
    // Tax lots: "$accountId::$assetId" -> List<TaxLot>
    final lotsMap = <String, List<TaxLot>>{};
    final realizedGainBaseByKey = <String, Decimal>{};
    final dividendsBaseByKey = <String, Decimal>{};
    final realizedGainBaseByAccount = <String, Decimal>{};
    final dividendsBaseByAccount = <String, Decimal>{};
    final activityCountByAccount = <String, int>{};

    var totalFeesBase = Decimal.zero;
    var totalTaxesBase = Decimal.zero;

    void addCash(String accountId, String currency, Decimal delta) {
      final cur = currency.trim().toUpperCase();
      final bucket = cashMap.putIfAbsent(accountId, () => <String, Decimal>{});
      final prev = bucket[cur] ?? Decimal.zero;
      final next = DecimalUtils.quantizeCash(prev + delta, cur);
      if (next == Decimal.zero) {
        bucket.remove(cur);
      } else {
        bucket[cur] = next;
      }
    }

    String lotKey(String accountId, String assetId) => '$accountId::$assetId';

    for (final act in sorted) {
      final type = ActivityType.fromDb(act.activityType);
      final cur = act.currency.trim().toUpperCase();
      final qty = DecimalUtils.parse(act.quantity);
      final cQty = DecimalUtils.parse(act.counterpartyQuantity);
      final unitPrice = DecimalUtils.parse(act.unitPrice);
      final cashAmt = DecimalUtils.quantizeCash(
        DecimalUtils.parse(act.cashAmount),
        cur,
      );
      final fee = DecimalUtils.quantizeCash(DecimalUtils.parse(act.fee), cur);
      final tax = DecimalUtils.quantizeCash(DecimalUtils.parse(act.tax), cur);
      final storedFx = DecimalUtils.parse(act.fxRateToBase, fallback: Decimal.zero);
      final fxToBase = storedFx > Decimal.zero
          ? storedFx
          : resolveFxRate(cur, base, liveFxRates);

      activityCountByAccount[act.accountId] =
          (activityCountByAccount[act.accountId] ?? 0) + 1;
      if (act.counterpartyAccountId != null) {
        activityCountByAccount[act.counterpartyAccountId!] =
            (activityCountByAccount[act.counterpartyAccountId!] ?? 0) + 1;
      }

      totalFeesBase += DecimalUtils.quantizeCash(fee * fxToBase, base);
      totalTaxesBase += DecimalUtils.quantizeCash(tax * fxToBase, base);

      final account = accountMap[act.accountId];
      final basisMethod = account != null
          ? CostBasisMethod.fromDb(account.costBasisMethod)
          : CostBasisMethod.fifo;

      switch (type) {
        case ActivityType.deposit:
          addCash(act.accountId, cur, cashAmt - fee - tax);
          break;

        case ActivityType.withdrawal:
          addCash(act.accountId, cur, -(cashAmt + fee + tax));
          break;

        case ActivityType.buy:
          // Authoritative quantized cash leg: debit exact cashAmount + fee + tax
          final totalOutflow = cashAmt + fee + tax;
          addCash(act.accountId, cur, -totalOutflow);
          if (act.assetId != null && qty > Decimal.zero) {
            final key = lotKey(act.accountId, act.assetId!);
            // Total acquisition cost includes brokerage fees for accurate cost basis
            final totalCostNative = (cashAmt > Decimal.zero ? cashAmt : qty * unitPrice) + fee;
            final exactUnitCost = totalCostNative.toRational() / qty.toRational();
            lotsMap.putIfAbsent(key, () => []).add(
                  TaxLot(
                    lotId: act.id,
                    accountId: act.accountId,
                    assetId: act.assetId!,
                    acquiredAt: act.timestamp,
                    remainingQuantity: qty,
                    unitCostNative: exactUnitCost,
                    fxRateAtAcquisition: fxToBase,
                    currency: cur,
                    metalGrossWeight: DecimalUtils.tryParse(act.metalWeight),
                    metalWeightUnit: act.metalWeightUnit != null
                        ? MetalWeightUnit.fromDb(act.metalWeightUnit)
                        : null,
                    metalPurity: DecimalUtils.tryParse(act.metalPurity),
                  ),
                );
          }
          break;

        case ActivityType.sell:
          final netProceeds = cashAmt - fee - tax;
          addCash(act.accountId, cur, netProceeds);
          if (act.assetId != null && qty > Decimal.zero) {
            final key = lotKey(act.accountId, act.assetId!);
            final lots = lotsMap[key] ?? [];
            final specificIds = _parseLotIds(act.specificLotIdsJson);
            final disposed = _disposeLots(
              lots: lots,
              sellQuantity: qty,
              method: basisMethod,
              specificLotIds: specificIds,
            );
            // Realized gain in base currency = proceedsBase - disposedCostBasisBase
            final proceedsNetOfFee = cashAmt - fee;
            final proceedsBase = proceedsNetOfFee * fxToBase;
            final gainBase = DecimalUtils.quantizeCash(
              proceedsBase - disposed.costBasisBase,
              base,
            );
            realizedGainBaseByKey[key] =
                (realizedGainBaseByKey[key] ?? Decimal.zero) + gainBase;
            realizedGainBaseByAccount[act.accountId] =
                (realizedGainBaseByAccount[act.accountId] ?? Decimal.zero) + gainBase;
          }
          break;

        case ActivityType.dividend:
          final netDiv = cashAmt - tax - fee;
          final divBase = DecimalUtils.quantizeCash(netDiv * fxToBase, base);
          dividendsBaseByAccount[act.accountId] =
              (dividendsBaseByAccount[act.accountId] ?? Decimal.zero) + divBase;
          if (act.assetId != null) {
            final key = lotKey(act.accountId, act.assetId!);
            dividendsBaseByKey[key] =
                (dividendsBaseByKey[key] ?? Decimal.zero) + divBase;
            if (act.isDrip && qty > Decimal.zero) {
              // DRIP: dividend reinvested into new lot, net cash impact = 0
              final exactUnitCost =
                  (netDiv > Decimal.zero ? netDiv : qty * unitPrice).toRational() /
                      qty.toRational();
              lotsMap.putIfAbsent(key, () => []).add(
                    TaxLot(
                      lotId: act.id,
                      accountId: act.accountId,
                      assetId: act.assetId!,
                      acquiredAt: act.timestamp,
                      remainingQuantity: qty,
                      unitCostNative: exactUnitCost,
                      fxRateAtAcquisition: fxToBase,
                      currency: cur,
                    ),
                  );
            } else {
              addCash(act.accountId, cur, netDiv);
            }
          } else {
            addCash(act.accountId, cur, netDiv);
          }
          break;

        case ActivityType.interest:
        case ActivityType.credit:
          if (act.assetId != null && qty > Decimal.zero) {
            // In-kind staking/earn reward (e.g. Kraken BTC/ETH/SOL earn)
            final key = lotKey(act.accountId, act.assetId!);
            final costVal = cashAmt > Decimal.zero ? cashAmt : qty * unitPrice;
            final exactUnitCost = costVal.toRational() / qty.toRational();
            lotsMap.putIfAbsent(key, () => []).add(
                  TaxLot(
                    lotId: act.id,
                    accountId: act.accountId,
                    assetId: act.assetId!,
                    acquiredAt: act.timestamp,
                    remainingQuantity: qty,
                    unitCostNative: exactUnitCost,
                    fxRateAtAcquisition: fxToBase,
                    currency: cur,
                  ),
                );
            final incBase = DecimalUtils.quantizeCash(costVal * fxToBase, base);
            dividendsBaseByKey[key] =
                (dividendsBaseByKey[key] ?? Decimal.zero) + incBase;
            dividendsBaseByAccount[act.accountId] =
                (dividendsBaseByAccount[act.accountId] ?? Decimal.zero) + incBase;
          } else {
            final netInc = cashAmt - fee - tax;
            addCash(act.accountId, cur, netInc);
            final incBase = DecimalUtils.quantizeCash(netInc * fxToBase, base);
            dividendsBaseByAccount[act.accountId] =
                (dividendsBaseByAccount[act.accountId] ?? Decimal.zero) + incBase;
          }
          break;

        case ActivityType.fee:
          final totalFee = cashAmt > Decimal.zero ? cashAmt : fee;
          if (act.assetId != null && qty > Decimal.zero && totalFee == Decimal.zero) {
            final key = lotKey(act.accountId, act.assetId!);
            _disposeLots(
              lots: lotsMap[key] ?? [],
              sellQuantity: qty,
              method: basisMethod,
            );
          } else {
            addCash(act.accountId, cur, -totalFee);
          }
          break;

        case ActivityType.tax:
          final totalTax = cashAmt > Decimal.zero ? cashAmt : tax;
          addCash(act.accountId, cur, -totalTax);
          break;

        case ActivityType.transferInternal:
          if (act.assetId != null && qty > Decimal.zero) {
            // Asset transfer preserving exact tax lots!
            final srcKey = lotKey(act.accountId, act.assetId!);
            final disposed = _disposeLots(
              lots: lotsMap[srcKey] ?? [],
              sellQuantity: qty,
              method: basisMethod,
              specificLotIds: _parseLotIds(act.specificLotIdsJson),
            );
            if (act.counterpartyAccountId != null) {
              final dstKey = lotKey(act.counterpartyAccountId!, act.assetId!);
              final dstLots = lotsMap.putIfAbsent(dstKey, () => []);
              for (final moved in disposed.movedLots) {
                dstLots.add(moved.cloneForAccount(
                    act.counterpartyAccountId!, moved.remainingQuantity));
              }
            }
            if (fee > Decimal.zero) {
              addCash(act.accountId, cur, -fee);
            }
          } else {
            // Internal cash transfer
            addCash(act.accountId, cur, -(cashAmt + fee));
            if (act.counterpartyAccountId != null) {
              final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
              final dstAmt = cQty > Decimal.zero ? cQty : cashAmt;
              addCash(act.counterpartyAccountId!, dstCur, dstAmt);
            }
          }
          break;

        case ActivityType.transferExternalIn:
          if (act.assetId != null && qty > Decimal.zero) {
            final key = lotKey(act.accountId, act.assetId!);
            final basis = cashAmt > Decimal.zero ? cashAmt : qty * unitPrice;
            final exactUnitCost = basis.toRational() / qty.toRational();
            lotsMap.putIfAbsent(key, () => []).add(
                  TaxLot(
                    lotId: act.id,
                    accountId: act.accountId,
                    assetId: act.assetId!,
                    acquiredAt: act.timestamp,
                    remainingQuantity: qty,
                    unitCostNative: exactUnitCost,
                    fxRateAtAcquisition: fxToBase,
                    currency: cur,
                    metalGrossWeight: DecimalUtils.tryParse(act.metalWeight),
                    metalWeightUnit: act.metalWeightUnit != null
                        ? MetalWeightUnit.fromDb(act.metalWeightUnit)
                        : null,
                    metalPurity: DecimalUtils.tryParse(act.metalPurity),
                  ),
                );
          } else {
            addCash(act.accountId, cur, cashAmt - fee);
          }
          break;

        case ActivityType.transferExternalOut:
          if (act.assetId != null && qty > Decimal.zero) {
            final key = lotKey(act.accountId, act.assetId!);
            _disposeLots(
              lots: lotsMap[key] ?? [],
              sellQuantity: qty,
              method: basisMethod,
              specificLotIds: _parseLotIds(act.specificLotIdsJson),
            );
            if (fee > Decimal.zero) {
              addCash(act.accountId, cur, -fee);
            }
          } else {
            addCash(act.accountId, cur, -(cashAmt + fee));
          }
          break;

        case ActivityType.fundConversion:
          if (act.assetId != null && act.counterpartyAssetId != null) {
            // Asset-to-asset swap (e.g. BTC -> ETH, or mutual fund conversion)
            final srcKey = lotKey(act.accountId, act.assetId!);
            final disposed = _disposeLots(
              lots: lotsMap[srcKey] ?? [],
              sellQuantity: qty,
              method: basisMethod,
              specificLotIds: _parseLotIds(act.specificLotIdsJson),
            );
            final fairVal = cashAmt > Decimal.zero ? cashAmt : qty * unitPrice;
            final proceedsBase = fairVal * fxToBase;
            final gainBase = DecimalUtils.quantizeCash(
              proceedsBase - disposed.costBasisBase,
              base,
            );
            realizedGainBaseByKey[srcKey] =
                (realizedGainBaseByKey[srcKey] ?? Decimal.zero) + gainBase;
            realizedGainBaseByAccount[act.accountId] =
                (realizedGainBaseByAccount[act.accountId] ?? Decimal.zero) + gainBase;

            if (cQty > Decimal.zero) {
              final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
              final dstFx = resolveFxRate(dstCur, base, liveFxRates);
              final dstKey = lotKey(act.accountId, act.counterpartyAssetId!);
              final dstCost = fairVal + fee;
              lotsMap.putIfAbsent(dstKey, () => []).add(
                    TaxLot(
                      lotId: '${act.id}_dst',
                      accountId: act.accountId,
                      assetId: act.counterpartyAssetId!,
                      acquiredAt: act.timestamp,
                      remainingQuantity: cQty,
                      unitCostNative: dstCost.toRational() / cQty.toRational(),
                      fxRateAtAcquisition: dstFx,
                      currency: dstCur,
                    ),
                  );
            }
            if (fee > Decimal.zero) {
              addCash(act.accountId, cur, -fee);
            }
          } else {
            // Cash-to-cash FX conversion (e.g. USD -> EUR)
            addCash(act.accountId, cur, -(cashAmt + fee));
            final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
            if (cQty > Decimal.zero) {
              addCash(act.accountId, dstCur, cQty);
            }
          }
          break;

        case ActivityType.split:
          if (act.assetId != null && qty > Decimal.zero) {
            // qty holds split ratio (e.g. 4 for 4-for-1, 0.1 for 1-for-10)
            final ratio = qty.toRational();
            final key = lotKey(act.accountId, act.assetId!);
            final lots = lotsMap[key] ?? [];
            for (final lot in lots) {
              lot.remainingQuantity = DecimalUtils.rationalToDecimal(
                lot.remainingQuantity.toRational() * ratio,
                scale: 10,
              );
              lot.unitCostNative = lot.unitCostNative / ratio;
            }
          }
          break;
      }
    }

    // Build HoldingPosition list & AccountSummary list
    final allHoldings = <HoldingPosition>[];
    final holdingsByAccount = <String, List<HoldingPosition>>{
      for (final a in accounts) a.id: [],
    };

    for (final entry in lotsMap.entries) {
      final parts = entry.key.split('::');
      final accountId = parts[0];
      final assetId = parts[1];
      final asset = assetMap[assetId];
      if (asset == null) continue;

      final openLots = entry.value
          .where((l) => l.remainingQuantity > Decimal.zero)
          .toList();
      if (openLots.isEmpty) continue;

      var totalQty = Decimal.zero;
      var costBasisNativeRat = Rational.zero;
      var costBasisBaseRat = Rational.zero;
      Decimal? totalGrossOz;

      for (final lot in openLots) {
        totalQty += lot.remainingQuantity;
        final lotNative = lot.remainingQuantity.toRational() * lot.unitCostNative;
        costBasisNativeRat += lotNative;
        costBasisBaseRat += lotNative * lot.fxRateAtAcquisition.toRational();
        if (lot.metalGrossWeight != null && lot.metalWeightUnit != null) {
          final grossOz = PreciousMetals.toFineTroyOunces(
            weight: lot.metalGrossWeight!,
            unit: lot.metalWeightUnit!,
            purity: Decimal.one,
          );
          totalGrossOz = (totalGrossOz ?? Decimal.zero) + grossOz;
        }
      }

      if (totalQty <= Decimal.zero) continue;

      final assetCur = asset.currency.trim().toUpperCase();
      final quote = quotesBySymbol[asset.symbol.toUpperCase()] ??
          (asset.metalCode != null
              ? quotesBySymbol[asset.metalCode!.toUpperCase()]
              : null);
      final liveFx = resolveFxRate(assetCur, base, liveFxRates);

      final avgCostNative = DecimalUtils.rationalToDecimal(
        costBasisNativeRat / totalQty.toRational(),
        scale: 8,
      );
      final costBasisNative = DecimalUtils.quantizeCash(
        DecimalUtils.rationalToDecimal(costBasisNativeRat, scale: 8),
        assetCur,
      );
      final costBasisBase = DecimalUtils.quantizeCash(
        DecimalUtils.rationalToDecimal(costBasisBaseRat, scale: 8),
        base,
      );

      final marketPriceNative = quote != null
          ? DecimalUtils.parse(quote.price, fallback: avgCostNative)
          : avgCostNative;
      final prevClose = quote != null
          ? DecimalUtils.parse(quote.previousClose, fallback: marketPriceNative)
          : marketPriceNative;

      final marketValueNative = DecimalUtils.quantizeCash(
        totalQty * marketPriceNative,
        assetCur,
      );
      final marketValueBase = DecimalUtils.quantizeCash(
        totalQty * marketPriceNative * liveFx,
        base,
      );

      final unrealizedNative = marketValueNative - costBasisNative;
      final unrealizedBase = marketValueBase - costBasisBase;

      // Exact decomposition: assetReturnBase + fxImpactBase = unrealizedBase
      final assetReturnBase = DecimalUtils.quantizeCash(
        (totalQty * marketPriceNative -
                DecimalUtils.rationalToDecimal(costBasisNativeRat, scale: 8)) *
            liveFx,
        base,
      );
      final fxImpactBase = unrealizedBase - assetReturnBase;

      final prevValBase = totalQty * prevClose * liveFx;
      final dayChangeBase = DecimalUtils.quantizeCash(
        marketValueBase - prevValBase,
        base,
      );
      final dayChangePct = prevClose > Decimal.zero
          ? DecimalUtils.percent(marketPriceNative - prevClose, prevClose)
          : Decimal.zero;

      final isMetal = AssetClass.fromDb(asset.assetClass) == AssetClass.preciousMetal;
      final meltNative = isMetal ? marketValueNative : null;
      final meltBase = isMetal ? marketValueBase : null;
      final premiumNative = isMetal ? (costBasisNative - marketValueNative) : null;

      final pos = HoldingPosition(
        accountId: accountId,
        asset: asset,
        quantity: totalQty,
        openLots: openLots,
        averageCostNative: avgCostNative,
        costBasisNative: costBasisNative,
        costBasisBase: costBasisBase,
        marketPriceNative: marketPriceNative,
        liveFxToBase: liveFx,
        marketValueNative: marketValueNative,
        marketValueBase: marketValueBase,
        unrealizedGainNative: unrealizedNative,
        unrealizedGainBase: unrealizedBase,
        assetReturnBase: assetReturnBase,
        fxImpactBase: fxImpactBase,
        realizedGainBase: realizedGainBaseByKey[entry.key] ?? Decimal.zero,
        dividendsBase: dividendsBaseByKey[entry.key] ?? Decimal.zero,
        dayChangeBase: dayChangeBase,
        dayChangePercent: dayChangePct,
        totalMetalGrossWeightOz: totalGrossOz,
        metalMeltValueNative: meltNative,
        metalMeltValueBase: meltBase,
        metalPremiumPaidNative: premiumNative,
      );

      allHoldings.add(pos);
      holdingsByAccount.putIfAbsent(accountId, () => []).add(pos);
    }

    // Aggregate breakdowns & account summaries
    final accountSummaries = <AccountSummary>[];
    final assetClassBreakdown = <AssetClass, Decimal>{};
    final currencyBreakdown = <String, Decimal>{};
    final sectorEquities = <String, Decimal>{};
    final sectorFull = <String, Decimal>{};

    var totalCashBase = Decimal.zero;
    var totalInvestmentsBase = Decimal.zero;
    var totalCostBasisBase = Decimal.zero;
    var totalUnrealizedBase = Decimal.zero;
    var totalAssetReturnBase = Decimal.zero;
    var totalFxImpactBase = Decimal.zero;
    var totalRealizedBase = Decimal.zero;
    var totalDividendsBase = Decimal.zero;
    var totalDayChangeBase = Decimal.zero;

    for (final acct in accounts) {
      final acctCash = Map<String, Decimal>.from(cashMap[acct.id] ?? {});
      var acctCashBase = Decimal.zero;
      for (final cEntry in acctCash.entries) {
        final fx = resolveFxRate(cEntry.key, base, liveFxRates);
        final valBase = DecimalUtils.quantizeCash(cEntry.value * fx, base);
        acctCashBase += valBase;
        currencyBreakdown[cEntry.key] =
            (currencyBreakdown[cEntry.key] ?? Decimal.zero) + valBase;
      }

      final acctHoldings = holdingsByAccount[acct.id] ?? [];
      var acctHoldingsBase = Decimal.zero;
      var acctCostBase = Decimal.zero;
      var acctUnrealized = Decimal.zero;
      var acctDayChange = Decimal.zero;

      for (final h in acctHoldings) {
        acctHoldingsBase += h.marketValueBase;
        acctCostBase += h.costBasisBase;
        acctUnrealized += h.unrealizedGainBase;
        acctDayChange += h.dayChangeBase;

        totalAssetReturnBase += h.assetReturnBase;
        totalFxImpactBase += h.fxImpactBase;

        final cls = AssetClass.fromDb(h.asset.assetClass);
        assetClassBreakdown[cls] =
            (assetClassBreakdown[cls] ?? Decimal.zero) + h.marketValueBase;
        final hCur = h.asset.currency.trim().toUpperCase();
        currencyBreakdown[hCur] =
            (currencyBreakdown[hCur] ?? Decimal.zero) + h.marketValueBase;

        // Sector breakdown (with ETF look-through weights)
        if (cls == AssetClass.equity) {
          _distributeEquitySectors(
            asset: h.asset,
            valueBase: h.marketValueBase,
            baseCurrency: base,
            equitiesMap: sectorEquities,
            fullMap: sectorFull,
          );
        } else {
          final bucketName = cls.label;
          sectorFull[bucketName] =
              (sectorFull[bucketName] ?? Decimal.zero) + h.marketValueBase;
        }
      }

      if (acctCashBase != Decimal.zero) {
        assetClassBreakdown[AssetClass.cash] =
            (assetClassBreakdown[AssetClass.cash] ?? Decimal.zero) + acctCashBase;
        sectorFull['Cash'] = (sectorFull['Cash'] ?? Decimal.zero) + acctCashBase;
      }

      final acctRealized = realizedGainBaseByAccount[acct.id] ?? Decimal.zero;
      final acctDivs = dividendsBaseByAccount[acct.id] ?? Decimal.zero;

      totalCashBase += acctCashBase;
      totalInvestmentsBase += acctHoldingsBase;
      totalCostBasisBase += acctCostBase;
      totalUnrealizedBase += acctUnrealized;
      totalRealizedBase += acctRealized;
      totalDividendsBase += acctDivs;
      totalDayChangeBase += acctDayChange;

      accountSummaries.add(
        AccountSummary(
          account: acct,
          cashBalances: acctCash,
          holdings: acctHoldings,
          totalCashBase: acctCashBase,
          totalHoldingsBase: acctHoldingsBase,
          totalValueBase: acctCashBase + acctHoldingsBase,
          totalCostBasisBase: acctCostBase,
          unrealizedGainBase: acctUnrealized,
          realizedGainBase: acctRealized,
          dividendsBase: acctDivs,
          dayChangeBase: acctDayChange,
          activityCount: activityCountByAccount[acct.id] ?? 0,
        ),
      );
    }

    final totalNetWorth = totalCashBase + totalInvestmentsBase;
    final prevNetWorth = totalNetWorth - totalDayChangeBase;
    final dayChangePct = prevNetWorth > Decimal.zero
        ? DecimalUtils.percent(totalDayChangeBase, prevNetWorth)
        : Decimal.zero;

    return PortfolioSnapshot(
      baseCurrency: base,
      accounts: accountSummaries,
      holdings: allHoldings,
      totalNetWorthBase: totalNetWorth,
      totalCashBase: totalCashBase,
      totalInvestmentsBase: totalInvestmentsBase,
      totalCostBasisBase: totalCostBasisBase,
      totalUnrealizedGainBase: totalUnrealizedBase,
      totalAssetReturnBase: totalAssetReturnBase,
      totalFxImpactBase: totalFxImpactBase,
      totalRealizedGainBase: totalRealizedBase,
      totalDividendsBase: totalDividendsBase,
      totalFeesBase: totalFeesBase,
      totalTaxesBase: totalTaxesBase,
      dayChangeBase: totalDayChangeBase,
      dayChangePercent: dayChangePct,
      assetClassBreakdown: assetClassBreakdown,
      currencyBreakdown: currencyBreakdown,
      sectorBreakdownEquities: sectorEquities,
      sectorBreakdownFull: sectorFull,
    );
  }

  /// Strict double-entry non-negative cash guard:
  /// Simulates adding [candidate] to [existingActivities] and checks whether
  /// [candidate.accountId]'s cash balance in [candidate.currency] stays >= 0.
  static CashValidationResult validateActivityCashImpact({
    required List<Activity> existingActivities,
    required Activity candidate,
  }) {
    final cur = candidate.currency.trim().toUpperCase();
    final relevant = existingActivities
        .where((a) =>
            a.id != candidate.id &&
            (a.accountId == candidate.accountId ||
                a.counterpartyAccountId == candidate.accountId))
        .toList();

    // Calculate current cash balance up to candidate.timestamp and final
    Decimal calcCash(List<Activity> list, {DateTime? upTo}) {
      var bal = Decimal.zero;
      final sorted = List<Activity>.from(list);
      if (upTo != null) {
        sorted.removeWhere((a) => a.timestamp.isAfter(upTo));
      }
      sorted.sort(compareActivities);

      for (final a in sorted) {
        final type = ActivityType.fromDb(a.activityType);
        final aCur = a.currency.trim().toUpperCase();
        final cCur = (a.counterpartyCurrency ?? aCur).trim().toUpperCase();
        final cash = DecimalUtils.quantizeCash(DecimalUtils.parse(a.cashAmount), aCur);
        final fee = DecimalUtils.quantizeCash(DecimalUtils.parse(a.fee), aCur);
        final tax = DecimalUtils.quantizeCash(DecimalUtils.parse(a.tax), aCur);
        final cQty = DecimalUtils.parse(a.counterpartyQuantity);

        if (a.accountId == candidate.accountId && aCur == cur) {
          switch (type) {
            case ActivityType.deposit:
              bal += cash - fee - tax;
            case ActivityType.withdrawal:
            case ActivityType.buy:
              bal -= cash + fee + tax;
            case ActivityType.sell:
              bal += cash - fee - tax;
            case ActivityType.dividend:
              if (!a.isDrip) bal += cash - tax - fee;
            case ActivityType.interest:
            case ActivityType.credit:
              if (a.assetId == null || DecimalUtils.parse(a.quantity) == Decimal.zero) {
                bal += cash - fee - tax;
              }
            case ActivityType.fee:
              final tf = cash > Decimal.zero ? cash : fee;
              bal -= tf;
            case ActivityType.tax:
              final tt = cash > Decimal.zero ? cash : tax;
              bal -= tt;
            case ActivityType.transferInternal:
              if (a.assetId == null) {
                bal -= cash + fee;
              } else {
                bal -= fee;
              }
            case ActivityType.transferExternalIn:
              if (a.assetId == null) bal += cash - fee;
            case ActivityType.transferExternalOut:
              if (a.assetId == null) {
                bal -= cash + fee;
              } else {
                bal -= fee;
              }
            case ActivityType.fundConversion:
              if (a.assetId == null && a.counterpartyAssetId == null) {
                bal -= cash + fee;
              } else {
                bal -= fee;
              }
            case ActivityType.split:
              break;
          }
          bal = DecimalUtils.quantizeCash(bal, cur);
        }

        // Incoming internal cash transfer or FX conversion leg to this account
        if (type == ActivityType.transferInternal &&
            a.assetId == null &&
            a.counterpartyAccountId == candidate.accountId &&
            cCur == cur) {
          final incoming = cQty > Decimal.zero ? cQty : cash;
          bal = DecimalUtils.quantizeCash(bal + incoming, cur);
        }
        if (type == ActivityType.fundConversion &&
            a.assetId == null &&
            a.counterpartyAssetId == null &&
            a.accountId == candidate.accountId &&
            cCur == cur &&
            cCur != aCur) {
          bal = DecimalUtils.quantizeCash(bal + cQty, cur);
        }
      }
      return bal;
    }

    final availableNow = calcCash(relevant, upTo: candidate.timestamp);
    final withCandidate = [...relevant, candidate];
    final afterAtTimestamp = calcCash(withCandidate, upTo: candidate.timestamp);
    final afterFinal = calcCash(withCandidate);

    final worst = afterAtTimestamp < afterFinal ? afterAtTimestamp : afterFinal;
    if (worst < Decimal.zero) {
      final shortfall = DecimalUtils.quantizeCash(-worst, cur);
      return CashValidationResult(
        isValid: false,
        currency: cur,
        availableCash: availableNow,
        resultingCash: worst,
        shortfall: shortfall,
        message:
            'Insufficient $cur cash in account. Available: ${DecimalUtils.formatCurrency(availableNow, cur)}, shortfall: ${DecimalUtils.formatCurrency(shortfall, cur)}.',
      );
    }

    return CashValidationResult(
      isValid: true,
      currency: cur,
      availableCash: availableNow,
      resultingCash: afterAtTimestamp,
      shortfall: Decimal.zero,
    );
  }

  /// Compute exact held quantity of [assetId] in [accountId] on [date]
  /// (used by Auto-Dividends and Split detection on ex-dividend dates).
  static Decimal heldQuantityAsOf({
    required List<Activity> activities,
    required String accountId,
    required String assetId,
    required DateTime asOf,
  }) {
    var qty = Decimal.zero;
    final sorted = activities
        .where((a) =>
            !a.timestamp.isAfter(asOf) &&
            (a.assetId == assetId || a.counterpartyAssetId == assetId) &&
            (a.accountId == accountId || a.counterpartyAccountId == accountId))
        .toList()
      ..sort(compareActivities);

    for (final a in sorted) {
      final type = ActivityType.fromDb(a.activityType);
      final q = DecimalUtils.parse(a.quantity);
      final cq = DecimalUtils.parse(a.counterpartyQuantity);

      if (a.accountId == accountId && a.assetId == assetId) {
        switch (type) {
          case ActivityType.buy:
          case ActivityType.transferExternalIn:
            qty += q;
          case ActivityType.dividend:
            if (a.isDrip) qty += q;
          case ActivityType.interest:
          case ActivityType.credit:
            qty += q;
          case ActivityType.sell:
          case ActivityType.transferInternal:
          case ActivityType.transferExternalOut:
          case ActivityType.fundConversion:
          case ActivityType.fee:
            qty -= q;
          case ActivityType.split:
            if (q > Decimal.zero) {
              qty = DecimalUtils.rationalToDecimal(
                qty.toRational() * q.toRational(),
                scale: 10,
              );
            }
          default:
            break;
        }
      }
      if (type == ActivityType.transferInternal &&
          a.counterpartyAccountId == accountId &&
          a.assetId == assetId) {
        qty += q;
      }
      if (type == ActivityType.fundConversion &&
          a.accountId == accountId &&
          a.counterpartyAssetId == assetId) {
        qty += cq;
      }
    }
    return qty > Decimal.zero ? qty : Decimal.zero;
  }

  static void _distributeEquitySectors({
    required Asset asset,
    required Decimal valueBase,
    required String baseCurrency,
    required Map<String, Decimal> equitiesMap,
    required Map<String, Decimal> fullMap,
  }) {
    Map<String, dynamic>? rawWeights;
    if (asset.sectorWeightsJson != null && asset.sectorWeightsJson!.isNotEmpty) {
      try {
        rawWeights = jsonDecode(asset.sectorWeightsJson!) as Map<String, dynamic>;
      } catch (_) {}
    }
    // Fallback to built-in ETF / index fund look-through weights (VOO, SWPPX, SPMO, QQQ, etc.)
    if ((rawWeights == null || rawWeights.isEmpty) && !asset.manualSectorOverride) {
      final builtInEtf = FinancialSectors.lookupEtfWeights(asset.symbol);
      if (builtInEtf != null) {
        rawWeights = builtInEtf.map((k, v) => MapEntry(k, v));
      }
    }

    if (rawWeights != null && rawWeights.isNotEmpty) {
      var totalWeight = Decimal.zero;
      final parsedWeights = <String, Decimal>{};
      rawWeights.forEach((k, v) {
        final w = DecimalUtils.parse(v.toString());
        if (w > Decimal.zero) {
          final norm = FinancialSectors.normalize(k);
          parsedWeights[norm] = (parsedWeights[norm] ?? Decimal.zero) + w;
          totalWeight += w;
        }
      });
      if (totalWeight > Decimal.zero) {
        for (final e in parsedWeights.entries) {
          final share = DecimalUtils.quantizeCash(
            DecimalUtils.rationalToDecimal(
              valueBase.toRational() *
                  (e.value.toRational() / totalWeight.toRational()),
              scale: 6,
            ),
            baseCurrency,
          );
          equitiesMap[e.key] = (equitiesMap[e.key] ?? Decimal.zero) + share;
          fullMap[e.key] = (fullMap[e.key] ?? Decimal.zero) + share;
        }
        return;
      }
    }

    // Fallback to built-in stock GICS sector if asset.sector is blank
    final resolvedSector = asset.sector.trim().isNotEmpty
        ? FinancialSectors.normalize(asset.sector)
        : (FinancialSectors.lookupStockSector(asset.symbol) ?? 'Other Equity');
    equitiesMap[resolvedSector] = (equitiesMap[resolvedSector] ?? Decimal.zero) + valueBase;
    fullMap[resolvedSector] = (fullMap[resolvedSector] ?? Decimal.zero) + valueBase;
  }

  static List<String> _parseLotIds(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return const [];
    try {
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return const [];
    }
  }

  static _DisposalResult _disposeLots({
    required List<TaxLot> lots,
    required Decimal sellQuantity,
    required CostBasisMethod method,
    List<String> specificLotIds = const [],
  }) {
    var remainingToSell = sellQuantity;
    var disposedCostNativeRat = Rational.zero;
    var disposedCostBaseRat = Rational.zero;
    final movedLots = <TaxLot>[];

    if (lots.isEmpty || remainingToSell <= Decimal.zero) {
      return _DisposalResult(
        costBasisNative: Decimal.zero,
        costBasisBase: Decimal.zero,
        movedLots: movedLots,
      );
    }

    if (method == CostBasisMethod.averageCost) {
      var totalQty = Decimal.zero;
      var totalCostNativeRat = Rational.zero;
      var totalCostBaseRat = Rational.zero;
      for (final l in lots) {
        if (l.remainingQuantity <= Decimal.zero) continue;
        totalQty += l.remainingQuantity;
        final ln = l.remainingQuantity.toRational() * l.unitCostNative;
        totalCostNativeRat += ln;
        totalCostBaseRat += ln * l.fxRateAtAcquisition.toRational();
      }
      if (totalQty <= Decimal.zero) {
        return _DisposalResult(
          costBasisNative: Decimal.zero,
          costBasisBase: Decimal.zero,
          movedLots: movedLots,
        );
      }
      final sellRatio = remainingToSell >= totalQty
          ? Rational.one
          : remainingToSell.toRational() / totalQty.toRational();
      disposedCostNativeRat = totalCostNativeRat * sellRatio;
      disposedCostBaseRat = totalCostBaseRat * sellRatio;

      // Proportionally reduce each lot so lots stay exact and zero out cleanly on Max sell
      for (final l in lots) {
        if (l.remainingQuantity <= Decimal.zero) continue;
        final take = remainingToSell >= totalQty
            ? l.remainingQuantity
            : DecimalUtils.rationalToDecimal(
                l.remainingQuantity.toRational() * sellRatio,
                scale: 10,
              );
        movedLots.add(l.cloneForAccount(l.accountId, take));
        l.remainingQuantity =
            remainingToSell >= totalQty ? Decimal.zero : (l.remainingQuantity - take);
      }
      lots.removeWhere((l) => l.remainingQuantity <= Decimal.zero);
      return _DisposalResult(
        costBasisNative: DecimalUtils.rationalToDecimal(disposedCostNativeRat, scale: 8),
        costBasisBase: DecimalUtils.rationalToDecimal(disposedCostBaseRat, scale: 8),
        movedLots: movedLots,
      );
    }

    // Specific Lot order first (if requested), then FIFO fallback
    final orderedLots = <TaxLot>[];
    if (method == CostBasisMethod.specificLot && specificLotIds.isNotEmpty) {
      for (final id in specificLotIds) {
        for (final l in lots) {
          if (l.lotId == id && !orderedLots.contains(l)) orderedLots.add(l);
        }
      }
    }
    for (final l in lots) {
      if (!orderedLots.contains(l)) orderedLots.add(l);
    }

    for (final lot in orderedLots) {
      if (remainingToSell <= Decimal.zero) break;
      if (lot.remainingQuantity <= Decimal.zero) continue;

      final take = lot.remainingQuantity <= remainingToSell
          ? lot.remainingQuantity
          : remainingToSell;
      final takenNative = take.toRational() * lot.unitCostNative;
      disposedCostNativeRat += takenNative;
      disposedCostBaseRat += takenNative * lot.fxRateAtAcquisition.toRational();
      movedLots.add(lot.cloneForAccount(lot.accountId, take));

      lot.remainingQuantity -= take;
      remainingToSell -= take;
    }

    lots.removeWhere((l) => l.remainingQuantity <= Decimal.zero);

    return _DisposalResult(
      costBasisNative: DecimalUtils.rationalToDecimal(disposedCostNativeRat, scale: 8),
      costBasisBase: DecimalUtils.rationalToDecimal(disposedCostBaseRat, scale: 8),
      movedLots: movedLots,
    );
  }
}

class _DisposalResult {
  const _DisposalResult({
    required this.costBasisNative,
    required this.costBasisBase,
    required this.movedLots,
  });

  final Decimal costBasisNative;
  final Decimal costBasisBase;
  final List<TaxLot> movedLots;
}
