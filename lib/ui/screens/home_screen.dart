import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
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

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          final msg = await ref.read(marketRefreshProvider.notifier).refreshAll();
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
                  CashewIcons.badge(
                    'plant.png',
                    color: cs.primary,
                    size: 34,
                    borderRadius: 11,
                  ),
                  const SizedBox(width: 10),
                  const Text('Pistachio'),
                ],
              ),
              actions: [
                IconButton(
                  tooltip:
                      settings.privacyMode ? 'Show Balances' : 'Hide Balances',
                  onPressed: () =>
                      ref.read(appSettingsProvider.notifier).togglePrivacy(),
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
                  // 1. Net Worth Hero Card + Sparkline
                  _NetWorthHeroCard(
                    portfolio: portfolio,
                    settings: settings,
                    netWorthAsync: netWorthAsync,
                    selectedRange: selectedRange,
                    onSelectRange: (r) =>
                        ref.read(netWorthRangeProvider.notifier).state = r,
                  ),
                  const SizedBox(height: 14),

                  // 2. Cashew-style Pending Dividends / Splits Banner
                  if (pendingActions.isNotEmpty) ...[
                    CashewCard(
                      color: pColors.upcoming.withValues(alpha: 0.16),
                      borderColor: pColors.upcoming.withValues(alpha: 0.4),
                      onTap: () => showPendingActionsSheet(context),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                pColors.upcoming.withValues(alpha: 0.22),
                            child: Icon(Icons.auto_awesome_rounded,
                                color: pColors.upcoming),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${pendingActions.length} Pending Corporate Action${pendingActions.length == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 15),
                                ),
                                Text(
                                  'Review auto-detected dividends & splits',
                                  style: TextStyle(
                                      color: pColors.textMuted, fontSize: 12.5),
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

                  // 3. Cashew-style Horizontal Scrollable Account Cards
                  CashewSectionHeader(
                    title: 'Accounts',
                    actionLabel: '+ Add',
                    onAction: () => showAccountEditorSheet(context),
                  ),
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
                      height: 136,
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
                          return _AccountHomeCard(
                            summary: acctSummary,
                            baseCurrency: settings.baseCurrency,
                            privacyMode: settings.privacyMode,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AccountDetailScreen(
                                  accountId: acctSummary.account.id,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 4. Asset Classes Grid (Equities, Precious Metals, Digital Assets, Cash)
                  CashewSectionHeader(
                    title: 'Asset Classes',
                    actionLabel: 'Analytics',
                    onAction: () => onNavigateTab(2),
                  ),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.05,
                    children: AssetClass.values.map((cls) {
                      final val =
                          portfolio.assetClassBreakdown[cls] ?? Decimal.zero;
                      final pct = portfolio.totalNetWorthBase > Decimal.zero
                          ? DecimalUtils.percent(val, portfolio.totalNetWorthBase)
                          : Decimal.zero;
                      final color = switch (cls) {
                        AssetClass.equity => PistachioPalettes.accentColors[0],
                        AssetClass.preciousMetal => const Color(0xFFD4AF37),
                        AssetClass.digitalAsset => const Color(0xFFFFA726),
                        AssetClass.cash => const Color(0xFF26A69A),
                      };
                      return CashewCard(
                        padding: const EdgeInsets.all(12),
                        onTap: () => onNavigateTab(2),
                        child: Row(
                          children: [
                            CashewIcons.badge(cls.defaultIcon,
                                color: color, size: 40),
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

                  // 5. Recent Activities
                  CashewSectionHeader(
                    title: 'Recent Activity',
                    actionLabel: 'See All',
                    onAction: () => onNavigateTab(1),
                  ),
                  if (activities.isEmpty)
                    CashewCard(
                      child: Text(
                        'No activities logged yet. Tap the + button below to add your first deposit, buy, precious metal purchase, or CSV import.',
                        style: TextStyle(color: pColors.textMuted),
                      ),
                    )
                  else
                    CashewCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: activities.take(6).map((act) {
                          final type = ActivityType.fromDb(act.activityType);
                          final asset =
                              act.assetId != null ? assetMap[act.assetId] : null;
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
                                  ? AssetClass.fromDb(asset.assetClass).defaultIcon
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
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${acct?.name ?? ''} · ${DateFormat('MMM d').format(act.timestamp)}'
                              '${qty > Decimal.zero ? ' · ${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)} sh' : ''}',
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
}

class _NetWorthHeroCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    return CashewCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total Net Worth',
                style: TextStyle(
                  color: pColors.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const Spacer(),
              CashewPill(
                label: settings.baseCurrency,
                color: cs.primary,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            DecimalUtils.formatCurrency(
              portfolio.totalNetWorthBase,
              settings.baseCurrency,
              privacyMode: settings.privacyMode,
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
                amountBase: portfolio.totalUnrealizedGainBase,
                currency: settings.baseCurrency,
                percent: portfolio.totalReturnPercent,
                privacyMode: settings.privacyMode,
              ),
              if (portfolio.totalFxImpactBase != Decimal.zero)
                CashewPill(
                  label:
                      'FX ${DecimalUtils.formatCurrency(portfolio.totalFxImpactBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}',
                  color: portfolio.totalFxImpactBase >= Decimal.zero
                      ? pColors.upcoming
                      : pColors.warning,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 112,
            child: Builder(
              builder: (_) {
                // Keep the last rendered series visible during refreshes so the chart NEVER flickers!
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
                          ? 'Chart hidden in privacy mode'
                          : 'Add activities & refresh prices to build your history chart',
                      style: TextStyle(color: pColors.textMuted, fontSize: 12),
                    ),
                  );
                }
                final spots = <FlSpot>[];
                for (var i = 0; i < series.points.length; i++) {
                  spots.add(
                    FlSpot(
                        i.toDouble(), series.points[i].netWorthBase.toDouble()),
                  );
                }
                final lineColor = series.periodChangeBase >= Decimal.zero
                    ? pColors.gain
                    : pColors.loss;
                return LineChart(
                  duration: Duration.zero,
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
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
              final sel = r == selectedRange;
              return GestureDetector(
                onTap: () => onSelectRange(r),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
    );
  }
}

class _AccountHomeCard extends StatelessWidget {
  const _AccountHomeCard({
    required this.summary,
    required this.baseCurrency,
    required this.privacyMode,
    required this.onTap,
  });

  final AccountSummary summary;
  final String baseCurrency;
  final bool privacyMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(summary.account.colorValue);
    final pColors = PistachioColors.of(context);
    final acctType = AccountType.fromDb(summary.account.accountType);

    return SizedBox(
      width: 176,
      child: CashewCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        borderColor: color.withValues(alpha: 0.32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CashewIcons.badge(summary.account.iconName,
                    color: color, size: 36, borderRadius: 12),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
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
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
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
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
