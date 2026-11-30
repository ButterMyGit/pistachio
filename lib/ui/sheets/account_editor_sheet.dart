import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:pistachio/ui/widgets/tag_picker_widget.dart';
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
  ConsumerState<_AccountEditorSheet> createState() =>
      _AccountEditorSheetState();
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
  Set<String> _selectedCategoryIds = {};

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
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _loadExistingCats(e.id));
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
        _selectedCategoryIds = rows.map((r) => r.categoryId).toSet();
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
            sortOrder: Value(widget.existing?.sortOrder ?? 0),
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
    final pColors = PistachioColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: EdgeInsets.fromLTRB(18, 10, 18, bottomInset + 18),
        child: ListView(
          controller: scrollCtrl,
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
                CashewIcons.badge(_iconName, color: _color, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.existing == null ? 'New Account' : 'Edit Account',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Section 1: Account Details Card
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Details',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: pColors.textMuted)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Account Name',
                      hintText: 'e.g. Schwab Roth IRA, Trezor, Gold Vault',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Default Currency'),
                    items: Currencies.popularCodes
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text('$c · ${Currencies.metaOf(c).name}',
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _currency = v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Section 2: Account Type Card (clear visual separation!)
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Type',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: pColors.textMuted)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AccountType.values
                        .where((t) =>
                            t != AccountType.collectiblesBinder ||
                            ref.watch(appSettingsProvider).enablePokemonTracking ||
                            _accountType == AccountType.collectiblesBinder)
                        .map((t) {
                      final selected = _accountType == t;
                      return ChoiceChip(
                        label: Text(t.label),
                        selected: selected,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _accountType = t;
                            if (widget.existing == null) {
                              _iconName = t.defaultIcon;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Section 3: Appearance Card (Color + Clean Modal Icon Grid Picker)
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: pColors.textMuted)),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CashewIcons.badge(_iconName,
                        color: _color, size: 46, borderRadius: 15),
                    title: const Text('Account Icon',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Tap to choose from icon gallery',
                        style:
                            TextStyle(fontSize: 12, color: pColors.textMuted)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final picked = await showCashewIconPickerSheet(
                        context,
                        currentIcon: _iconName,
                        accentColor: _color,
                      );
                      if (picked != null && mounted) {
                        setState(() => _iconName = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: PistachioPalettes.accentColors.map((c) {
                      final sel = c.toARGB32() == _color.toARGB32();
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _color = c);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: sel
                                ? Border.all(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    width: 3,
                                  )
                                : null,
                          ),
                          child: sel
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 18)
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Section 4: Tags Card (shows ONLY applied tags + "+ Add Tag")
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tags',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: pColors.textMuted)),
                  const SizedBox(height: 8),
                  AppliedTagsSection(
                    selectedIds: _selectedCategoryIds,
                    onChanged: (next) =>
                        setState(() => _selectedCategoryIds = next),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Section 5: Advanced Options Card (collapsed cleanly)
            CashewCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text(
                  'Advanced Options (Cost Basis, Dividends)',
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
                    isExpanded: true,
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
                    isExpanded: true,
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
                  TextField(
                    controller: _notesCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: Text(widget.existing == null
                    ? 'Create Account'
                    : 'Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
