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
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:uuid/uuid.dart';

Future<bool?> showQuickEntrySheet(
  BuildContext context, {
  String? initialAccountId,
  ActivityType? initialType,
  Asset? initialAsset,
  Activity? existingActivity,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _QuickEntrySheet(
      initialAccountId: initialAccountId,
      initialType: initialType,
      initialAsset: initialAsset,
      existingActivity: existingActivity,
    ),
  );
}

enum _FieldEdited { quantity, unitPrice, cashAmount }

class _QuickEntrySheet extends ConsumerStatefulWidget {
  const _QuickEntrySheet({
    this.initialAccountId,
    this.initialType,
    this.initialAsset,
    this.existingActivity,
  });

  final String? initialAccountId;
  final ActivityType? initialType;
  final Asset? initialAsset;
  final Activity? existingActivity;

  @override
  ConsumerState<_QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends ConsumerState<_QuickEntrySheet> {
  final _qtyCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _cashCtrl = TextEditingController();
  final _counterQtyCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _taxCtrl = TextEditingController(text: '0');
  final _fxCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();
  final _metalWeightCtrl = TextEditingController();
  final _metalPurityCtrl = TextEditingController(text: '0.9999');

  late ActivityType _type;
  String? _accountId;
  String? _counterpartyAccountId;
  Asset? _asset;
  Asset? _counterpartyAsset;
  late String _currency;
  String _counterpartyCurrency = 'EUR';
  late DateTime _timestamp;
  bool _isDrip = false;
  MetalWeightUnit _metalUnit = MetalWeightUnit.troyOz;
  bool _fetchingPrice = false;
  bool _showMoreTypes = false;
  bool _showDetails = false;
  final List<_FieldEdited> _editOrder = [];
  final Set<String> _selectedCategoryIds = {};
  final Set<String> _selectedLotIds = {};
  bool _suppressListeners = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existingActivity;
    final accounts = ref.read(accountsStreamProvider).valueOrNull ?? [];
    final assets = ref.read(assetsStreamProvider).valueOrNull ?? [];
    final baseCur = ref.read(appSettingsProvider).baseCurrency;

    if (e != null) {
      _type = ActivityType.fromDb(e.activityType);
      _accountId = e.accountId;
      _counterpartyAccountId = e.counterpartyAccountId;
      _asset = assets.where((a) => a.id == e.assetId).firstOrNull;
      _counterpartyAsset =
          assets.where((a) => a.id == e.counterpartyAssetId).firstOrNull;
      _currency = e.currency;
      _counterpartyCurrency = e.counterpartyCurrency ?? baseCur;
      _timestamp = e.timestamp;
      _qtyCtrl.text = e.quantity == '0' ? '' : e.quantity;
      _priceCtrl.text = e.unitPrice == '0' ? '' : e.unitPrice;
      _cashCtrl.text = e.cashAmount == '0' ? '' : e.cashAmount;
      _counterQtyCtrl.text =
          e.counterpartyQuantity == '0' ? '' : e.counterpartyQuantity;
      _feeCtrl.text = e.fee;
      _taxCtrl.text = e.tax;
      _fxCtrl.text = e.fxRateToBase;
      _isDrip = e.isDrip;
      _notesCtrl.text = e.notes;
      if (e.metalWeight != null) _metalWeightCtrl.text = e.metalWeight!;
      if (e.metalWeightUnit != null) {
        _metalUnit = MetalWeightUnit.fromDb(e.metalWeightUnit);
      }
      if (e.metalPurity != null) _metalPurityCtrl.text = e.metalPurity!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadExistingCats(e.id));
    } else {
      _type = widget.initialType ?? ActivityType.buy;
      _accountId = widget.initialAccountId ??
          (accounts.isNotEmpty ? accounts.first.id : null);
      _asset = widget.initialAsset;
      final acct = accounts.where((a) => a.id == _accountId).firstOrNull;
      _currency = _asset?.currency ?? acct?.defaultCurrency ?? baseCur;
      _timestamp = DateTime.now();
      _syncFxForCurrency(_currency);
    }
  }

  Future<void> _loadExistingCats(String actId) async {
    final db = ref.read(databaseProvider);
    final rows = await (db.select(db.activityCategories)
          ..where((t) => t.activityId.equals(actId)))
        .get();
    if (mounted) {
      setState(() => _selectedCategoryIds.addAll(rows.map((r) => r.categoryId)));
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _cashCtrl.dispose();
    _counterQtyCtrl.dispose();
    _feeCtrl.dispose();
    _taxCtrl.dispose();
    _fxCtrl.dispose();
    _notesCtrl.dispose();
    _metalWeightCtrl.dispose();
    _metalPurityCtrl.dispose();
    super.dispose();
  }

  void _syncFxForCurrency(String cur) {
    final base = ref.read(appSettingsProvider).baseCurrency;
    final liveFx = ref.read(liveFxMapProvider);
    final fx = AccountingEngine.resolveFxRate(cur, base, liveFx);
    _fxCtrl.text = DecimalUtils.toDbString(fx);
  }

  bool get _isMetalAsset =>
      _asset != null &&
      AssetClass.fromDb(_asset!.assetClass) == AssetClass.preciousMetal;

  bool get _needsAsset {
    return switch (_type) {
      ActivityType.buy ||
      ActivityType.sell ||
      ActivityType.dividend ||
      ActivityType.split =>
        true,
      _ => false,
    };
  }

  bool get _supportsOptionalAsset {
    return switch (_type) {
      ActivityType.transferInternal ||
      ActivityType.transferExternalIn ||
      ActivityType.transferExternalOut ||
      ActivityType.fundConversion ||
      ActivityType.interest ||
      ActivityType.fee =>
        true,
      _ => false,
    };
  }

  bool get _usesTriSolver {
    if (_type == ActivityType.buy || _type == ActivityType.sell) return true;
    if (_type == ActivityType.dividend && _isDrip) return true;
    if ((_type == ActivityType.transferExternalIn ||
            _type == ActivityType.transferExternalOut) &&
        _asset != null) {
      return true;
    }
    return false;
  }

  void _onTriFieldChanged(_FieldEdited field) {
    if (_suppressListeners || !_usesTriSolver) return;
    _editOrder.remove(field);
    _editOrder.add(field);
    if (_editOrder.length > 2) _editOrder.removeAt(0);

    final qty = DecimalUtils.tryParse(_qtyCtrl.text);
    final price = DecimalUtils.tryParse(_priceCtrl.text);
    final cash = DecimalUtils.tryParse(_cashCtrl.text);

    _suppressListeners = true;
    if (_editOrder.length == 2) {
      final hasQty = _editOrder.contains(_FieldEdited.quantity);
      final hasPrice = _editOrder.contains(_FieldEdited.unitPrice);
      final hasCash = _editOrder.contains(_FieldEdited.cashAmount);

      if (hasQty && hasPrice && qty != null && price != null && qty > Decimal.zero && price > Decimal.zero) {
        final solvedCash = DecimalUtils.quantizeCash(qty * price, _currency);
        _cashCtrl.text = DecimalUtils.toDbString(solvedCash);
      } else if (hasCash && hasPrice && cash != null && price != null && price > Decimal.zero && cash > Decimal.zero) {
        final solvedQty = DecimalUtils.div(cash, price, scale: 8);
        _qtyCtrl.text = DecimalUtils.toDbString(solvedQty);
      } else if (hasQty && hasCash && qty != null && cash != null && qty > Decimal.zero && cash > Decimal.zero) {
        final solvedPrice = DecimalUtils.div(cash, qty, scale: 6);
        _priceCtrl.text = DecimalUtils.toDbString(solvedPrice);
      }
    }
    _suppressListeners = false;
    setState(() {});
  }

  void _recalcMetalFineOz() {
    final weight = DecimalUtils.tryParse(_metalWeightCtrl.text);
    final purity = DecimalUtils.tryParse(_metalPurityCtrl.text);
    if (weight != null &&
        weight > Decimal.zero &&
        purity != null &&
        purity > Decimal.zero) {
      final fineOz = PreciousMetals.toFineTroyOunces(
        weight: weight,
        unit: _metalUnit,
        purity: purity,
      );
      _suppressListeners = true;
      _qtyCtrl.text = DecimalUtils.toDbString(fineOz);
      _suppressListeners = false;
      _onTriFieldChanged(_FieldEdited.quantity);
    } else {
      setState(() {});
    }
  }

  Future<void> _fetchHistoricalPrice() async {
    if (_asset == null) return;
    setState(() => _fetchingPrice = true);
    try {
      final svc = MarketDataService();
      final price = await svc.fetchHistoricalPriceOnDate(_asset!, _timestamp);
      if (price != null && price > Decimal.zero && mounted) {
        _priceCtrl.text = DecimalUtils.toDbString(price);
        _onTriFieldChanged(_FieldEdited.unitPrice);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Fetched ${_asset!.symbol} price: ${DecimalUtils.formatCurrency(price, _currency)}',
            ),
          ),
        );
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _fetchingPrice = false);
    }
  }

  HoldingPosition? _currentHolding() {
    if (_accountId == null || _asset == null) return null;
    final snap = ref.read(portfolioProvider);
    for (final h in snap.holdings) {
      if (h.accountId == _accountId && h.asset.id == _asset!.id) return h;
    }
    return null;
  }

  Activity _buildCandidateActivity(String id) {
    final qty = DecimalUtils.parse(_qtyCtrl.text).abs();
    final cQty = DecimalUtils.parse(_counterQtyCtrl.text).abs();
    final price = DecimalUtils.parse(_priceCtrl.text).abs();
    final cash = DecimalUtils.quantizeCash(
      DecimalUtils.parse(_cashCtrl.text).abs(),
      _currency,
    );
    final fee = DecimalUtils.quantizeCash(
      DecimalUtils.parse(_feeCtrl.text).abs(),
      _currency,
    );
    final tax = DecimalUtils.quantizeCash(
      DecimalUtils.parse(_taxCtrl.text).abs(),
      _currency,
    );
    final fx = DecimalUtils.parse(_fxCtrl.text, fallback: Decimal.one);

    return Activity(
      id: id,
      accountId: _accountId ?? '',
      counterpartyAccountId:
          _type == ActivityType.transferInternal ? _counterpartyAccountId : null,
      assetId: _asset?.id,
      counterpartyAssetId:
          _type == ActivityType.fundConversion ? _counterpartyAsset?.id : null,
      activityType: _type.dbValue,
      timestamp: _timestamp,
      quantity: DecimalUtils.toDbString(qty),
      counterpartyQuantity: DecimalUtils.toDbString(cQty),
      unitPrice: DecimalUtils.toDbString(price),
      cashAmount: DecimalUtils.toDbString(cash),
      currency: _currency,
      counterpartyCurrency: (_type == ActivityType.fundConversion ||
              _type == ActivityType.transferInternal)
          ? _counterpartyCurrency
          : null,
      fxRateToBase: DecimalUtils.toDbString(fx > Decimal.zero ? fx : Decimal.one),
      fee: DecimalUtils.toDbString(fee),
      tax: DecimalUtils.toDbString(tax),
      taxRate: null,
      isDrip: _type == ActivityType.dividend && _isDrip,
      metalWeight: _isMetalAsset && _metalWeightCtrl.text.trim().isNotEmpty
          ? DecimalUtils.toDbString(DecimalUtils.parse(_metalWeightCtrl.text))
          : null,
      metalWeightUnit: _isMetalAsset ? _metalUnit.dbValue : null,
      metalPurity: _isMetalAsset && _metalPurityCtrl.text.trim().isNotEmpty
          ? DecimalUtils.toDbString(DecimalUtils.parse(_metalPurityCtrl.text))
          : null,
      specificLotIdsJson:
          _selectedLotIds.isNotEmpty ? jsonEncode(_selectedLotIds.toList()) : null,
      externalRef: widget.existingActivity?.externalRef,
      dedupeHash: widget.existingActivity?.dedupeHash,
      source: widget.existingActivity?.source ?? 'manual',
      notes: _notesCtrl.text.trim(),
      createdAt: widget.existingActivity?.createdAt ?? DateTime.now(),
    );
  }

  Future<void> _save({bool autoFundShortfall = false}) async {
    if (_accountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create or select an account first.')),
      );
      return;
    }
    if (_needsAsset && _asset == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select an asset for ${_type.label}.')),
      );
      return;
    }
    if (_type == ActivityType.transferInternal &&
        (_counterpartyAccountId == null || _counterpartyAccountId == _accountId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a different destination account.')),
      );
      return;
    }

    const uuid = Uuid();
    final id = widget.existingActivity?.id ?? uuid.v4();
    final candidate = _buildCandidateActivity(id);
    final allActs = ref.read(activitiesStreamProvider).valueOrNull ?? [];
    final validation = AccountingEngine.validateActivityCashImpact(
      existingActivities: allActs,
      candidate: candidate,
    );

    if (!validation.isValid && !autoFundShortfall) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validation.message ?? 'Insufficient cash.')),
      );
      return;
    }

    final db = ref.read(databaseProvider);

    // If user clicked "Auto-add shortfall deposit & save", atomically insert
    // the exact quantized cash deposit 1 second before this activity!
    if (!validation.isValid && autoFundShortfall && validation.shortfall > Decimal.zero) {
      await db.into(db.activities).insert(
            ActivitiesCompanion.insert(
              id: uuid.v4(),
              accountId: _accountId!,
              activityType: ActivityType.deposit.dbValue,
              timestamp: _timestamp.subtract(const Duration(seconds: 1)),
              cashAmount: Value(DecimalUtils.toDbString(validation.shortfall)),
              currency: Value(_currency),
              fxRateToBase: Value(candidate.fxRateToBase),
              notes: Value('Auto-deposit to cover ${_type.label}'),
            ),
          );
    }

    await db.into(db.activities).insertOnConflictUpdate(
          ActivitiesCompanion.insert(
            id: candidate.id,
            accountId: candidate.accountId,
            counterpartyAccountId: Value(candidate.counterpartyAccountId),
            assetId: Value(candidate.assetId),
            counterpartyAssetId: Value(candidate.counterpartyAssetId),
            activityType: candidate.activityType,
            timestamp: candidate.timestamp,
            quantity: Value(candidate.quantity),
            counterpartyQuantity: Value(candidate.counterpartyQuantity),
            unitPrice: Value(candidate.unitPrice),
            cashAmount: Value(candidate.cashAmount),
            currency: Value(candidate.currency),
            counterpartyCurrency: Value(candidate.counterpartyCurrency),
            fxRateToBase: Value(candidate.fxRateToBase),
            fee: Value(candidate.fee),
            tax: Value(candidate.tax),
            isDrip: Value(candidate.isDrip),
            metalWeight: Value(candidate.metalWeight),
            metalWeightUnit: Value(candidate.metalWeightUnit),
            metalPurity: Value(candidate.metalPurity),
            specificLotIdsJson: Value(candidate.specificLotIdsJson),
            externalRef: Value(candidate.externalRef),
            dedupeHash: Value(candidate.dedupeHash),
            source: Value(candidate.source),
            notes: Value(candidate.notes),
          ),
        );

    await (db.delete(db.activityCategories)
          ..where((t) => t.activityId.equals(id)))
        .go();
    for (final catId in _selectedCategoryIds) {
      await db.into(db.activityCategories).insertOnConflictUpdate(
            ActivityCategoriesCompanion.insert(
              activityId: id,
              categoryId: catId,
            ),
          );
    }

    ref.invalidate(netWorthSeriesProvider);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _pickAsset({bool isCounterparty = false}) async {
    final chosen = await showModalBottomSheet<Asset>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _AssetPickerSheet(),
    );
    if (chosen != null && mounted) {
      setState(() {
        if (isCounterparty) {
          _counterpartyAsset = chosen;
          _counterpartyCurrency = chosen.currency;
        } else {
          _asset = chosen;
          _currency = chosen.currency;
          _syncFxForCurrency(_currency);
          if (AssetClass.fromDb(chosen.assetClass) == AssetClass.preciousMetal) {
            _metalPurityCtrl.text = chosen.defaultPurity;
            _metalUnit = MetalWeightUnit.fromDb(chosen.defaultWeightUnit);
          }
          // Pre-fill live cached quote if available
          final quote = ref.read(quotesMapProvider)[chosen.symbol.toUpperCase()];
          if (quote != null && _priceCtrl.text.isEmpty) {
            _priceCtrl.text = quote.price;
            _onTriFieldChanged(_FieldEdited.unitPrice);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final allActs = ref.watch(activitiesStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final inset = MediaQuery.of(context).viewInsets.bottom;

    if (accounts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyStateCard(
          iconName: 'investment.png',
          title: 'Create an Account First',
          subtitle:
              'Add a brokerage, Roth IRA, Kraken exchange, or physical vault account before recording activities.',
          buttonLabel: 'Add Account',
          onButtonTap: () async {
            final created = await showAccountEditorSheet(context);
            if (created != null && mounted) {
              setState(() {
                _accountId = created.id;
                _currency = created.defaultCurrency;
              });
            }
          },
        ),
      );
    }

    final currentAccount =
        accounts.where((a) => a.id == _accountId).firstOrNull ?? accounts.first;
    _accountId ??= currentAccount.id;

    final holding = _currentHolding();
    final candidate = _buildCandidateActivity(widget.existingActivity?.id ?? 'preview');
    final cashValidation = AccountingEngine.validateActivityCashImpact(
      existingActivities: allActs,
      candidate: candidate,
    );

    final spotQuote = _asset != null
        ? ref.watch(quotesMapProvider)[_asset!.symbol.toUpperCase()]
        : null;
    final liveSpot =
        spotQuote != null ? DecimalUtils.tryParse(spotQuote.price) : null;
    final fineOz = DecimalUtils.tryParse(_qtyCtrl.text) ?? Decimal.zero;
    final meltNow = (_isMetalAsset && liveSpot != null && fineOz > Decimal.zero)
        ? DecimalUtils.quantizeCash(fineOz * liveSpot, _currency)
        : null;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, inset + 16),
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
                Text(
                  widget.existingActivity == null
                      ? 'Add Activity'
                      : 'Edit Activity',
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (widget.existingActivity != null)
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: pColors.loss),
                    onPressed: () async {
                      final db = ref.read(databaseProvider);
                      await (db.delete(db.activities)
                            ..where((t) => t.id.equals(widget.existingActivity!.id)))
                          .go();
                      ref.invalidate(netWorthSeriesProvider);
                      if (context.mounted) Navigator.pop(context, true);
                    },
                  ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 1. Clean 5-Action Cashew Mode Selector (Buy, Sell, Transfer, Earn, Cash) + optional More
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Buy'),
                  selected: _type == ActivityType.buy,
                  onSelected: (_) => setState(() {
                    _type = ActivityType.buy;
                    _editOrder.clear();
                  }),
                ),
                ChoiceChip(
                  label: const Text('Sell'),
                  selected: _type == ActivityType.sell,
                  onSelected: (_) => setState(() {
                    _type = ActivityType.sell;
                    _editOrder.clear();
                  }),
                ),
                ChoiceChip(
                  label: const Text('Transfer'),
                  selected: _type == ActivityType.transferInternal,
                  onSelected: (_) => setState(() {
                    _type = ActivityType.transferInternal;
                    _editOrder.clear();
                  }),
                ),
                ChoiceChip(
                  label: const Text('Earn'),
                  selected: _type == ActivityType.dividend ||
                      _type == ActivityType.interest,
                  onSelected: (_) => setState(() {
                    _type = ActivityType.dividend;
                    _editOrder.clear();
                  }),
                ),
                ChoiceChip(
                  label: const Text('Cash'),
                  selected: _type == ActivityType.deposit ||
                      _type == ActivityType.withdrawal,
                  onSelected: (_) => setState(() {
                    _type = ActivityType.deposit;
                    _asset = null;
                    _editOrder.clear();
                  }),
                ),
                ActionChip(
                  label: Text(_showMoreTypes ? 'Less ▴' : 'More ▾'),
                  onPressed: () =>
                      setState(() => _showMoreTypes = !_showMoreTypes),
                ),
              ],
            ),
            if (_type == ActivityType.dividend ||
                _type == ActivityType.interest) ...[
              const SizedBox(height: 8),
              SegmentedButton<ActivityType>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(
                      value: ActivityType.dividend, label: Text('Dividend')),
                  ButtonSegment(
                      value: ActivityType.interest,
                      label: Text('Interest / Staking')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ],
            if (_type == ActivityType.deposit ||
                _type == ActivityType.withdrawal) ...[
              const SizedBox(height: 8),
              SegmentedButton<ActivityType>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(
                      value: ActivityType.deposit, label: Text('Deposit In')),
                  ButtonSegment(
                      value: ActivityType.withdrawal,
                      label: Text('Withdraw Out')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ],
            if (_showMoreTypes) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: const [
                  ActivityType.transferExternalIn,
                  ActivityType.transferExternalOut,
                  ActivityType.fundConversion,
                  ActivityType.split,
                  ActivityType.fee,
                  ActivityType.tax,
                  ActivityType.credit,
                ].map((t) {
                  return ChoiceChip(
                    label: Text(t.label, style: const TextStyle(fontSize: 12)),
                    selected: _type == t,
                    onSelected: (_) => setState(() {
                      _type = t;
                      _editOrder.clear();
                    }),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),

            // 2. Account + Date row
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    initialValue: _accountId,
                    decoration: const InputDecoration(labelText: 'Account'),
                    items: accounts
                        .map((a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(a.name, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final acct = accounts.firstWhere((a) => a.id == v);
                        setState(() {
                          _accountId = v;
                          if (_asset == null) {
                            _currency = acct.defaultCurrency;
                            _syncFxForCurrency(_currency);
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _timestamp,
                        firstDate: DateTime(1980),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() {
                          _timestamp = DateTime(
                            picked.year,
                            picked.month,
                            picked.day,
                            _timestamp.hour,
                            _timestamp.minute,
                          );
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Date'),
                      child: Text(DateFormat('MMM d, yy').format(_timestamp)),
                    ),
                  ),
                ),
              ],
            ),

            if (_type == ActivityType.transferInternal) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _counterpartyAccountId,
                decoration:
                    const InputDecoration(labelText: 'Destination Account'),
                items: accounts
                    .where((a) => a.id != _accountId)
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() => _counterpartyAccountId = v),
              ),
            ],

            // 3. Asset selector
            if (_needsAsset || _supportsOptionalAsset) ...[
              const SizedBox(height: 12),
              CashewCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => _pickAsset(),
                child: Row(
                  children: [
                    CashewIcons.badge(
                      _asset != null
                          ? AssetClass.fromDb(_asset!.assetClass).defaultIcon
                          : 'charts.png',
                      color: Theme.of(context).colorScheme.primary,
                      size: 38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _asset != null
                                ? '${_asset!.symbol} · ${_asset!.name}'
                                : (_needsAsset
                                    ? 'Select Asset (Stock, ETF, Metal, Crypto)'
                                    : 'Asset (optional — leave empty for Cash)'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (holding != null)
                            Text(
                              'Held: ${DecimalUtils.formatQuantity(holding.quantity)} ${_isMetalAsset ? 'fine oz' : 'units'}',
                              style: TextStyle(
                                  fontSize: 12, color: pColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                    if (_asset != null && !_needsAsset)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => setState(() => _asset = null),
                      )
                    else
                      const Icon(Icons.search_rounded),
                  ],
                ),
              ),
            ],

            // 3b. Counterparty Asset / Currency for Fund/FX Conversion
            if (_type == ActivityType.fundConversion) ...[
              const SizedBox(height: 10),
              if (_asset != null)
                CashewCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () => _pickAsset(isCounterparty: true),
                  child: Row(
                    children: [
                      const Icon(Icons.swap_horiz_rounded),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _counterpartyAsset != null
                              ? 'Into: ${_counterpartyAsset!.symbol} · ${_counterpartyAsset!.name}'
                              : 'Select Target Asset (for Swap / Conversion)',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const Icon(Icons.search_rounded),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _counterQtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: _asset != null
                            ? 'Received Quantity'
                            : 'Converted Amount',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _counterpartyCurrency,
                      decoration:
                          const InputDecoration(labelText: 'Target Currency'),
                      items: Currencies.popularCodes
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _counterpartyCurrency = v);
                      },
                    ),
                  ),
                ],
              ),
            ],

            // 4. Precious Metals Weight & Purity Helper
            if (_isMetalAsset &&
                (_type == ActivityType.buy ||
                    _type == ActivityType.transferExternalIn)) ...[
              const SizedBox(height: 12),
              CashewCard(
                color: pColors.gold.withValues(alpha: 0.12),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.scale_rounded, size: 18, color: pColors.gold),
                        const SizedBox(width: 6),
                        const Text(
                          'Physical Metal Weight & Purity',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _metalWeightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Gross Weight'),
                            onChanged: (_) => _recalcMetalFineOz(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<MetalWeightUnit>(
                            initialValue: _metalUnit,
                            decoration: const InputDecoration(labelText: 'Unit'),
                            items: MetalWeightUnit.values
                                .map((u) => DropdownMenuItem(
                                    value: u, child: Text(u.shortLabel)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                _metalUnit = v;
                                _recalcMetalFineOz();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _metalPurityCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Purity'),
                            onChanged: (_) => _recalcMetalFineOz(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 32,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: PreciousMetals.presets.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final preset = PreciousMetals.presets[idx];
                          return ActionChip(
                            label: Text(preset.label,
                                style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              _metalPurityCtrl.text = preset.fineness;
                              _recalcMetalFineOz();
                            },
                          );
                        },
                      ),
                    ),
                    if (meltNow != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Fine Weight: ${DecimalUtils.formatQuantity(fineOz, maxDecimals: 6)} oz t · Live Spot Melt: ${DecimalUtils.formatCurrency(meltNow, _currency)}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            // 5. Dividend DRIP toggle
            if (_type == ActivityType.dividend) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('DRIP (Reinvested into Shares)'),
                subtitle: const Text(
                    'Creates a fractional share lot with zero net cash change'),
                value: _isDrip,
                onChanged: (v) => setState(() => _isDrip = v),
              ),
            ],

            // 6. Tri-Field Auto-Solver OR Split Ratio OR Cash-only input
            const SizedBox(height: 12),
            if (_type == ActivityType.split)
              TextField(
                controller: _qtyCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Split Ratio (e.g. 4 for 4-for-1, 0.1 for 1-for-10)',
                ),
              )
            else ...[
              if (_usesTriSolver ||
                  (_asset != null &&
                      (_type == ActivityType.transferInternal ||
                          _type == ActivityType.interest ||
                          _type == ActivityType.fundConversion))) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: _isMetalAsset
                              ? 'Fine Troy Oz'
                              : 'Quantity (Fractional OK)',
                          suffixIcon: (holding != null &&
                                  (_type == ActivityType.sell ||
                                      _type == ActivityType.transferInternal ||
                                      _type == ActivityType.transferExternalOut ||
                                      _type == ActivityType.fundConversion))
                              ? TextButton(
                                  onPressed: () {
                                    _qtyCtrl.text =
                                        DecimalUtils.toDbString(holding.quantity);
                                    _onTriFieldChanged(_FieldEdited.quantity);
                                  },
                                  child: const Text('MAX',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                )
                              : null,
                        ),
                        onChanged: (_) =>
                            _onTriFieldChanged(_FieldEdited.quantity),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Unit Price ($_currency)',
                          suffixIcon: _asset != null
                              ? IconButton(
                                  tooltip: 'Fetch price for selected date',
                                  onPressed:
                                      _fetchingPrice ? null : _fetchHistoricalPrice,
                                  icon: _fetchingPrice
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.cloud_download_rounded,
                                          size: 20),
                                )
                              : null,
                        ),
                        onChanged: (_) =>
                            _onTriFieldChanged(_FieldEdited.unitPrice),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _cashCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: _usesTriSolver
                            ? 'Total Settlement Cash ($_currency)'
                            : 'Amount ($_currency)',
                        helperText: _usesTriSolver
                            ? 'Exact cash leg — prevents fractional dust'
                            : null,
                      ),
                      onChanged: (_) =>
                          _onTriFieldChanged(_FieldEdited.cashAmount),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _currency,
                      decoration: const InputDecoration(labelText: 'Currency'),
                      items: Currencies.popularCodes
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _currency = v;
                            _syncFxForCurrency(v);
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],

            // 7. Specific Lot Picker (when account uses Specific Lot & selling)
            if (_type == ActivityType.sell &&
                CostBasisMethod.fromDb(currentAccount.costBasisMethod) ==
                    CostBasisMethod.specificLot &&
                holding != null &&
                holding.openLots.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Select Specific Tax Lots',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: holding.openLots.map((lot) {
                  final sel = _selectedLotIds.contains(lot.lotId);
                  return FilterChip(
                    selected: sel,
                    label: Text(
                      '${DateFormat('MMM d, yy').format(lot.acquiredAt)} · '
                      '${DecimalUtils.formatQuantity(lot.remainingQuantity)} @ '
                      '${DecimalUtils.formatCurrency(DecimalUtils.rationalToDecimal(lot.unitCostNative, scale: 4), lot.currency)}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _selectedLotIds.add(lot.lotId);
                      } else {
                        _selectedLotIds.remove(lot.lotId);
                      }
                    }),
                  );
                }).toList(),
              ),
            ],

            // 8. Collapsible Optional Details (Fee, Tax, FX, Categories, Notes)
            const SizedBox(height: 10),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              initiallyExpanded: _showDetails ||
                  _currency != ref.read(appSettingsProvider).baseCurrency ||
                  _feeCtrl.text != '0' ||
                  _taxCtrl.text != '0' ||
                  _notesCtrl.text.isNotEmpty,
              onExpansionChanged: (v) => _showDetails = v,
              title: Text(
                'Optional Details (Fee, Tax, FX, Tags, Notes)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: pColors.textMuted,
                ),
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _feeCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Fee'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _taxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(labelText: 'Tax'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _fxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText:
                              'FX → ${ref.read(appSettingsProvider).baseCurrency}',
                        ),
                      ),
                    ),
                  ],
                ),
                if (categories.isNotEmpty) ...[
                  const SizedBox(height: 12),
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
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                ),
                const SizedBox(height: 6),
              ],
            ),

            // 9. Double-Entry Live Cash Guard Banner
            const SizedBox(height: 10),
            CashewCard(
              color: cashValidation.isValid
                  ? pColors.gain.withValues(alpha: 0.12)
                  : pColors.loss.withValues(alpha: 0.14),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    cashValidation.isValid
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    color: cashValidation.isValid ? pColors.gain : pColors.loss,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cashValidation.isValid
                              ? '${currentAccount.name} $_currency Cash: '
                                  '${DecimalUtils.formatCurrency(cashValidation.availableCash, _currency)} → '
                                  '${DecimalUtils.formatCurrency(cashValidation.resultingCash, _currency)}'
                              : 'Insufficient $_currency Cash (Shortfall: ${DecimalUtils.formatCurrency(cashValidation.shortfall, _currency)})',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: cashValidation.isValid
                                ? pColors.gain
                                : pColors.loss,
                          ),
                        ),
                        if (!cashValidation.isValid)
                          const Text(
                            r'Tap below to auto-add the exact deposit so cash stays at $0.00.',
                            style: TextStyle(fontSize: 11.5),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 11. Save buttons
            if (!cashValidation.isValid)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _save(autoFundShortfall: true),
                  icon: const Icon(Icons.add_card_rounded),
                  label: Text(
                    'Auto-Deposit ${DecimalUtils.formatCurrency(cashValidation.shortfall, _currency)} & Save',
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _save(),
                  child: Text(widget.existingActivity == null
                      ? 'Save ${_type.label}'
                      : 'Update Activity'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AssetPickerSheet extends ConsumerStatefulWidget {
  const _AssetPickerSheet();

  @override
  ConsumerState<_AssetPickerSheet> createState() => _AssetPickerSheetState();
}

class _AssetPickerSheetState extends ConsumerState<_AssetPickerSheet> {
  final _searchCtrl = TextEditingController();
  List<SymbolSearchResult> _remoteResults = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String q) async {
    setState(() => _searching = true);
    final res = await MarketDataService().searchSymbols(q);
    if (mounted) {
      setState(() {
        _remoteResults = res;
        _searching = false;
      });
    }
  }

  Future<void> _selectOrCreate(SymbolSearchResult item) async {
    final db = ref.read(databaseProvider);
    final existing = await db.findAssetBySymbol(item.symbol);
    if (existing != null) {
      if (mounted) Navigator.pop(context, existing);
      return;
    }

    final id = const Uuid().v4();
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: id,
            symbol: item.symbol.toUpperCase(),
            name: item.name,
            assetClass: item.assetClass.dbValue,
            subType: Value(item.subType.dbValue),
            currency: Value(item.currency),
            exchange: Value(item.exchange),
            metalCode: Value(item.metalCode),
            coingeckoId: Value(item.coingeckoId),
          ),
        );
    final created =
        await (db.select(db.assets)..where((t) => t.id.equals(id))).getSingle();
    if (mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final localAssets = ref.watch(assetsStreamProvider).valueOrNull ?? [];
    final q = _searchCtrl.text.trim().toLowerCase();
    final filteredLocal = localAssets
        .where((a) =>
            q.isEmpty ||
            a.symbol.toLowerCase().contains(q) ||
            a.name.toLowerCase().contains(q))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.94,
      minChildSize: 0.45,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          children: [
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search ticker, ETF, BTC, Gold (XAU)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              onChanged: _runSearch,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                children: [
                  if (q.isNotEmpty)
                    ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.add_rounded)),
                      title: Text('Add custom asset "${q.toUpperCase()}"'),
                      subtitle: const Text('Create manually if not listed below'),
                      onTap: () => _selectOrCreate(
                        SymbolSearchResult(
                          symbol: q.toUpperCase(),
                          name: q.toUpperCase(),
                          assetClass: AssetClass.equity,
                          subType: AssetSubType.stock,
                          currency: ref.read(appSettingsProvider).baseCurrency,
                        ),
                      ),
                    ),
                  if (filteredLocal.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('Your Assets',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    for (final a in filteredLocal)
                      ListTile(
                        leading: CashewIcons.badge(
                          AssetClass.fromDb(a.assetClass).defaultIcon,
                          color: Theme.of(context).colorScheme.primary,
                          size: 38,
                        ),
                        title: Text(a.symbol,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${a.name} · ${AssetClass.fromDb(a.assetClass).label}'),
                        trailing: Text(a.currency),
                        onTap: () => Navigator.pop(context, a),
                      ),
                  ],
                  if (_remoteResults.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text('Market Catalog & Search',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    for (final item in _remoteResults)
                      ListTile(
                        leading: CashewIcons.badge(
                          item.assetClass.defaultIcon,
                          color: Theme.of(context).colorScheme.secondary,
                          size: 38,
                        ),
                        title: Text(item.symbol,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${item.name} · ${item.assetClass.label}${item.exchange.isNotEmpty ? ' (${item.exchange})' : ''}'),
                        onTap: () => _selectOrCreate(item),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
