import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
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
  int _allocationTab = 0; // 0: Asset Class, 1: Account, 2: Currency, 3: Category

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final settings = ref.watch(appSettingsProvider);
    final netWorthAsync = ref.watch(netWorthSeriesProvider);
    final selectedRange = ref.watch(netWorthRangeProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final holdingCats = ref.watch(holdingCategoriesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final sectorMap = _equitiesOnlySectors
        ? portfolio.sectorBreakdownEquities
        : portfolio.sectorBreakdownFull;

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
          // 1. Historical Net Worth vs Net Invested Chart
          CashewCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Historical Net Worth',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _LegendDot(color: pColors.gain, label: 'Value'),
                        const SizedBox(width: 10),
                        _LegendDot(color: pColors.upcoming, label: 'Invested'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 190,
                  child: Builder(
                    builder: (_) {
                      final series = netWorthAsync.valueOrNull;
                      if (series == null) {
                        if (netWorthAsync.isLoading) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        return const SizedBox.shrink();
                      }
                      if (series.points.length < 2 || settings.privacyMode) {
                        return Center(
                          child: Text(
                            settings.privacyMode
                                ? 'Hidden in privacy mode'
                                : 'Add dated activities & refresh prices to reconstruct history.',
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
                        duration: Duration.zero,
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
                      onTap: () =>
                          ref.read(netWorthRangeProvider.notifier).state = r,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: sel
                              ? cs.primary.withValues(alpha: 0.18)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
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

          // 2. Return & FX Decomposition Metrics Grid (no flicker on reload!)
          if (netWorthAsync.valueOrNull != null)
            Builder(builder: (_) {
              final series = netWorthAsync.valueOrNull!;
              return GridView.count(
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

          // 3. Financial Sector Breakdown (with ETF Look-Through Toggle)
          Row(
            children: [
              const Text(
                'Financial Sectors',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const Spacer(),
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
                onSelectionChanged: (s) =>
                    setState(() => _equitiesOnlySectors = s.first),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BreakdownChartCard(
            data: sectorMap,
            baseCurrency: settings.baseCurrency,
            privacyMode: settings.privacyMode,
            emptyText:
                'Add stocks or ETFs (VOO, QQQ, SCHD, etc.) and refresh to see look-through GICS sector weights.',
          ),
          const SizedBox(height: 18),

          // 4. Portfolio Allocation Switcher (Asset Class / Account / Currency / Category)
          const CashewSectionHeader(title: 'Portfolio Breakdown'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in const [
                  (0, 'Asset Class'),
                  (1, 'Account'),
                  (2, 'Currency'),
                  (3, 'Category / Tag'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: _allocationTab == item.$1,
                      onSelected: (_) =>
                          setState(() => _allocationTab = item.$1),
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

class _BreakdownChartCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final entries = data.entries
        .where((e) => e.value > Decimal.zero)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return CashewCard(
        child: Text(emptyText, style: TextStyle(color: pColors.textMuted)),
      );
    }

    var total = Decimal.zero;
    for (final e in entries) {
      total += e.value;
    }

    return CashewCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 46,
                sectionsSpace: 2.5,
                sections: [
                  for (var i = 0; i < entries.length; i++)
                    PieChartSectionData(
                      value: entries[i].value.toDouble(),
                      color: PistachioPalettes
                          .chartColors[i % PistachioPalettes.chartColors.length],
                      radius: 34,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < entries.length; i++) ...[
            Builder(builder: (_) {
              final e = entries[i];
              final pct = DecimalUtils.percent(e.value, total);
              final color = PistachioPalettes
                  .chartColors[i % PistachioPalettes.chartColors.length];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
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
                            baseCurrency,
                            privacyMode: privacyMode,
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
              );
            }),
          ],
        ],
      ),
    );
  }
}
