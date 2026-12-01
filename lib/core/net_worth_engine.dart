import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';

enum NetWorthRange {
  oneWeek('1W', 7),
  oneMonth('1M', 30),
  threeMonths('3M', 90),
  ytd('YTD', 0),
  oneYear('1Y', 365),
  all('ALL', -1);

  const NetWorthRange(this.label, this.days);
  final String label;
  final int days;
}

class NetWorthPoint {
  const NetWorthPoint({
    required this.date,
    required this.netWorthBase,
    required this.netInvestedBase,
    required this.cashBase,
    required this.investmentsBase,
  });

  final DateTime date;
  final Decimal netWorthBase;
  final Decimal netInvestedBase;
  final Decimal cashBase;
  final Decimal investmentsBase;

  Decimal get totalGainBase => netWorthBase - netInvestedBase;
}

class NetWorthSeriesResult {
  const NetWorthSeriesResult({
    required this.points,
    required this.twrPercent,
    required this.xirrPercent,
    required this.periodChangeBase,
    required this.periodChangePercent,
    this.periodNetWorthChangeBase,
    this.periodNetWorthChangePercent,
    this.periodNetDepositsBase,
    this.periodDividendsBase,
    this.periodRealizedGainBase,
  });

  final List<NetWorthPoint> points;
  final Decimal twrPercent;
  final Decimal xirrPercent;
  final Decimal periodChangeBase;
  final Decimal periodChangePercent;
  final Decimal? periodNetWorthChangeBase;
  final Decimal? periodNetWorthChangePercent;
  final Decimal? periodNetDepositsBase;
  final Decimal? periodDividendsBase;
  final Decimal? periodRealizedGainBase;

  Decimal get netWorthChangeBase => periodNetWorthChangeBase ?? periodChangeBase;
  Decimal get netWorthChangePercent =>
      periodNetWorthChangePercent ?? periodChangePercent;
  Decimal get netDepositsBase => periodNetDepositsBase ?? Decimal.zero;
  Decimal get dividendsBase => periodDividendsBase ?? Decimal.zero;
  Decimal get realizedGainBase => periodRealizedGainBase ?? Decimal.zero;
}

class _CashFlowEvent {
  const _CashFlowEvent(this.date, this.amount);
  final DateTime date;
  final double amount; // Negative = outflow from investor into portfolio; positive = inflow back
}

/// Reconstructs daily historical Net Worth by replaying the exact-decimal ledger
/// against cached daily historical prices & FX rates, plus TWR and XIRR metrics.
class NetWorthEngine {
  static NetWorthSeriesResult reconstruct({
    required List<Account> accounts,
    required List<Asset> assets,
    required List<Activity> activities,
    required Map<String, Map<String, Decimal>> historicalPricesBySymbol,
    required Map<String, PriceQuote> liveQuotesBySymbol,
    required Map<String, Map<String, Decimal>> historicalFxToBase,
    required Map<String, Decimal> liveFxRates,
    required String baseCurrency,
    required NetWorthRange range,
    String? filterAccountId,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final base = baseCurrency.trim().toUpperCase();

    final scopedActivities = filterAccountId == null
        ? activities
        : activities
            .where((a) =>
                a.accountId == filterAccountId ||
                a.counterpartyAccountId == filterAccountId)
            .toList();

    if (scopedActivities.isEmpty) {
      return NetWorthSeriesResult(
        points: [
          NetWorthPoint(
            date: today,
            netWorthBase: Decimal.zero,
            netInvestedBase: Decimal.zero,
            cashBase: Decimal.zero,
            investmentsBase: Decimal.zero,
          ),
        ],
        twrPercent: Decimal.zero,
        xirrPercent: Decimal.zero,
        periodChangeBase: Decimal.zero,
        periodChangePercent: Decimal.zero,
      );
    }

    final sorted = List<Activity>.from(scopedActivities)
      ..sort(AccountingEngine.compareActivities);

    final assetMap = {for (final a in assets) a.id: a};
    final firstDate = DateTime(
      sorted.first.timestamp.year,
      sorted.first.timestamp.month,
      sorted.first.timestamp.day,
    );

    // Pre-sort historical keys for fast forward-fill lookup
    final sortedPriceDates = <String, List<String>>{};
    for (final e in historicalPricesBySymbol.entries) {
      sortedPriceDates[e.key] = e.value.keys.toList()..sort();
    }
    final sortedFxDates = <String, List<String>>{};
    for (final e in historicalFxToBase.entries) {
      sortedFxDates[e.key] = e.value.keys.toList()..sort();
    }

    // Running exact state
    final cashByCurrency = <String, Decimal>{};
    final qtyByAssetId = <String, Decimal>{};
    final lastKnownTradePrice = <String, Decimal>{};
    var cumulativeNetInvested = Decimal.zero;

    // External cash flow tracking for TWR & XIRR
    final xirrFlows = <_CashFlowEvent>[];
    final dailyExternalFlow = <String, Decimal>{};

    // Group activities by YYYY-MM-DD
    final actsByDay = <String, List<Activity>>{};
    for (final act in sorted) {
      final key = MarketDataService.dateKeyOf(act.timestamp);
      actsByDay.putIfAbsent(key, () => []).add(act);
    }

    Decimal lookupFx(String cur, String dayKey) {
      final c = cur.trim().toUpperCase();
      if (c == base) return Decimal.one;
      final hist = historicalFxToBase[c];
      if (hist != null && hist.isNotEmpty) {
        if (hist.containsKey(dayKey)) return hist[dayKey]!;
        final keys = sortedFxDates[c]!;
        final prior = _binarySearchFloor(keys, dayKey);
        if (prior != null) return hist[prior]!;
      }
      return AccountingEngine.resolveFxRate(c, base, liveFxRates);
    }

    Decimal lookupPrice(
      Asset asset,
      String dayKey,
      bool isToday, {
      bool allowLiveFallbackForPast = true,
    }) {
      final sym = asset.symbol.trim().toUpperCase();
      if (isToday && liveQuotesBySymbol.containsKey(sym)) {
        final q = DecimalUtils.parse(liveQuotesBySymbol[sym]!.price);
        if (q > Decimal.zero) return q;
      }
      final hist = historicalPricesBySymbol[sym];
      if (hist != null && hist.isNotEmpty) {
        if (hist.containsKey(dayKey)) return hist[dayKey]!;
        final keys = sortedPriceDates[sym]!;
        final prior = _binarySearchFloor(keys, dayKey);
        if (prior != null) return hist[prior]!;
      }
      if (lastKnownTradePrice.containsKey(asset.id)) {
        return lastKnownTradePrice[asset.id]!;
      }
      if (allowLiveFallbackForPast && liveQuotesBySymbol.containsKey(sym)) {
        return DecimalUtils.parse(liveQuotesBySymbol[sym]!.price);
      }
      return Decimal.zero;
    }

    void addCash(String cur, Decimal delta) {
      final c = cur.trim().toUpperCase();
      final next = DecimalUtils.quantizeCash(
        (cashByCurrency[c] ?? Decimal.zero) + delta,
        c,
      );
      if (next == Decimal.zero) {
        cashByCurrency.remove(c);
      } else {
        cashByCurrency[c] = next;
      }
    }

    final allDailyPoints = <NetWorthPoint>[];
    final totalDays = today.difference(firstDate).inDays;

    for (var offset = 0; offset <= totalDays; offset++) {
      final day = firstDate.add(Duration(days: offset));
      final dayKey = MarketDataService.dateKeyOf(day);
      final isToday = offset == totalDays;

      final dayActs = actsByDay[dayKey];
      var externalNetFlowToday = Decimal.zero;

      if (dayActs != null) {
        for (final act in dayActs) {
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
          final fx = storedFx > Decimal.zero ? storedFx : lookupFx(cur, dayKey);

          if (act.assetId != null && unitPrice > Decimal.zero) {
            lastKnownTradePrice[act.assetId!] = unitPrice;
          }

          switch (type) {
            case ActivityType.deposit:
              final net = cashAmt - fee - tax;
              addCash(cur, net);
              final flowBase = DecimalUtils.quantizeCash(net * fx, base);
              cumulativeNetInvested += flowBase;
              externalNetFlowToday += flowBase;
              xirrFlows.add(_CashFlowEvent(day, -flowBase.toDouble()));
              break;

            case ActivityType.withdrawal:
              final out = cashAmt + fee + tax;
              addCash(cur, -out);
              final flowBase = DecimalUtils.quantizeCash(cashAmt * fx, base);
              cumulativeNetInvested -= flowBase;
              externalNetFlowToday -= flowBase;
              xirrFlows.add(_CashFlowEvent(day, flowBase.toDouble()));
              break;

            case ActivityType.buy:
              addCash(cur, -(cashAmt + fee + tax));
              if (act.assetId != null && qty > Decimal.zero) {
                qtyByAssetId[act.assetId!] =
                    (qtyByAssetId[act.assetId!] ?? Decimal.zero) + qty;
                if (unitPrice <= Decimal.zero && cashAmt > Decimal.zero) {
                  lastKnownTradePrice[act.assetId!] =
                      DecimalUtils.div(cashAmt, qty, scale: 6);
                }
              }
              break;

            case ActivityType.sell:
              addCash(cur, cashAmt - fee - tax);
              if (act.assetId != null && qty > Decimal.zero) {
                final next = (qtyByAssetId[act.assetId!] ?? Decimal.zero) - qty;
                if (next <= Decimal.zero) {
                  qtyByAssetId.remove(act.assetId!);
                } else {
                  qtyByAssetId[act.assetId!] = next;
                }
              }
              break;

            case ActivityType.dividend:
              if (act.isDrip && act.assetId != null && qty > Decimal.zero) {
                qtyByAssetId[act.assetId!] =
                    (qtyByAssetId[act.assetId!] ?? Decimal.zero) + qty;
              } else {
                addCash(cur, cashAmt - tax - fee);
              }
              break;

            case ActivityType.interest:
            case ActivityType.credit:
              if (act.assetId != null && qty > Decimal.zero) {
                qtyByAssetId[act.assetId!] =
                    (qtyByAssetId[act.assetId!] ?? Decimal.zero) + qty;
              } else {
                addCash(cur, cashAmt - fee - tax);
              }
              break;

            case ActivityType.fee:
              final tf = cashAmt > Decimal.zero ? cashAmt : fee;
              if (act.assetId != null && qty > Decimal.zero && tf == Decimal.zero) {
                final next = (qtyByAssetId[act.assetId!] ?? Decimal.zero) - qty;
                if (next <= Decimal.zero) {
                  qtyByAssetId.remove(act.assetId!);
                } else {
                  qtyByAssetId[act.assetId!] = next;
                }
              } else {
                addCash(cur, -tf);
              }
              break;

            case ActivityType.tax:
              final tt = cashAmt > Decimal.zero ? cashAmt : tax;
              addCash(cur, -tt);
              break;

            case ActivityType.transferInternal:
              if (filterAccountId != null) {
                final isOutbound = act.accountId == filterAccountId;
                final isInbound = act.counterpartyAccountId == filterAccountId;
                if (act.assetId != null && qty > Decimal.zero) {
                  final assetObj = assetMap[act.assetId!];
                  final assetPrice = assetObj != null
                      ? lookupPrice(assetObj, dayKey, isToday)
                      : unitPrice;
                  final flowBase =
                      DecimalUtils.quantizeCash(qty * assetPrice * fx, base);
                  if (isOutbound && !isInbound) {
                    final next =
                        (qtyByAssetId[act.assetId!] ?? Decimal.zero) - qty;
                    if (next <= Decimal.zero) {
                      qtyByAssetId.remove(act.assetId!);
                    } else {
                      qtyByAssetId[act.assetId!] = next;
                    }
                    if (fee > Decimal.zero) addCash(cur, -fee);
                    cumulativeNetInvested -= flowBase;
                    externalNetFlowToday -= flowBase;
                    xirrFlows.add(_CashFlowEvent(day, flowBase.toDouble()));
                  } else if (isInbound && !isOutbound) {
                    qtyByAssetId[act.assetId!] =
                        (qtyByAssetId[act.assetId!] ?? Decimal.zero) + qty;
                    cumulativeNetInvested += flowBase;
                    externalNetFlowToday += flowBase;
                    xirrFlows.add(_CashFlowEvent(day, -flowBase.toDouble()));
                  }
                } else {
                  final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
                  final dstAmt = cQty > Decimal.zero ? cQty : cashAmt;
                  if (isOutbound && !isInbound) {
                    addCash(cur, -(cashAmt + fee));
                    final flowBase =
                        DecimalUtils.quantizeCash(cashAmt * fx, base);
                    cumulativeNetInvested -= flowBase;
                    externalNetFlowToday -= flowBase;
                    xirrFlows.add(_CashFlowEvent(day, flowBase.toDouble()));
                  } else if (isInbound && !isOutbound) {
                    addCash(dstCur, dstAmt);
                    final dstFx = lookupFx(dstCur, dayKey);
                    final flowBase =
                        DecimalUtils.quantizeCash(dstAmt * dstFx, base);
                    cumulativeNetInvested += flowBase;
                    externalNetFlowToday += flowBase;
                    xirrFlows.add(_CashFlowEvent(day, -flowBase.toDouble()));
                  }
                }
              } else {
                if (act.assetId == null) {
                  addCash(cur, -(cashAmt + fee));
                  final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
                  addCash(dstCur, cQty > Decimal.zero ? cQty : cashAmt);
                } else if (fee > Decimal.zero) {
                  addCash(cur, -fee);
                }
              }
              break;

            case ActivityType.transferExternalIn:
              if (act.assetId != null && qty > Decimal.zero) {
                qtyByAssetId[act.assetId!] =
                    (qtyByAssetId[act.assetId!] ?? Decimal.zero) + qty;
                final assetObj = assetMap[act.assetId!];
                final costNative =
                    cashAmt > Decimal.zero ? cashAmt : qty * unitPrice;
                final costFlowBase =
                    DecimalUtils.quantizeCash(costNative * fx, base);
                // Value external inflows (including $0-cost gifts) at arrival-day
                // historical price ONLY if known on/before arrival day (never
                // back-project today's future live price onto an older date!).
                final mktPrice = assetObj != null
                    ? lookupPrice(assetObj, dayKey, isToday,
                        allowLiveFallbackForPast: false)
                    : unitPrice;
                final mktNative =
                    mktPrice > Decimal.zero ? qty * mktPrice : costNative;
                final mktFlowBase =
                    DecimalUtils.quantizeCash(mktNative * fx, base);
                cumulativeNetInvested += mktFlowBase;
                externalNetFlowToday += mktFlowBase;
                if (costFlowBase > Decimal.zero) {
                  xirrFlows.add(_CashFlowEvent(day, -costFlowBase.toDouble()));
                } else if (mktFlowBase > Decimal.zero) {
                  xirrFlows.add(_CashFlowEvent(day, -mktFlowBase.toDouble()));
                }
              } else {
                final net = cashAmt - fee;
                addCash(cur, net);
                final flowBase = DecimalUtils.quantizeCash(net * fx, base);
                cumulativeNetInvested += flowBase;
                externalNetFlowToday += flowBase;
                xirrFlows.add(_CashFlowEvent(day, -flowBase.toDouble()));
              }
              break;

            case ActivityType.transferExternalOut:
              if (act.assetId != null && qty > Decimal.zero) {
                final next = (qtyByAssetId[act.assetId!] ?? Decimal.zero) - qty;
                if (next <= Decimal.zero) {
                  qtyByAssetId.remove(act.assetId!);
                } else {
                  qtyByAssetId[act.assetId!] = next;
                }
                final assetObj = assetMap[act.assetId!];
                final costNative =
                    cashAmt > Decimal.zero ? cashAmt : qty * unitPrice;
                final mktPrice = assetObj != null
                    ? lookupPrice(assetObj, dayKey, isToday,
                        allowLiveFallbackForPast: false)
                    : unitPrice;
                final mktNative =
                    mktPrice > Decimal.zero ? qty * mktPrice : costNative;
                final mktFlowBase =
                    DecimalUtils.quantizeCash(mktNative * fx, base);
                cumulativeNetInvested -= mktFlowBase;
                externalNetFlowToday -= mktFlowBase;
                if (mktFlowBase > Decimal.zero) {
                  xirrFlows.add(_CashFlowEvent(day, mktFlowBase.toDouble()));
                }
              } else {
                addCash(cur, -(cashAmt + fee));
                final flowBase = DecimalUtils.quantizeCash(cashAmt * fx, base);
                cumulativeNetInvested -= flowBase;
                externalNetFlowToday -= flowBase;
                xirrFlows.add(_CashFlowEvent(day, flowBase.toDouble()));
              }
              break;

            case ActivityType.fundConversion:
              if (act.assetId != null && act.counterpartyAssetId != null) {
                final nextSrc =
                    (qtyByAssetId[act.assetId!] ?? Decimal.zero) - qty;
                if (nextSrc <= Decimal.zero) {
                  qtyByAssetId.remove(act.assetId!);
                } else {
                  qtyByAssetId[act.assetId!] = nextSrc;
                }
                qtyByAssetId[act.counterpartyAssetId!] =
                    (qtyByAssetId[act.counterpartyAssetId!] ?? Decimal.zero) +
                        cQty;
                if (fee > Decimal.zero) addCash(cur, -fee);
              } else {
                addCash(cur, -(cashAmt + fee));
                final dstCur = (act.counterpartyCurrency ?? cur).toUpperCase();
                addCash(dstCur, cQty);
              }
              break;

            case ActivityType.split:
              if (act.assetId != null && qty > Decimal.zero) {
                final curQty = qtyByAssetId[act.assetId!] ?? Decimal.zero;
                if (curQty > Decimal.zero) {
                  qtyByAssetId[act.assetId!] = DecimalUtils.rationalToDecimal(
                    curQty.toRational() * qty.toRational(),
                    scale: 10,
                  );
                }
              }
              break;
          }
        }
      }

      if (externalNetFlowToday != Decimal.zero) {
        dailyExternalFlow[dayKey] = externalNetFlowToday;
      }

      // Value portfolio at end of day
      var dayCashBase = Decimal.zero;
      for (final e in cashByCurrency.entries) {
        final fx = lookupFx(e.key, dayKey);
        dayCashBase += DecimalUtils.quantizeCash(e.value * fx, base);
      }

      var dayInvestBase = Decimal.zero;
      for (final e in qtyByAssetId.entries) {
        final asset = assetMap[e.key];
        if (asset == null || e.value <= Decimal.zero) continue;
        final price = lookupPrice(asset, dayKey, isToday);
        final fx = lookupFx(asset.currency, dayKey);
        dayInvestBase += DecimalUtils.quantizeCash(e.value * price * fx, base);
      }

      allDailyPoints.add(
        NetWorthPoint(
          date: day,
          netWorthBase: dayCashBase + dayInvestBase,
          netInvestedBase: cumulativeNetInvested,
          cashBase: dayCashBase,
          investmentsBase: dayInvestBase,
        ),
      );
    }

    // Filter to requested range
    final rangeStart = switch (range) {
      NetWorthRange.all => firstDate,
      NetWorthRange.ytd => DateTime(today.year, 1, 1),
      _ => today.subtract(Duration(days: range.days)),
    };
    final visiblePoints = allDailyPoints
        .where((p) => !p.date.isBefore(rangeStart))
        .toList();
    final effectivePoints =
        visiblePoints.isEmpty ? [allDailyPoints.last] : visiblePoints;

    // Chain-linked Time-Weighted Return (TWR) over visible range
    var twrFactor = 1.0;
    for (var i = 1; i < effectivePoints.length; i++) {
      final prevVal = effectivePoints[i - 1].netWorthBase.toDouble();
      final curVal = effectivePoints[i].netWorthBase.toDouble();
      final flow =
          (dailyExternalFlow[MarketDataService.dateKeyOf(effectivePoints[i].date)] ??
                  Decimal.zero)
              .toDouble();
      final denom = prevVal + (flow > 0 ? flow : 0);
      if (denom > 0.01) {
        final subReturn = (curVal - flow - prevVal) / denom;
        if (subReturn > -0.99 && subReturn < 10.0) {
          twrFactor *= (1.0 + subReturn);
        }
      }
    }
    final twrPct = DecimalUtils.quantize(
      Decimal.parse(((twrFactor - 1.0) * 100.0).toStringAsFixed(4)),
      2,
    );

    // Period-scoped Annualized XIRR (Money-Weighted Return over selected range)
    final startPoint = effectivePoints.first;
    final endPoint = effectivePoints.last;
    final terminalVal = endPoint.netWorthBase.toDouble();
    final List<_CashFlowEvent> periodXirrFlows;
    if (range == NetWorthRange.all) {
      periodXirrFlows = [...xirrFlows, _CashFlowEvent(today, terminalVal)];
    } else {
      periodXirrFlows = <_CashFlowEvent>[
        if (startPoint.netWorthBase > Decimal.zero)
          _CashFlowEvent(
              startPoint.date, -startPoint.netWorthBase.toDouble()),
        ...xirrFlows.where((f) => f.date.isAfter(startPoint.date)),
        _CashFlowEvent(endPoint.date, terminalVal),
      ];
    }
    final xirrVal = _computeXirr(periodXirrFlows);
    final xirrPct = DecimalUtils.quantize(
      Decimal.parse((xirrVal * 100.0).toStringAsFixed(4)),
      2,
    );

    // Period-scoped Dividends & Interest
    var periodDivs = Decimal.zero;
    for (final act in sorted) {
      if (range != NetWorthRange.all && act.timestamp.isBefore(rangeStart)) {
        continue;
      }
      final t = ActivityType.fromDb(act.activityType);
      if (t == ActivityType.dividend || t == ActivityType.interest) {
        final amt = DecimalUtils.parse(act.cashAmount);
        final fee = DecimalUtils.parse(act.fee);
        final tax = DecimalUtils.parse(act.tax);
        final net = amt - fee - tax;
        if (net > Decimal.zero) {
          final storedFx =
              DecimalUtils.parse(act.fxRateToBase, fallback: Decimal.zero);
          final fx = storedFx > Decimal.zero
              ? storedFx
              : lookupFx(act.currency, MarketDataService.dateKeyOf(act.timestamp));
          periodDivs += DecimalUtils.quantizeCash(net * fx, base);
        }
      }
    }

    // Period-scoped Realized P&L via exact AccountingEngine replay
    final fullSnap = AccountingEngine.computePortfolio(
      accounts: accounts,
      assets: assets,
      activities: scopedActivities,
      quotesBySymbol: liveQuotesBySymbol,
      liveFxRates: liveFxRates,
      baseCurrency: base,
    );
    Decimal periodRealized = fullSnap.totalRealizedGainBase;
    if (range != NetWorthRange.all) {
      final priorSnap = AccountingEngine.computePortfolio(
        accounts: accounts,
        assets: assets,
        activities: scopedActivities,
        quotesBySymbol: liveQuotesBySymbol,
        liveFxRates: liveFxRates,
        baseCurrency: base,
        asOf: rangeStart.subtract(const Duration(milliseconds: 1)),
      );
      periodRealized =
          fullSnap.totalRealizedGainBase - priorSnap.totalRealizedGainBase;
    }

    // Visual Net Worth Change (exact start-to-end difference of plotted curve)
    final nwChangeBase = endPoint.netWorthBase - startPoint.netWorthBase;
    final nwChangePct = startPoint.netWorthBase > Decimal.zero
        ? DecimalUtils.percent(nwChangeBase, startPoint.netWorthBase)
        : Decimal.zero;

    // Net Deposits & Market Gain over selected period
    final periodNetDeposits = range == NetWorthRange.all
        ? endPoint.netInvestedBase
        : endPoint.netInvestedBase - startPoint.netInvestedBase;
    final periodMarketGain = range == NetWorthRange.all
        ? endPoint.netWorthBase - endPoint.netInvestedBase
        : (endPoint.netWorthBase - startPoint.netWorthBase) -
            (endPoint.netInvestedBase - startPoint.netInvestedBase);

    return NetWorthSeriesResult(
      points: effectivePoints,
      twrPercent: twrPct,
      xirrPercent: xirrPct,
      periodChangeBase: periodMarketGain,
      periodChangePercent: twrPct,
      periodNetWorthChangeBase: nwChangeBase,
      periodNetWorthChangePercent: nwChangePct,
      periodNetDepositsBase: periodNetDeposits,
      periodDividendsBase: periodDivs,
      periodRealizedGainBase: periodRealized,
    );
  }

  static String? _binarySearchFloor(List<String> sortedKeys, String target) {
    var lo = 0;
    var hi = sortedKeys.length - 1;
    String? best;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final cmp = sortedKeys[mid].compareTo(target);
      if (cmp <= 0) {
        best = sortedKeys[mid];
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return best;
  }

  /// Newton-Raphson XIRR solver. Returns 0.0 if cash flows do not bracket a root.
  static double _computeXirr(List<_CashFlowEvent> flows) {
    if (flows.length < 2) return 0.0;
    final hasNeg = flows.any((f) => f.amount < 0);
    final hasPos = flows.any((f) => f.amount > 0);
    if (!hasNeg || !hasPos) return 0.0;

    final t0 = flows.first.date;
    final totalSpanDays = flows.last.date.difference(t0).inDays;
    if (totalSpanDays <= 0) return 0.0;

    double npv(double rate) {
      var sum = 0.0;
      for (final f in flows) {
        final years = f.date.difference(t0).inDays / 365.0;
        sum += f.amount / math.pow(1.0 + rate, years);
      }
      return sum;
    }

    double dNpv(double rate) {
      var sum = 0.0;
      for (final f in flows) {
        final years = f.date.difference(t0).inDays / 365.0;
        if (years == 0) continue;
        sum -= years * f.amount / math.pow(1.0 + rate, years + 1.0);
      }
      return sum;
    }

    var rate = 0.1;
    for (var iter = 0; iter < 50; iter++) {
      final f = npv(rate);
      final df = dNpv(rate);
      if (df.abs() < 1e-10) break;
      final next = rate - f / df;
      if (next <= -0.99 || next > 100.0 || next.isNaN || next.isInfinite) {
        return 0.0;
      }
      if ((next - rate).abs() < 1e-6) return next;
      rate = next;
    }
    return rate.isFinite ? rate : 0.0;
  }
}
