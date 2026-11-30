import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/account_detail_screen.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

Future<void> showManageAccountsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _ManageAccountsSheet(),
  );
}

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
    final pColors = PistachioColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${acct.name}?'),
        content: const Text(
          'This will remove the account and all of its transactions permanently.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: pColors.loss),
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
      if (mounted) setState(() => _localOrder = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final settings = ref.watch(appSettingsProvider);
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final liveAccounts = portfolio.accounts.map((s) => s.account).toList();
    final ordered = (_localOrder != null &&
            _localOrder!.length == liveAccounts.length)
        ? _localOrder!
        : liveAccounts;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      minChildSize: 0.45,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'Manage Accounts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => showAccountEditorSheet(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Drag handles to reorder · Tap star for Active default · Tap row to open',
              style: TextStyle(fontSize: 12, color: pColors.textMuted),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ordered.isEmpty
                  ? Center(
                      child: Text('No accounts yet.',
                          style: TextStyle(color: pColors.textMuted)),
                    )
                  : ReorderableListView.builder(
                      scrollController: ctrl,
                      buildDefaultDragHandles: false,
                      itemCount: ordered.length,
                      onReorder: (oldIndex, newIndex) {
                        HapticFeedback.selectionClick();
                        var target = newIndex;
                        if (target > oldIndex) target -= 1;
                        final list = List<Account>.from(ordered);
                        final moved = list.removeAt(oldIndex);
                        list.insert(target, moved);
                        setState(() => _localOrder = list);
                        _persistOrder(list);
                      },
                      itemBuilder: (_, idx) {
                        final acct = ordered[idx];
                        final summary = portfolio.accountById(acct.id);
                        final isDef = settings.defaultAccountId == acct.id ||
                            (settings.defaultAccountId == null && idx == 0);
                        final col = Color(acct.colorValue);
                        return Padding(
                          key: ValueKey(acct.id),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: CashewCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            borderColor:
                                isDef ? col.withValues(alpha: 0.6) : null,
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AccountDetailScreen(accountId: acct.id),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                ReorderableDragStartListener(
                                  index: idx,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Icon(Icons.drag_handle_rounded,
                                        color: pColors.textMuted),
                                  ),
                                ),
                                CashewIcons.badge(acct.iconName,
                                    color: col, size: 36),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        acct.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        summary != null
                                            ? DecimalUtils.formatCurrency(
                                                summary.totalValueBase,
                                                settings.baseCurrency,
                                                privacyMode:
                                                    settings.privacyMode,
                                              )
                                            : acct.defaultCurrency,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: pColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Set as Active Default',
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(appSettingsProvider.notifier)
                                        .setDefaultAccount(acct.id);
                                  },
                                  icon: Icon(
                                    isDef
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: isDef
                                        ? cs.primary
                                        : pColors.textMuted,
                                    size: 21,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit Account',
                                  onPressed: () => showAccountEditorSheet(
                                      context,
                                      existing: acct),
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 20),
                                ),
                                IconButton(
                                  tooltip: 'Delete Account',
                                  onPressed: () => _confirmDelete(acct),
                                  icon: Icon(Icons.delete_outline_rounded,
                                      color: pColors.loss, size: 20),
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
