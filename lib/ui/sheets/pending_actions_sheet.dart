import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/corporate_actions_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

Future<void> showPendingActionsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _PendingActionsSheet(),
  );
}

class _PendingActionsSheet extends ConsumerWidget {
  const _PendingActionsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingActionsStreamProvider).valueOrNull ?? [];
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final assets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);

    final accountMap = {for (final a in accounts) a.id: a};
    final assetMap = {for (final a in assets) a.id: a};

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      maxChildSize: 0.92,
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
                Icon(Icons.payments_rounded, color: pColors.upcoming),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Dividends & Splits to Confirm',
                    style: TextStyle(fontSize: 18.5, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Pistachio detected these payouts and splits from market data for shares you held on the ex-date. Confirm to add them to your ledger, or dismiss if already imported.',
              style: TextStyle(color: pColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            if (pending.isEmpty)
              const Expanded(
                child: Center(
                  child: Text('All caught up! No pending dividends or splits.'),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  itemCount: pending.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final action = pending[idx];
                    final acct = accountMap[action.accountId];
                    final asset = assetMap[action.assetId];
                    return _PendingActionTile(
                      action: action,
                      account: acct,
                      asset: asset,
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

class _PendingActionTile extends ConsumerStatefulWidget {
  const _PendingActionTile({
    required this.action,
    required this.account,
    required this.asset,
  });

  final PendingCorporateAction action;
  final Account? account;
  final Asset? asset;

  @override
  ConsumerState<_PendingActionTile> createState() => _PendingActionTileState();
}

class _PendingActionTileState extends ConsumerState<_PendingActionTile> {
  late TextEditingController _grossCtrl;
  late TextEditingController _taxCtrl;
  late bool _isDrip;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _grossCtrl = TextEditingController(text: widget.action.estimatedGross);
    _taxCtrl = TextEditingController(text: widget.action.estimatedTax);
    _isDrip = widget.account?.defaultDrip ?? false;
  }

  @override
  void dispose() {
    _grossCtrl.dispose();
    _taxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final isSplit = PendingActionType.fromDb(widget.action.actionType) ==
        PendingActionType.split;
    final df = DateFormat('MMM d, yyyy');

    return CashewCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CashewPill(
                label: isSplit ? 'SPLIT' : 'DIVIDEND',
                color: isSplit ? pColors.overdue : pColors.upcoming,
                compact: true,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${widget.asset?.symbol ?? '?'} · ${widget.account?.name ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              Text(
                df.format(widget.action.payDate),
                style: TextStyle(color: pColors.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isSplit)
            Text(
              '${widget.action.splitRatio}:1 split on ${DecimalUtils.formatQuantity(DecimalUtils.parse(widget.action.heldQuantityOnExDate))} shares',
              style: const TextStyle(fontSize: 13.5),
            )
          else
            Text(
              'Gross ${DecimalUtils.formatCurrency(DecimalUtils.parse(_grossCtrl.text), widget.action.currency)} '
              '(${DecimalUtils.formatQuantity(DecimalUtils.parse(widget.action.heldQuantityOnExDate))} sh × ${widget.action.amountPerShare}/sh)'
              '${DecimalUtils.parse(_taxCtrl.text) > Decimal.zero ? ' · Tax ${DecimalUtils.formatCurrency(DecimalUtils.parse(_taxCtrl.text), widget.action.currency)}' : ''}',
              style: const TextStyle(fontSize: 13.5),
            ),
          if (_expanded && !isSplit) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _grossCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Gross (${widget.action.currency})',
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _taxCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Tax Withheld',
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Reinvest as DRIP shares'),
              value: _isDrip,
              onChanged: (v) => setState(() => _isDrip = v ?? false),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              if (!isSplit)
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Hide Edit' : 'Adjust Tax / DRIP'),
                ),
              const Spacer(),
              TextButton(
                onPressed: () async {
                  await CorporateActionsService.dismissPendingAction(
                    ref.read(databaseProvider),
                    widget.action.id,
                  );
                },
                child: Text('Dismiss', style: TextStyle(color: pColors.loss)),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: () async {
                  await CorporateActionsService.approvePendingAction(
                    db: ref.read(databaseProvider),
                    action: widget.action,
                    liveFxRates: ref.read(liveFxMapProvider),
                    baseCurrency: ref.read(appSettingsProvider).baseCurrency,
                    overrideGross: DecimalUtils.tryParse(_grossCtrl.text),
                    overrideTax: DecimalUtils.tryParse(_taxCtrl.text),
                    overrideDrip: _isDrip,
                  );
                  ref.invalidate(netWorthSeriesProvider);
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: const Text('Approve'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
