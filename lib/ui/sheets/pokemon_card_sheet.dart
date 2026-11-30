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
  final _qtyCtrl = TextEditingController(text: '1');
  final _paidCtrl = TextEditingController();
  final _marketCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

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
    _qtyCtrl.dispose();
    _paidCtrl.dispose();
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
    });
    try {
      final svc = await _buildService();
      final results = await svc.searchCards(q);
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

  Future<void> _refreshSelectedValuation() async {
    final hit = _selected;
    if (hit == null) return;
    setState(() => _fetchingVal = true);
    try {
      final svc = await _buildService();
      final meta = PokemonCardMeta(
        cardId: hit.cardId,
        cardName: hit.name,
        setName: hit.setName,
        number: hit.number,
        imageUrl: hit.imageUrl,
        printing: _printing,
        condition: _condition,
        isGraded: _isGraded,
        grader: _isGraded ? _grader : null,
        grade: _isGraded ? _grade : null,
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

  void _selectHit(PokemonCardSearchHit hit) {
    final defaultPrinting = hit.tcgplayerPrices.isNotEmpty
        ? hit.tcgplayerPrices.keys.first
        : 'holofoil';
    final initialPrice = hit.tcgplayerPrices[defaultPrinting];
    setState(() {
      _selected = hit;
      _printing = defaultPrinting;
      _valuationSource =
          initialPrice != null ? 'pokemontcg_tcgplayer' : null;
      if (initialPrice != null) {
        _marketCtrl.text = DecimalUtils.toDbString(initialPrice);
      }
    });
    _refreshSelectedValuation();
  }

  Future<void> _save() async {
    final hit = _selected;
    if (hit == null || _accountId == null) return;
    final qty = DecimalUtils.tryParse(_qtyCtrl.text) ?? Decimal.one;
    if (qty <= Decimal.zero) return;
    final paidTotal = _isGift
        ? Decimal.zero
        : (DecimalUtils.tryParse(_paidCtrl.text) ?? Decimal.zero);
    final marketPrice =
        DecimalUtils.tryParse(_marketCtrl.text) ?? Decimal.zero;

    setState(() => _saving = true);
    try {
      final db = ref.read(databaseProvider);
      const uuid = Uuid();
      final variantSuffix = _isGraded
          ? '${_grader}_$_grade'
          : _condition.replaceAll(' ', '').toUpperCase();
      final symbol =
          'PKM:${hit.cardId.toUpperCase()}:${_printing.toUpperCase()}:$variantSuffix';

      final meta = PokemonCardMeta(
        cardId: hit.cardId,
        cardName: hit.name,
        setName: hit.setName,
        number: hit.number,
        imageUrl: hit.imageUrl,
        printing: _printing,
        condition: _condition,
        isGraded: _isGraded,
        grader: _isGraded ? _grader : null,
        grade: _isGraded ? _grade : null,
      );

      final existing = await db.findAssetBySymbol(symbol);
      final assetId = existing?.id ?? uuid.v4();
      final displayName =
          '${hit.name} #${hit.number} (${hit.setName}) · ${meta.variantLabel}';

      if (existing == null) {
        await db.into(db.assets).insert(
              AssetsCompanion.insert(
                id: assetId,
                symbol: symbol,
                name: displayName,
                assetClass: AssetClass.collectible.dbValue,
                subType: Value(AssetSubType.pokemonCard.dbValue),
                currency: const Value('USD'),
                sector: const Value('Pokémon Cards'),
                sectorWeightsJson: Value(meta.toJsonString()),
              ),
            );
      }

      final now = DateTime.now();
      final todayKey = MarketDataService.dateKeyOf(now);
      if (marketPrice > Decimal.zero) {
        await db.into(db.priceQuotes).insertOnConflictUpdate(
              PriceQuotesCompanion.insert(
                symbol: symbol,
                price: DecimalUtils.toDbString(marketPrice),
                currency: const Value('USD'),
                previousClose: Value(DecimalUtils.toDbString(marketPrice)),
                source: Value(_valuationSource ?? 'manual'),
                updatedAt: Value(now),
              ),
            );
        await db.into(db.historicalPrices).insertOnConflictUpdate(
              HistoricalPricesCompanion.insert(
                symbol: symbol,
                dateKey: todayKey,
                closePrice: DecimalUtils.toDbString(marketPrice),
                currency: const Value('USD'),
              ),
            );
      }

      final unitPaid = qty > Decimal.zero && paidTotal > Decimal.zero
          ? DecimalUtils.div(paidTotal, qty, scale: 2)
          : Decimal.zero;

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
                    : '${meta.variantLabel} (Pull / Gift)'),
              ),
            );
      } else {
        // Auto-fund deposit + buy so binder cash stays clean at $0.00
        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: _accountId!,
                activityType: ActivityType.deposit.dbValue,
                timestamp: _acquiredDate.subtract(const Duration(seconds: 1)),
                cashAmount: Value(DecimalUtils.toDbString(paidTotal)),
                currency: const Value('USD'),
                source: const Value('pokemon_tracker'),
                notes: Value('Funding for ${hit.name} #${hit.number}'),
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
                    : '${hit.setName} #${hit.number} · ${meta.variantLabel}'),
              ),
            );
      }

      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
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
              'Create a Collectibles / Binder account to organize your Pokémon cards.',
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
    ];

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
                  'Add Pokémon Card',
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

            // 1. Card Search Card
            CashewCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Search Card (Pokémon TCG API · TCGplayer)',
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
                          decoration: const InputDecoration(
                            hintText: 'e.g. Charizard, Umbreon VMAX, Pikachu...',
                            prefixIcon: Icon(Icons.search_rounded),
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
                  if (_selected == null && _hasSearched && !_searching && _hits.isEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'No matching cards returned. Try a shorter name (e.g. "Charizard") or add manually below.',
                      style: TextStyle(fontSize: 12.5, color: pColors.textMuted),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        final customName = _searchCtrl.text.trim().isNotEmpty
                            ? _searchCtrl.text.trim()
                            : 'Custom Pokémon Card';
                        setState(() {
                          _selected = PokemonCardSearchHit(
                            cardId:
                                'custom-${DateTime.now().millisecondsSinceEpoch}',
                            name: customName,
                            setName: 'Custom / Japanese / Promo',
                            number: '001',
                          );
                          _printing = 'holofoil';
                        });
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: const Text('Add Card Manually'),
                    ),
                  ],
                  if (_selected == null && _hits.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ..._hits.take(10).map((hit) {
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
                            : const Icon(Icons.style_rounded),
                        title: Text(
                          '${hit.name} #${hit.number}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          hit.setName,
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
                            : null,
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
                            ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_selected!.name} #${_selected!.number}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15),
                                ),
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
                  ],
                ],
              ),
            ),

            if (_selected != null) ...[
              const SizedBox(height: 12),

              // 2. Condition / Grading Card
              CashewCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Raw Condition or Graded Slab',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('Raw Card')),
                          ButtonSegment(value: true, label: Text('Graded Slab')),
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
                      decoration: const InputDecoration(labelText: 'Printing'),
                      items: printings
                          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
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
                          labelText: 'Condition (JustTCG / TCGplayer)',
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
                    else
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
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Cost Basis, Live Market Value & Account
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
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pulled from Pack / Gift (\$0 Cost)'),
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
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _paidCtrl,
                            enabled: !_isGift,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              labelText: _isGift
                                  ? 'Cost Basis (\$0.00)'
                                  : 'Total Paid (USD)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _marketCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Current Market Price / Card (USD)',
                        helperText: _valuationSource != null
                            ? 'Source: $_valuationSource (cached 12h in SQLite)'
                            : 'Auto-filled from API or enter custom value',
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
                          labelText: 'Acquired Date',
                          suffixIcon:
                              Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                            DateFormat('MMM d, yyyy').format(_acquiredDate)),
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
                      : const Text('Add Card to Portfolio'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
