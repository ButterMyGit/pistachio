import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:pistachio/ui/widgets/chart_helpers.dart';
import 'package:pistachio/ui/widgets/layout_editor_sheet.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _equitiesOnlySectors = true;
  int _allocationTab = 0; // 0: Asset Class, 1: Sector, 2: Account, 3: Currency, 4: Tags
  final Set<String> _compareSymbols = {};
  bool _initializedCompare = false;
  int? _nwScrubIdx;

  static const List<LayoutSectionSpec> _sectionSpecs = [
    LayoutSectionSpec(
      id: 'net_worth_history',
      title: 'Historical Net Worth',
      subtitle: 'Value vs Net Invested chart with press-and-drag scrubbing',
      icon: Icons.show_chart_rounded,
    ),
    LayoutSectionSpec(
      id: 'metrics',
      title: 'Return & Performance Metrics',
      subtitle: 'TWR, XIRR, Asset P&L, FX Impact, Realized P&L & Dividends',
      icon: Icons.analytics_outlined,
    ),
    LayoutSectionSpec(
      id: 'asset_comparison',
      title: 'Compare Asset Performance',
      subtitle: 'Head-to-head % return across holdings with timeframe picker',
      icon: Icons.compare_arrows_rounded,
    ),
    LayoutSectionSpec(
      id: 'portfolio_breakdown',
      title: 'Portfolio Breakdown',
      subtitle: 'Interactive donut for Asset Class, Sectors, Accounts, Currency & Tags',
      icon: Icons.donut_large_rounded,
    ),
  ];

  Future<void> _editLayout(AppSettings settings) async {
    final res = await showLayoutEditorSheet(
      context,
      title: 'Customize Analytics',
      specs: _sectionSpecs,
      currentOrder: settings.analyticsSectionOrder,
      currentHidden: settings.hiddenAnalyticsSections,
    );
    if (res != null) {
      await ref.read(appSettingsProvider.notifier).update(
            settings.copyWith(
              analyticsSectionOrder: res.order,
              hiddenAnalyticsSections: res.hidden,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final settings = ref.watch(appSettingsProvider);
    final netWorthAsync = ref.watch(netWorthSeriesProvider);
    final compareAsync = ref.watch(assetComparisonProvider);
    final selectedRange = ref.watch(netWorthRangeProvider);
    final compareRange = ref.watch(compareRangeProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final holdingCats =
        ref.watch(holdingCategoriesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final compareData = compareAsync.valueOrNull ?? const {};
    if (!_initializedCompare && compareData.isNotEmpty) {
      _initializedCompare = true;
      final rankedHeld = List.of(portfolio.holdings)
        ..sort((a, b) => b.marketValueBase.compareTo(a.marketValueBase));
      for (final h in rankedHeld) {
        final sym = h.asset.symbol.toUpperCase();
        if (compareData.containsKey(sym) && _compareSymbols.length < 3) {
          _compareSymbols.add(sym);
        }
      }
      if (_compareSymbols.isEmpty) {
        _compareSymbols.addAll(compareData.keys.take(3));
      }
    }

    // Unified Portfolio Breakdown (now includes Financial Sectors cleanly as Tab 1!)
    final allocationMap = <String, Decimal>{};
    switch (_allocationTab) {
      case 0:
        for (final e in portfolio.assetClassBreakdown.entries) {
          if (e.value > Decimal.zero) allocationMap[e.key.label] = e.value;
        }
      case 1:
        final src = _equitiesOnlySectors
            ? portfolio.sectorBreakdownEquities
            : portfolio.sectorBreakdownFull;
        allocationMap.addAll(src);
      case 2:
        for (final a in portfolio.accounts) {
          if (a.totalValueBase > Decimal.zero) {
            allocationMap[a.account.name] = a.totalValueBase;
          }
        }
      case 3:
        for (final e in portfolio.currencyBreakdown.entries) {
          if (e.value > Decimal.zero) allocationMap[e.key] = e.value;
        }
      case 4:
        final catNameById = {for (final c in categories) c.id: c.name};
        for (final h in portfolio.holdings) {
          final cats = holdingCats
              .where((hc) =>
                  hc.accountId == h.accountId && hc.assetId == h.asset.id)
              .map((hc) => catNameById[hc.categoryId])
              .whereType<String>()
              .toList();
          if (cats.isEmpty) {
            allocationMap['Untagged'] =
                (allocationMap['Untagged'] ?? Decimal.zero) + h.marketValueBase;
          } else {
            final split = DecimalUtils.div(
              h.marketValueBase,
              Decimal.fromInt(cats.length),
              scale: 2,
            );
            for (final cName in cats) {
              allocationMap[cName] =
                  (allocationMap[cName] ?? Decimal.zero) + split;
            }
          }
        }
    }

    Widget? buildSection(String id) {
      switch (id) {
        case 'net_worth_history':
          final series = netWorthAsync.valueOrNull;
          NetWorthPoint? scrubbed;
          if (_nwScrubIdx != null &&
              series != null &&
              _nwScrubIdx! >= 0 &&
              _nwScrubIdx! < series.points.length) {
            scrubbed = series.points[_nwScrubIdx!];
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: CashewCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          scrubbed != null
                              ? DateFormat('EEE, MMM d, yyyy')
                                  .format(scrubbed.date)
                              : 'Historical Net Worth',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: scrubbed != null ? cs.primary : null,
                          ),
                        ),
                      ),
                      _LegendDot(color: pColors.gain, label: 'Value'),
                      const SizedBox(width: 10),
                      _LegendDot(color: pColors.upcoming, label: 'Invested'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Fixed-height 3-column Value / Invested / Gain strip so pressing &
                  // dragging on the chart NEVER shifts the chart vertically under your finger!
                  SizedBox(
                    height: 36,
                    child: Builder(builder: (_) {
                      if (series == null || series.points.isEmpty) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Hold & drag graph to inspect dates',
                            style: TextStyle(
                                fontSize: 11.5, color: pColors.textMuted),
                          ),
                        );
                      }

                      final bool isScrubbing = scrubbed != null;
                      final bool isAll = selectedRange == NetWorthRange.all;

                      final String valTitle;
                      final Decimal valNum;
                      final bool valSign;

                      final String invTitle;
                      final Decimal invNum;
                      final bool invSign;

                      final Decimal gainNum;
                      final Decimal? gainPct;

                      if (isScrubbing) {
                        valTitle = 'Value';
                        valNum = scrubbed.netWorthBase;
                        valSign = false;
                        invTitle = 'Invested';
                        invNum = scrubbed.netInvestedBase;
                        invSign = false;
                        gainNum =
                            scrubbed.netWorthBase - scrubbed.netInvestedBase;
                        gainPct = scrubbed.netInvestedBase > Decimal.zero
                            ? DecimalUtils.percent(
                                gainNum, scrubbed.netInvestedBase)
                            : null;
                      } else if (isAll) {
                        final endPt = series.points.last;
                        valTitle = 'Value';
                        valNum = endPt.netWorthBase;
                        valSign = false;
                        invTitle = 'Invested';
                        invNum = endPt.netInvestedBase;
                        invSign = false;
                        gainNum = endPt.netWorthBase - endPt.netInvestedBase;
                        gainPct = endPt.netInvestedBase > Decimal.zero
                            ? DecimalUtils.percent(gainNum, endPt.netInvestedBase)
                            : null;
                      } else {
                        valTitle = '${selectedRange.label} Value';
                        valNum = series.netWorthChangeBase;
                        valSign = true;
                        invTitle = '${selectedRange.label} Invested';
                        invNum = series.netDepositsBase;
                        invSign = true;
                        gainNum = series.periodChangeBase;
                        gainPct = series.twrPercent;
                      }

                      final gainColor =
                          gainNum >= Decimal.zero ? pColors.gain : pColors.loss;

                      Widget col(String label, String text, Color color) =>
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: pColors.textMuted,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    text,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: color,
                                    ),
                                    maxLines: 1,
                                  ),
                                ),
                              ],
                            ),
                          );

                      return Row(
                        children: [
                          col(
                            valTitle,
                            DecimalUtils.formatCurrency(
                              valNum,
                              settings.baseCurrency,
                              showSign: valSign,
                              privacyMode: settings.privacyMode,
                            ),
                            pColors.gain,
                          ),
                          const SizedBox(width: 8),
                          col(
                            invTitle,
                            DecimalUtils.formatCurrency(
                              invNum,
                              settings.baseCurrency,
                              showSign: invSign,
                              privacyMode: settings.privacyMode,
                            ),
                            pColors.upcoming,
                          ),
                          const SizedBox(width: 8),
                          col(
                            isScrubbing
                                ? 'Gain'
                                : (isAll ? 'Total Gain' : '${selectedRange.label} Gain'),
                            '${DecimalUtils.formatCurrency(gainNum, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}${gainPct != null ? ' (${DecimalUtils.formatPercent(gainPct)})' : ''}',
                            gainColor,
                          ),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 195,
                    child: Builder(
                      builder: (_) {
                        if (series == null) {
                          if (netWorthAsync.isLoading) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          return const SizedBox.shrink();
                        }
                        if (series.points.length < 2 || settings.privacyMode) {
                          return Center(
                            child: Text(
                              settings.privacyMode
                                  ? 'Hidden in privacy mode'
                                  : 'Add dated transactions & refresh prices to reconstruct history.',
                              style: TextStyle(color: pColors.textMuted),
                            ),
                          );
                        }
                        final valSpots = <FlSpot>[];
                        final invSpots = <FlSpot>[];
                        final allY = <double>[];
                        for (var i = 0; i < series.points.length; i++) {
                          final v = series.points[i].netWorthBase.toDouble();
                          final inv =
                              series.points[i].netInvestedBase.toDouble();
                          valSpots.add(FlSpot(i.toDouble(), v));
                          invSpots.add(FlSpot(i.toDouble(), inv));
                          allY.add(v);
                          allY.add(inv);
                        }
                        final bounds = computeNiceAxis(
                          allY,
                          targetIntervals: 4,
                          clampMinZero: true,
                        );
                        return LineChart(
                          duration: const Duration(milliseconds: 360),
                          curve: Curves.easeOutCubic,
                          LineChartData(
                            minY: bounds.minY,
                            maxY: bounds.maxY,
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              horizontalInterval: bounds.interval,
                              getDrawingHorizontalLine: (_) => FlLine(
                                color: pColors.divider,
                                strokeWidth: 0.9,
                              ),
                            ),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 38,
                                  interval: bounds.interval,
                                  getTitlesWidget: (v, meta) => SideTitleWidget(
                                    meta: meta,
                                    space: 3,
                                    child: Text(
                                      formatCompactAxisCurrency(
                                          v, settings.baseCurrency),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: pColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            lineTouchData: LineTouchData(
                              enabled: true,
                              handleBuiltInTouches: true,
                              touchCallback: (event, response) {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.lineBarSpots == null ||
                                    response.lineBarSpots!.isEmpty) {
                                  if (_nwScrubIdx != null) {
                                    setState(() => _nwScrubIdx = null);
                                  }
                                  return;
                                }
                                final idx =
                                    response.lineBarSpots!.first.x.round();
                                if (idx != _nwScrubIdx) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _nwScrubIdx = idx);
                                }
                              },
                              getTouchedSpotIndicator: (barData, spotIndexes) {
                                final dotColor = barData.color ?? pColors.gain;
                                return spotIndexes.map((_) {
                                  return TouchedSpotIndicatorData(
                                    FlLine(
                                      color: pColors.textMuted
                                          .withValues(alpha: 0.45),
                                      strokeWidth: 1.3,
                                      dashArray: const [4, 4],
                                    ),
                                    FlDotData(
                                      show: true,
                                      getDotPainter: (_, __, ___, ____) =>
                                          FlDotCirclePainter(
                                        radius: 5,
                                        color: dotColor,
                                        strokeWidth: 2,
                                        strokeColor: Colors.white,
                                      ),
                                    ),
                                  );
                                }).toList();
                              },
                              touchTooltipData: LineTouchTooltipData(
                                getTooltipItems: (spots) =>
                                    spots.map((_) => null).toList(),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: valSpots,
                                isCurved: true,
                                curveSmoothness: 0.2,
                                color: pColors.gain,
                                barWidth: 2.6,
                                dotData: const FlDotData(show: false),
                                belowBarData: BarAreaData(
                                  show: true,
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      pColors.gain.withValues(alpha: 0.22),
                                      pColors.gain.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                              LineChartBarData(
                                spots: invSpots,
                                isCurved: false,
                                color: pColors.upcoming,
                                barWidth: 1.8,
                                dashArray: const [5, 4],
                                dotData: const FlDotData(show: false),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: NetWorthRange.values.map((r) {
                      final sel = r == selectedRange;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _nwScrubIdx = null);
                          ref.read(netWorthRangeProvider.notifier).state = r;
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: sel
                                ? cs.primary.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            r.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: sel ? cs.primary : pColors.textMuted,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );

        case 'metrics':
          final series = netWorthAsync.valueOrNull;
          if (series == null) return null;
          final rLabel = selectedRange.label;
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: GridView.count(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.35,
              children: [
                _MetricTile(
                  label: 'TWR ($rLabel)',
                  value: DecimalUtils.formatPercent(series.twrPercent),
                  color: series.twrPercent >= Decimal.zero
                      ? pColors.gain
                      : pColors.loss,
                ),
                _MetricTile(
                  label: 'XIRR ($rLabel)',
                  value: DecimalUtils.formatPercent(series.xirrPercent),
                  color: series.xirrPercent >= Decimal.zero
                      ? pColors.gain
                      : pColors.loss,
                ),
                _MetricTile(
                  label: 'Market Gain ($rLabel)',
                  value: DecimalUtils.formatCurrency(
                    series.periodChangeBase,
                    settings.baseCurrency,
                    showSign: true,
                    privacyMode: settings.privacyMode,
                  ),
                  color: series.periodChangeBase >= Decimal.zero
                      ? pColors.gain
                      : pColors.loss,
                ),
                _MetricTile(
                  label: 'Net Deposits ($rLabel)',
                  value: DecimalUtils.formatCurrency(
                    series.netDepositsBase,
                    settings.baseCurrency,
                    showSign: true,
                    privacyMode: settings.privacyMode,
                  ),
                  color: series.netDepositsBase >= Decimal.zero
                      ? pColors.upcoming
                      : pColors.warning,
                ),
                _MetricTile(
                  label: 'Realized P&L ($rLabel)',
                  value: DecimalUtils.formatCurrency(
                    series.realizedGainBase,
                    settings.baseCurrency,
                    showSign: true,
                    privacyMode: settings.privacyMode,
                  ),
                  color: series.realizedGainBase >= Decimal.zero
                      ? pColors.gain
                      : pColors.loss,
                ),
                _MetricTile(
                  label: 'Dividends & Int ($rLabel)',
                  value: DecimalUtils.formatCurrency(
                    series.dividendsBase,
                    settings.baseCurrency,
                    privacyMode: settings.privacyMode,
                  ),
                  color: pColors.gain,
                ),
              ],
            ),
          );

        case 'asset_comparison':
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _AssetComparisonCard(
              allSeries: compareData,
              selectedSymbols: _compareSymbols,
              selectedRange: compareRange,
              baseCurrency: settings.baseCurrency,
              privacyMode: settings.privacyMode,
              onSelectRange: (r) {
                HapticFeedback.selectionClick();
                ref.read(compareRangeProvider.notifier).state = r;
              },
              onUpdateSelection: (next) {
                HapticFeedback.selectionClick();
                setState(() {
                  _compareSymbols
                    ..clear()
                    ..addAll(next);
                });
              },
            ),
          );

        case 'portfolio_breakdown':
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _BreakdownChartCard(
              title: 'Portfolio Breakdown',
              allocationTab: _allocationTab,
              onSelectTab: (idx) {
                HapticFeedback.selectionClick();
                setState(() => _allocationTab = idx);
              },
              equitiesOnlySectors: _equitiesOnlySectors,
              onSelectSectorScope: (eqOnly) {
                HapticFeedback.selectionClick();
                setState(() => _equitiesOnlySectors = eqOnly);
              },
              data: allocationMap,
              baseCurrency: settings.baseCurrency,
              privacyMode: settings.privacyMode,
              emptyText: _allocationTab == 1
                  ? 'Add stocks or ETFs (VOO, SWPPX, SPMO, QQQ, etc.) to see GICS sector weights.'
                  : 'No balances to break down yet.',
            ),
          );
      }
      return null;
    }

    final orderedIds = <String>[];
    for (final id in settings.analyticsSectionOrder) {
      if (!settings.hiddenAnalyticsSections.contains(id) &&
          !orderedIds.contains(id)) {
        orderedIds.add(id);
      }
    }
    for (final spec in _sectionSpecs) {
      if (!settings.hiddenAnalyticsSections.contains(spec.id) &&
          !orderedIds.contains(spec.id)) {
        orderedIds.add(spec.id);
      }
    }
    final sectionWidgets = <Widget>[];
    for (final id in orderedIds) {
      final w = buildSection(id);
      if (w != null) sectionWidgets.add(w);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Customize Analytics Layout',
            onPressed: () => _editLayout(settings),
            icon: const Icon(Icons.edit_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: sectionWidgets,
      ),
    );
  }
}

class _AssetComparisonCard extends StatefulWidget {
  const _AssetComparisonCard({
    required this.allSeries,
    required this.selectedSymbols,
    required this.selectedRange,
    required this.baseCurrency,
    required this.privacyMode,
    required this.onSelectRange,
    required this.onUpdateSelection,
  });

  final Map<String, AssetPerfSeries> allSeries;
  final Set<String> selectedSymbols;
  final NetWorthRange selectedRange;
  final String baseCurrency;
  final bool privacyMode;
  final void Function(NetWorthRange) onSelectRange;
  final void Function(Set<String> nextSelection) onUpdateSelection;

  @override
  State<_AssetComparisonCard> createState() => _AssetComparisonCardState();
}

class _AssetComparisonCardState extends State<_AssetComparisonCard> {
  static const int _maxCompare = 6;
  int? _scrubX;

  @override
  void didUpdateWidget(covariant _AssetComparisonCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRange != widget.selectedRange) {
      _scrubX = null;
    }
  }

  Future<void> _openAssetPicker(
    List<String> rankedByValue,
    Map<String, Color> colorOf,
  ) async {
    final draft = Set<String>.from(
      widget.selectedSymbols.where((s) => widget.allSeries.containsKey(s)),
    );
    var query = '';
    AssetClass? classFilter;

    // Only show asset class filter chips that actually exist in the portfolio
    final presentClasses = <AssetClass>[];
    for (final cls in AssetClass.values) {
      if (widget.allSeries.values.any((s) => s.assetClass == cls)) {
        presentClasses.add(cls);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final pColors = PistachioColors.of(ctx);
        final cs = Theme.of(ctx).colorScheme;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final q = query.trim().toLowerCase();
            final filtered = rankedByValue.where((sym) {
              final item = widget.allSeries[sym]!;
              if (classFilter != null && item.assetClass != classFilter) {
                return false;
              }
              if (q.isNotEmpty) {
                final hay =
                    '${item.displayLabel} ${item.name} ${item.symbol} ${item.assetClass.label}'
                        .toLowerCase();
                if (!hay.contains(q)) return false;
              }
              return true;
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              maxChildSize: 0.94,
              minChildSize: 0.5,
              expand: false,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Compare Assets',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Choose up to $_maxCompare holdings (${draft.length}/$_maxCompare selected)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: pColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: draft.isEmpty
                              ? null
                              : () {
                                  widget.onUpdateSelection(draft);
                                  Navigator.pop(ctx);
                                },
                          child: const Text('Apply'),
                        ),
                      ],
                    ),
                  ),

                  // Search field
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search ticker, card, set, or asset...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () =>
                                    setModalState(() => query = ''),
                              )
                            : null,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                      ),
                      onChanged: (v) => setModalState(() => query = v),
                    ),
                  ),

                  // Asset Class Filter Row
                  if (presentClasses.length > 1)
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: const Text('All',
                                  style: TextStyle(fontSize: 12)),
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              selected: classFilter == null,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setModalState(() => classFilter = null);
                              },
                            ),
                          ),
                          for (final cls in presentClasses)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(cls.label,
                                    style: const TextStyle(fontSize: 12)),
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                selected: classFilter == cls,
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setModalState(() => classFilter =
                                      classFilter == cls ? null : cls);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),

                  // Dedicated Quick-Select Presets Row (separate from category filters!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                    child: Builder(builder: (_) {
                      final top3Set = rankedByValue.take(3).toSet();
                      final top5Set = rankedByValue.take(5).toSet();
                      final isTop3 = draft.length == top3Set.length &&
                          draft.containsAll(top3Set);
                      final isTop5 = rankedByValue.length >= 5 &&
                          draft.length == top5Set.length &&
                          draft.containsAll(top5Set);
                      return Row(
                        children: [
                          Text(
                            'Quick select:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Top 3',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700)),
                            selected: isTop3,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setModalState(() {
                                draft
                                  ..clear()
                                  ..addAll(top3Set);
                              });
                            },
                          ),
                          if (rankedByValue.length >= 5) ...[
                            const SizedBox(width: 6),
                            FilterChip(
                              label: const Text('Top 5',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                              selected: isTop5,
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                setModalState(() {
                                  draft
                                    ..clear()
                                    ..addAll(top5Set);
                                });
                              },
                            ),
                          ],
                        ],
                      );
                    }),
                  ),
                  const Divider(height: 1),

                  // Asset list
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              'No matching assets with price history.',
                              style: TextStyle(color: pColors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final sym = filtered[idx];
                              final item = widget.allSeries[sym]!;
                              final sel = draft.contains(sym);
                              final atLimit =
                                  !sel && draft.length >= _maxCompare;
                              final pct = item.totalReturnPercent;
                              final col = colorOf[sym] ?? cs.primary;

                              return ListTile(
                                enabled: !atLimit,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                selected: sel,
                                selectedTileColor:
                                    col.withValues(alpha: 0.10),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 2),
                                leading: item.imageUrl != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          item.imageUrl!,
                                          width: 34,
                                          height: 44,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              CashewIcons.badge(
                                            item.assetClass.defaultIcon,
                                            color: col,
                                            size: 36,
                                          ),
                                        ),
                                      )
                                    : CashewIcons.badge(
                                        item.assetClass.defaultIcon,
                                        color: col,
                                        size: 36,
                                      ),
                                title: Text(
                                  item.displayLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: pColors.textMuted,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: pct >= 0
                                                ? pColors.gain
                                                : pColors.loss,
                                          ),
                                        ),
                                        Text(
                                          DecimalUtils.formatCurrency(
                                            Decimal.parse(item.marketValueBase
                                                .toStringAsFixed(2)),
                                            widget.baseCurrency,
                                            privacyMode: widget.privacyMode,
                                            compact: true,
                                          ),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: pColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      sel
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      color: sel ? col : pColors.textMuted,
                                    ),
                                  ],
                                ),
                                onTap: atLimit
                                    ? null
                                    : () {
                                        HapticFeedback.selectionClick();
                                        setModalState(() {
                                          if (sel) {
                                            if (draft.length > 1) {
                                              draft.remove(sym);
                                            }
                                          } else if (draft.length <
                                              _maxCompare) {
                                            draft.add(sym);
                                          }
                                        });
                                      },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    if (widget.allSeries.isEmpty) {
      return CashewCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Compare Asset Performance',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap Refresh (↻) on Home to download historical prices and compare your holdings head-to-head.',
              style: TextStyle(color: pColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            _buildRangeBar(cs, pColors),
          ],
        ),
      );
    }

    final rankedByValue = widget.allSeries.keys.toList()
      ..sort((a, b) => widget.allSeries[b]!.marketValueBase
          .compareTo(widget.allSeries[a]!.marketValueBase));
    final activeList = rankedByValue
        .where((s) => widget.selectedSymbols.contains(s))
        .toList();
    final colorOf = <String, Color>{
      for (var i = 0; i < rankedByValue.length; i++)
        rankedByValue[i]: PistachioPalettes
            .chartColors[i % PistachioPalettes.chartColors.length],
    };

    final allDates = <DateTime>{};
    for (final s in activeList) {
      for (final p in widget.allSeries[s]!.points) {
        allDates.add(p.date);
      }
    }
    final sortedDates = allDates.toList()..sort();
    final dateToX = {
      for (var i = 0; i < sortedDates.length; i++) sortedDates[i]: i.toDouble(),
    };

    final bars = <LineChartBarData>[];
    final allY = <double>[0.0];
    final pctBySymAtX = <String, Map<int, double>>{};

    for (final sym in activeList) {
      final pts = widget.allSeries[sym]!.points;
      final spots = <FlSpot>[];
      final map = <int, double>{};
      for (final p in pts) {
        final x = dateToX[p.date];
        if (x != null) {
          spots.add(FlSpot(x, p.pct));
          map[x.round()] = p.pct;
          allY.add(p.pct);
        }
      }
      pctBySymAtX[sym] = map;
      if (spots.length < 2) continue;
      bars.add(
        LineChartBarData(
          spots: spots,
          isCurved: true,
          curveSmoothness: 0.18,
          color: colorOf[sym]!,
          barWidth: 2.4,
          dotData: const FlDotData(show: false),
        ),
      );
    }

    final bounds = computeNiceAxis(allY, targetIntervals: 4);

    DateTime? scrubbedDate;
    if (_scrubX != null &&
        _scrubX! >= 0 &&
        _scrubX! < sortedDates.length) {
      scrubbedDate = sortedDates[_scrubX!];
    }

    // Lookup closest value at scrubbed date (or final total return)
    double valueForSym(String sym) {
      if (_scrubX != null) {
        final map = pctBySymAtX[sym];
        if (map != null && map.isNotEmpty) {
          if (map.containsKey(_scrubX)) return map[_scrubX]!;
          final prior = map.keys.where((k) => k <= _scrubX!).toList()..sort();
          if (prior.isNotEmpty) return map[prior.last]!;
        }
      }
      return widget.allSeries[sym]!.totalReturnPercent;
    }

    final ranked = List<String>.from(activeList)
      ..sort((a, b) => valueForSym(b).compareTo(valueForSym(a)));

    return CashewCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Compare Asset Performance',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 10),
          // Scalable Cashew-style Dropdown Picker Bar (handles 5 or 500 assets cleanly!)
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openAssetPicker(rankedByValue, colorOf),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: pColors.softSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: cs.primary.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeList.isEmpty
                          ? 'Select assets to compare...'
                          : 'Comparing ${activeList.length} of ${rankedByValue.length} assets',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Select',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      size: 20, color: pColors.textMuted),
                ],
              ),
            ),
          ),

          // Compact removable pills for ONLY the active compared assets
          if (activeList.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: activeList.map((sym) {
                final item = widget.allSeries[sym]!;
                final col = colorOf[sym]!;
                return Container(
                  padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: col.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 150),
                        child: Text(
                          item.displayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      if (activeList.length > 1) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            final next = Set<String>.from(widget.selectedSymbols)
                              ..remove(sym);
                            widget.onUpdateSelection(next);
                          },
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: pColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            scrubbedDate != null
                ? 'As of ${DateFormat('EEE, MMM d, yyyy').format(scrubbedDate)}'
                : 'Hold & drag graph to compare exact dates',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scrubbedDate != null ? cs.primary : pColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          if (bars.isEmpty)
            SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'Select at least 1 asset with historical data above.',
                  style: TextStyle(color: pColors.textMuted, fontSize: 12.5),
                ),
              ),
            )
          else
            SizedBox(
              height: 195,
              child: LineChart(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                LineChartData(
                  minY: bounds.minY,
                  maxY: bounds.maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: bounds.interval,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: v.abs() < 0.01
                          ? pColors.textMuted.withValues(alpha: 0.45)
                          : pColors.divider,
                      strokeWidth: v.abs() < 0.01 ? 1.2 : 0.85,
                      dashArray: v.abs() < 0.01 ? const [4, 4] : null,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: bounds.interval,
                        getTitlesWidget: (v, meta) => SideTitleWidget(
                          meta: meta,
                          space: 3,
                          child: Text(
                            formatAxisPercent(v),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                                fontSize: 10, color: pColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    handleBuiltInTouches: true,
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.lineBarSpots == null ||
                          response.lineBarSpots!.isEmpty) {
                        if (_scrubX != null) setState(() => _scrubX = null);
                        return;
                      }
                      final x = response.lineBarSpots!.first.x.round();
                      if (x != _scrubX) {
                        HapticFeedback.selectionClick();
                        setState(() => _scrubX = x);
                      }
                    },
                    getTouchedSpotIndicator: (barData, spotIndexes) {
                      final col = barData.color ?? cs.primary;
                      return spotIndexes.map((_) {
                        return TouchedSpotIndicatorData(
                          FlLine(
                            color: pColors.textMuted.withValues(alpha: 0.4),
                            strokeWidth: 1.2,
                            dashArray: const [4, 4],
                          ),
                          FlDotData(
                            show: true,
                            getDotPainter: (_, __, ___, ____) =>
                                FlDotCirclePainter(
                              radius: 4.5,
                              color: col,
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            ),
                          ),
                        );
                      }).toList();
                    },
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) =>
                          spots.map((_) => null).toList(),
                    ),
                  ),
                  lineBarsData: bars,
                ),
              ),
            ),
          const SizedBox(height: 10),
          _buildRangeBar(cs, pColors),
          if (ranked.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final sym in ranked)
              Builder(builder: (_) {
                final item = widget.allSeries[sym]!;
                final pct = valueForSym(sym);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colorOf[sym],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.displayLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            if (item.name.isNotEmpty &&
                                item.name != item.displayLabel)
                              Text(
                                item.name,
                                style: TextStyle(
                                    fontSize: 11.5, color: pColors.textMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: pct >= 0 ? pColors.gain : pColors.loss,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget _buildRangeBar(ColorScheme cs, PistachioColors pColors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: NetWorthRange.values.map((r) {
        final sel = r == widget.selectedRange;
        return GestureDetector(
          onTap: () => widget.onSelectRange(r),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: sel
                  ? cs.primary.withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              r.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: sel ? cs.primary : pColors.textMuted,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11.5)),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    return CashewCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: pColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            child: Align(
              key: ValueKey(value),
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownChartCard extends StatefulWidget {
  const _BreakdownChartCard({
    required this.title,
    required this.allocationTab,
    required this.onSelectTab,
    required this.equitiesOnlySectors,
    required this.onSelectSectorScope,
    required this.data,
    required this.baseCurrency,
    required this.privacyMode,
    required this.emptyText,
  });

  final String title;
  final int allocationTab;
  final void Function(int) onSelectTab;
  final bool equitiesOnlySectors;
  final void Function(bool) onSelectSectorScope;
  final Map<String, Decimal> data;
  final String baseCurrency;
  final bool privacyMode;
  final String emptyText;

  @override
  State<_BreakdownChartCard> createState() => _BreakdownChartCardState();
}

class _BreakdownChartCardState extends State<_BreakdownChartCard> {
  int _touchedIndex = -1;

  @override
  void didUpdateWidget(covariant _BreakdownChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.allocationTab != widget.allocationTab ||
        oldWidget.equitiesOnlySectors != widget.equitiesOnlySectors) {
      _touchedIndex = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final entries = widget.data.entries
        .where((e) => e.value > Decimal.zero)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    var total = Decimal.zero;
    for (final e in entries) {
      total += e.value;
    }

    // Hamilton largest-remainder rounding so displayed breakdown % sums to 100.0%
    final tenths = List<int>.filled(entries.length, 0);
    final sumVal = total.toDouble();
    if (sumVal > 0 && entries.isNotEmpty) {
      final raw = [for (final e in entries) (e.value.toDouble() / sumVal) * 1000.0];
      var used = 0;
      for (var i = 0; i < raw.length; i++) {
        tenths[i] = raw[i].floor();
        used += tenths[i];
      }
      final rem = 1000 - used;
      final order = List<int>.generate(raw.length, (i) => i)
        ..sort((a, b) => (raw[b] - tenths[b]).compareTo(raw[a] - tenths[a]));
      for (var k = 0; k < rem && k < order.length; k++) {
        tenths[order[k]] += 1;
      }
    }

    final validIdx =
        (_touchedIndex >= 0 && _touchedIndex < entries.length) ? _touchedIndex : -1;
    final selectedEntry = validIdx >= 0 ? entries[validIdx] : null;
    final selectedPctLabel = validIdx >= 0
        ? '${(tenths[validIdx] / 10.0).toStringAsFixed(1)}%'
        : '100.0%';

    return CashewCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 10),

          // Smoothly animated breakdown category selector pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in const [
                  (0, 'Asset Class'),
                  (1, 'Sectors'),
                  (2, 'Account'),
                  (3, 'Currency'),
                  (4, 'Tags'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => widget.onSelectTab(item.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: widget.allocationTab == item.$1
                              ? cs.primary.withValues(alpha: 0.18)
                              : pColors.softSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.allocationTab == item.$1
                                ? cs.primary.withValues(alpha: 0.45)
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: widget.allocationTab == item.$1
                                ? cs.primary
                                : pColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Smoothly animated Sectors scope switcher (fits cleanly on all screens!)
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: widget.allocationTab == 1
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: pColors.softSurface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              for (final opt in const [
                                (true, 'Equities'),
                                (false, 'All Assets'),
                              ])
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () =>
                                        widget.onSelectSectorScope(opt.$1),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeOutCubic,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 7),
                                      decoration: BoxDecoration(
                                        color:
                                            widget.equitiesOnlySectors == opt.$1
                                                ? cs.primary
                                                : Colors.transparent,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(
                                        opt.$2,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: widget.equitiesOnlySectors ==
                                                  opt.$1
                                              ? cs.onPrimary
                                              : pColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (widget.equitiesOnlySectors) ...[
                          const SizedBox(height: 5),
                          Text(
                            'Includes ETF look-through GICS sector weights',
                            style: TextStyle(
                                fontSize: 11, color: pColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),

          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  widget.emptyText,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: pColors.textMuted, fontSize: 13),
                ),
              ),
            )
          else ...[
            SizedBox(
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    PieChartData(
                      centerSpaceRadius: 58,
                      sectionsSpace: 3,
                      pieTouchData: PieTouchData(
                        enabled: true,
                        touchCallback: (event, response) {
                          // IMPORTANT: FlTapUpEvent has isInterestedForInteractions == false,
                          // so check FlTapUpEvent directly so tapping any pie arc works reliably!
                          if (event is FlTapUpEvent) {
                            final idx =
                                response?.touchedSection?.touchedSectionIndex ??
                                    -1;
                            if (idx >= 0 && idx < entries.length) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _touchedIndex =
                                    _touchedIndex == idx ? -1 : idx;
                              });
                            } else if (_touchedIndex != -1) {
                              setState(() => _touchedIndex = -1);
                            }
                          }
                        },
                      ),
                      sections: [
                        for (var i = 0; i < entries.length; i++)
                          PieChartSectionData(
                            value: entries[i].value.toDouble(),
                            color: PistachioPalettes.chartColors[
                                i % PistachioPalettes.chartColors.length],
                            radius: i == validIdx ? 44 : 34,
                            showTitle: false,
                            borderSide: i == validIdx
                                ? const BorderSide(
                                    color: Colors.white, width: 2.5)
                                : BorderSide.none,
                          ),
                      ],
                    ),
                  ),
                  // IgnorePointer ensures tapping near center never blocks slice hits!
                  IgnorePointer(
                    child: SizedBox(
                      width: 108,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Column(
                          key: ValueKey(
                              '${widget.allocationTab}_${selectedEntry?.key ?? 'total'}'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selectedEntry?.key ?? 'Total',
                              style: TextStyle(
                                fontSize: 11,
                                color: pColors.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DecimalUtils.formatCurrency(
                                selectedEntry?.value ?? total,
                                widget.baseCurrency,
                                privacyMode: widget.privacyMode,
                                compact: true,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (selectedEntry != null)
                              Text(
                                selectedPctLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: PistachioPalettes.chartColors[validIdx %
                                      PistachioPalettes.chartColors.length],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < entries.length; i++) ...[
              Builder(builder: (_) {
                final e = entries[i];
                final pctRatio = sumVal > 0
                    ? (e.value.toDouble() / sumVal).clamp(0.0, 1.0)
                    : 0.0;
                final pctLabel = '${(tenths[i] / 10.0).toStringAsFixed(1)}%';
                final color = PistachioPalettes
                    .chartColors[i % PistachioPalettes.chartColors.length];
                final isSel = i == validIdx;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _touchedIndex = isSel ? -1 : i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSel
                          ? color.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                e.key,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              pctLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: pColors.textMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              DecimalUtils.formatCurrency(
                                e.value,
                                widget.baseCurrency,
                                privacyMode: widget.privacyMode,
                              ),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 13.5),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: pctRatio),
                            duration: const Duration(milliseconds: 360),
                            curve: Curves.easeOutCubic,
                            builder: (_, val, __) => LinearProgressIndicator(
                              value: val,
                              minHeight: 6,
                              backgroundColor: color.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation(color),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }
}
