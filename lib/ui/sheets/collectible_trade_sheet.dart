import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:uuid/uuid.dart';

Future<bool?> showCollectibleTradeSheet(
  BuildContext context, {
  required String accountId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CollectibleTradeSheet(accountId: accountId),
  );
}

enum _TradeTab { swap, sell, grade, cashEvent }

enum _CashDirection { paidCash, even, cashBack }

class _OutgoingLeg {
  _OutgoingLeg({
    required this.holding,
    required this.label,
    required this.qty,
    required this.tradeValue,
  });

  final HoldingPosition holding;
  final String label;
  double qty;
  double tradeValue;
}

class _IncomingLeg {
  _IncomingLeg({
    required this.cardId,
    required this.name,
    required this.setName,
    required this.number,
    required this.isSealed,
    required this.isGraded,
    required this.condition,
    required this.printing,
    required this.qty,
    required this.tradeValue,
    required this.marketValue,
    this.grader,
    this.grade,
    this.certNumber,
    this.sealedKind,
    this.imageUrl,
    this.tcgplayerId,
    this.tcgcsvGroupId,
  });

  final String cardId;
  final String name;
  final String setName;
  final String number;
  final bool isSealed;
  final bool isGraded;
  final String condition;
  final String printing;
  final String? grader;
  final String? grade;
  final String? certNumber;
  final String? sealedKind;
  final String? imageUrl;
  final String? tcgplayerId;
  final int? tcgcsvGroupId;
  double qty;
  double tradeValue;
  double marketValue;

  String get displayLabel =>
      isSealed ? name : (number.isNotEmpty ? '$name #$number' : name);
}

class _CollectibleTradeSheet extends ConsumerStatefulWidget {
  const _CollectibleTradeSheet({required this.accountId});

  final String accountId;

  @override
  ConsumerState<_CollectibleTradeSheet> createState() =>
      _CollectibleTradeSheetState();
}

class _CollectibleTradeSheetState
    extends ConsumerState<_CollectibleTradeSheet> {
  _TradeTab _tab = _TradeTab.swap;
  DateTime _date = DateTime.now();
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  // 1. Swap state
  final List<_OutgoingLeg> _outgoing = [];
  final List<_IncomingLeg> _incoming = [];
  _CashDirection _cashDir = _CashDirection.even;
  final _swapCashCtrl = TextEditingController();
  bool _swapPocketCash = true;

  // 2. Sell state
  HoldingPosition? _sellHolding;
  final _sellQtyCtrl = TextEditingController(text: '1');
  final _sellProceedsCtrl = TextEditingController();
  bool _sellPocketCash = true;

  // 3. Grade / Slab Upgrade state
  HoldingPosition? _gradeHolding;
  String _grader = 'PSA';
  String _grade = '10';
  final _certCtrl = TextEditingController();
  final _gradeFeeCtrl = TextEditingController(text: '25.00');
  final _slabValueCtrl = TextEditingController();

  // 4. Consignment / Fee / Refund state
  bool _isCashIn = true; // true = Credit/Consignment/Refund, false = Fee
  final _eventAmtCtrl = TextEditingController();
  bool _eventPocketCash = true;

  @override
  void dispose() {
    _notesCtrl.dispose();
    _swapCashCtrl.dispose();
    _sellQtyCtrl.dispose();
    _sellProceedsCtrl.dispose();
    _certCtrl.dispose();
    _gradeFeeCtrl.dispose();
    _slabValueCtrl.dispose();
    _eventAmtCtrl.dispose();
    super.dispose();
  }

  String _labelOf(Asset a) {
    final pkm = PokemonCardMeta.tryParse(a.sectorWeightsJson);
    if (pkm != null) return pkm.shortTitle;
    if (a.symbol.startsWith('PKM:')) return a.name.split(' · ').first;
    return a.symbol;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2010, 1, 1),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, 12));
    }
  }

  Future<void> _addOutgoingPicker(List<HoldingPosition> holdings) async {
    if (holdings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No held collectibles in this account yet.')),
      );
      return;
    }
    HoldingPosition? selected = holdings.first;
    final qtyCtrl = TextEditingController(text: '1');
    final valCtrl = TextEditingController(
      text: selected.marketPriceNative.toDouble().toStringAsFixed(2),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Outgoing Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<HoldingPosition>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Held Item'),
                  items: holdings
                      .map((h) => DropdownMenuItem(
                            value: h,
                            child: Text(
                              '${_labelOf(h.asset)} (×${DecimalUtils.formatQuantity(h.quantity)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDlg(() {
                        selected = v;
                        valCtrl.text =
                            v.marketPriceNative.toDouble().toStringAsFixed(2);
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: qtyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Quantity Given'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Agreed Trade Value (Total USD)',
                    prefixText: r'$',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && selected != null) {
      final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1.0;
      final val = double.tryParse(valCtrl.text.trim()) ?? 0.0;
      if (qty > 0) {
        setState(() {
          _outgoing.add(_OutgoingLeg(
            holding: selected!,
            label: _labelOf(selected!.asset),
            qty: qty.clamp(0.0001, selected!.quantity.toDouble()),
            tradeValue: val,
          ));
        });
      }
    }
  }

  Future<void> _addIncomingPicker() async {
    final searchCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final setCtrl = TextEditingController();
    final valCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final certCtrl = TextEditingController();

    var isSealed = false;
    var isGraded = false;
    var condition = 'Near Mint';
    var grader = 'PSA';
    var grade = '10';
    var sealedKind = 'PC ETB';
    var searching = false;
    var results = <PokemonCardSearchHit>[];
    PokemonCardSearchHit? pickedHit;

    final service = PokemonCardService();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            14,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Incoming Card / Sealed',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Single / Slab')),
                    ButtonSegment(value: true, label: Text('Sealed Product')),
                  ],
                  selected: {isSealed},
                  onSelectionChanged: (s) =>
                      setModal(() => isSealed = s.first),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchCtrl,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: isSealed
                              ? 'Search e.g. Ascended pc etb...'
                              : 'Search card or # (e.g. SM241, Lugia)...',
                          isDense: true,
                        ),
                        onSubmitted: (_) async {
                          final q = searchCtrl.text.trim();
                          if (q.isEmpty) return;
                          setModal(() => searching = true);
                          try {
                            final hits = isSealed
                                ? await service.searchSealed(q)
                                : await service.searchCards(q);
                            setModal(() => results = hits);
                          } finally {
                            setModal(() => searching = false);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: searching
                          ? null
                          : () async {
                              final q = searchCtrl.text.trim();
                              if (q.isEmpty) return;
                              setModal(() => searching = true);
                              try {
                                final hits = isSealed
                                    ? await service.searchSealed(q)
                                    : await service.searchCards(q);
                                setModal(() => results = hits);
                              } finally {
                                setModal(() => searching = false);
                              }
                            },
                      child: searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Find'),
                    ),
                  ],
                ),
                if (results.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 170),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: results.length,
                      itemBuilder: (_, idx) {
                        final h = results[idx];
                        final sel = pickedHit?.cardId == h.cardId;
                        return ListTile(
                          dense: true,
                          selected: sel,
                          leading: h.imageUrl != null
                              ? Image.network(h.imageUrl!,
                                  width: 28,
                                  height: 38,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.style_rounded))
                              : const Icon(Icons.style_rounded),
                          title: Text(
                            h.number.isNotEmpty
                                ? '${h.name} #${h.number}'
                                : h.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(h.setName,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () async {
                            var detail = h;
                            if (!isSealed && h.source == 'tcgdex') {
                              final fetched =
                                  await service.fetchTcgDexCardDetail(h.cardId);
                              if (fetched != null) detail = fetched;
                            }
                            final px =
                                detail.tcgplayerPrices.values.firstOrNull;
                            setModal(() {
                              pickedHit = detail;
                              nameCtrl.text = detail.name;
                              setCtrl.text = detail.setName;
                              if (px != null && px > Decimal.zero) {
                                valCtrl.text =
                                    px.toDouble().toStringAsFixed(2);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Item Name',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: setCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Set Name (optional)',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                if (!isSealed) ...[
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Graded Slab (PSA / BGS / CGC)'),
                    value: isGraded,
                    onChanged: (v) => setModal(() => isGraded = v),
                  ),
                  if (isGraded)
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: grader,
                            decoration: const InputDecoration(
                                labelText: 'Grader', isDense: true),
                            items: const ['PSA', 'BGS', 'CGC', 'SGC']
                                .map((g) => DropdownMenuItem(
                                    value: g, child: Text(g)))
                                .toList(),
                            onChanged: (v) =>
                                setModal(() => grader = v ?? 'PSA'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: grade,
                            decoration: const InputDecoration(
                                labelText: 'Grade', isDense: true),
                            items: const [
                              '10',
                              '9.5',
                              '9',
                              '8.5',
                              '8',
                              '7',
                              '6',
                              '5'
                            ]
                                .map((g) => DropdownMenuItem(
                                    value: g, child: Text(g)))
                                .toList(),
                            onChanged: (v) =>
                                setModal(() => grade = v ?? '10'),
                          ),
                        ),
                      ],
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: condition,
                      decoration: const InputDecoration(
                          labelText: 'Condition', isDense: true),
                      items: const [
                        'Near Mint',
                        'Lightly Played',
                        'Moderately Played',
                        'Heavily Played',
                        'Damaged',
                      ]
                          .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) =>
                          setModal(() => condition = v ?? 'Near Mint'),
                    ),
                  if (isGraded) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: certCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Cert # (optional)',
                        isDense: true,
                      ),
                    ),
                  ],
                ] else
                  DropdownButtonFormField<String>(
                    initialValue: sealedKind,
                    decoration: const InputDecoration(
                        labelText: 'Sealed Type', isDense: true),
                    items: const [
                      'PC ETB',
                      'ETB',
                      'Booster Box',
                      'Booster Bundle',
                      'Collection Box',
                      'Case',
                    ]
                        .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                        .toList(),
                    onChanged: (v) =>
                        setModal(() => sealedKind = v ?? 'PC ETB'),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Qty', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: valCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Trade / Market Value (USD)',
                          prefixText: r'$',
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (nameCtrl.text.trim().isEmpty) return;
                      Navigator.pop(ctx, true);
                    },
                    child: const Text('Add Incoming Item'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1.0;
      final val = double.tryParse(valCtrl.text.trim()) ?? 0.0;
      final hit = pickedHit;
      setState(() {
        _incoming.add(_IncomingLeg(
          cardId: hit?.cardId ??
              'custom-${nameCtrl.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}',
          name: nameCtrl.text.trim(),
          setName: setCtrl.text.trim(),
          number: hit?.number ?? '',
          isSealed: isSealed,
          isGraded: !isSealed && isGraded,
          condition: isSealed ? 'Factory Sealed' : condition,
          printing: isSealed ? 'sealed' : 'holofoil',
          grader: (!isSealed && isGraded) ? grader : null,
          grade: (!isSealed && isGraded) ? grade : null,
          certNumber: (!isSealed && isGraded && certCtrl.text.trim().isNotEmpty)
              ? certCtrl.text.trim()
              : null,
          sealedKind: isSealed ? sealedKind : null,
          imageUrl: hit?.imageUrl,
          tcgplayerId: hit?.tcgplayerId,
          tcgcsvGroupId: hit?.tcgcsvGroupId,
          qty: qty > 0 ? qty : 1.0,
          tradeValue: val,
          marketValue: val,
        ));
      });
    }
  }

  Future<String> _upsertCollectibleAsset(
    AppDatabase db,
    _IncomingLeg leg,
  ) async {
    final certClean = (leg.certNumber ?? '')
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    final variantSuffix = leg.isSealed
        ? 'SEALED_${(leg.sealedKind ?? 'SEALED').replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase()}'
        : (leg.isGraded
            ? '${leg.grader}_${leg.grade}${certClean.isNotEmpty ? '_$certClean' : ''}'
            : leg.condition.replaceAll(' ', '').toUpperCase());
    final idCore =
        leg.cardId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '').toUpperCase();
    final symbol = leg.isSealed
        ? 'PKM:SEALED:$idCore:$variantSuffix'
        : 'PKM:$idCore:${leg.printing.toUpperCase()}:$variantSuffix';

    final meta = PokemonCardMeta(
      cardId: leg.cardId,
      cardName: leg.name,
      setName: leg.setName,
      number: leg.number,
      imageUrl: leg.imageUrl,
      tcgplayerId: leg.tcgplayerId,
      tcgcsvGroupId: leg.tcgcsvGroupId,
      printing: leg.printing,
      condition: leg.condition,
      isGraded: leg.isGraded,
      grader: leg.grader,
      grade: leg.grade,
      certNumber: leg.certNumber,
      isSealed: leg.isSealed,
      sealedKind: leg.sealedKind,
    );

    final existing = await db.findAssetBySymbol(symbol);
    final assetId = existing?.id ?? const Uuid().v4();
    final displayName = leg.isSealed
        ? '${leg.name}${leg.setName.isNotEmpty ? ' (${leg.setName})' : ''} · ${meta.variantLabel}'
        : '${leg.name}${leg.number.isNotEmpty ? ' #${leg.number}' : ''}${leg.setName.isNotEmpty ? ' (${leg.setName})' : ''} · ${meta.variantLabel}';

    if (existing == null) {
      await db.into(db.assets).insert(
            AssetsCompanion.insert(
              id: assetId,
              symbol: symbol,
              name: displayName,
              assetClass: AssetClass.collectible.dbValue,
              subType: Value(AssetSubType.pokemonCard.dbValue),
              currency: const Value('USD'),
              sector:
                  Value(leg.isSealed ? 'Pokémon Sealed' : 'Pokémon Cards'),
              sectorWeightsJson: Value(meta.toJsonString()),
            ),
          );
    } else {
      await (db.update(db.assets)..where((t) => t.id.equals(assetId))).write(
        AssetsCompanion(sectorWeightsJson: Value(meta.toJsonString())),
      );
    }

    final unitMkt = leg.qty > 0 ? leg.marketValue / leg.qty : leg.marketValue;
    if (unitMkt > 0) {
      final dec = Decimal.parse(unitMkt.toStringAsFixed(2));
      final dateKey = MarketDataService.dateKeyOf(_date);
      final todayKey = MarketDataService.dateKeyOf(DateTime.now());
      await db.into(db.historicalPrices).insertOnConflictUpdate(
            HistoricalPricesCompanion.insert(
              symbol: symbol,
              dateKey: dateKey,
              closePrice: DecimalUtils.toDbString(dec),
              currency: const Value('USD'),
              source: const Value('manual_anchor'),
            ),
          );
      await db.into(db.priceQuotes).insertOnConflictUpdate(
            PriceQuotesCompanion.insert(
              symbol: symbol,
              price: DecimalUtils.toDbString(dec),
              currency: const Value('USD'),
              previousClose: Value(DecimalUtils.toDbString(dec)),
              source: Value(leg.isGraded ? 'manual_curve' : 'manual'),
              updatedAt: Value(DateTime.now()),
            ),
          );
      if (dateKey != todayKey) {
        await db.into(db.historicalPrices).insertOnConflictUpdate(
              HistoricalPricesCompanion.insert(
                symbol: symbol,
                dateKey: todayKey,
                closePrice: DecimalUtils.toDbString(dec),
                currency: const Value('USD'),
                source: const Value('manual'),
              ),
            );
      }
    }

    return assetId;
  }

  Future<void> _submit() async {
    final db = ref.read(databaseProvider);
    final portfolio = ref.read(portfolioProvider);
    final acctSummary = portfolio.accounts
        .where((a) => a.account.id == widget.accountId)
        .firstOrNull;
    final availableUsd = acctSummary?.cashBalances['USD'] ?? Decimal.zero;
    const uuid = Uuid();
    final noteText = _notesCtrl.text.trim();

    setState(() => _saving = true);
    try {
      switch (_tab) {
        case _TradeTab.swap:
          if (_outgoing.isEmpty && _incoming.isEmpty) {
            throw Exception('Add at least one outgoing or incoming item.');
          }
          final cashDelta = double.tryParse(_swapCashCtrl.text.trim()) ?? 0.0;
          final totalOutVal =
              _outgoing.fold<double>(0.0, (s, e) => s + e.tradeValue);
          final totalInVal =
              _incoming.fold<double>(0.0, (s, e) => s + e.tradeValue);

          // Cash balance changes during atomic trade:
          // Outgoing sells generate `totalOutVal` cash;
          // Incoming buys spend `totalInVal` cash;
          // Any extra out-of-pocket cash (`paidCash`) or net shortfall is deposited;
          // Any `cashBack` (if pocketed) is withdrawn cleanly!
          final paidCash =
              _cashDir == _CashDirection.paidCash ? cashDelta : 0.0;
          final cashBack =
              _cashDir == _CashDirection.cashBack ? cashDelta : 0.0;

          final baseTs = _date;
          var secOffset = 0;

          await db.transaction(() async {
            // 1. Sell outgoing held items at agreed trade value
            for (final leg in _outgoing) {
              final unitPx = leg.qty > 0 ? leg.tradeValue / leg.qty : 0.0;
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      assetId: Value(leg.holding.asset.id),
                      activityType: ActivityType.sell.dbValue,
                      timestamp: baseTs.add(Duration(seconds: secOffset++)),
                      quantity: Value(DecimalUtils.toDbString(
                          Decimal.parse(leg.qty.toStringAsFixed(4)))),
                      unitPrice: Value(unitPx.toStringAsFixed(2)),
                      cashAmount: Value(leg.tradeValue.toStringAsFixed(2)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? 'Trade out: $noteText'
                          : 'Traded out for ${_incoming.map((e) => e.displayLabel).join(', ')}'),
                    ),
                  );
            }

            // 2. Fund any cash needed for incoming buys (respecting paidCash & proceeds)
            final targetBuyTotal = totalInVal > 0
                ? totalInVal
                : (totalOutVal + paidCash - cashBack).clamp(0.0, double.infinity);
            final availAfterSells =
                availableUsd.toDouble() + totalOutVal;
            final neededDeposit = (targetBuyTotal - availAfterSells) > 0.005
                ? (targetBuyTotal - availAfterSells)
                : (paidCash > 0 && _incoming.isEmpty ? paidCash : 0.0);

            if (neededDeposit > 0.005) {
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.deposit.dbValue,
                      timestamp: baseTs.subtract(const Duration(seconds: 2)),
                      cashAmount: Value(neededDeposit.toStringAsFixed(2)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_tracker'),
                      notes: Value(noteText.isNotEmpty
                          ? 'Cash top-up: $noteText'
                          : 'Trade cash top-up'),
                    ),
                  );
            }

            // 3. Buy incoming items (using their tradeValue)
            for (final leg in _incoming) {
              final assetId = await _upsertCollectibleAsset(db, leg);
              final buyCash = leg.tradeValue;
              final unitPx = leg.qty > 0 ? buyCash / leg.qty : buyCash;
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      assetId: Value(assetId),
                      activityType: ActivityType.buy.dbValue,
                      timestamp: baseTs.add(Duration(seconds: secOffset++)),
                      quantity: Value(DecimalUtils.toDbString(
                          Decimal.parse(leg.qty.toStringAsFixed(4)))),
                      unitPrice: Value(unitPx.toStringAsFixed(2)),
                      cashAmount: Value(buyCash.toStringAsFixed(2)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? 'Trade in: $noteText'
                          : 'Received in trade'),
                    ),
                  );
            }

            // 4. Pocket cash back if requested (lowers Net Invested cleanly!)
            final remainingCashAfterTrade =
                availAfterSells + neededDeposit - targetBuyTotal;
            final withdrawAmt = (_cashDir == _CashDirection.cashBack &&
                    _swapPocketCash &&
                    cashBack > 0.005)
                ? cashBack.clamp(0.0, remainingCashAfterTrade)
                : 0.0;
            if (withdrawAmt > 0.005) {
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.withdrawal.dbValue,
                      timestamp: baseTs.add(Duration(seconds: secOffset++)),
                      cashAmount: Value(withdrawAmt.toStringAsFixed(2)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? 'Cash back: $noteText'
                          : 'Trade cash back withdrawn'),
                    ),
                  );
            }
          });
          break;

        case _TradeTab.sell:
          final h = _sellHolding;
          if (h == null) throw Exception('Select a holding to sell.');
          final qty = DecimalUtils.tryParse(_sellQtyCtrl.text.trim()) ??
              Decimal.zero;
          final proceeds =
              DecimalUtils.tryParse(_sellProceedsCtrl.text.trim()) ??
                  Decimal.zero;
          if (qty <= Decimal.zero || qty > h.quantity) {
            throw Exception('Enter a valid quantity up to ${h.quantity}.');
          }
          if (proceeds < Decimal.zero) {
            throw Exception('Enter a valid sale price.');
          }
          final unitPx = DecimalUtils.div(proceeds, qty, scale: 4);
          await db.transaction(() async {
            await db.into(db.activities).insert(
                  ActivitiesCompanion.insert(
                    id: uuid.v4(),
                    accountId: widget.accountId,
                    assetId: Value(h.asset.id),
                    activityType: ActivityType.sell.dbValue,
                    timestamp: _date,
                    quantity: Value(DecimalUtils.toDbString(qty)),
                    unitPrice: Value(DecimalUtils.toDbString(unitPx)),
                    cashAmount: Value(DecimalUtils.toDbString(proceeds)),
                    currency: const Value('USD'),
                    source: const Value('pokemon_trade'),
                    notes: Value(noteText.isNotEmpty
                        ? noteText
                        : 'Sold ${_labelOf(h.asset)}'),
                  ),
                );
            if (_sellPocketCash && proceeds > Decimal.zero) {
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.withdrawal.dbValue,
                      timestamp: _date.add(const Duration(seconds: 2)),
                      cashAmount: Value(DecimalUtils.toDbString(proceeds)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? 'Pocketed proceeds: $noteText'
                          : 'Sale proceeds withdrawn'),
                    ),
                  );
            }
          });
          break;

        case _TradeTab.grade:
          final h = _gradeHolding;
          if (h == null) throw Exception('Select a raw card to grade.');
          final fee = double.tryParse(_gradeFeeCtrl.text.trim()) ?? 0.0;
          final slabVal = double.tryParse(_slabValueCtrl.text.trim()) ??
              h.marketPriceNative.toDouble();
          final rawMeta = PokemonCardMeta.tryParse(h.asset.sectorWeightsJson);
          final rawUnitCost = h.averageCostNative.toDouble();
          final newCostBasis = rawUnitCost + fee;

          final slabLeg = _IncomingLeg(
            cardId: rawMeta?.cardId ?? h.asset.id,
            name: rawMeta?.cardName ?? _labelOf(h.asset),
            setName: rawMeta?.setName ?? '',
            number: rawMeta?.number ?? '',
            isSealed: false,
            isGraded: true,
            condition: 'Near Mint',
            printing: rawMeta?.printing ?? 'holofoil',
            grader: _grader,
            grade: _grade,
            certNumber: _certCtrl.text.trim().isNotEmpty
                ? _certCtrl.text.trim()
                : null,
            imageUrl: rawMeta?.resolvedImageUrl,
            tcgplayerId: rawMeta?.tcgplayerId,
            tcgcsvGroupId: rawMeta?.tcgcsvGroupId,
            qty: 1.0,
            tradeValue: newCostBasis,
            marketValue: slabVal,
          );

          await db.transaction(() async {
            // 1. Close 1 unit of raw card at cost basis (keeps realized P&L neutral)
            await db.into(db.activities).insert(
                  ActivitiesCompanion.insert(
                    id: uuid.v4(),
                    accountId: widget.accountId,
                    assetId: Value(h.asset.id),
                    activityType: ActivityType.sell.dbValue,
                    timestamp: _date,
                    quantity: const Value('1'),
                    unitPrice: Value(rawUnitCost.toStringAsFixed(2)),
                    cashAmount: Value(rawUnitCost.toStringAsFixed(2)),
                    currency: const Value('USD'),
                    source: const Value('pokemon_grade'),
                    notes: Value(
                        'Graded into $_grader $_grade${noteText.isNotEmpty ? ' · $noteText' : ''}'),
                  ),
                );
            // 2. Deposit grading fee if paid out-of-pocket
            if (fee > 0.005) {
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.deposit.dbValue,
                      timestamp: _date.subtract(const Duration(seconds: 2)),
                      cashAmount: Value(fee.toStringAsFixed(2)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_tracker'),
                      notes: Value('$_grader grading fee for ${_labelOf(h.asset)}'),
                    ),
                  );
            }
            // 3. Create slab asset & open tax lot carrying forward exact cost + fee!
            final slabAssetId = await _upsertCollectibleAsset(db, slabLeg);
            await db.into(db.activities).insert(
                  ActivitiesCompanion.insert(
                    id: uuid.v4(),
                    accountId: widget.accountId,
                    assetId: Value(slabAssetId),
                    activityType: ActivityType.buy.dbValue,
                    timestamp: _date.add(const Duration(seconds: 2)),
                    quantity: const Value('1'),
                    unitPrice: Value(newCostBasis.toStringAsFixed(2)),
                    cashAmount: Value(newCostBasis.toStringAsFixed(2)),
                    currency: const Value('USD'),
                    source: const Value('pokemon_grade'),
                    notes: Value(noteText.isNotEmpty
                        ? noteText
                        : 'Returned $_grader $_grade (incl. \$${fee.toStringAsFixed(2)} fee)'),
                  ),
                );
          });
          break;

        case _TradeTab.cashEvent:
          final amt =
              DecimalUtils.tryParse(_eventAmtCtrl.text.trim()) ?? Decimal.zero;
          if (amt <= Decimal.zero) throw Exception('Enter a positive amount.');
          await db.transaction(() async {
            if (_isCashIn) {
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.credit.dbValue,
                      timestamp: _date,
                      cashAmount: Value(DecimalUtils.toDbString(amt)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? noteText
                          : 'Consignment / Refund payout'),
                    ),
                  );
              if (_eventPocketCash) {
                await db.into(db.activities).insert(
                      ActivitiesCompanion.insert(
                        id: uuid.v4(),
                        accountId: widget.accountId,
                        activityType: ActivityType.withdrawal.dbValue,
                        timestamp: _date.add(const Duration(seconds: 2)),
                        cashAmount: Value(DecimalUtils.toDbString(amt)),
                        currency: const Value('USD'),
                        source: const Value('pokemon_trade'),
                        notes: Value(noteText.isNotEmpty
                            ? 'Withdrawn: $noteText'
                            : 'Consignment payout withdrawn'),
                      ),
                    );
              }
            } else {
              if (availableUsd < amt) {
                final diff = amt - availableUsd;
                await db.into(db.activities).insert(
                      ActivitiesCompanion.insert(
                        id: uuid.v4(),
                        accountId: widget.accountId,
                        activityType: ActivityType.deposit.dbValue,
                        timestamp: _date.subtract(const Duration(seconds: 2)),
                        cashAmount: Value(DecimalUtils.toDbString(diff)),
                        currency: const Value('USD'),
                        source: const Value('pokemon_tracker'),
                        notes: Value('Funding fee: $noteText'),
                      ),
                    );
              }
              await db.into(db.activities).insert(
                    ActivitiesCompanion.insert(
                      id: uuid.v4(),
                      accountId: widget.accountId,
                      activityType: ActivityType.fee.dbValue,
                      timestamp: _date,
                      cashAmount: Value(DecimalUtils.toDbString(amt)),
                      fee: Value(DecimalUtils.toDbString(amt)),
                      currency: const Value('USD'),
                      source: const Value('pokemon_trade'),
                      notes: Value(noteText.isNotEmpty
                          ? noteText
                          : 'Grading / Shipping fee'),
                    ),
                  );
            }
          });
          break;
      }

      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = ref.watch(portfolioProvider);
    final acct = portfolio.accounts
        .where((a) => a.account.id == widget.accountId)
        .firstOrNull;
    final holdings = acct?.holdings ?? const <HoldingPosition>[];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      maxChildSize: 0.96,
      minChildSize: 0.6,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).viewInsets.bottom + 18,
        ),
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
            const SizedBox(height: 10),
            const Text(
              'Record Trade / Flip',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),

            // 4 Mode Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in const [
                    (_TradeTab.swap, 'Trade / Swap', Icons.swap_horiz_rounded),
                    (_TradeTab.sell, 'Sell / Flip', Icons.sell_outlined),
                    (_TradeTab.grade, 'Grade Slab', Icons.workspace_premium_outlined),
                    (_TradeTab.cashEvent, 'Consign / Fee', Icons.payments_outlined),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: Icon(item.$3, size: 16),
                        label: Text(item.$2,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700)),
                        showCheckmark: false,
                        selected: _tab == item.$1,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _tab = item.$1);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: ListView(
                controller: scrollCtrl,
                children: [
                  if (_tab == _TradeTab.swap) ...[
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text('Giving (Outgoing)',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                              ),
                              TextButton.icon(
                                onPressed: () => _addOutgoingPicker(holdings),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Add'),
                              ),
                            ],
                          ),
                          if (_outgoing.isEmpty)
                            Text(
                              'Tap Add to choose cards/sealed you traded away.',
                              style: TextStyle(
                                  fontSize: 12.5, color: pColors.textMuted),
                            )
                          else
                            for (var i = 0; i < _outgoing.length; i++)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${_outgoing[i].label} ×${_outgoing[i].qty.toStringAsFixed(_outgoing[i].qty == _outgoing[i].qty.roundToDouble() ? 0 : 2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                    'Trade value: \$${_outgoing[i].tradeValue.toStringAsFixed(2)}'),
                                trailing: IconButton(
                                  icon: Icon(Icons.close_rounded,
                                      size: 18, color: pColors.loss),
                                  onPressed: () =>
                                      setState(() => _outgoing.removeAt(i)),
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cash Component',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<_CashDirection>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                  visualDensity: VisualDensity.compact),
                              segments: const [
                                ButtonSegment(
                                    value: _CashDirection.paidCash,
                                    label: Text('Paid (−)')),
                                ButtonSegment(
                                    value: _CashDirection.even,
                                    label: Text('Even')),
                                ButtonSegment(
                                    value: _CashDirection.cashBack,
                                    label: Text('Got (+)')),
                              ],
                              selected: {_cashDir},
                              onSelectionChanged: (s) =>
                                  setState(() => _cashDir = s.first),
                            ),
                          ),
                          if (_cashDir != _CashDirection.even) ...[
                            const SizedBox(height: 10),
                            TextField(
                              controller: _swapCashCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                labelText: _cashDir == _CashDirection.paidCash
                                    ? 'Extra Cash Paid (USD)'
                                    : 'Cash Received Back (USD)',
                                prefixText: r'$',
                                isDense: true,
                              ),
                            ),
                          ],
                          if (_cashDir == _CashDirection.cashBack)
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Pocket Cash (Reduce Invested)'),
                              subtitle: const Text(
                                  'Withdraw cash out instead of keeping in Flip Bankroll'),
                              value: _swapPocketCash,
                              onChanged: (v) =>
                                  setState(() => _swapPocketCash = v),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text('Receiving (Incoming)',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                              ),
                              TextButton.icon(
                                onPressed: _addIncomingPicker,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Add'),
                              ),
                            ],
                          ),
                          if (_incoming.isEmpty)
                            Text(
                              'Tap Add to search & attach cards/sealed you received.',
                              style: TextStyle(
                                  fontSize: 12.5, color: pColors.textMuted),
                            )
                          else
                            for (var i = 0; i < _incoming.length; i++)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${_incoming[i].displayLabel} ×${_incoming[i].qty.toStringAsFixed(_incoming[i].qty == _incoming[i].qty.roundToDouble() ? 0 : 2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text(
                                    'Trade value: \$${_incoming[i].tradeValue.toStringAsFixed(2)}'),
                                trailing: IconButton(
                                  icon: Icon(Icons.close_rounded,
                                      size: 18, color: pColors.loss),
                                  onPressed: () =>
                                      setState(() => _incoming.removeAt(i)),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],

                  if (_tab == _TradeTab.sell)
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<HoldingPosition>(
                            initialValue: _sellHolding,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Holding to Sell'),
                            items: holdings
                                .map((h) => DropdownMenuItem(
                                      value: h,
                                      child: Text(
                                        '${_labelOf(h.asset)} (×${DecimalUtils.formatQuantity(h.quantity)})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() {
                              _sellHolding = v;
                              if (v != null) {
                                _sellProceedsCtrl.text = v.marketPriceNative
                                    .toDouble()
                                    .toStringAsFixed(2);
                              }
                            }),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _sellQtyCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration:
                                      const InputDecoration(labelText: 'Qty'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _sellProceedsCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Total Sale Proceeds (USD)',
                                    prefixText: r'$',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Pocket Cash (Withdraw)'),
                            subtitle: const Text(
                                'Reduces Net Invested; turn off to keep as Flip Bankroll'),
                            value: _sellPocketCash,
                            onChanged: (v) =>
                                setState(() => _sellPocketCash = v),
                          ),
                        ],
                      ),
                    ),

                  if (_tab == _TradeTab.grade)
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<HoldingPosition>(
                            initialValue: _gradeHolding,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Raw Card Being Graded'),
                            items: holdings
                                .map((h) => DropdownMenuItem(
                                      value: h,
                                      child: Text(_labelOf(h.asset),
                                          overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(() {
                              _gradeHolding = v;
                              if (v != null) {
                                _slabValueCtrl.text = v.marketPriceNative
                                    .toDouble()
                                    .toStringAsFixed(2);
                              }
                            }),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _grader,
                                  decoration: const InputDecoration(
                                      labelText: 'Grader'),
                                  items: const ['PSA', 'BGS', 'CGC', 'SGC']
                                      .map((g) => DropdownMenuItem(
                                          value: g, child: Text(g)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _grader = v ?? 'PSA'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _grade,
                                  decoration: const InputDecoration(
                                      labelText: 'Returned Grade'),
                                  items: const [
                                    '10',
                                    '9.5',
                                    '9',
                                    '8.5',
                                    '8',
                                    '7',
                                    '6',
                                    '5'
                                  ]
                                      .map((g) => DropdownMenuItem(
                                          value: g, child: Text(g)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _grade = v ?? '10'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _certCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Cert # (optional)'),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _gradeFeeCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Grading Fee',
                                    prefixText: r'$',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _slabValueCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Slab Value',
                                    prefixText: r'$',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  if (_tab == _TradeTab.cashEvent)
                    CashewCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<bool>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                    value: true,
                                    label: Text('Consign / Refund (+)')),
                                ButtonSegment(
                                    value: false,
                                    label: Text('Fee / Shipping (−)')),
                              ],
                              selected: {_isCashIn},
                              onSelectionChanged: (s) =>
                                  setState(() => _isCashIn = s.first),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _eventAmtCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Amount (USD)',
                              prefixText: r'$',
                            ),
                          ),
                          if (_isCashIn)
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Pocket Cash (Reduce Invested)'),
                              value: _eventPocketCash,
                              onChanged: (v) =>
                                  setState(() => _eventPocketCash = v),
                            ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 10),
                  // Shared Date & Notes Card
                  CashewCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.calendar_today_rounded,
                                size: 17, color: cs.primary),
                            const SizedBox(width: 8),
                            const Text('Date',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            const Spacer(),
                            OutlinedButton(
                              onPressed: _pickDate,
                              child:
                                  Text(DateFormat('MMM d, yyyy').format(_date)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _notesCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Trade / Flip Notes (optional)',
                            hintText:
                                'e.g. Trade 6: Lugia breakup +\$360 cash back',
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(switch (_tab) {
                        _TradeTab.swap => 'Record Trade / Swap',
                        _TradeTab.sell => 'Record Sale',
                        _TradeTab.grade => 'Upgrade to Graded Slab',
                        _TradeTab.cashEvent => _isCashIn
                            ? 'Record Payout / Credit'
                            : 'Record Fee',
                      }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
