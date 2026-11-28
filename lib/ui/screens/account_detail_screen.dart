import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class AccountDetailScreen extends ConsumerWidget {
  const AccountDetailScreen({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioProvider);
    final summary = portfolio.accountById(accountId);
    final settings = ref.watch(appSettingsProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final holdingCats = ref.watch(holdingCategoriesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: const Center(child: Text('Account not found.')),
      );
    }

    final acct = summary.account;
    final color = Color(acct.colorValue);
    final catMap = {for (final c in categories) c.id: c};

    return Scaffold(
      appBar: AppBar(
        title: Text(acct.name),
        actions: [
          IconButton(
            tooltip: 'Edit Account',
            onPressed: () => showAccountEditorSheet(context, existing: acct),
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            showQuickEntrySheet(context, initialAccountId: accountId),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Activity'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Account Header Card
          CashewCard(
            borderColor: color.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CashewIcons.badge(acct.iconName, color: color, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AccountType.fromDb(acct.accountType).label,
                            style: TextStyle(
                                color: pColors.textMuted,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5),
                          ),
                          Text(
                            DecimalUtils.formatCurrency(
                              summary.totalValueBase,
                              settings.baseCurrency,
                              privacyMode: settings.privacyMode,
                            ),
                            style: const TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    GainLossBadge(
                      amountBase: summary.unrealizedGainBase,
                      currency: settings.baseCurrency,
                      percent: summary.unrealizedGainPercent,
                      privacyMode: settings.privacyMode,
                    ),
                    CashewPill(
                      label: CostBasisMethod.fromDb(acct.costBasisMethod)
                          .label
                          .split(' ')
                          .first,
                      color: color,
                      compact: true,
                    ),
                    CashewPill(
                      label: DividendBehavior.fromDb(acct.dividendBehavior) ==
                              DividendBehavior.autoPost
                          ? 'Auto-Div'
                          : 'Div Queue',
                      color: pColors.upcoming,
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
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Multi-Currency Cash Balances inside this account
          const CashewSectionHeader(title: 'Cash Balances'),
          if (summary.cashBalances.isEmpty)
            CashewCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Zero cash balance. Tap + Add Activity → Deposit to fund this account.',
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

          // Holdings inside this account
          CashewSectionHeader(
              title: 'Holdings (${summary.holdings.length})'),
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
              final assignedCatIds = holdingCats
                  .where((hc) =>
                      hc.accountId == accountId && hc.assetId == h.asset.id)
                  .map((hc) => hc.categoryId)
                  .toSet();

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CashewCard(
                  onTap: () => _showHoldingInspector(
                    context,
                    ref,
                    h,
                    categories,
                    assignedCatIds,
                    settings,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CashewIcons.badge(cls.defaultIcon,
                              color: color, size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  h.asset.symbol,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 16),
                                ),
                                Text(
                                  '${DecimalUtils.formatQuantity(h.quantity, privacyMode: settings.privacyMode)} ${isMetal ? 'fine oz t' : 'units'} · Avg ${DecimalUtils.formatCurrency(h.averageCostNative, h.asset.currency, privacyMode: settings.privacyMode)}',
                                  style: TextStyle(
                                      fontSize: 12, color: pColors.textMuted),
                                ),
                              ],
                            ),
                          ),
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
              );
            }),
        ],
      ),
    );
  }

  void _showHoldingInspector(
    BuildContext context,
    WidgetRef ref,
    HoldingPosition h,
    List<Category> allCategories,
    Set<String> assignedCatIds,
    AppSettings settings,
  ) {
    final pColors = PistachioColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final selected = Set<String>.from(assignedCatIds);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${h.asset.symbol} · ${h.asset.name}',
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CashewPill(
                        label:
                            'Asset P&L ${DecimalUtils.formatCurrency(h.assetReturnBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}',
                        color: h.assetReturnBase >= Decimal.zero
                            ? pColors.gain
                            : pColors.loss,
                      ),
                      CashewPill(
                        label:
                            'FX Impact ${DecimalUtils.formatCurrency(h.fxImpactBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}',
                        color: h.fxImpactBase >= Decimal.zero
                            ? pColors.upcoming
                            : pColors.warning,
                      ),
                      if (h.realizedGainBase != Decimal.zero)
                        CashewPill(
                          label:
                              'Realized ${DecimalUtils.formatCurrency(h.realizedGainBase, settings.baseCurrency, showSign: true, privacyMode: settings.privacyMode)}',
                          color: h.realizedGainBase >= Decimal.zero
                              ? pColors.gain
                              : pColors.loss,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Custom Categories / Tags',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allCategories.map((cat) {
                      final isSel = selected.contains(cat.id);
                      return CategoryChipBadge(
                        name: cat.name,
                        iconName: cat.iconName,
                        color: Color(cat.colorValue),
                        selected: isSel,
                        onTap: () async {
                          final db = ref.read(databaseProvider);
                          if (isSel) {
                            await (db.delete(db.holdingCategories)
                                  ..where((t) =>
                                      t.accountId.equals(accountId) &
                                      t.assetId.equals(h.asset.id) &
                                      t.categoryId.equals(cat.id)))
                                .go();
                            assignedCatIds.remove(cat.id);
                          } else {
                            await db
                                .into(db.holdingCategories)
                                .insertOnConflictUpdate(
                                  HoldingCategoriesCompanion.insert(
                                    accountId: accountId,
                                    assetId: h.asset.id,
                                    categoryId: cat.id,
                                  ),
                                );
                            assignedCatIds.add(cat.id);
                          }
                          setSheetState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text('Open Tax Lots (${h.openLots.length})',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...h.openLots.map((lot) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${DateFormat('MMM d, yyyy').format(lot.acquiredAt)} · '
                          '${DecimalUtils.formatQuantity(lot.remainingQuantity, privacyMode: settings.privacyMode)} units',
                        ),
                        subtitle: Text(
                          'Unit Cost: ${DecimalUtils.formatCurrency(DecimalUtils.rationalToDecimal(lot.unitCostNative, scale: 4), lot.currency, privacyMode: settings.privacyMode)} · FX ${lot.fxRateAtAcquisition}',
                        ),
                        trailing: Text(
                          DecimalUtils.formatCurrency(
                            lot.costBasisBase,
                            settings.baseCurrency,
                            privacyMode: settings.privacyMode,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      )),
                  if (AssetClass.fromDb(h.asset.assetClass) ==
                      AssetClass.equity) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showSectorOverrideDialog(ctx, ref, h.asset),
                      icon: const Icon(Icons.pie_chart_outline_rounded),
                      label: const Text('Edit Sector / ETF Look-Through Weights'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSectorOverrideDialog(
    BuildContext context,
    WidgetRef ref,
    Asset asset,
  ) async {
    var selectedSector =
        asset.sector.isNotEmpty ? asset.sector : FinancialSectors.gicsSectors.first;
    final jsonCtrl = TextEditingController(text: asset.sectorWeightsJson ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${asset.symbol} Sector Metadata'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: FinancialSectors.gicsSectors.contains(selectedSector)
                    ? selectedSector
                    : FinancialSectors.gicsSectors.first,
                decoration: const InputDecoration(labelText: 'Primary GICS Sector'),
                items: FinancialSectors.gicsSectors
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) selectedSector = v;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: jsonCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'ETF Look-Through Weights JSON (optional)',
                  hintText: '{"Technology": 31.5, "Healthcare": 12.0}',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final rawJson = jsonCtrl.text.trim();
              if (rawJson.isNotEmpty) {
                try {
                  jsonDecode(rawJson);
                } catch (_) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Invalid JSON format.')),
                  );
                  return;
                }
              }
              final db = ref.read(databaseProvider);
              await (db.update(db.assets)..where((t) => t.id.equals(asset.id)))
                  .write(
                AssetsCompanion(
                  sector: Value(selectedSector),
                  sectorWeightsJson:
                      Value(rawJson.isEmpty ? null : rawJson),
                  manualSectorOverride: const Value(true),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
