import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

enum _TxSortOrder { newest, oldest, highestAmount, lowestAmount }

class ActivitiesScreen extends ConsumerStatefulWidget {
  const ActivitiesScreen({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  ConsumerState<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends ConsumerState<ActivitiesScreen> {
  bool _showSearch = false;
  String _search = '';
  ActivityType? _filterType;
  _TxSortOrder _sortOrder = _TxSortOrder.newest;

  /// Null means "All Months"; defaults to the current calendar month.
  DateTime? _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  final _monthScrollCtrl = ScrollController();

  @override
  void dispose() {
    _monthScrollCtrl.dispose();
    super.dispose();
  }

  List<DateTime> _buildMonths(List<Activity> all) {
    final months = <DateTime>{};
    final now = DateTime.now();
    months.add(DateTime(now.year, now.month));
    for (final a in all) {
      months.add(DateTime(a.timestamp.year, a.timestamp.month));
    }
    final list = months.toList()..sort();
    return list;
  }

  Future<void> _showFiltersSheet(List<Account> accounts) async {
    final pColors = PistachioColors.of(context);
    const typeGroups = <(String, List<ActivityType>)>[
      (
        'Trading',
        [ActivityType.buy, ActivityType.sell, ActivityType.fundConversion],
      ),
      (
        'Cash & Transfers',
        [
          ActivityType.deposit,
          ActivityType.withdrawal,
          ActivityType.transferInternal,
          ActivityType.transferExternalIn,
          ActivityType.transferExternalOut,
        ],
      ),
      (
        'Income & Costs',
        [
          ActivityType.dividend,
          ActivityType.interest,
          ActivityType.credit,
          ActivityType.split,
          ActivityType.fee,
          ActivityType.tax,
        ],
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          initialChildSize: 0.72,
          maxChildSize: 0.9,
          minChildSize: 0.45,
          expand: false,
          builder: (_, ctrl) => ListView(
            controller: ctrl,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text(
                    'Filter Transactions',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      ref.read(transactionsAccountFilterProvider.notifier).state =
                          null;
                      setState(() {
                        _filterType = null;
                      });
                      setModalState(() {});
                    },
                    child: const Text('Clear All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Account Filter Card
              CashewCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Account',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      key: ValueKey(ref.read(transactionsAccountFilterProvider)),
                      initialValue: ref.read(transactionsAccountFilterProvider),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All Accounts'),
                        ),
                        ...accounts.map((a) => DropdownMenuItem<String?>(
                              value: a.id,
                              child: Text(a.name,
                                  overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (v) {
                        ref
                            .read(transactionsAccountFilterProvider.notifier)
                            .state = v;
                        setModalState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Grouped Transaction Type Filter Card
              CashewCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Transaction Type',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: pColors.textMuted,
                          ),
                        ),
                        const Spacer(),
                        if (_filterType != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () {
                              setState(() => _filterType = null);
                              setModalState(() {});
                            },
                            child: const Text('Show All'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final g in typeGroups) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: Text(
                          g.$1,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: g.$2
                            .map((t) => ChoiceChip(
                                  label: Text(t.label,
                                      style: const TextStyle(fontSize: 12.5)),
                                  showCheckmark: false,
                                  selected: _filterType == t,
                                  onSelected: (v) {
                                    setState(() =>
                                        _filterType = v ? t : null);
                                    setModalState(() {});
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSortSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sort Transactions',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final item in const [
              (_TxSortOrder.newest, 'Date (Newest First)', Icons.schedule_rounded),
              (_TxSortOrder.oldest, 'Date (Oldest First)', Icons.history_rounded),
              (
                _TxSortOrder.highestAmount,
                'Amount (Highest First)',
                Icons.arrow_upward_rounded
              ),
              (
                _TxSortOrder.lowestAmount,
                'Amount (Lowest First)',
                Icons.arrow_downward_rounded
              ),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(item.$3),
                title: Text(item.$2,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: _sortOrder == item.$1
                    ? Icon(Icons.check_circle_rounded,
                        color: Theme.of(ctx).colorScheme.primary)
                    : null,
                onTap: () {
                  setState(() => _sortOrder = item.$1);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final liveFx = ref.watch(liveFxMapProvider);
    final settings = ref.watch(appSettingsProvider);
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final filterAccountId = ref.watch(transactionsAccountFilterProvider);
    final showAllSignal = ref.watch(transactionsShowAllMonthsProvider);
    if (showAllSignal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(transactionsShowAllMonthsProvider.notifier).state = false;
        setState(() => _selectedMonth = null);
      });
    }

    final months = _buildMonths(activities);
    final nowYear = DateTime.now().year;

    final accountMap = {for (final a in accounts) a.id: a};
    final assetMap = {for (final a in assets) a.id: a};

    final filtered = activities.where((act) {
      if (_selectedMonth != null) {
        if (act.timestamp.year != _selectedMonth!.year ||
            act.timestamp.month != _selectedMonth!.month) {
          return false;
        }
      }
      if (filterAccountId != null &&
          act.accountId != filterAccountId &&
          act.counterpartyAccountId != filterAccountId) {
        return false;
      }
      if (_filterType != null && act.activityType != _filterType!.dbValue) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final asset = act.assetId != null ? assetMap[act.assetId] : null;
        final acct = accountMap[act.accountId];
        final pkm = asset != null
            ? PokemonCardMeta.tryParse(asset.sectorWeightsJson)
            : null;
        final hay = [
          asset?.symbol ?? '',
          asset?.name ?? '',
          pkm?.shortTitle ?? '',
          pkm?.setName ?? '',
          pkm?.variantLabel ?? '',
          pkm?.certNumber ?? '',
          acct?.name ?? '',
          ActivityType.fromDb(act.activityType).label,
          act.notes,
          act.currency,
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    // Sort
    filtered.sort((a, b) => switch (_sortOrder) {
          _TxSortOrder.newest => b.timestamp.compareTo(a.timestamp),
          _TxSortOrder.oldest => a.timestamp.compareTo(b.timestamp),
          _TxSortOrder.highestAmount => DecimalUtils.parse(b.cashAmount)
              .compareTo(DecimalUtils.parse(a.cashAmount)),
          _TxSortOrder.lowestAmount => DecimalUtils.parse(a.cashAmount)
              .compareTo(DecimalUtils.parse(b.cashAmount)),
        });

    // Compute Cashew-style Monthly Cashflow Summary:
    // Red ↓ Outflows (Buys, Withdrawals, Fees, Taxes)
    // Green ↑ Inflows (Deposits, Sells, Dividends, Interest, Credits)
    // = Net
    var totalOutflowBase = Decimal.zero;
    var totalInflowBase = Decimal.zero;
    for (final act in filtered) {
      final type = ActivityType.fromDb(act.activityType);
      final cash = DecimalUtils.parse(act.cashAmount);
      final fee = DecimalUtils.parse(act.fee);
      final tax = DecimalUtils.parse(act.tax);
      final fx = AccountingEngine.resolveFxRate(
        act.currency,
        settings.baseCurrency,
        liveFx,
      );

      switch (type) {
        case ActivityType.buy:
        case ActivityType.withdrawal:
          totalOutflowBase +=
              DecimalUtils.quantizeCash((cash + fee + tax) * fx, settings.baseCurrency);
        case ActivityType.fee:
          totalOutflowBase += DecimalUtils.quantizeCash(
              (cash > Decimal.zero ? cash : fee) * fx, settings.baseCurrency);
        case ActivityType.tax:
          totalOutflowBase += DecimalUtils.quantizeCash(
              (cash > Decimal.zero ? cash : tax) * fx, settings.baseCurrency);
        case ActivityType.deposit:
        case ActivityType.sell:
        case ActivityType.dividend:
        case ActivityType.interest:
        case ActivityType.credit:
          totalInflowBase +=
              DecimalUtils.quantizeCash((cash - fee - tax) * fx, settings.baseCurrency);
        default:
          break;
      }
    }
    final netBase = totalInflowBase - totalOutflowBase;
    final hasActiveFilters = filterAccountId != null || _filterType != null;

    // Group by calendar day
    final grouped = <String, List<Activity>>{};
    final dayFormat = DateFormat('EEE, MMM d, yyyy');
    for (final act in filtered) {
      final key = dayFormat.format(act.timestamp);
      grouped.putIfAbsent(key, () => []).add(act);
    }

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search symbol, account, notes...',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (v) => setState(() => _search = v),
              )
            : const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: _showSearch ? 'Close Search' : 'Search Transactions',
            icon: Icon(
              _showSearch ? Icons.close_rounded : Icons.search_rounded,
            ),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) _search = '';
              });
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Options',
            icon: Badge(
              isLabelVisible: hasActiveFilters,
              child: const Icon(Icons.more_vert_rounded),
            ),
            onSelected: (val) {
              if (val == 'filter') {
                _showFiltersSheet(accounts);
              } else if (val == 'sort') {
                _showSortSheet();
              } else if (val == 'settings') {
                widget.onOpenSettings?.call();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'filter',
                child: Row(
                  children: [
                    const Icon(Icons.filter_list_rounded, size: 20),
                    const SizedBox(width: 12),
                    Text(hasActiveFilters ? 'Filters (Active)' : 'Filters'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'sort',
                child: Row(
                  children: [
                    Icon(Icons.sort_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Sort'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Settings'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Cashew-style Sliding Month Selector (uniform height; past years show year underneath)
          SizedBox(
            height: 52,
            child: ListView(
              controller: _monthScrollCtrl,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                _MonthPill(
                  label: 'All',
                  selected: _selectedMonth == null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedMonth = null);
                  },
                ),
                ...months.reversed.map((m) {
                  final sel = _selectedMonth != null &&
                      _selectedMonth!.year == m.year &&
                      _selectedMonth!.month == m.month;
                  final monthLabel = DateFormat('MMMM').format(m);
                  final yearSub = m.year != nowYear ? '${m.year}' : null;
                  return _MonthPill(
                    label: monthLabel,
                    yearLabel: yearSub,
                    selected: sel,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedMonth = m);
                    },
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 2. Cashew-style Summary Row: Red ↓ Outflow · Green ↑ Inflow · = Net
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CashewCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.arrow_downward_rounded,
                        size: 16, color: pColors.loss),
                    const SizedBox(width: 3),
                    Text(
                      DecimalUtils.formatCurrency(
                        totalOutflowBase,
                        settings.baseCurrency,
                        privacyMode: settings.privacyMode,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: pColors.loss,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.arrow_upward_rounded,
                        size: 16, color: pColors.gain),
                    const SizedBox(width: 3),
                    Text(
                      DecimalUtils.formatCurrency(
                        totalInflowBase,
                        settings.baseCurrency,
                        privacyMode: settings.privacyMode,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: pColors.gain,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '= ${DecimalUtils.formatCurrency(netBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (hasActiveFilters)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (filterAccountId != null)
                      InputChip(
                        label: Text(
                            accountMap[filterAccountId]?.name ?? 'Account'),
                        onDeleted: () => ref
                            .read(transactionsAccountFilterProvider.notifier)
                            .state = null,
                      ),
                    if (_filterType != null)
                      InputChip(
                        label: Text(_filterType!.label),
                        onDeleted: () => setState(() => _filterType = null),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),

          // 3. Animated Month Transaction List
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: filtered.isEmpty
                  ? Padding(
                      key: ValueKey('empty_${_selectedMonth?.toIso8601String()}'),
                      padding: const EdgeInsets.all(20),
                      child: EmptyStateCard(
                        iconName: 'bills.png',
                        title: _selectedMonth != null
                            ? 'No Transactions in ${DateFormat('MMM yyyy').format(_selectedMonth!)}'
                            : 'No Matching Transactions',
                        subtitle:
                            'Slide to another month above, or tap + to add a buy, sell, transfer, or dividend.',
                        buttonLabel: 'Add Transaction',
                        onButtonTap: () => showQuickEntrySheet(context),
                      ),
                    )
                  : ListView.builder(
                      key: ValueKey('list_${_selectedMonth?.toIso8601String()}_${filtered.length}'),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: grouped.length,
                      itemBuilder: (_, idx) {
                        final dayLabel = grouped.keys.elementAt(idx);
                        final dayActs = grouped[dayLabel]!;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                              child: Text(
                                dayLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: pColors.textMuted,
                                ),
                              ),
                            ),
                            CashewCard(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                children: dayActs.map((act) {
                                  final type =
                                      ActivityType.fromDb(act.activityType);
                                  final asset = act.assetId != null
                                      ? assetMap[act.assetId]
                                      : null;
                                  final acct = accountMap[act.accountId];
                                  final counterAcct =
                                      act.counterpartyAccountId != null
                                          ? accountMap[
                                              act.counterpartyAccountId]
                                          : null;
                                  final qty = DecimalUtils.parse(act.quantity);
                                  final price =
                                      DecimalUtils.parse(act.unitPrice);
                                  final cash =
                                      DecimalUtils.parse(act.cashAmount);

                                  final pkm = asset != null
                                      ? PokemonCardMeta.tryParse(
                                          asset.sectorWeightsJson)
                                      : null;
                                  final assetLabel = pkm?.shortTitle ??
                                      (asset != null &&
                                              asset.symbol.startsWith('PKM:')
                                          ? asset.name.split(' · ').first
                                          : asset?.symbol);
                                  final pkmThumb = pkm?.resolvedImageUrl;

                                  final titleStr =
                                      type == ActivityType.transferInternal &&
                                              counterAcct != null
                                          ? '${assetLabel != null ? '$assetLabel ' : ''}Transfer → ${counterAcct.name}'
                                          : (assetLabel != null
                                              ? '${type.label} · $assetLabel${act.isDrip ? ' (DRIP)' : ''}'
                                              : type.label);

                                  return Dismissible(
                                    key: ValueKey('tx_act_${act.id}'),
                                    direction: DismissDirection.startToEnd,
                                    background: Container(
                                      alignment: Alignment.centerLeft,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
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
                                          title:
                                              const Text('Delete Transaction?'),
                                          content: Text(titleStr),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      pColors.loss),
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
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
                                      ref.invalidate(
                                          accountNetWorthSeriesProvider);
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
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.network(
                                                pkmThumb,
                                                fit: BoxFit.contain,
                                                errorBuilder: (_, __, ___) =>
                                                    CashewIcons.badge(
                                                  AssetClass
                                                      .collectible.defaultIcon,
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
                                                ? AssetClass.fromDb(
                                                        asset.assetClass)
                                                    .defaultIcon
                                                : 'cash-bill-dollar.png',
                                            color: acct != null
                                                ? Color(acct.colorValue)
                                                : cs.primary,
                                            size: 40,
                                          ),
                                    title: Text(
                                      titleStr,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      [
                                        acct?.name ?? '',
                                        if (qty > Decimal.zero &&
                                            type != ActivityType.split)
                                          '${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)}${price > Decimal.zero ? ' @ ${DecimalUtils.formatCurrency(price, act.currency, privacyMode: settings.privacyMode)}' : ''}',
                                        if (type == ActivityType.split)
                                          '${act.quantity}:1 split',
                                      ].where((s) => s.isNotEmpty).join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: pColors.textMuted),
                                    ),
                                    trailing: Text(
                                      cash > Decimal.zero
                                          ? DecimalUtils.formatCurrency(
                                              cash,
                                              act.currency,
                                              privacyMode: settings.privacyMode,
                                            )
                                          : (qty > Decimal.zero
                                              ? '${DecimalUtils.formatQuantity(qty, maxDecimals: 6, privacyMode: settings.privacyMode)} ${pkm != null ? 'qty' : (asset?.symbol ?? '')}'
                                              : '—'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: switch (type) {
                                          ActivityType.deposit ||
                                          ActivityType.dividend ||
                                          ActivityType.interest ||
                                          ActivityType.credit ||
                                          ActivityType.sell =>
                                            pColors.gain,
                                          ActivityType.withdrawal ||
                                          ActivityType.fee ||
                                          ActivityType.tax ||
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
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthPill extends StatelessWidget {
  const _MonthPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.yearLabel,
  });

  final String label;
  final String? yearLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pColors = PistachioColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? cs.primary : pColors.cardSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: yearLabel == null
              ? Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: selected ? cs.onPrimary : cs.onSurface,
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        height: 1.05,
                        color: selected ? cs.onPrimary : cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      yearLabel!,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                        height: 1.05,
                        color: selected
                            ? cs.onPrimary.withValues(alpha: 0.78)
                            : pColors.textMuted,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
