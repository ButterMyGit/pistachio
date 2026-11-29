import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/account_detail_screen.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/sheets/pending_actions_sheet.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onNavigateTab});

  final void Function(int tabIndex) onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    final settings = ref.watch(appSettingsProvider);
    final refreshState = ref.watch(marketRefreshProvider);
    final pendingActions =
        ref.watch(pendingActionsStreamProvider).valueOrNull ?? [];
    final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
    final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final netWorthAsync = ref.watch(netWorthSeriesProvider);
    final selectedRange = ref.watch(netWorthRangeProvider);
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final assetMap = {for (final a in assets) a.id: a};
    final accountMap = {for (final a in accounts) a.id: a};

    // Build clear, specific copy for pending dividends/splits banner
    final pendingDivs = pendingActions
        .where((p) =>
            PendingActionType.fromDb(p.actionType) == PendingActionType.dividend)
        .toList();
    final pendingSplits = pendingActions
        .where((p) =>
            PendingActionType.fromDb(p.actionType) == PendingActionType.split)
        .toList();
    final pendingTitle = pendingDivs.isNotEmpty && pendingSplits.isNotEmpty
        ? '${pendingDivs.length} Dividend${pendingDivs.length == 1 ? '' : 's'} & ${pendingSplits.length} Split${pendingSplits.length == 1 ? '' : 's'} to Confirm'
        : pendingDivs.isNotEmpty
            ? '${pendingDivs.length} Dividend${pendingDivs.length == 1 ? '' : 's'} to Confirm'
            : '${pendingSplits.length} Stock Split${pendingSplits.length == 1 ? '' : 's'} to Review';
    final pendingTickers = pendingActions
        .map((p) => assetMap[p.assetId]?.symbol)
        .whereType<String>()
        .toSet()
        .take(4)
        .join(', ');
    var pendingTotalEst = Decimal.zero;
    for (final d in pendingDivs) {
      pendingTotalEst += DecimalUtils.parse(d.estimatedGross);
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          final msg =
              await ref.read(marketRefreshProvider.notifier).refreshAll();
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(msg)));
          }
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              title: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset(
                      'assets/images/pistachio_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('Pistachio'),
                ],
              ),
              actions: [
                IconButton(
                  tooltip:
                      settings.privacyMode ? 'Show Balances' : 'Hide Balances',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref.read(appSettingsProvider.notifier).togglePrivacy();
                  },
                  icon: Icon(
                    settings.privacyMode
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh Prices & Dividends',
                  onPressed: refreshState.isRefreshing
                      ? null
                      : () async {
                          final msg = await ref
                              .read(marketRefreshProvider.notifier)
                              .refreshAll();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(msg)));
                          }
                        },
                  icon: refreshState.isRefreshing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.sync_rounded),
                ),
                const SizedBox(width: 4),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Net Worth Hero Card with Interactive Scrubbing & Morphing Graph
                  _NetWorthHeroCard(
                    portfolio: portfolio,
                    settings: settings,
                    netWorthAsync: netWorthAsync,
                    selectedRange: selectedRange,
                    onSelectRange: (r) {
                      HapticFeedback.selectionClick();
                      ref.read(netWorthRangeProvider.notifier).state = r;
                    },
                  ),
                  const SizedBox(height: 14),

                  // 2. Clear Pending Dividends / Splits Banner
                  if (pendingActions.isNotEmpty) ...[
                    CashewCard(
                      color: pColors.upcoming.withValues(alpha: 0.14),
                      borderColor: pColors.upcoming.withValues(alpha: 0.38),
                      onTap: () => showPendingActionsSheet(context),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                pColors.upcoming.withValues(alpha: 0.22),
                            child: Icon(Icons.payments_rounded,
                                color: pColors.upcoming, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pendingTitle,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (pendingTickers.isNotEmpty)
                                      pendingTickers,
                                    if (pendingTotalEst > Decimal.zero)
                                      'Est. ${DecimalUtils.formatCurrency(pendingTotalEst, settings.baseCurrency, privacyMode: settings.privacyMode)}',
                                    'Tap to review',
                                  ].join(' · '),
                                  style: TextStyle(
                                      color: pColors.textMuted, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: pColors.upcoming),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 3. Cashew-style Accounts Header with Hamburger Reorder/Delete + Add
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      children: [
                        const Text(
                          'Accounts',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (portfolio.accounts.isNotEmpty)
                          Text(
                            'Hold to set default',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: pColors.textMuted,
                            ),
                          ),
                        const Spacer(),
                        if (portfolio.accounts.isNotEmpty)
                          IconButton(
                            tooltip: 'Reorder or Delete Accounts',
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _showManageAccountsSheet(context, ref),
                            icon: const Icon(Icons.menu_rounded, size: 21),
                          ),
                        TextButton(
                          onPressed: () => showAccountEditorSheet(context),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                          ),
                          child: const Text(
                            '+ Add',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (portfolio.accounts.isEmpty)
                    EmptyStateCard(
                      iconName: 'investment.png',
                      title: 'No Investment Accounts Yet',
                      subtitle:
                          'Add your Schwab brokerage, Roth IRA, Kraken exchange, or Physical Gold vault to get started.',
                      buttonLabel: 'Add First Account',
                      onButtonTap: () => showAccountEditorSheet(context),
                    )
                  else
                    SizedBox(
                      height: 144,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: portfolio.accounts.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, idx) {
                          if (idx == portfolio.accounts.length) {
                            return SizedBox(
                              width: 118,
                              child: CashewCard(
                                onTap: () => showAccountEditorSheet(context),
                                borderColor: cs.primary.withValues(alpha: 0.35),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_circle_outline_rounded,
                                        color: cs.primary, size: 30),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Add Account',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          final acctSummary = portfolio.accounts[idx];
                          final isDefault =
                              settings.defaultAccountId == acctSummary.account.id ||
                                  (settings.defaultAccountId == null && idx == 0);
                          return _AccountHomeCard(
                            summary: acctSummary,
                            baseCurrency: settings.baseCurrency,
                            privacyMode: settings.privacyMode,
                            isDefault: isDefault,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AccountDetailScreen(
                                  accountId: acctSummary.account.id,
                                ),
                              ),
                            ),
                            onLongPress: () async {
                              HapticFeedback.mediumImpact();
                              await ref
                                  .read(appSettingsProvider.notifier)
                                  .setDefaultAccount(acctSummary.account.id);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 2),
                                    content: Text(
                                      '${acctSummary.account.name} set as active default account',
                                    ),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 4. Asset Classes Grid (padding: EdgeInsets.zero fixes the phantom gap!)
                  CashewSectionHeader(
                    title: 'Asset Classes',
                    actionLabel: 'Analytics',
                    onAction: () => onNavigateTab(2),
                  ),
                  const SizedBox(height: 4),
                  GridView.count(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.92,
                    children: AssetClass.values.map((cls) {
                      final val =
                          portfolio.assetClassBreakdown[cls] ?? Decimal.zero;
                      final pct = portfolio.totalNetWorthBase > Decimal.zero
                          ? DecimalUtils.percent(
                              val, portfolio.totalNetWorthBase)
                          : Decimal.zero;
                      final color = switch (cls) {
                        AssetClass.equity => PistachioPalettes.accentColors[0],
                        AssetClass.preciousMetal => const Color(0xFFD4AF37),
                        AssetClass.digitalAsset => const Color(0xFFFFA726),
                        AssetClass.cash => const Color(0xFF26A69A),
                      };
                      return CashewCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        onTap: () => onNavigateTab(2),
                        child: Row(
                          children: [
                            CashewIcons.badge(cls.defaultIcon,
                                color: color, size: 38),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cls.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: pColors.textMuted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DecimalUtils.formatCurrency(
                                      val,
                                      settings.baseCurrency,
                                      privacyMode: settings.privacyMode,
                                      compact: true,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${pct.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: color,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // 5. Recent Transactions
                  CashewSectionHeader(
                    title: 'Recent Transactions',
                    actionLabel: 'See All',
                    onAction: () => onNavigateTab(1),
                  ),
                  const SizedBox(height: 4),
                  if (activities.isEmpty)
                    CashewCard(
                      child: Text(
                        'No transactions logged yet. Tap the + button below to record your first buy, sell, transfer, or dividend.',
                        style: TextStyle(color: pColors.textMuted),
                      ),
                    )
                  else
                    CashewCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: activities.take(6).map((act) {
                          final type = ActivityType.fromDb(act.activityType);
                          final asset = act.assetId != null
                              ? assetMap[act.assetId]
                              : null;
                          final acct = accountMap[act.accountId];
                          final amt = DecimalUtils.parse(act.cashAmount);
                          final qty = DecimalUtils.parse(act.quantity);

                          return ListTile(
                            onTap: () => showQuickEntrySheet(
                              context,
                              existingActivity: act,
                            ),
                            leading: CashewIcons.badge(
                              asset != null
                                  ? AssetClass.fromDb(asset.assetClass)
                                      .defaultIcon
                                  : 'cash-bill-dollar.png',
                              color: acct != null
                                  ? Color(acct.colorValue)
                                  : cs.primary,
                              size: 40,
                            ),
                            title: Text(
                              asset != null
                                  ? '${type.label} ${asset.symbol}'
                                  : type.label,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${acct?.name ?? ''} · ${DateFormat('MMM d').format(act.timestamp)}'
                              '${qty > Decimal.zero ? ' · ${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              DecimalUtils.formatCurrency(
                                amt,
                                act.currency,
                                privacyMode: settings.privacyMode,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: switch (type) {
                                  ActivityType.dividend ||
                                  ActivityType.interest ||
                                  ActivityType.credit ||
                                  ActivityType.deposit =>
                                    pColors.gain,
                                  ActivityType.fee ||
                                  ActivityType.tax ||
                                  ActivityType.withdrawal =>
                                    pColors.loss,
                                  _ => cs.onSurface,
                                },
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showManageAccountsSheet(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ManageAccountsSheet(),
    );
  }
}

class _NetWorthHeroCard extends StatefulWidget {
  const _NetWorthHeroCard({
    required this.portfolio,
    required this.settings,
    required this.netWorthAsync,
    required this.selectedRange,
    required this.onSelectRange,
  });

  final PortfolioSnapshot portfolio;
  final AppSettings settings;
  final AsyncValue<NetWorthSeriesResult> netWorthAsync;
  final NetWorthRange selectedRange;
  final void Function(NetWorthRange) onSelectRange;

  @override
  State<_NetWorthHeroCard> createState() => _NetWorthHeroCardState();
}

class _NetWorthHeroCardState extends State<_NetWorthHeroCard> {
  int? _scrubIndex;

  @override
  void didUpdateWidget(covariant _NetWorthHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRange != widget.selectedRange) {
      _scrubIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final series = widget.netWorthAsync.valueOrNull;

    NetWorthPoint? scrubbedPoint;
    if (_scrubIndex != null &&
        series != null &&
        _scrubIndex! >= 0 &&
        _scrubIndex! < series.points.length) {
      scrubbedPoint = series.points[_scrubIndex!];
    }

    final displayValue =
        scrubbedPoint?.netWorthBase ?? widget.portfolio.totalNetWorthBase;
    final displayTitle = scrubbedPoint != null
        ? DateFormat('EEE, MMM d, yyyy').format(scrubbedPoint.date)
        : 'Total Net Worth';

    Decimal displayGain;
    Decimal displayPct;
    if (scrubbedPoint != null && series != null && series.points.isNotEmpty) {
      final firstVal = series.points.first.netWorthBase;
      displayGain = scrubbedPoint.netWorthBase - firstVal;
      displayPct = firstVal > Decimal.zero
          ? DecimalUtils.percent(displayGain, firstVal)
          : Decimal.zero;
    } else {
      displayGain = widget.portfolio.totalUnrealizedGainBase;
      displayPct = widget.portfolio.totalReturnPercent;
    }

    return CashewCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: Align(
                    key: ValueKey(displayTitle),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      displayTitle,
                      style: TextStyle(
                        color: scrubbedPoint != null
                            ? cs.primary
                            : pColors.textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ),
              if (scrubbedPoint == null)
                Text(
                  'Hold graph to scrub',
                  style: TextStyle(fontSize: 11, color: pColors.textMuted),
                ),
              const SizedBox(width: 8),
              CashewPill(
                label: widget.settings.baseCurrency,
                color: cs.primary,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            DecimalUtils.formatCurrency(
              displayValue,
              widget.settings.baseCurrency,
              privacyMode: widget.settings.privacyMode,
            ),
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              GainLossBadge(
                amountBase: displayGain,
                currency: widget.settings.baseCurrency,
                percent: displayPct,
                privacyMode: widget.settings.privacyMode,
              ),
              if (scrubbedPoint == null &&
                  widget.portfolio.totalFxImpactBase != Decimal.zero)
                CashewPill(
                  label:
                      'FX ${DecimalUtils.formatCurrency(widget.portfolio.totalFxImpactBase, widget.settings.baseCurrency, showSign: true, privacyMode: widget.settings.privacyMode)}',
                  color: widget.portfolio.totalFxImpactBase >= Decimal.zero
                      ? pColors.upcoming
                      : pColors.warning,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 126,
            child: Builder(
              builder: (_) {
                if (series == null) {
                  if (widget.netWorthAsync.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return const SizedBox.shrink();
                }
                if (series.points.length < 2 || widget.settings.privacyMode) {
                  return Center(
                    child: Text(
                      widget.settings.privacyMode
                          ? 'Chart hidden in privacy mode'
                          : 'Add transactions & refresh prices to build your history chart',
                      style: TextStyle(color: pColors.textMuted, fontSize: 12),
                    ),
                  );
                }
                final spots = <FlSpot>[];
                for (var i = 0; i < series.points.length; i++) {
                  spots.add(FlSpot(
                    i.toDouble(),
                    series.points[i].netWorthBase.toDouble(),
                  ));
                }
                final lineColor = series.periodChangeBase >= Decimal.zero
                    ? pColors.gain
                    : pColors.loss;
                return LineChart(
                  duration: const Duration(milliseconds: 340),
                  curve: Curves.easeOutCubic,
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      enabled: true,
                      handleBuiltInTouches: true,
                      touchCallback: (event, response) {
                        if (!event.isInterestedForInteractions ||
                            response == null ||
                            response.lineBarSpots == null ||
                            response.lineBarSpots!.isEmpty) {
                          if (_scrubIndex != null) {
                            setState(() => _scrubIndex = null);
                          }
                          return;
                        }
                        final idx = response.lineBarSpots!.first.x.round();
                        if (idx != _scrubIndex) {
                          HapticFeedback.selectionClick();
                          setState(() => _scrubIndex = idx);
                        }
                      },
                      getTouchedSpotIndicator: (_, spotIndexes) {
                        return spotIndexes.map((_) {
                          return TouchedSpotIndicatorData(
                            FlLine(
                              color: lineColor.withValues(alpha: 0.55),
                              strokeWidth: 1.5,
                              dashArray: const [4, 4],
                            ),
                            FlDotData(
                              show: true,
                              getDotPainter: (_, __, ___, ____) =>
                                  FlDotCirclePainter(
                                radius: 5.5,
                                color: lineColor,
                                strokeWidth: 2.5,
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
                        spots: spots,
                        isCurved: true,
                        curveSmoothness: 0.22,
                        color: lineColor,
                        barWidth: 2.6,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              lineColor.withValues(alpha: 0.28),
                              lineColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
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
              final sel = r == widget.selectedRange;
              return GestureDetector(
                onTap: () => widget.onSelectRange(r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
    );
  }
}

class _AccountHomeCard extends StatelessWidget {
  const _AccountHomeCard({
    required this.summary,
    required this.baseCurrency,
    required this.privacyMode,
    required this.isDefault,
    required this.onTap,
    required this.onLongPress,
  });

  final AccountSummary summary;
  final String baseCurrency;
  final bool privacyMode;
  final bool isDefault;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final color = Color(summary.account.colorValue);
    final pColors = PistachioColors.of(context);
    final acctType = AccountType.fromDb(summary.account.accountType);

    return AnimatedScale(
      scale: isDefault ? 1.0 : 0.97,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: SizedBox(
        width: 182,
        child: Material(
          color: isDefault
              ? color.withValues(alpha: 0.16)
              : pColors.cardSurface,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDefault ? color : color.withValues(alpha: 0.22),
                  width: isDefault ? 2.2 : 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CashewIcons.badge(summary.account.iconName,
                          color: color, size: 36, borderRadius: 12),
                      const Spacer(),
                      if (isDefault)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_rounded,
                                  size: 11, color: Colors.white),
                              SizedBox(width: 2),
                              Text(
                                'Active',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            summary.account.defaultCurrency,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    summary.account.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    acctType.label,
                    style: TextStyle(color: pColors.textMuted, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DecimalUtils.formatCurrency(
                      summary.totalValueBase,
                      baseCurrency,
                      privacyMode: privacyMode,
                    ),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cashew-style Account Reorder, Set Default & Quick Delete Manager Sheet.
class _ManageAccountsSheet extends ConsumerStatefulWidget {
  const _ManageAccountsSheet();

  @override
  ConsumerState<_ManageAccountsSheet> createState() =>
      _ManageAccountsSheetState();
}

class _ManageAccountsSheetState extends ConsumerState<_ManageAccountsSheet> {
  List<Account>? _localOrder;

  Future<void> _persistOrder(List<Account> ordered) async {
    final db = ref.read(databaseProvider);
    await db.transaction(() async {
      for (var i = 0; i < ordered.length; i++) {
        await (db.update(db.accounts)..where((t) => t.id.equals(ordered[i].id)))
            .write(AccountsCompanion(sortOrder: Value(i)));
      }
    });
  }

  Future<void> _confirmDelete(Account acct) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${acct.name}"?'),
        content: const Text(
          'This will permanently remove this account and all transactions inside it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: PistachioColors.of(ctx).loss,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final db = ref.read(databaseProvider);
      await (db.delete(db.accounts)..where((t) => t.id.equals(acct.id))).go();
      if (ref.read(appSettingsProvider).defaultAccountId == acct.id) {
        await ref.read(appSettingsProvider.notifier).setDefaultAccount(null);
      }
      ref.invalidate(netWorthSeriesProvider);
      setState(() => _localOrder = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final streamAccounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final items = _localOrder ?? List<Account>.from(streamAccounts);
    final defaultId = ref.watch(appSettingsProvider).defaultAccountId;
    final pColors = PistachioColors.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Organize Accounts',
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Drag handles to reorder · Star to set active default',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ReorderableListView.builder(
                scrollController: scrollCtrl,
                itemCount: items.length,
                onReorder: (oldIdx, newIdx) {
                  HapticFeedback.selectionClick();
                  if (newIdx > oldIdx) newIdx -= 1;
                  final updated = List<Account>.from(items);
                  final moved = updated.removeAt(oldIdx);
                  updated.insert(newIdx, moved);
                  setState(() => _localOrder = updated);
                  _persistOrder(updated);
                },
                itemBuilder: (_, idx) {
                  final acct = items[idx];
                  final isDef = defaultId == acct.id;
                  return Padding(
                    key: ValueKey(acct.id),
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CashewCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: idx,
                            child: Icon(Icons.drag_handle_rounded,
                                color: pColors.textMuted),
                          ),
                          const SizedBox(width: 10),
                          CashewIcons.badge(acct.iconName,
                              color: Color(acct.colorValue), size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  acct.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  AccountType.fromDb(acct.accountType).label,
                                  style: TextStyle(
                                      fontSize: 11.5, color: pColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Set Default Account',
                            icon: Icon(
                              isDef
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: isDef ? pColors.gold : pColors.textMuted,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(appSettingsProvider.notifier)
                                  .setDefaultAccount(acct.id);
                            },
                          ),
                          IconButton(
                            tooltip: 'Edit Account',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () {
                              Navigator.pop(context);
                              showAccountEditorSheet(context, existing: acct);
                            },
                          ),
                          IconButton(
                            tooltip: 'Delete Account',
                            icon: Icon(Icons.delete_outline_rounded,
                                size: 20, color: pColors.loss),
                            onPressed: () => _confirmDelete(acct),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
