import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  bool _equitiesOnlySectors = true;
  int _allocationTab = 0; // 0: Asset Class, 1: Account, 2: Currency, 3: Tag
  final Set<String> _compareSymbols = {};
  bool _initializedCompare = false;

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final settings = ref.watch(appSettingsProvider);
    final netWorthAsync = ref.watch(netWorthSeriesProvider);
    final compareAsync = ref.watch(assetComparisonProvider);
    final selectedRange = ref.watch(netWorthRangeProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final holdingCats =
        ref.watch(holdingCategoriesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final sectorMap = _equitiesOnlySectors
        ? portfolio.sectorBreakdownEquities
        : portfolio.sectorBreakdownFull;

    // Auto-select top 3 held symbols for the Asset Comparison chart on first load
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

    // Build selected allocation map
    final allocationMap = <String, Decimal>{};
    switch (_allocationTab) {
      case 0:
        for (final e in portfolio.assetClassBreakdown.entries) {
          allocationMap[e.key.label] = e.value;
        }
      case 1:
        for (final a in portfolio.accounts) {
          if (a.totalValueBase > Decimal.zero) {
            allocationMap[a.account.name] = a.totalValueBase;
          }
        }
      case 2:
        for (final e in portfolio.currencyBreakdown.entries) {
          if (e.value > Decimal.zero) allocationMap[e.key] = e.value;
        }
      case 3:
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

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // 1. Historical Net Worth vs Net Invested Chart (morphs smoothly across ranges!)
          CashewCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Historical Net Worth',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ),
                    _LegendDot(color: pColors.gain, label: 'Value'),
                    const SizedBox(width: 10),
                    _LegendDot(color: pColors.upcoming, label: 'Invested'),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 195,
                  child: Builder(
                    builder: (_) {
                      final series = netWorthAsync.valueOrNull;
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
                      for (var i = 0; i < series.points.length; i++) {
                        valSpots.add(FlSpot(
                          i.toDouble(),
                          series.points[i].netWorthBase.toDouble(),
                        ));
                        invSpots.add(FlSpot(
                          i.toDouble(),
                          series.points[i].netInvestedBase.toDouble(),
                        ));
                      }
                      return LineChart(
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        LineChartData(
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: pColors.divider,
                              strokeWidth: 1,
                            ),
                          ),
                          titlesData: const FlTitlesData(show: false),
                          borderData: FlBorderData(show: false),
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (spots) => spots.map((s) {
                                final pt = series.points[s.x.toInt()];
                                final label = s.barIndex == 0
                                    ? 'Net Worth'
                                    : 'Net Invested';
                                return LineTooltipItem(
                                  '${DateFormat('MMM d, yy').format(pt.date)}\n$label: ${DecimalUtils.formatCurrency(Decimal.parse(s.y.toStringAsFixed(2)), settings.baseCurrency)}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              }).toList(),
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
          const SizedBox(height: 12),

          // 2. Return & FX Metrics Grid (padding: EdgeInsets.zero fixes phantom gap!)
          if (netWorthAsync.valueOrNull != null)
            Builder(builder: (_) {
              final series = netWorthAsync.valueOrNull!;
              return GridView.count(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  _MetricTile(
                    label: 'TWR (${selectedRange.label})',
                    value: DecimalUtils.formatPercent(series.twrPercent),
                    color: series.twrPercent >= Decimal.zero
                        ? pColors.gain
                        : pColors.loss,
                  ),
                  _MetricTile(
                    label: 'XIRR (Annualized)',
                    value: DecimalUtils.formatPercent(series.xirrPercent),
                    color: series.xirrPercent >= Decimal.zero
                        ? pColors.gain
                        : pColors.loss,
                  ),
                  _MetricTile(
                    label: 'Asset Price P&L',
                    value: DecimalUtils.formatCurrency(
                      portfolio.totalAssetReturnBase,
                      settings.baseCurrency,
                      showSign: true,
                      privacyMode: settings.privacyMode,
                    ),
                    color: portfolio.totalAssetReturnBase >= Decimal.zero
                        ? pColors.gain
                        : pColors.loss,
                  ),
                  _MetricTile(
                    label: 'FX Currency Impact',
                    value: DecimalUtils.formatCurrency(
                      portfolio.totalFxImpactBase,
                      settings.baseCurrency,
                      showSign: true,
                      privacyMode: settings.privacyMode,
                    ),
                    color: portfolio.totalFxImpactBase >= Decimal.zero
                        ? pColors.upcoming
                        : pColors.warning,
                  ),
                  _MetricTile(
                    label: 'Realized P&L',
                    value: DecimalUtils.formatCurrency(
                      portfolio.totalRealizedGainBase,
                      settings.baseCurrency,
                      showSign: true,
                      privacyMode: settings.privacyMode,
                    ),
                    color: portfolio.totalRealizedGainBase >= Decimal.zero
                        ? pColors.gain
                        : pColors.loss,
                  ),
                  _MetricTile(
                    label: 'Dividends & Interest',
                    value: DecimalUtils.formatCurrency(
                      portfolio.totalDividendsBase,
                      settings.baseCurrency,
                      privacyMode: settings.privacyMode,
                    ),
                    color: pColors.gain,
                  ),
                ],
              );
            }),
          const SizedBox(height: 18),

          // 3. NEW: Compare Asset Performance (% Return Head-to-Head)
          CashewSectionHeader(
            title: 'Compare Asset Performance (${selectedRange.label})',
          ),
          const SizedBox(height: 4),
          _AssetComparisonCard(
            allSeries: compareData,
            selectedSymbols: _compareSymbols,
            onToggleSymbol: (sym) {
              HapticFeedback.selectionClick();
              setState(() {
                if (_compareSymbols.contains(sym)) {
                  if (_compareSymbols.length > 1) _compareSymbols.remove(sym);
                } else if (_compareSymbols.length < 6) {
                  _compareSymbols.add(sym);
                }
              });
            },
          ),
          const SizedBox(height: 18),

          // 4. Financial Sector Breakdown (Fixed GICS + Look-Through + Interactive Donut)
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Financial Sectors',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: true, label: Text('Equities')),
                  ButtonSegment(value: false, label: Text('Full')),
                ],
                selected: {_equitiesOnlySectors},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() => _equitiesOnlySectors = s.first);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BreakdownChartCard(
            data: sectorMap,
            baseCurrency: settings.baseCurrency,
            privacyMode: settings.privacyMode,
            emptyText:
                'Add stocks or ETFs (VOO, SWPPX, SPMO, QQQ, etc.) to see GICS sector weights.',
          ),
          const SizedBox(height: 18),

          // 5. Portfolio Allocation Switcher
          const CashewSectionHeader(title: 'Portfolio Breakdown'),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in const [
                  (0, 'Asset Class'),
                  (1, 'Account'),
                  (2, 'Currency'),
                  (3, 'Tags'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: _allocationTab == item.$1,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _allocationTab = item.$1);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _BreakdownChartCard(
            data: allocationMap,
            baseCurrency: settings.baseCurrency,
            privacyMode: settings.privacyMode,
            emptyText: 'No balances to break down yet.',
          ),
        ],
      ),
    );
  }
}

class _AssetComparisonCard extends StatelessWidget {
  const _AssetComparisonCard({
    required this.allSeries,
    required this.selectedSymbols,
    required this.onToggleSymbol,
  });

  final Map<String, AssetPerfSeries> allSeries;
  final Set<String> selectedSymbols;
  final void Function(String symbol) onToggleSymbol;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    if (allSeries.isEmpty) {
      return CashewCard(
        child: Text(
          'Tap Refresh (↻) on Home to download historical prices and compare your holdings head-to-head.',
          style: TextStyle(color: pColors.textMuted, fontSize: 13),
        ),
      );
    }

    final symbols = allSeries.keys.toList()..sort();
    final activeList = symbols
        .where((s) => selectedSymbols.contains(s))
        .toList();
    final colorOf = <String, Color>{
      for (var i = 0; i < symbols.length; i++)
        symbols[i]: PistachioPalettes
            .chartColors[i % PistachioPalettes.chartColors.length],
    };

    // Build unified sorted date axis across active series
    final allDates = <DateTime>{};
    for (final s in activeList) {
      for (final p in allSeries[s]!.points) {
        allDates.add(p.date);
      }
    }
    final sortedDates = allDates.toList()..sort();
    final dateToX = {
      for (var i = 0; i < sortedDates.length; i++) sortedDates[i]: i.toDouble(),
    };

    final bars = <LineChartBarData>[];
    for (final sym in activeList) {
      final pts = allSeries[sym]!.points;
      final spots = pts
          .where((p) => dateToX.containsKey(p.date))
          .map((p) => FlSpot(dateToX[p.date]!, p.pct))
          .toList();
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

    final ranked = activeList.map((s) => allSeries[s]!).toList()
      ..sort((a, b) => b.totalReturnPercent.compareTo(a.totalReturnPercent));

    return CashewCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: symbols.map((sym) {
              final sel = selectedSymbols.contains(sym);
              final col = colorOf[sym]!;
              return FilterChip(
                label: Text(
                  sym,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: sel ? Colors.white : null,
                  ),
                ),
                selected: sel,
                selectedColor: col,
                checkmarkColor: Colors.white,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onToggleSymbol(sym),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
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
              height: 185,
              child: LineChart(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: v == 0
                          ? pColors.textMuted.withValues(alpha: 0.45)
                          : pColors.divider,
                      strokeWidth: v == 0 ? 1.2 : 0.8,
                      dashArray: v == 0 ? const [4, 4] : null,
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
                        reservedSize: 42,
                        getTitlesWidget: (v, _) => Text(
                          '${v >= 0 ? '+' : ''}${v.toStringAsFixed(0)}%',
                          style: TextStyle(
                              fontSize: 10.5, color: pColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((s) {
                        final sym = activeList[s.barIndex];
                        final dt = sortedDates[s.x.round().clamp(0, sortedDates.length - 1)];
                        final sign = s.y >= 0 ? '+' : '';
                        return LineTooltipItem(
                          '$sym (${DateFormat('MMM d').format(dt)}): $sign${s.y.toStringAsFixed(2)}%',
                          TextStyle(
                            color: colorOf[sym]!,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: bars,
                ),
              ),
            ),
          if (ranked.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final item in ranked)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colorOf[item.symbol],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(item.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.name,
                        style: TextStyle(fontSize: 12, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${item.totalReturnPercent >= 0 ? '+' : ''}${item.totalReturnPercent.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: item.totalReturnPercent >= 0
                            ? pColors.gain
                            : pColors.loss,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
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
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _BreakdownChartCard extends StatefulWidget {
  const _BreakdownChartCard({
    required this.data,
    required this.baseCurrency,
    required this.privacyMode,
    required this.emptyText,
  });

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
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final entries = widget.data.entries
        .where((e) => e.value > Decimal.zero)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return CashewCard(
        child: Text(widget.emptyText, style: TextStyle(color: pColors.textMuted)),
      );
    }

    var total = Decimal.zero;
    for (final e in entries) {
      total += e.value;
    }

    final validIdx =
        (_touchedIndex >= 0 && _touchedIndex < entries.length) ? _touchedIndex : -1;
    final selectedEntry = validIdx >= 0 ? entries[validIdx] : null;
    final selectedPct = selectedEntry != null
        ? DecimalUtils.percent(selectedEntry.value, total)
        : Decimal.fromInt(100);

    return CashewCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            height: 215,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  PieChartData(
                    centerSpaceRadius: 58,
                    sectionsSpace: 3,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        if (!event.isInterestedForInteractions ||
                            response?.touchedSection == null) {
                          return;
                        }
                        final idx =
                            response!.touchedSection!.touchedSectionIndex;
                        if (event is FlTapUpEvent) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _touchedIndex = _touchedIndex == idx ? -1 : idx;
                          });
                        }
                      },
                    ),
                    sections: [
                      for (var i = 0; i < entries.length; i++)
                        PieChartSectionData(
                          value: entries[i].value.toDouble(),
                          color: PistachioPalettes.chartColors[
                              i % PistachioPalettes.chartColors.length],
                          radius: i == validIdx ? 42 : 33,
                          showTitle: false,
                          borderSide: i == validIdx
                              ? const BorderSide(color: Colors.white, width: 2.5)
                              : BorderSide.none,
                        ),
                    ],
                  ),
                ),
                // Interactive Center Label showing selected slice or Total
                SizedBox(
                  width: 108,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Column(
                      key: ValueKey(selectedEntry?.key ?? 'total'),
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
                            '${selectedPct.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: PistachioPalettes.chartColors[
                                  validIdx % PistachioPalettes.chartColors.length],
                            ),
                          ),
                      ],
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
              final pct = DecimalUtils.percent(e.value, total);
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
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSel ? color.withValues(alpha: 0.14) : Colors.transparent,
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
                                  fontWeight: FontWeight.w700, fontSize: 13.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${pct.toStringAsFixed(1)}%',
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
                        child: LinearProgressIndicator(
                          value: (pct.toDouble() / 100.0).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: color.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
