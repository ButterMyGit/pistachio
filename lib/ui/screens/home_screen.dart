import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/core/net_worth_engine.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/demo_portfolio_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/account_detail_screen.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/sheets/manage_accounts_sheet.dart';
import 'package:pistachio/ui/sheets/pending_actions_sheet.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:pistachio/ui/widgets/chart_helpers.dart';
import 'package:pistachio/ui/widgets/layout_editor_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onNavigateTab});

  final void Function(int tabIndex) onNavigateTab;

  static const List<LayoutSectionSpec> _sectionSpecs = [
    LayoutSectionSpec(
      id: 'net_worth',
      title: 'Total Net Worth & Graph',
      subtitle: 'Portfolio balance, timeframe change & scrubbing chart',
      icon: Icons.show_chart_rounded,
    ),
    LayoutSectionSpec(
      id: 'pending',
      title: 'Pending Dividends & Splits',
      subtitle: 'Banner when detected payouts need review',
      icon: Icons.payments_outlined,
    ),
    LayoutSectionSpec(
      id: 'accounts',
      title: 'Accounts',
      subtitle: 'Horizontal account cards & active default selector',
      icon: Icons.account_balance_wallet_outlined,
    ),
    LayoutSectionSpec(
      id: 'asset_classes',
      title: 'Asset Classes',
      subtitle: 'Equities, Precious Metals, Digital Assets & Cash grid',
      icon: Icons.grid_view_rounded,
    ),
    LayoutSectionSpec(
      id: 'recent_transactions',
      title: 'Recent Transactions',
      subtitle: 'Latest buys, sells, dividends & transfers',
      icon: Icons.receipt_long_outlined,
    ),
  ];

  Future<void> _editLayout(
      BuildContext context, WidgetRef ref, AppSettings settings) async {
    final res = await showLayoutEditorSheet(
      context,
      title: 'Customize Home',
      specs: _sectionSpecs,
      currentOrder: settings.homeSectionOrder,
      currentHidden: settings.hiddenHomeSections,
    );
    if (res != null) {
      await ref.read(appSettingsProvider.notifier).update(
            settings.copyWith(
              homeSectionOrder: res.order,
              hiddenHomeSections: res.hidden,
            ),
          );
    }
  }

  Future<void> _showDemoModeSheet(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.science_outlined, color: cs.primary),
                const SizedBox(width: 8),
                const Text(
                  'Demo Portfolio Active',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              settings.hadRealDataBeforeDemo
                  ? 'You are viewing sample portfolio data. Your real portfolio is safely stashed on this device and will be restored when you exit Demo Mode.'
                  : 'You are viewing sample portfolio data with 14 months of offline price history. Exit Demo Mode anytime to start your own portfolio.',
              style: TextStyle(fontSize: 13.5, color: pColors.textMuted),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Keep Exploring'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final restored =
                          await DemoPortfolioService.exitDemoMode(ref);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(restored
                                ? 'Exited Demo Mode — your real portfolio was restored.'
                                : 'Exited Demo Mode — ready for your own portfolio!'),
                          ),
                        );
                      }
                    },
                    child: Text(settings.hadRealDataBeforeDemo
                        ? 'Restore My Data'
                        : 'Exit Demo'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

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

    // Pending banner copy
    final pendingDivs = pendingActions
        .where((p) =>
            PendingActionType.fromDb(p.actionType) ==
            PendingActionType.dividend)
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

    final visibleClasses = AssetClass.values.where((cls) {
      if (cls == AssetClass.collectible) {
        final val = portfolio.assetClassBreakdown[cls] ?? Decimal.zero;
        return settings.enablePokemonTracking || val > Decimal.zero;
      }
      return true;
    }).toList();

    Widget? buildSection(String id) {
      switch (id) {
        case 'net_worth':
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _NetWorthHeroCard(
              portfolio: portfolio,
              settings: settings,
              netWorthAsync: netWorthAsync,
              selectedRange: selectedRange,
              onSelectRange: (r) {
                HapticFeedback.selectionClick();
                ref.read(netWorthRangeProvider.notifier).state = r;
              },
            ),
          );

        case 'pending':
          if (pendingActions.isEmpty) return null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: CashewCard(
              color: pColors.upcoming.withValues(alpha: 0.14),
              borderColor: pColors.upcoming.withValues(alpha: 0.38),
              onTap: () => showPendingActionsSheet(context),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: pColors.upcoming.withValues(alpha: 0.22),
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
                              fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (pendingTickers.isNotEmpty) pendingTickers,
                            if (pendingTotalEst > Decimal.zero)
                              'Est. ${DecimalUtils.formatCurrency(pendingTotalEst, settings.baseCurrency, privacyMode: settings.privacyMode)}',
                            'Tap to review',
                          ].join(' · '),
                          style:
                              TextStyle(color: pColors.textMuted, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: pColors.upcoming),
                ],
              ),
            ),
          );

        case 'accounts':
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                          'Hold for default',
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
                          onPressed: () => showManageAccountsSheet(context),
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
                    height: 122,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: portfolio.accounts.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, idx) {
                        if (idx == portfolio.accounts.length) {
                          return SizedBox(
                            width: 104,
                            child: CashewCard(
                              onTap: () => showAccountEditorSheet(context),
                              padding: const EdgeInsets.all(10),
                              borderColor: cs.primary.withValues(alpha: 0.35),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_circle_outline_rounded,
                                      color: cs.primary, size: 26),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Add Account',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                      fontSize: 12,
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
              ],
            ),
          );

        case 'asset_classes':
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CashewSectionHeader(
                  title: 'Asset Classes',
                  actionLabel: 'Analytics',
                  onAction: () => onNavigateTab(2),
                ),
                const SizedBox(height: 4),
                Builder(builder: (_) {
                  // Hamilton largest-remainder rounding to 0.1% so visible Asset Classes
                  // ALWAYS sum cleanly to exact 100.0% (never 99.1% or 100.2%).
                  final vals = [
                    for (final c in visibleClasses)
                      (portfolio.assetClassBreakdown[c] ?? Decimal.zero)
                          .toDouble()
                          .clamp(0.0, double.infinity),
                  ];
                  final sumVal = vals.fold<double>(0.0, (a, b) => a + b);
                  final tenths = List<int>.filled(visibleClasses.length, 0);
                  if (sumVal > 0) {
                    final raw = [for (final v in vals) (v / sumVal) * 1000.0];
                    var used = 0;
                    for (var i = 0; i < raw.length; i++) {
                      tenths[i] = raw[i].floor();
                      used += tenths[i];
                    }
                    final rem = 1000 - used;
                    final order = List<int>.generate(raw.length, (i) => i)
                      ..sort((a, b) =>
                          (raw[b] - tenths[b]).compareTo(raw[a] - tenths[a]));
                    for (var k = 0; k < rem && k < order.length; k++) {
                      tenths[order[k]] += 1;
                    }
                  }

                  return GridView.count(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.92,
                    children: [
                      for (var i = 0; i < visibleClasses.length; i++)
                        Builder(builder: (_) {
                          final cls = visibleClasses[i];
                          final val = portfolio.assetClassBreakdown[cls] ??
                              Decimal.zero;
                          final pctLabel =
                              '${(tenths[i] / 10.0).toStringAsFixed(1)}%';
                          final color = switch (cls) {
                            AssetClass.equity =>
                              PistachioPalettes.accentColors[0],
                            AssetClass.preciousMetal =>
                              const Color(0xFFD4AF37),
                            AssetClass.digitalAsset =>
                              const Color(0xFFFFA726),
                            AssetClass.cash => const Color(0xFF26A69A),
                            AssetClass.collectible => const Color(0xFFAB47BC),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                        pctLabel,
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
                        }),
                    ],
                  );
                }),
              ],
            ),
          );

        case 'recent_transactions':
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CashewSectionHeader(
                  title: 'Recent Transactions',
                  actionLabel: 'See All',
                  onAction: () {
                    ref.read(transactionsAccountFilterProvider.notifier).state =
                        null;
                    onNavigateTab(1);
                  },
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
                  Builder(builder: (_) {
                    // Hide internal auto-funding Deposit legs created when buying collectibles
                    // (they stay in the full ledger for zero-dust $0.00 cash integrity,
                    // while Recent Transactions shows the clean Buy/Transfer row itself).
                    final recentActs = activities
                        .where((a) => !(a.source == 'pokemon_tracker' &&
                            ActivityType.fromDb(a.activityType) ==
                                ActivityType.deposit))
                        .take(6)
                        .toList();
                    return CashewCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: recentActs.map((act) {
                          final type = ActivityType.fromDb(act.activityType);
                          final asset = act.assetId != null
                              ? assetMap[act.assetId]
                              : null;
                          final acct = accountMap[act.accountId];
                          final amt = DecimalUtils.parse(act.cashAmount);
                          final qty = DecimalUtils.parse(act.quantity);

                          final pkm = asset != null
                              ? PokemonCardMeta.tryParse(
                                  asset.sectorWeightsJson)
                              : null;
                          final assetLabel = pkm?.shortTitle ??
                              (asset != null && asset.symbol.startsWith('PKM:')
                                  ? asset.name.split(' · ').first
                                  : asset?.symbol);
                          final pkmThumb = pkm?.resolvedImageUrl;

                          final trailingText = amt > Decimal.zero
                              ? DecimalUtils.formatCurrency(
                                  amt,
                                  act.currency,
                                  privacyMode: settings.privacyMode,
                                )
                              : (qty > Decimal.zero
                                  ? (pkm != null ||
                                          (asset?.symbol.startsWith('PKM:') ??
                                              false)
                                      ? '×${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)}'
                                      : '${DecimalUtils.formatQuantity(qty, maxDecimals: 4, privacyMode: settings.privacyMode)} ${assetLabel ?? ''}')
                                  : '—');
                          final rowTitle = assetLabel != null
                              ? '${type.label} · $assetLabel'
                              : type.label;

                          return Dismissible(
                            key: ValueKey('home_act_${act.id}'),
                            direction: DismissDirection.startToEnd,
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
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
                                  content: Text(rowTitle),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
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
                              onTap: () => showQuickEntrySheet(
                                context,
                                existingActivity: act,
                              ),
                              leading: pkmThumb != null
                                  ? Container(
                                      width: 40,
                                      height: 40,
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: pColors.softSurface,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          pkmThumb,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              CashewIcons.badge(
                                            AssetClass.collectible.defaultIcon,
                                            color: acct != null
                                                ? Color(acct.colorValue)
                                                : cs.primary,
                                            size: 36,
                                          ),
                                        ),
                                      ),
                                    )
                                  : CashewIcons.badge(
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
                                rowTitle,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${acct?.name ?? ''} · ${DateFormat('MMM d').format(act.timestamp)}'
                                '${qty > Decimal.zero ? ' · ×${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                trailingText,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: switch (type) {
                                    ActivityType.dividend ||
                                    ActivityType.interest ||
                                    ActivityType.credit ||
                                    ActivityType.deposit ||
                                    ActivityType.sell =>
                                      pColors.gain,
                                    ActivityType.fee ||
                                    ActivityType.tax ||
                                    ActivityType.withdrawal ||
                                    ActivityType.buy =>
                                      pColors.loss,
                                    _ => cs.onSurface,
                                  },
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }),
              ],
            ),
          );
      }
      return null;
    }

    // Build ordered visible sections
    final orderedIds = <String>[];
    for (final id in settings.homeSectionOrder) {
      if (!settings.hiddenHomeSections.contains(id) &&
          !orderedIds.contains(id)) {
        orderedIds.add(id);
      }
    }
    for (final spec in _sectionSpecs) {
      if (!settings.hiddenHomeSections.contains(spec.id) &&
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
      body: RefreshIndicator(
        onRefresh: () async {
          final msg = await ref
              .read(marketRefreshProvider.notifier)
              .refreshAll(fromPull: true);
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
                  if (settings.isDemoMode) ...[
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showDemoModeSheet(context, ref, settings),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: cs.primary.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          'DEMO',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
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
                  icon: (refreshState.isRefreshing && !refreshState.isFromPull)
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.sync_rounded),
                ),
                IconButton(
                  tooltip: 'Customize Home Layout',
                  onPressed: () => _editLayout(context, ref, settings),
                  icon: const Icon(Icons.edit_outlined),
                ),
                const SizedBox(width: 4),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate(sectionWidgets),
              ),
            ),
          ],
        ),
      ),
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

    // Matches the visual Net Worth graph 1-to-1 (endNW - startNW & % change
    // over the selected timeframe, or scrubbed point delta from start of range).
    Decimal displayGain;
    Decimal? displayPct;
    if (scrubbedPoint != null && series != null && series.points.isNotEmpty) {
      final startPt = series.points.first;
      displayGain = scrubbedPoint.netWorthBase - startPt.netWorthBase;
      displayPct = startPt.netWorthBase > Decimal.zero
          ? DecimalUtils.percent(displayGain, startPt.netWorthBase)
          : null;
    } else if (series != null && series.points.length >= 2) {
      displayGain = series.netWorthChangeBase;
      displayPct = series.points.first.netWorthBase > Decimal.zero
          ? series.netWorthChangePercent
          : null;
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
              if (scrubbedPoint != null && series != null)
                CashewPill(
                  label:
                      'Since ${DateFormat('MMM d').format(series.points.first.date)}',
                  color: cs.primary,
                  compact: true,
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
            height: 148,
            child: Builder(
              builder: (_) {
                if (series == null) {
                  if (widget.netWorthAsync.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return const SizedBox.shrink();
                }
                if (series.points.length < 2) {
                  return Center(
                    child: Text(
                      'Add transactions & refresh prices to build your history chart',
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
                          showTitles: !widget.settings.privacyMode,
                          reservedSize: widget.settings.privacyMode ? 0 : 38,
                          interval: bounds.interval,
                          getTitlesWidget: (v, meta) => SideTitleWidget(
                            meta: meta,
                            space: 3,
                            child: Text(
                              formatCompactAxisCurrency(
                                  v, widget.settings.baseCurrency),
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
                              lineColor.withValues(alpha: 0.26),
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
    final pColors = PistachioColors.of(context);
    final acct = summary.account;
    final color = Color(acct.colorValue);

    return GestureDetector(
      onLongPress: onLongPress,
      child: AnimatedScale(
        scale: isDefault ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: 140,
          child: CashewCard(
            onTap: onTap,
            padding: const EdgeInsets.all(11),
            color: isDefault ? color.withValues(alpha: 0.14) : null,
            borderColor:
                isDefault ? color : color.withValues(alpha: 0.28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CashewIcons.badge(acct.iconName, color: color, size: 30),
                    const Spacer(),
                    if (isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Active',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      )
                    else
                      Text(
                        acct.defaultCurrency,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: pColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  acct.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DecimalUtils.formatCurrency(
                      summary.totalValueBase,
                      baseCurrency,
                      privacyMode: privacyMode,
                    ),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15.5),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${summary.holdings.length} holdings · ${DecimalUtils.formatCurrency(summary.totalCashBase, baseCurrency, privacyMode: privacyMode, compact: true)}',
                  style: TextStyle(fontSize: 10.5, color: pColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
