import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:uuid/uuid.dart';

Future<bool?> showAddPokemonCardSheet(
  BuildContext context, {
  String? initialAccountId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddPokemonCardSheet(initialAccountId: initialAccountId),
  );
}

class _AddPokemonCardSheet extends ConsumerStatefulWidget {
  const _AddPokemonCardSheet({this.initialAccountId});

  final String? initialAccountId;

  @override
  ConsumerState<_AddPokemonCardSheet> createState() =>
      _AddPokemonCardSheetState();
}

class _AddPokemonCardSheetState extends ConsumerState<_AddPokemonCardSheet> {
  final _searchCtrl = TextEditingController();
  final _customSetCtrl = TextEditingController();
  final _certCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _unitPaidCtrl = TextEditingController();
  final _marketCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _isSealedMode = false;
  bool _searching = false;
  bool _hasSearched = false;
  bool _fetchingVal = false;
  bool _saving = false;
  List<PokemonCardSearchHit> _hits = const [];
  PokemonCardSearchHit? _selected;

  String? _accountId;
  String _printing = 'holofoil';
  bool _isGraded = false;
  String _condition = 'Near Mint';
  String _sealedCondition = 'Sealed / Mint';
  String _sealedKind = 'PC ETB';
  String _grader = 'PSA';
  String _grade = '10';
  bool _isGift = false;
  DateTime _acquiredDate = DateTime.now();
  String? _valuationSource;

  @override
  void initState() {
    super.initState();
    final accounts = ref.read(accountsStreamProvider).valueOrNull ?? [];
    if (widget.initialAccountId != null) {
      _accountId = widget.initialAccountId;
    } else {
      final binder = accounts
          .where((a) =>
              AccountType.fromDb(a.accountType) ==
              AccountType.collectiblesBinder)
          .firstOrNull;
      _accountId = binder?.id ?? (accounts.isNotEmpty ? accounts.first.id : null);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _customSetCtrl.dispose();
    _certCtrl.dispose();
    _qtyCtrl.dispose();
    _unitPaidCtrl.dispose();
    _marketCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<PokemonCardService> _buildService() async {
    final storage = ref.read(secureStorageProvider);
    return PokemonCardService(
      pokemonTcgApiKey: await storage.read(key: 'api_pokemontcg'),
      justTcgApiKey: await storage.read(key: 'api_justtcg'),
      priceTrackerApiKey: await storage.read(key: 'api_pokemonpricetracker'),
    );
  }

  Future<void> _runSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() {
      _searching = true;
      _hasSearched = true;
      _selected = null;
    });
    try {
      final svc = await _buildService();
      final results = _isSealedMode
          ? await svc.searchSealed(q)
          : await svc.searchCards(q);
      if (mounted) {
        setState(() {
          _hits = results;
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _selectHit(PokemonCardSearchHit hit) async {
    setState(() {
      _selected = hit;
      _fetchingVal = true;
      if (hit.isSealed && hit.sealedKind != null && hit.sealedKind!.isNotEmpty) {
        if (PokemonCardService.sealedKinds.contains(hit.sealedKind)) {
          _sealedKind = hit.sealedKind!;
        }
      }
      if (hit.tcgplayerPrices.isNotEmpty) {
        _printing = hit.tcgplayerPrices.keys.first;
        _marketCtrl.text =
            DecimalUtils.toDbString(hit.tcgplayerPrices.values.first);
        _valuationSource = hit.source;
      }
    });

    // For TCGdex card search results, load full card detail (set name, live TCGplayer prices & productId!)
    var activeHit = hit;
    if (!hit.isSealed && hit.source == 'tcgdex') {
      final svc = await _buildService();
      final detail = await svc.fetchTcgDexCardDetail(hit.cardId);
      if (detail != null && mounted) {
        activeHit = detail;
        setState(() {
          _selected = detail;
          if (detail.tcgplayerPrices.isNotEmpty) {
            _printing = detail.tcgplayerPrices.keys.first;
            _marketCtrl.text =
                DecimalUtils.toDbString(detail.tcgplayerPrices.values.first);
            _valuationSource = detail.source;
          }
        });
      }
    }

    await _refreshSelectedValuation(overrideHit: activeHit);
  }

  Future<void> _refreshSelectedValuation(
      {PokemonCardSearchHit? overrideHit}) async {
    final hit = overrideHit ?? _selected;
    if (hit == null) return;
    if (mounted) setState(() => _fetchingVal = true);
    try {
      final svc = await _buildService();
      final meta = PokemonCardMeta(
        cardId: hit.cardId,
        cardName: hit.name,
        setName: hit.setName.isNotEmpty ? hit.setName : _customSetCtrl.text.trim(),
        number: hit.number,
        imageUrl: hit.imageUrl,
        tcgplayerId: hit.tcgplayerId,
        tcgcsvGroupId: hit.tcgcsvGroupId,
        printing: _printing,
        condition: _isSealedMode ? _sealedCondition : _condition,
        isGraded: !_isSealedMode && _isGraded,
        grader: (!_isSealedMode && _isGraded) ? _grader : null,
        grade: (!_isSealedMode && _isGraded) ? _grade : null,
        certNumber:
            (!_isSealedMode && _isGraded) ? _certCtrl.text.trim() : null,
        isSealed: _isSealedMode,
        sealedKind: _isSealedMode ? _sealedKind : null,
      );
      final val = await svc.fetchCardValuation(meta);
      if (mounted) {
        setState(() {
          _fetchingVal = false;
          if (val != null) {
            _marketCtrl.text = DecimalUtils.toDbString(val.price);
            _valuationSource = val.source;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _fetchingVal = false);
    }
  }

  Future<void> _save() async {
    final hit = _selected;
    if (hit == null || _accountId == null) return;
    final qty = DecimalUtils.tryParse(_qtyCtrl.text) ?? Decimal.one;
    if (qty <= Decimal.zero) return;

    final unitPaid = _isGift
        ? Decimal.zero
        : (DecimalUtils.tryParse(_unitPaidCtrl.text) ?? Decimal.zero);
    final paidTotal = DecimalUtils.quantizeCash(qty * unitPaid, 'USD');
    final marketPrice =
        DecimalUtils.tryParse(_marketCtrl.text) ?? Decimal.zero;

    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      const uuid = Uuid();
      final certClean = _certCtrl.text.trim();
      final setClean = hit.setName.isNotEmpty
          ? hit.setName
          : _customSetCtrl.text.trim();

      final variantSuffix = _isSealedMode
          ? 'SEALED_${_sealedKind.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase()}'
          : (_isGraded
              ? '${_grader}_$_grade${certClean.isNotEmpty ? '_$certClean' : ''}'
              : _condition.replaceAll(' ', '').toUpperCase());

      final idCore = hit.cardId
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')
          .toUpperCase();
      final symbol = _isSealedMode
          ? 'PKM:SEALED:$idCore:$variantSuffix'
          : 'PKM:$idCore:${_printing.toUpperCase()}:$variantSuffix';

      final meta = PokemonCardMeta(
        cardId: hit.cardId,
        cardName: hit.name,
        setName: setClean,
        number: hit.number,
        imageUrl: hit.imageUrl,
        tcgplayerId: hit.tcgplayerId,
        tcgcsvGroupId: hit.tcgcsvGroupId,
        printing: _isSealedMode ? 'sealed' : _printing,
        condition: _isSealedMode ? _sealedCondition : _condition,
        isGraded: !_isSealedMode && _isGraded,
        grader: (!_isSealedMode && _isGraded) ? _grader : null,
        grade: (!_isSealedMode && _isGraded) ? _grade : null,
        certNumber: (!_isSealedMode && _isGraded && certClean.isNotEmpty)
            ? certClean
            : null,
        isSealed: _isSealedMode,
        sealedKind: _isSealedMode ? _sealedKind : null,
      );

      final existing = await db.findAssetBySymbol(symbol);
      final assetId = existing?.id ?? uuid.v4();
      final displayName = _isSealedMode
          ? '${hit.name}${setClean.isNotEmpty ? ' ($setClean)' : ''} · ${meta.variantLabel}'
          : '${hit.name}${hit.number.isNotEmpty ? ' #${hit.number}' : ''}${setClean.isNotEmpty ? ' ($setClean)' : ''} · ${meta.variantLabel}';

      if (existing == null) {
        await db.into(db.assets).insert(
              AssetsCompanion.insert(
                id: assetId,
                symbol: symbol,
                name: displayName,
                assetClass: AssetClass.collectible.dbValue,
                subType: Value(AssetSubType.pokemonCard.dbValue),
                currency: const Value('USD'),
                sector: Value(_isSealedMode ? 'Pokémon Sealed' : 'Pokémon Cards'),
                sectorWeightsJson: Value(meta.toJsonString()),
              ),
            );
      } else {
        await (db.update(db.assets)..where((t) => t.id.equals(assetId))).write(
          AssetsCompanion(
            sectorWeightsJson: Value(meta.toJsonString()),
          ),
        );
      }

      final now = DateTime.now();
      final todayKey = MarketDataService.dateKeyOf(now);
      final acqKey = MarketDataService.dateKeyOf(_acquiredDate);

      // Seed BOTH purchase-date historical price AND today's market price so
      // value comparison & historical net worth charts immediately work!
      if (unitPaid > Decimal.zero && acqKey != todayKey) {
        await db.into(db.historicalPrices).insertOnConflictUpdate(
              HistoricalPricesCompanion.insert(
                symbol: symbol,
                dateKey: acqKey,
                closePrice: DecimalUtils.toDbString(unitPaid),
                currency: const Value('USD'),
                source: const Value('cost_basis'),
              ),
            );
      }
      final quotePrice = marketPrice > Decimal.zero ? marketPrice : unitPaid;
      if (quotePrice > Decimal.zero) {
        await db.into(db.priceQuotes).insertOnConflictUpdate(
              PriceQuotesCompanion.insert(
                symbol: symbol,
                price: DecimalUtils.toDbString(quotePrice),
                currency: const Value('USD'),
                previousClose: Value(DecimalUtils.toDbString(quotePrice)),
                source: Value(_valuationSource ?? 'manual'),
                updatedAt: Value(now),
              ),
            );
        await db.into(db.historicalPrices).insertOnConflictUpdate(
              HistoricalPricesCompanion.insert(
                symbol: symbol,
                dateKey: todayKey,
                closePrice: DecimalUtils.toDbString(quotePrice),
                currency: const Value('USD'),
                source: Value(_valuationSource ?? 'manual'),
              ),
            );
      }

      final defaultNote = [
        if (setClean.isNotEmpty) setClean,
        if (hit.number.isNotEmpty) '#${hit.number}',
        meta.variantLabel,
      ].join(' · ');

      if (_isGift || paidTotal == Decimal.zero) {
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: _accountId!,
                assetId: Value(assetId),
                activityType: ActivityType.transferExternalIn.dbValue,
                timestamp: _acquiredDate,
                quantity: Value(DecimalUtils.toDbString(qty)),
                unitPrice: const Value('0'),
                cashAmount: const Value('0'),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value(_notesCtrl.text.trim().isNotEmpty
                    ? _notesCtrl.text.trim()
                    : '$defaultNote (Pull / Gift)'),
              ),
            );
      } else {
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: _accountId!,
                activityType: ActivityType.deposit.dbValue,
                timestamp: _acquiredDate.subtract(const Duration(seconds: 1)),
                cashAmount: Value(DecimalUtils.toDbString(paidTotal)),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value('Funding for ${hit.name}'),
              ),
            );
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: _accountId!,
                assetId: Value(assetId),
                activityType: ActivityType.buy.dbValue,
                timestamp: _acquiredDate,
                quantity: Value(DecimalUtils.toDbString(qty)),
                unitPrice: Value(DecimalUtils.toDbString(unitPaid)),
                cashAmount: Value(DecimalUtils.toDbString(paidTotal)),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value(_notesCtrl.text.trim().isNotEmpty
                    ? _notesCtrl.text.trim()
                    : defaultNote),
              ),
            );
      }

      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    final inset = MediaQuery.of(context).viewInsets.bottom;

    if (accounts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: EmptyStateCard(
          iconName: 'folder.png',
          title: 'Create a Binder Account First',
          subtitle:
              'Create a Collectibles / Binder account to organize your Pokémon cards and sealed items.',
          buttonLabel: 'Create Account',
          onButtonTap: () async {
            final created = await showAccountEditorSheet(context);
            if (created != null && mounted) {
              setState(() => _accountId = created.id);
            }
          },
        ),
      );
    }

    _accountId ??= accounts.first.id;
    final printings = <String>[
      ...?_selected?.tcgplayerPrices.keys,
      if (!(_selected?.tcgplayerPrices.containsKey('holofoil') ?? false))
        'holofoil',
      if (!(_selected?.tcgplayerPrices.containsKey('normal') ?? false)) 'normal',
      if (!(_selected?.tcgplayerPrices.containsKey('reverseHolofoil') ?? false))
        'reverseHolofoil',
      if (!(_selected?.tcgplayerPrices.containsKey('1stEditionHolofoil') ??
          false))
        '1stEditionHolofoil',
    ];

    final qtyDec = DecimalUtils.tryParse(_qtyCtrl.text) ?? Decimal.one;
    final unitPaidDec =
        _isGift ? Decimal.zero : (DecimalUtils.tryParse(_unitPaidCtrl.text) ?? Decimal.zero);
    final totalPaidPreview = DecimalUtils.quantizeCash(qtyDec * unitPaidDec, 'USD');

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.96,
      minChildSize: 0.55,
      expand: false,
      builder: (_, ctrl) => Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, inset + 16),
        child: ListView(
          controller: ctrl,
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
            Row(
              children: [
                const Text(
                  'Add Pokémon Item',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Mode Switcher: Single Card vs Sealed Product (PC ETB, Booster Box, etc.)
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.style_rounded, size: 17),
                    label: Text('Single Card'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.inventory_2_outlined, size: 17),
                    label: Text('Sealed (ETB / Box)'),
                  ),
                ],
                selected: {_isSealedMode},
                onSelectionChanged: (s) {
                  setState(() {
                    _isSealedMode = s.first;
                    _hits = const [];
                    _selected = null;
                    _hasSearched = false;
                    _valuationSource = null;
                  });
                },
              ),
            ),
            const SizedBox(height: 12),

            // 1. Search Card / Sealed Product
            CashewCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isSealedMode
                        ? 'Search Sealed Product (PC ETB, Booster Box, Bundle...)'
                        : 'Search by Name or Card # (e.g. "Umbreon", "SM241")',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: _isSealedMode
                                ? 'e.g. Prismatic Evolutions PC ETB...'
                                : 'e.g. Umbreon & Darkrai GX or SM241...',
                            prefixIcon: const Icon(Icons.search_rounded),
                          ),
                          onSubmitted: (_) => _runSearch(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _searching ? null : _runSearch,
                        child: _searching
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
                  if (_selected == null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () {
                          final rawName = _searchCtrl.text.trim();
                          final fallback = _isSealedMode
                              ? (rawName.isNotEmpty
                                  ? rawName
                                  : 'Pokémon Center ETB')
                              : (rawName.isNotEmpty
                                  ? rawName
                                  : 'Custom Pokémon Card');
                          setState(() {
                            _selected = PokemonCardSearchHit(
                              cardId:
                                  'custom-${DateTime.now().millisecondsSinceEpoch}',
                              name: fallback,
                              setName: '',
                              number: '',
                              isSealed: _isSealedMode,
                              sealedKind: _isSealedMode ? _sealedKind : null,
                              source: 'manual',
                            );
                          });
                        },
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: Text(_isSealedMode
                            ? 'Enter Sealed Product Manually (PC ETB / Box)'
                            : 'Enter Card Manually'),
                      ),
                    ),
                  ],
                  if (_selected == null &&
                      _hasSearched &&
                      !_searching &&
                      _hits.isEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _isSealedMode
                          ? 'No matching sealed products found. Try "Ascended pc etb", "Prismatic etb", "151", or tap "Enter Sealed Product Manually" above.'
                          : 'No matching cards found. Try a shorter query (e.g. "Umbreon", "SM241", "Ascended") or tap "Enter Card Manually" above.',
                      style:
                          TextStyle(fontSize: 12, color: pColors.textMuted),
                    ),
                  ],
                  if (_selected == null && _hits.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ..._hits.take(15).map((hit) {
                      final topPrice = hit.tcgplayerPrices.values.firstOrNull;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        leading: hit.imageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.network(
                                  hit.imageUrl!,
                                  width: 38,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const Icon(Icons.style_rounded),
                                ),
                              )
                            : Icon(_isSealedMode
                                ? Icons.inventory_2_outlined
                                : Icons.style_rounded),
                        title: Text(
                          hit.number.isNotEmpty
                              ? '${hit.name} #${hit.number}'
                              : hit.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          [
                            if (hit.setName.isNotEmpty) hit.setName,
                            if (hit.sealedKind != null &&
                                hit.sealedKind!.isNotEmpty)
                              hit.sealedKind!,
                            if (!hit.isSealed) hit.cardId,
                          ].join(' · '),
                          style: TextStyle(
                              fontSize: 12, color: pColors.textMuted),
                        ),
                        trailing: topPrice != null
                            ? Text(
                                DecimalUtils.formatCurrency(topPrice, 'USD'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: pColors.gain,
                                ),
                              )
                            : const Icon(Icons.chevron_right_rounded, size: 18),
                        onTap: () => _selectHit(hit),
                      );
                    }),
                  ],
                  if (_selected != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          if (_selected!.imageUrl != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _selected!.imageUrl!,
                                width: 48,
                                height: 66,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.style_rounded, size: 36),
                              ),
                            )
                          else
                            Icon(
                              _isSealedMode
                                  ? Icons.inventory_2_rounded
                                  : Icons.style_rounded,
                              size: 34,
                              color: cs.primary,
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selected!.number.isNotEmpty
                                      ? '${_selected!.name} #${_selected!.number}'
                                      : _selected!.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15),
                                ),
                                if (_selected!.setName.isNotEmpty)
                                  Text(
                                    _selected!.setName,
                                    style: TextStyle(
                                        fontSize: 12, color: pColors.textMuted),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _selected = null),
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                    if (_selected!.setName.isEmpty) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customSetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Set / Expansion Name (optional)',
                          hintText: 'e.g. Prismatic Evolutions, 151, Evolving Skies',
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),

            if (_selected != null) ...[
              const SizedBox(height: 12),

              // 2. Sealed Type/Condition OR Card Raw Condition / Graded Slab + Cert #
              CashewCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSealedMode
                          ? 'Sealed Product Details'
                          : 'Condition or Graded Slab',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_isSealedMode) ...[
                      DropdownButtonFormField<String>(
                        initialValue: _sealedKind,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Product Type'),
                        items: PokemonCardService.sealedKinds
                            .map((k) =>
                                DropdownMenuItem(value: k, child: Text(k)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _sealedKind = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _sealedCondition,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Box Condition'),
                        items: PokemonCardService.sealedConditions
                            .map((c) =>
                                DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _sealedCondition = v);
                        },
                      ),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                                value: false, label: Text('Raw Card')),
                            ButtonSegment(
                                value: true, label: Text('Graded Slab')),
                          ],
                          selected: {_isGraded},
                          onSelectionChanged: (s) {
                            setState(() => _isGraded = s.first);
                            _refreshSelectedValuation();
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: printings.contains(_printing)
                            ? _printing
                            : printings.first,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Printing'),
                        items: printings
                            .map((p) =>
                                DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _printing = v);
                            _refreshSelectedValuation();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      if (!_isGraded)
                        DropdownButtonFormField<String>(
                          initialValue: _condition,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Condition (Raw)',
                          ),
                          items: PokemonCardService.rawConditions
                              .map((c) =>
                                  DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _condition = v);
                              _refreshSelectedValuation();
                            }
                          },
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _grader,
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Grader'),
                                items: PokemonCardService.graders
                                    .map((g) => DropdownMenuItem(
                                        value: g, child: Text(g)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _grader = v);
                                    _refreshSelectedValuation();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _grade,
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Grade'),
                                items: PokemonCardService.grades
                                    .map((g) => DropdownMenuItem(
                                        value: g, child: Text(g)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _grade = v);
                                    _refreshSelectedValuation();
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _certCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Cert # (optional)',
                            hintText: 'e.g. 84920174',
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Price Paid Per Item, Date Bought, & Market Value
              CashewCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Purchase & Market Value',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _accountId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Account'),
                      items: accounts
                          .map((a) => DropdownMenuItem(
                                value: a.id,
                                child: Text(a.name,
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _accountId = v),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pulled / Gift (\$0 Cost Basis)'),
                      value: _isGift,
                      onChanged: (v) => setState(() => _isGift = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(labelText: 'Qty'),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _unitPaidCtrl,
                            enabled: !_isGift,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: _isGift
                                  ? 'Price Paid (\$0.00)'
                                  : 'Price Paid / Item (USD)',
                              helperText: !_isGift && qtyDec > Decimal.one
                                  ? 'Total Paid: ${DecimalUtils.formatCurrency(totalPaidPreview, 'USD')}'
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _acquiredDate,
                          firstDate: DateTime(1996),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _acquiredDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date Bought',
                          suffixIcon:
                              Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                            DateFormat('MMM d, yyyy').format(_acquiredDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _marketCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Current Market Value / Item (USD)',
                        helperText: _valuationSource != null
                            ? 'Source: $_valuationSource (cached 12h in SQLite)'
                            : 'Auto-filled from TCGplayer or enter market value',
                        suffixIcon: IconButton(
                          tooltip: 'Refresh API price',
                          onPressed:
                              _fetchingVal ? null : _refreshSelectedValuation,
                          icon: _fetchingVal
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.sync_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notesCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Notes (optional)'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_isSealedMode
                          ? 'Add Sealed Item to Portfolio'
                          : 'Add Card to Portfolio'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
