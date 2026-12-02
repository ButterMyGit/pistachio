import 'dart:convert';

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
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/sheets/collectible_trade_sheet.dart';
import 'package:pistachio/ui/sheets/pokemon_card_sheet.dart';
import 'package:pistachio/ui/sheets/price_history_editor_sheet.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:pistachio/ui/widgets/chart_helpers.dart';
import 'package:pistachio/ui/widgets/tag_picker_widget.dart';
import 'package:uuid/uuid.dart';

class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({super.key, required this.accountId});

  final String accountId;

  @override
  ConsumerState<AccountDetailScreen> createState() =>
      _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  NetWorthRange _range = NetWorthRange.oneYear;
  int? _scrubIndex;

  Future<void> _confirmClearAccountTransactions(Account acct) async {
    final pColors = PistachioColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Clear ${acct.name}?'),
        content: Text(
          'This removes all transactions and holdings inside "${acct.name}". '
          'Other accounts will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: pColors.loss),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final db = ref.read(databaseProvider);
    await (db.delete(db.activities)
          ..where((t) => t.accountId.equals(widget.accountId)))
        .go();
    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    ref.invalidate(assetComparisonProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cleared all transactions in ${acct.name}.')),
      );
    }
  }

  Future<void> _showCorrectCashBalanceDialog(
    AccountSummary summary,
    AppSettings settings,
  ) async {
    final acct = summary.account;
    final cur = acct.defaultCurrency;
    final currentCash = summary.cashBalances[cur] ?? Decimal.zero;
    final ctrl = TextEditingController(text: DecimalUtils.toDbString(currentCash));

    final target = await showDialog<Decimal>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final parsed = DecimalUtils.tryParse(ctrl.text);
          final diff = parsed != null ? parsed - currentCash : null;
          return AlertDialog(
            title: Text('Correct $cur Cash Balance'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current recorded $cur cash in ${acct.name}: ${DecimalUtils.formatCurrency(currentCash, cur)}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: false),
                  decoration: InputDecoration(
                    labelText: 'Actual $cur Cash Balance',
                    prefixText: Currencies.metaOf(cur).symbol,
                  ),
                  onChanged: (_) => setDlgState(() {}),
                ),
                if (diff != null && diff != Decimal.zero) ...[
                  const SizedBox(height: 10),
                  Text(
                    diff > Decimal.zero
                        ? 'Will record a +${DecimalUtils.formatCurrency(diff, cur)} reconciliation deposit.'
                        : 'Will record a -${DecimalUtils.formatCurrency(diff.abs(), cur)} reconciliation withdrawal.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: diff > Decimal.zero
                          ? PistachioColors.of(ctx).gain
                          : PistachioColors.of(ctx).loss,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: (parsed == null || parsed < Decimal.zero)
                    ? null
                    : () => Navigator.pop(ctx, parsed),
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );

    if (target == null) return;
    final diff = DecimalUtils.quantizeCash(target - currentCash, cur);
    if (diff == Decimal.zero) return;

    final db = ref.read(databaseProvider);
    final liveFx = ref.read(liveFxMapProvider);
    final fx = AccountingEngine.resolveFxRate(cur, settings.baseCurrency, liveFx);
    await db.into(db.activities).insert(
          ActivitiesCompanion.insert(
            id: const Uuid().v4(),
            accountId: acct.id,
            activityType: (diff > Decimal.zero
                    ? ActivityType.deposit
                    : ActivityType.withdrawal)
                .dbValue,
            timestamp: DateTime.now(),
            cashAmount: Value(DecimalUtils.toDbString(diff.abs())),
            currency: Value(cur),
            fxRateToBase: Value(DecimalUtils.toDbString(fx)),
            source: const Value('manual'),
            notes: Value(
              'Balance correction (${DecimalUtils.formatCurrency(currentCash, cur)} → ${DecimalUtils.formatCurrency(target, cur)})',
            ),
          ),
        );
    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${acct.name} $cur cash updated to ${DecimalUtils.formatCurrency(target, cur)}.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final summary = portfolio.accountById(widget.accountId);
    final settings = ref.watch(appSettingsProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final holdingCats =
        ref.watch(holdingCategoriesStreamProvider).valueOrNull ?? [];
    final allActs = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
    final allAssets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final allAccounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final seriesAsync = ref.watch(
      accountNetWorthSeriesProvider((accountId: widget.accountId, range: _range)),
    );
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: const Center(child: Text('Account not found.')),
      );
    }

    final acct = summary.account;
    final color = Color(acct.colorValue);
    final catMap = {for (final c in categories) c.id: c};
    final assetMap = {for (final a in allAssets) a.id: a};
    final accountMap = {for (final a in allAccounts) a.id: a};
    final actById = {for (final a in allActs) a.id: a};
    final accountActs = allActs
        .where((a) =>
            a.accountId == widget.accountId ||
            a.counterpartyAccountId == widget.accountId)
        .toList();

    final series = seriesAsync.valueOrNull;
    NetWorthPoint? scrubbedPoint;
    if (_scrubIndex != null &&
        series != null &&
        _scrubIndex! >= 0 &&
        _scrubIndex! < series.points.length) {
      scrubbedPoint = series.points[_scrubIndex!];
    }

    final displayValue = scrubbedPoint?.netWorthBase ?? summary.totalValueBase;
    final displayTitle = scrubbedPoint != null
        ? DateFormat('EEE, MMM d, yyyy').format(scrubbedPoint.date)
        : AccountType.fromDb(acct.accountType).label;

    Decimal displayChange;
    Decimal? displayChangePct;
    if (scrubbedPoint != null && series != null && series.points.isNotEmpty) {
      final startPt = series.points.first;
      displayChange = scrubbedPoint.netWorthBase - startPt.netWorthBase;
      displayChangePct = startPt.netWorthBase > Decimal.zero
          ? DecimalUtils.percent(displayChange, startPt.netWorthBase)
          : null;
    } else if (series != null && series.points.length >= 2) {
      displayChange = series.netWorthChangeBase;
      displayChangePct = series.points.first.netWorthBase > Decimal.zero
          ? series.netWorthChangePercent
          : null;
    } else {
      displayChange = summary.unrealizedGainBase;
      displayChangePct = summary.unrealizedGainPercent;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(acct.name),
        actions: [
          IconButton(
            tooltip: 'Edit Account',
            onPressed: () => showAccountEditorSheet(context, existing: acct),
            icon: const Icon(Icons.edit_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account Actions',
            onSelected: (val) {
              if (val == 'correct_balance') {
                _showCorrectCashBalanceDialog(summary, settings);
              } else if (val == 'transfer') {
                showQuickEntrySheet(
                  context,
                  initialAccountId: widget.accountId,
                  initialType: ActivityType.transferInternal,
                );
              } else if (val == 'pokemon') {
                showAddPokemonCardSheet(context,
                    initialAccountId: widget.accountId);
              } else if (val == 'trade_flip') {
                showCollectibleTradeSheet(context,
                    accountId: widget.accountId);
              } else if (val == 'clear_all') {
                _confirmClearAccountTransactions(acct);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'correct_balance',
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Correct Cash Balance'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'transfer',
                child: Row(
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Transfer Balance'),
                  ],
                ),
              ),
              if (settings.enablePokemonTracking ||
                  acct.accountType == AccountType.collectiblesBinder.dbValue)
                const PopupMenuItem(
                  value: 'pokemon',
                  child: Row(
                    children: [
                      Icon(Icons.style_rounded, size: 20),
                      SizedBox(width: 12),
                      Text('Add Pokémon Card'),
                    ],
                  ),
                ),
              if (settings.enablePokemonTracking ||
                  acct.accountType == AccountType.collectiblesBinder.dbValue)
                const PopupMenuItem(
                  value: 'trade_flip',
                  child: Row(
                    children: [
                      Icon(Icons.swap_horizontal_circle_outlined, size: 20),
                      SizedBox(width: 12),
                      Text('Record Trade / Flip'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'clear_all',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined,
                        size: 20, color: Color(0xFFEF5350)),
                    SizedBox(width: 12),
                    Text(
                      'Clear All Transactions',
                      style: TextStyle(color: Color(0xFFEF5350)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            showQuickEntrySheet(context, initialAccountId: widget.accountId),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Transaction'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // 1. Account Value + Interactive History Chart (in base currency USD)
          CashewCard(
            borderColor: color.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CashewIcons.badge(acct.iconName, color: color, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayTitle,
                            style: TextStyle(
                              color: scrubbedPoint != null
                                  ? cs.primary
                                  : pColors.textMuted,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            DecimalUtils.formatCurrency(
                              displayValue,
                              settings.baseCurrency,
                              privacyMode: settings.privacyMode,
                            ),
                            style: const TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    CashewPill(
                      label: settings.baseCurrency,
                      color: color,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    GainLossBadge(
                      amountBase: displayChange,
                      currency: settings.baseCurrency,
                      percent: displayChangePct,
                      privacyMode: settings.privacyMode,
                    ),
                    if (scrubbedPoint != null && series != null)
                      CashewPill(
                        label:
                            'Since ${DateFormat('MMM d').format(series.points.first.date)}',
                        color: cs.primary,
                        compact: true,
                      ),
                    if (summary.dividendsBase > Decimal.zero)
                      CashewPill(
                        label:
                            'Divs ${DecimalUtils.formatCurrency(summary.dividendsBase, settings.baseCurrency, privacyMode: settings.privacyMode)}',
                        color: pColors.gain,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 150,
                  child: Builder(
                    builder: (_) {
                      if (series == null) {
                        if (seriesAsync.isLoading) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        return const SizedBox.shrink();
                      }
                      if (series.points.length < 2) {
                        return Center(
                          child: Text(
                            'Refresh prices to view historical balance over time.',
                            style: TextStyle(
                                color: pColors.textMuted, fontSize: 12),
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
                      final bounds = computeNiceAxis(
                        spots.map((s) => s.y),
                        targetIntervals: 3,
                        clampMinZero: true,
                      );
                      final lineColor = series.periodChangeBase >= Decimal.zero
                          ? pColors.gain
                          : pColors.loss;
                      return LineChart(
                        duration: const Duration(milliseconds: 340),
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
                                showTitles: !settings.privacyMode,
                                reservedSize: settings.privacyMode ? 0 : 38,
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
                                if (_scrubIndex != null) {
                                  setState(() => _scrubIndex = null);
                                }
                                return;
                              }
                              final idx =
                                  response.lineBarSpots!.first.x.round();
                              if (idx != _scrubIndex) {
                                HapticFeedback.selectionClick();
                                setState(() => _scrubIndex = idx);
                              }
                            },
                            getTouchedSpotIndicator: (_, spotIndexes) =>
                                spotIndexes.map((_) {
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
                            }).toList(),
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (spots) =>
                                  spots.map((_) => null).toList(),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              curveSmoothness: 0.2,
                              color: lineColor,
                              barWidth: 2.5,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    lineColor.withValues(alpha: 0.24),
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
                    final sel = r == _range;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _range = r;
                          _scrubIndex = null;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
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
          const SizedBox(height: 16),

          // 2. Cash Balances with quick Adjust action
          CashewSectionHeader(
            title: 'Cash Balances',
            actionLabel: 'Correct',
            onAction: () => _showCorrectCashBalanceDialog(summary, settings),
          ),
          if (summary.cashBalances.isEmpty)
            CashewCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Zero cash balance (${acct.defaultCurrency} 0.00).',
                style: TextStyle(color: pColors.textMuted, fontSize: 13),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: summary.cashBalances.entries.map((e) {
                return CashewCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CashewIcons.badge(
                        'cash-bill-dollar.png',
                        color: const Color(0xFF26A69A),
                        size: 32,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.key,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: pColors.textMuted,
                                  fontWeight: FontWeight.w700)),
                          Text(
                            DecimalUtils.formatCurrency(
                              e.value,
                              e.key,
                              privacyMode: settings.privacyMode,
                            ),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 18),

          // 3. Collectibles quick action bar (Add Card / Trade / Flip / Grade)
          if (acct.accountType == AccountType.collectiblesBinder.dbValue ||
              summary.holdings.any(
                (h) =>
                    AssetClass.fromDb(h.asset.assetClass) ==
                    AssetClass.collectible,
              )) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => showAddPokemonCardSheet(
                      context,
                      initialAccountId: widget.accountId,
                    ),
                    icon: const Icon(Icons.style_rounded, size: 18),
                    label: const Text('Add Card'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => showCollectibleTradeSheet(
                      context,
                      accountId: widget.accountId,
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text('Trade / Flip'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // 4. Holdings inside this account
          CashewSectionHeader(
            title: 'Holdings (${summary.holdings.length})',
            actionLabel: settings.enablePokemonTracking &&
                    acct.accountType !=
                        AccountType.collectiblesBinder.dbValue &&
                    !summary.holdings.any(
                      (h) =>
                          AssetClass.fromDb(h.asset.assetClass) ==
                          AssetClass.collectible,
                    )
                ? '+ Card'
                : null,
            onAction: settings.enablePokemonTracking &&
                    acct.accountType !=
                        AccountType.collectiblesBinder.dbValue &&
                    !summary.holdings.any(
                      (h) =>
                          AssetClass.fromDb(h.asset.assetClass) ==
                          AssetClass.collectible,
                    )
                ? () => showAddPokemonCardSheet(context,
                    initialAccountId: widget.accountId)
                : null,
          ),
          if (summary.holdings.isEmpty)
            CashewCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No open positions in ${acct.name} yet.',
                style: TextStyle(color: pColors.textMuted),
              ),
            )
          else
            ...summary.holdings.map((h) {
              final cls = AssetClass.fromDb(h.asset.assetClass);
              final isMetal = cls == AssetClass.preciousMetal;
              final pkmMeta = PokemonCardMeta.tryParse(h.asset.sectorWeightsJson);
              final pkmImg = pkmMeta?.resolvedImageUrl;
              final assignedCatIds = holdingCats
                  .where((hc) =>
                      hc.accountId == widget.accountId &&
                      hc.assetId == h.asset.id)
                  .map((hc) => hc.categoryId)
                  .toSet();

              final holdingLabel = pkmMeta?.shortTitle ??
                  (h.asset.symbol.startsWith('PKM:')
                      ? h.asset.name.split(' · ').first
                      : h.asset.symbol);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Dismissible(
                    key: ValueKey('holding_${widget.accountId}_${h.asset.id}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      color: pColors.loss,
                      child: const Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Delete',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      HapticFeedback.mediumImpact();
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Delete $holdingLabel?'),
                          content: const Text(
                            'This deletes all transactions for this holding in this account.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: pColors.loss),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return false;
                      final db = ref.read(databaseProvider);
                      await (db.delete(db.activities)
                            ..where((t) =>
                                t.accountId.equals(widget.accountId) &
                                t.assetId.equals(h.asset.id)))
                          .go();
                      ref.invalidate(netWorthSeriesProvider);
                      ref.invalidate(accountNetWorthSeriesProvider);
                      ref.invalidate(assetComparisonProvider);
                      return true;
                    },
                    child: CashewCard(
                  onTap: () => _showHoldingInspector(
                    context,
                    ref,
                    h,
                    assignedCatIds,
                    settings,
                    actById,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (pkmImg != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                pkmImg,
                                width: 38,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => CashewIcons.badge(
                                    cls.defaultIcon,
                                    color: color,
                                    size: 42),
                              ),
                            )
                          else
                            CashewIcons.badge(cls.defaultIcon,
                                color: color, size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        pkmMeta != null
                                            ? pkmMeta.shortTitle
                                            : h.asset.symbol,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (pkmMeta != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '×${DecimalUtils.formatQuantity(h.quantity, maxDecimals: 2, privacyMode: settings.privacyMode)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  pkmMeta != null
                                      ? '${pkmMeta.setName.isNotEmpty ? '${pkmMeta.setName} · ' : ''}${pkmMeta.variantLabel}'
                                      : '${DecimalUtils.formatQuantity(h.quantity, privacyMode: settings.privacyMode)} ${isMetal ? 'fine oz t' : 'units'} · Avg ${DecimalUtils.formatCurrency(h.averageCostNative, h.asset.currency, privacyMode: settings.privacyMode)}',
                                  style: TextStyle(
                                      fontSize: 12, color: pColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                DecimalUtils.formatCurrency(
                                  h.marketValueBase,
                                  settings.baseCurrency,
                                  privacyMode: settings.privacyMode,
                                ),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 16),
                              ),
                              GainLossBadge(
                                amountBase: h.unrealizedGainBase,
                                currency: settings.baseCurrency,
                                percent: h.unrealizedGainPercent,
                                privacyMode: settings.privacyMode,
                                compact: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (isMetal && h.metalMeltValueNative != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Live Spot Melt: ${DecimalUtils.formatCurrency(h.metalMeltValueNative!, h.asset.currency, privacyMode: settings.privacyMode)}'
                          '${h.totalMetalGrossWeightOz != null ? ' · Gross ${DecimalUtils.formatQuantity(h.totalMetalGrossWeightOz!, maxDecimals: 4)} oz t' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: pColors.gold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      if (assignedCatIds.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: assignedCatIds
                              .map((cid) => catMap[cid])
                              .whereType<Category>()
                              .map((c) => CategoryChipBadge(
                                    name: c.name,
                                    iconName: c.iconName,
                                    color: Color(c.colorValue),
                                  ))
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
                ),
              );
            }),

          // 4. Recent Account Transactions (tappable to edit, swipe right to delete!)
          if (accountActs.isNotEmpty) ...[
            const SizedBox(height: 10),
            CashewSectionHeader(
              title: 'Recent Transactions (${accountActs.length})',
              actionLabel: 'See All',
              onAction: () {
                ref.read(transactionsAccountFilterProvider.notifier).state =
                    widget.accountId;
                ref.read(transactionsShowAllMonthsProvider.notifier).state =
                    true;
                ref.read(navTabIndexProvider.notifier).state = 1;
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
            CashewCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: accountActs.take(15).map((act) {
                  final type = ActivityType.fromDb(act.activityType);
                  final asset =
                      act.assetId != null ? assetMap[act.assetId] : null;
                  final pkm = asset != null
                      ? PokemonCardMeta.tryParse(asset.sectorWeightsJson)
                      : null;
                  final assetLabel = pkm?.shortTitle ??
                      (asset != null && asset.symbol.startsWith('PKM:')
                          ? asset.name.split(' · ').first
                          : asset?.symbol);
                  final cash = DecimalUtils.parse(act.cashAmount);
                  final qty = DecimalUtils.parse(act.quantity);
                  final counterAcct = act.counterpartyAccountId != null
                      ? accountMap[act.counterpartyAccountId]
                      : null;
                  final title = type == ActivityType.transferInternal &&
                          counterAcct != null
                      ? (act.accountId == widget.accountId
                          ? 'Transfer → ${counterAcct.name}'
                          : 'Transfer ← ${accountMap[act.accountId]?.name ?? 'Account'}')
                      : (assetLabel != null
                          ? '${type.label} · $assetLabel${act.isDrip ? ' (DRIP)' : ''}'
                          : type.label);
                  return Dismissible(
                    key: ValueKey('acct_act_${act.id}'),
                    direction: DismissDirection.startToEnd,
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      color: pColors.loss,
                      child: const Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Delete',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      HapticFeedback.mediumImpact();
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Transaction?'),
                          content: Text(title),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: pColors.loss),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return false;
                      final db = ref.read(databaseProvider);
                      await (db.delete(db.activities)
                            ..where((t) => t.id.equals(act.id)))
                          .go();
                      ref.invalidate(netWorthSeriesProvider);
                      ref.invalidate(accountNetWorthSeriesProvider);
                      ref.invalidate(assetComparisonProvider);
                      return true;
                    },
                    child: ListTile(
                      dense: true,
                      onTap: () =>
                          showQuickEntrySheet(context, existingActivity: act),
                      title: Text(
                        title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${DateFormat('MMM d, yyyy').format(act.timestamp)}${act.notes.isNotEmpty ? ' · ${act.notes}' : ''}',
                        style:
                            TextStyle(fontSize: 11.5, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        cash > Decimal.zero
                            ? DecimalUtils.formatCurrency(cash, act.currency,
                                privacyMode: settings.privacyMode)
                            : (qty > Decimal.zero
                                ? '${DecimalUtils.formatQuantity(qty, maxDecimals: 6)} ${pkm != null || (asset?.symbol.startsWith('PKM:') ?? false) ? 'qty' : (assetLabel ?? '')}'
                                : '—'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showHoldingInspector(
    BuildContext context,
    WidgetRef ref,
    HoldingPosition h,
    Set<String> assignedCatIds,
    AppSettings settings,
    Map<String, Activity> actById,
  ) {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final pkmMeta = PokemonCardMeta.tryParse(h.asset.sectorWeightsJson);
    final pkmImg = pkmMeta?.resolvedImageUrl;
    final showFxImpact =
        h.asset.currency.toUpperCase() != settings.baseCurrency.toUpperCase() ||
            h.fxImpactBase != Decimal.zero;
    DateTime earliestLotDate = DateTime.now().subtract(const Duration(days: 30));
    if (h.openLots.isNotEmpty) {
      earliestLotDate = h.openLots
          .map((l) => l.acquiredAt)
          .reduce((a, b) => a.isBefore(b) ? a : b);
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final currentIds = Set<String>.from(assignedCatIds);
          final sectorCtrl = TextEditingController(text: h.asset.sector);
          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            maxChildSize: 0.94,
            minChildSize: 0.48,
            expand: false,
            builder: (_, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (pkmImg != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          pkmImg,
                          width: 48,
                          height: 66,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pkmMeta != null
                                ? pkmMeta.shortTitle
                                : h.asset.symbol,
                            style: const TextStyle(
                                fontSize: 21, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            pkmMeta != null
                                ? '${pkmMeta.setName} · ${pkmMeta.variantLabel}'
                                : h.asset.name,
                            style: TextStyle(
                                color: pColors.textMuted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Quick Position Actions (Buy / Sell / Price Curve / Qty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showQuickEntrySheet(
                          context,
                          initialAccountId: widget.accountId,
                          initialType: ActivityType.buy,
                          initialAsset: h.asset,
                        );
                      },
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Buy'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showQuickEntrySheet(
                          context,
                          initialAccountId: widget.accountId,
                          initialType: ActivityType.sell,
                          initialAsset: h.asset,
                        );
                      },
                      icon: const Icon(Icons.sell_outlined, size: 17),
                      label: const Text('Sell'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showPriceHistoryEditorSheet(
                          context,
                          asset: h.asset,
                          displayTitle: pkmMeta != null
                              ? pkmMeta.shortTitle
                              : '${h.asset.symbol} · ${h.asset.name}',
                          startDate: earliestLotDate,
                          startPrice: h.averageCostNative.toDouble(),
                          currentPrice: h.marketPriceNative.toDouble(),
                        );
                      },
                      icon: const Icon(Icons.show_chart_rounded, size: 17),
                      label: const Text('Edit Price History'),
                    ),
                    if (pkmMeta != null)
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showAdjustCollectibleQtyDialog(h, pkmMeta);
                        },
                        icon: const Icon(Icons.exposure_rounded, size: 17),
                        label: const Text('Update Qty'),
                      ),
                    if (AssetClass.fromDb(h.asset.assetClass) ==
                        AssetClass.equity)
                      FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          showQuickEntrySheet(
                            context,
                            initialAccountId: widget.accountId,
                            initialType: ActivityType.dividend,
                            initialAsset: h.asset,
                          );
                        },
                        icon: const Icon(Icons.payments_outlined, size: 17),
                        label: const Text('Div'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Contextual Position Summary Metrics (no $0 FX clutter on USD holdings!)
                CashewCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Quantity',
                        value:
                            '${DecimalUtils.formatQuantity(h.quantity, privacyMode: settings.privacyMode)} ${pkmMeta != null ? (pkmMeta.isSealed ? 'sealed' : 'card${h.quantity == Decimal.one ? '' : 's'}') : (AssetClass.fromDb(h.asset.assetClass) == AssetClass.preciousMetal ? 'fine oz t' : 'units')}',
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Market Value',
                        value: DecimalUtils.formatCurrency(
                          h.marketValueBase,
                          settings.baseCurrency,
                          privacyMode: settings.privacyMode,
                        ),
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Cost Basis',
                        value: DecimalUtils.formatCurrency(
                          h.costBasisBase,
                          settings.baseCurrency,
                          privacyMode: settings.privacyMode,
                        ),
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Unrealized P&L',
                        value:
                            '${DecimalUtils.formatCurrency(h.unrealizedGainBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)} (${DecimalUtils.formatPercent(h.unrealizedGainPercent)})',
                        valueColor: h.unrealizedGainBase >= Decimal.zero
                            ? pColors.gain
                            : pColors.loss,
                      ),
                      const Divider(height: 16),
                      _DetailRow(
                        label: 'Avg Cost → Live Price',
                        value:
                            '${DecimalUtils.formatCurrency(h.averageCostNative, h.asset.currency, privacyMode: settings.privacyMode)} → ${DecimalUtils.formatCurrency(h.marketPriceNative, h.asset.currency, privacyMode: settings.privacyMode)}',
                      ),
                      if (showFxImpact) ...[
                        const Divider(height: 16),
                        _DetailRow(
                          label: 'FX Currency Impact (${h.asset.currency} → ${settings.baseCurrency})',
                          value: DecimalUtils.formatCurrency(
                            h.fxImpactBase,
                            settings.baseCurrency,
                            showSign: true,
                            privacyMode: settings.privacyMode,
                          ),
                          valueColor: h.fxImpactBase >= Decimal.zero
                              ? pColors.upcoming
                              : pColors.warning,
                        ),
                      ],
                      if (h.dividendsBase > Decimal.zero) ...[
                        const Divider(height: 16),
                        _DetailRow(
                          label: 'Total Dividends',
                          value: DecimalUtils.formatCurrency(
                            h.dividendsBase,
                            settings.baseCurrency,
                            privacyMode: settings.privacyMode,
                          ),
                          valueColor: pColors.gain,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Tags Card
                CashewCard(
                  padding: const EdgeInsets.all(14),
                  child: AppliedTagsSection(
                    selectedIds: currentIds,
                    onChanged: (next) async {
                      final db = ref.read(databaseProvider);
                      final removed = currentIds.difference(next);
                      final added = next.difference(currentIds);
                      for (final cid in removed) {
                        await (db.delete(db.holdingCategories)
                              ..where((t) =>
                                  t.accountId.equals(widget.accountId) &
                                  t.assetId.equals(h.asset.id) &
                                  t.categoryId.equals(cid)))
                            .go();
                      }
                      for (final cid in added) {
                        await db
                            .into(db.holdingCategories)
                            .insertOnConflictUpdate(
                              HoldingCategoriesCompanion.insert(
                                accountId: widget.accountId,
                                assetId: h.asset.id,
                                categoryId: cid,
                              ),
                            );
                      }
                      assignedCatIds
                        ..clear()
                        ..addAll(next);
                      setModalState(() {});
                    },
                  ),
                ),

                if (AssetClass.fromDb(h.asset.assetClass) ==
                    AssetClass.equity) ...[
                  const SizedBox(height: 14),
                  CashewCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Financial Sector',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: pColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: FinancialSectors.gicsSectors
                                  .contains(sectorCtrl.text)
                              ? sectorCtrl.text
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Sector Override',
                          ),
                          items: FinancialSectors.gicsSectors
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) async {
                            if (v == null) return;
                            final db = ref.read(databaseProvider);
                            await (db.update(db.assets)
                                  ..where((t) => t.id.equals(h.asset.id)))
                                .write(AssetsCompanion(sector: Value(v)));
                          },
                        ),
                        if (h.asset.sectorWeightsJson != null &&
                            h.asset.sectorWeightsJson!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'ETF Look-Through: ${_formatWeightsSummary(h.asset.sectorWeightsJson!)}',
                            style: TextStyle(
                                fontSize: 12, color: pColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // Editable Open Tax Lots!
                CashewCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Open Tax Lots (${h.openLots.length})',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: pColors.textMuted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Tap lot to edit',
                            style: TextStyle(fontSize: 11.5, color: cs.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...h.openLots.map((lot) {
                        final unitCost = DecimalUtils.rationalToDecimal(
                            lot.unitCostNative,
                            scale: 4);
                        final backingAct = actById[lot.lotId];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${DecimalUtils.formatQuantity(lot.remainingQuantity)} @ ${DecimalUtils.formatCurrency(unitCost, lot.currency)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Acquired ${DateFormat('MMM d, yyyy').format(lot.acquiredAt)}'
                            '${lot.metalGrossWeight != null ? ' · Gross ${DecimalUtils.formatQuantity(lot.metalGrossWeight!, maxDecimals: 4)} ${lot.metalWeightUnit?.shortLabel ?? ''} (${lot.metalPurity ?? ''})' : ''}',
                            style: TextStyle(
                                fontSize: 11.5, color: pColors.textMuted),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DecimalUtils.formatCurrency(
                                  lot.costBasisBase,
                                  settings.baseCurrency,
                                  privacyMode: settings.privacyMode,
                                ),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              if (backingAct != null) ...[
                                const SizedBox(width: 4),
                                Icon(Icons.edit_outlined,
                                    size: 16, color: pColors.textMuted),
                              ],
                            ],
                          ),
                          onTap: backingAct == null
                              ? null
                              : () {
                                  Navigator.pop(ctx);
                                  showQuickEntrySheet(
                                    context,
                                    existingActivity: backingAct,
                                  );
                                },
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAdjustCollectibleQtyDialog(
    HoldingPosition h,
    PokemonCardMeta meta,
  ) async {
    final qtyCtrl =
        TextEditingController(text: DecimalUtils.toDbString(h.quantity));
    final unitCostCtrl = TextEditingController(
      text: DecimalUtils.toDbString(
        h.averageCostNative > Decimal.zero
            ? h.averageCostNative
            : h.marketPriceNative,
      ),
    );
    final res = await showDialog<({Decimal targetQty, Decimal unitPrice})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Quantity · ${meta.shortTitle}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current quantity: ${DecimalUtils.formatQuantity(h.quantity)}',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'New Quantity'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: unitCostCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Price Paid / Sold per Item (USD)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final q = DecimalUtils.tryParse(qtyCtrl.text);
              final p =
                  DecimalUtils.tryParse(unitCostCtrl.text) ?? Decimal.zero;
              if (q != null && q >= Decimal.zero) {
                Navigator.pop(ctx, (targetQty: q, unitPrice: p));
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (res == null) return;
    final diff = res.targetQty - h.quantity;
    if (diff == Decimal.zero) return;

    final db = ref.read(databaseProvider);
    const uuid = Uuid();
    final now = DateTime.now();
    if (diff > Decimal.zero) {
      final totalCost = DecimalUtils.quantizeCash(diff * res.unitPrice, 'USD');
      if (totalCost > Decimal.zero) {
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: widget.accountId,
                activityType: ActivityType.deposit.dbValue,
                timestamp: now.subtract(const Duration(seconds: 1)),
                cashAmount: Value(DecimalUtils.toDbString(totalCost)),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value('Funding for +${DecimalUtils.formatQuantity(diff)} ${meta.shortTitle}'),
              ),
            );
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: widget.accountId,
                assetId: Value(h.asset.id),
                activityType: ActivityType.buy.dbValue,
                timestamp: now,
                quantity: Value(DecimalUtils.toDbString(diff)),
                unitPrice: Value(DecimalUtils.toDbString(res.unitPrice)),
                cashAmount: Value(DecimalUtils.toDbString(totalCost)),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value('Quantity updated (${DecimalUtils.formatQuantity(h.quantity)} → ${DecimalUtils.formatQuantity(res.targetQty)})'),
              ),
            );
      } else {
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: widget.accountId,
                assetId: Value(h.asset.id),
                activityType: ActivityType.transferExternalIn.dbValue,
                timestamp: now,
                quantity: Value(DecimalUtils.toDbString(diff)),
                unitPrice: const Value('0'),
                cashAmount: const Value('0'),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value('Quantity updated (${DecimalUtils.formatQuantity(h.quantity)} → ${DecimalUtils.formatQuantity(res.targetQty)})'),
              ),
            );
      }
    } else {
      final removeQty = diff.abs();
      await db.into(db.activities).insert(
            ActivitiesCompanion.insert(
              id: uuid.v4(),
              accountId: widget.accountId,
              assetId: Value(h.asset.id),
              activityType: ActivityType.transferExternalOut.dbValue,
              timestamp: now,
              quantity: Value(DecimalUtils.toDbString(removeQty)),
              unitPrice: Value(DecimalUtils.toDbString(res.unitPrice)),
              cashAmount: const Value('0'),
              currency: const Value('USD'),
              source: const Value('pokemon_tracker'),
              notes: Value('Quantity updated (${DecimalUtils.formatQuantity(h.quantity)} → ${DecimalUtils.formatQuantity(res.targetQty)})'),
            ),
          );
    }

    ref.invalidate(netWorthSeriesProvider);
    ref.invalidate(accountNetWorthSeriesProvider);
    ref.invalidate(assetComparisonProvider);
  }

  String _formatWeightsSummary(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      final sorted = decoded.entries.toList()
        ..sort((a, b) => (b.value as num).compareTo(a.value as num));
      return sorted
          .take(4)
          .map((e) => '${e.key} ${((e.value as num) * 100).toStringAsFixed(0)}%')
          .join(' · ');
    } catch (_) {
      return '';
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13, color: pColors.textMuted),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
