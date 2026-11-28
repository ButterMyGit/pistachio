import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class ActivitiesScreen extends ConsumerStatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  ConsumerState<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends ConsumerState<ActivitiesScreen> {
  String _search = '';
  String? _filterAccountId;
  ActivityType? _filterType;

  @override
  Widget build(BuildContext context) {
    final activities = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final settings = ref.watch(appSettingsProvider);
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    final accountMap = {for (final a in accounts) a.id: a};
    final assetMap = {for (final a in assets) a.id: a};

    final filtered = activities.where((act) {
      if (_filterAccountId != null &&
          act.accountId != _filterAccountId &&
          act.counterpartyAccountId != _filterAccountId) {
        return false;
      }
      if (_filterType != null && act.activityType != _filterType!.dbValue) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.trim().toLowerCase();
        final asset = act.assetId != null ? assetMap[act.assetId] : null;
        final acct = accountMap[act.accountId];
        final hay = [
          asset?.symbol ?? '',
          asset?.name ?? '',
          acct?.name ?? '',
          ActivityType.fromDb(act.activityType).label,
          act.notes,
          act.currency,
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    // Group by calendar day
    final grouped = <String, List<Activity>>{};
    final dayFormat = DateFormat('EEE, MMM d, yyyy');
    for (final act in filtered) {
      final key = dayFormat.format(act.timestamp);
      grouped.putIfAbsent(key, () => []).add(act);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Activities')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search ticker, account, type, notes...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('All Accounts'),
                  selected: _filterAccountId == null,
                  onSelected: (_) => setState(() => _filterAccountId = null),
                ),
                const SizedBox(width: 8),
                ...accounts.map((a) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(a.name),
                        selected: _filterAccountId == a.id,
                        onSelected: (sel) => setState(
                            () => _filterAccountId = sel ? a.id : null),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('All Types'),
                  selected: _filterType == null,
                  onSelected: (_) => setState(() => _filterType = null),
                ),
                const SizedBox(width: 8),
                ...ActivityType.values.map((t) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(t.label),
                        selected: _filterType == t,
                        onSelected: (sel) =>
                            setState(() => _filterType = sel ? t : null),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: EmptyStateCard(
                      iconName: 'bills.png',
                      title: 'No Matching Activities',
                      subtitle:
                          'Record a buy, sell, dividend, transfer, or import CSV statements from Schwab, Robinhood, or Kraken.',
                      buttonLabel: 'Add Activity',
                      onButtonTap: () => showQuickEntrySheet(context),
                    ),
                  )
                : ListView.builder(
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
                                final type = ActivityType.fromDb(act.activityType);
                                final asset = act.assetId != null
                                    ? assetMap[act.assetId]
                                    : null;
                                final acct = accountMap[act.accountId];
                                final qty = DecimalUtils.parse(act.quantity);
                                final price = DecimalUtils.parse(act.unitPrice);
                                final cash = DecimalUtils.parse(act.cashAmount);
                                final fee = DecimalUtils.parse(act.fee);
                                final tax = DecimalUtils.parse(act.tax);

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
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          asset != null
                                              ? '${type.label} · ${asset.symbol}${act.isDrip ? ' (DRIP)' : ''}'
                                              : type.label,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    [
                                      acct?.name ?? '',
                                      if (qty > Decimal.zero &&
                                          type != ActivityType.split)
                                        '${DecimalUtils.formatQuantity(qty, privacyMode: settings.privacyMode)} @ ${DecimalUtils.formatCurrency(price, act.currency, privacyMode: settings.privacyMode)}',
                                      if (type == ActivityType.split)
                                        '${act.quantity}:1 split',
                                      if (fee > Decimal.zero)
                                        'Fee ${DecimalUtils.formatCurrency(fee, act.currency)}',
                                      if (tax > Decimal.zero)
                                        'Tax ${DecimalUtils.formatCurrency(tax, act.currency)}',
                                    ].where((s) => s.isNotEmpty).join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12, color: pColors.textMuted),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        DecimalUtils.formatCurrency(
                                          cash,
                                          act.currency,
                                          privacyMode: settings.privacyMode,
                                        ),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                          color: switch (type) {
                                            ActivityType.deposit ||
                                            ActivityType.dividend ||
                                            ActivityType.interest ||
                                            ActivityType.credit =>
                                              pColors.gain,
                                            ActivityType.withdrawal ||
                                            ActivityType.fee ||
                                            ActivityType.tax =>
                                              pColors.loss,
                                            _ => cs.onSurface,
                                          },
                                        ),
                                      ),
                                      if (act.currency != settings.baseCurrency)
                                        Text(
                                          'FX ${act.fxRateToBase}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: pColors.textMuted,
                                          ),
                                        ),
                                    ],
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
        ],
      ),
    );
  }
}
