import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:uuid/uuid.dart';

Future<Account?> showAccountEditorSheet(
  BuildContext context, {
  Account? existing,
}) {
  return showModalBottomSheet<Account>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AccountEditorSheet(existing: existing),
  );
}

class _AccountEditorSheet extends ConsumerStatefulWidget {
  const _AccountEditorSheet({this.existing});
  final Account? existing;

  @override
  ConsumerState<_AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends ConsumerState<_AccountEditorSheet> {
  final _nameCtrl = TextEditingController();
  final _taxCtrl = TextEditingController(text: '0');
  final _notesCtrl = TextEditingController();

  late AccountType _accountType;
  late String _currency;
  late String _iconName;
  late Color _color;
  late CostBasisMethod _costBasis;
  late DividendBehavior _dividendBehavior;
  late bool _defaultDrip;
  final Set<String> _selectedCategoryIds = {};

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e.name;
      _taxCtrl.text = e.defaultTaxRate;
      _notesCtrl.text = e.notes;
      _accountType = AccountType.fromDb(e.accountType);
      _currency = e.defaultCurrency;
      _iconName = e.iconName;
      _color = Color(e.colorValue);
      _costBasis = CostBasisMethod.fromDb(e.costBasisMethod);
      _dividendBehavior = DividendBehavior.fromDb(e.dividendBehavior);
      _defaultDrip = e.defaultDrip;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExistingCats(e.id));
    } else {
      _accountType = AccountType.brokerage;
      _currency = ref.read(appSettingsProvider).baseCurrency;
      _iconName = _accountType.defaultIcon;
      _color = PistachioPalettes.pistachioGreen;
      _costBasis = CostBasisMethod.fifo;
      _dividendBehavior = DividendBehavior.pendingQueue;
      _defaultDrip = false;
    }
  }

  Future<void> _loadExistingCats(String accountId) async {
    final db = ref.read(databaseProvider);
    final rows = await (db.select(db.accountCategories)
          ..where((t) => t.accountId.equals(accountId)))
        .get();
    if (mounted) {
      setState(() {
        _selectedCategoryIds.addAll(rows.map((r) => r.categoryId));
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taxCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an account name.')),
      );
      return;
    }

    final db = ref.read(databaseProvider);
    final id = widget.existing?.id ?? const Uuid().v4();
    final taxRate = DecimalUtils.toDbString(DecimalUtils.parse(_taxCtrl.text));

    await db.into(db.accounts).insertOnConflictUpdate(
          AccountsCompanion.insert(
            id: id,
            name: name,
            accountType: Value(_accountType.dbValue),
            defaultCurrency: Value(_currency),
            iconName: Value(_iconName),
            colorValue: Value(_color.toARGB32()),
            costBasisMethod: Value(_costBasis.dbValue),
            dividendBehavior: Value(_dividendBehavior.dbValue),
            defaultDrip: Value(_defaultDrip),
            defaultTaxRate: Value(taxRate),
            notes: Value(_notesCtrl.text.trim()),
          ),
        );

    await (db.delete(db.accountCategories)
          ..where((t) => t.accountId.equals(id)))
        .go();
    for (final catId in _selectedCategoryIds) {
      await db.into(db.accountCategories).insertOnConflictUpdate(
            AccountCategoriesCompanion.insert(
              accountId: id,
              categoryId: catId,
            ),
          );
    }

    final saved = await (db.select(db.accounts)..where((t) => t.id.equals(id)))
        .getSingle();
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
                CashewIcons.badge(_iconName, color: _color, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.existing == null ? 'New Investment Account' : 'Edit Account',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Account Name',
                hintText: 'e.g. Schwab Roth IRA, Kraken, Physical Gold Safe',
              ),
            ),
            const SizedBox(height: 14),
            const Text('Account Type', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AccountType.values.map((t) {
                final selected = _accountType == t;
                return ChoiceChip(
                  label: Text(t.label),
                  selected: selected,
                  onSelected: (_) => setState(() {
                    _accountType = t;
                    if (widget.existing == null) {
                      _iconName = t.defaultIcon;
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: const InputDecoration(labelText: 'Default Currency'),
              items: Currencies.popularCodes
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _currency = v);
              },
            ),
            const SizedBox(height: 14),
            const Text('Accent Color', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: PistachioPalettes.accentColors.map((c) {
                final sel = c.toARGB32() == _color.toARGB32();
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: sel
                          ? Border.all(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 3,
                            )
                          : null,
                    ),
                    child: sel
                        ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text('Icon (Cashew Pack)', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: CashewIcons.all.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final icon = CashewIcons.all[idx];
                  final sel = icon == _iconName;
                  return GestureDetector(
                    onTap: () => setState(() => _iconName = icon),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: sel ? _color : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: CashewIcons.badge(icon, color: _color, size: 42),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Advanced Options (Cost Basis, Dividends, Tags)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              children: [
                const SizedBox(height: 6),
                TextField(
                  controller: _taxCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Default Dividend Tax %',
                    suffixText: '%',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<CostBasisMethod>(
                  initialValue: _costBasis,
                  decoration:
                      const InputDecoration(labelText: 'Cost Basis Method'),
                  items: CostBasisMethod.values
                      .map((m) =>
                          DropdownMenuItem(value: m, child: Text(m.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _costBasis = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DividendBehavior>(
                  initialValue: _dividendBehavior,
                  decoration: const InputDecoration(
                      labelText: 'Auto-Dividend Behavior'),
                  items: DividendBehavior.values
                      .map((b) =>
                          DropdownMenuItem(value: b, child: Text(b.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _dividendBehavior = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Default DRIP (Reinvest Dividends)'),
                  value: _defaultDrip,
                  onChanged: (v) => setState(() => _defaultDrip = v),
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final sel = _selectedCategoryIds.contains(cat.id);
                        return CategoryChipBadge(
                          name: cat.name,
                          iconName: cat.iconName,
                          color: Color(cat.colorValue),
                          selected: sel,
                          onTap: () => setState(() {
                            if (sel) {
                              _selectedCategoryIds.remove(cat.id);
                            } else {
                              _selectedCategoryIds.add(cat.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _notesCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(widget.existing == null ? 'Create Account' : 'Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
