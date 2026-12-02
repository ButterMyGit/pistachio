import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/services/importers/kraken_api_service.dart';
import 'package:pistachio/services/importers/wealthfolio_importer.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  String? _selectedAccountId;
  ImportPreviewResult? _preview;
  WealthfolioZipPreview? _wfPreview;
  String? _rawGenericCsv;
  List<String> _genericHeaders = [];
  int _dateCol = 0;
  int _typeCol = 1;
  int? _symbolCol;
  int? _nameCol;
  int? _qtyCol;
  int? _priceCol;
  int? _amtCol;
  int? _curCol;
  int? _feeCol;
  int? _notesCol;
  int? _marketPriceCol;
  int? _metadataCol;
  int? _priceHistoryCol;
  bool _replaceAccountActivities = false;
  bool _busy = false;

  final _krakenKeyCtrl = TextEditingController();
  final _krakenSecretCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedKrakenKeys();
  }

  Future<void> _loadSavedKrakenKeys() async {
    final storage = ref.read(secureStorageProvider);
    final k = await storage.read(key: 'kraken_api_key');
    final s = await storage.read(key: 'kraken_api_secret');
    if (mounted) {
      if (k != null) _krakenKeyCtrl.text = k;
      if (s != null) _krakenSecretCtrl.text = s;
    }
  }

  @override
  void dispose() {
    _krakenKeyCtrl.dispose();
    _krakenSecretCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickWealthfolioZip() async {
    // Use FileType.any so Samsung My Files / Android SAF never greys out .zip files
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null) return;
    final picked = result.files.single;

    setState(() => _busy = true);
    try {
      final bytes = picked.bytes ??
          (picked.path != null ? await File(picked.path!).readAsBytes() : null);
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read selected file.');
      }
      final existingHashes =
          await ref.read(databaseProvider).getAllDedupeHashes();
      final parsed = WealthfolioImporter.parseZipBytes(
        bytes,
        existingHashes: existingHashes,
      );
      setState(() {
        _wfPreview = parsed;
        _preview = null;
        _rawGenericCsv = null;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not read Wealthfolio ZIP: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _commitWealthfolio() async {
    if (_wfPreview == null) return;
    setState(() => _busy = true);
    try {
      final summary = await WealthfolioImporter.commitPreview(
        db: ref.read(databaseProvider),
        preview: _wfPreview!,
      );
      ref.invalidate(netWorthSeriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${summary.accountsCreated} accounts, ${summary.activitiesInserted} activities '
              '(${summary.pairedTransfers} paired transfers, ${summary.preciousMetalsImported} gold/metal items).',
            ),
          ),
        );
        setState(() => _wfPreview = null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wealthfolio import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickCsv({ImportSource? forceSource}) async {
    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a target account first.')),
      );
      return;
    }

    // Use FileType.any because Android/Samsung My Files greys out .csv files
    // under FileType.custom due to inconsistent CSV MIME registrations.
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null) return;
    final picked = result.files.single;

    setState(() => _busy = true);
    try {
      final String content;
      if (picked.path != null) {
        content = await File(picked.path!).readAsString();
      } else if (picked.bytes != null) {
        content = String.fromCharCodes(picked.bytes!);
      } else {
        throw Exception('Could not read selected CSV file.');
      }
      final db = ref.read(databaseProvider);
      final existingHashes = await db.getAllDedupeHashes();
      final detected = forceSource ?? CsvImporters.detectSource(content);

      if (detected == ImportSource.genericCsv) {
        final headers = CsvImporters.extractHeaders(content);
        final lower = headers.map((h) => h.trim().toLowerCase()).toList();
        int? findCol(List<String> exact, [List<String> contains = const []]) {
          for (final e in exact) {
            final idx = lower.indexOf(e);
            if (idx != -1) return idx;
          }
          for (final c in contains) {
            final idx = lower.indexWhere((h) => h.contains(c));
            if (idx != -1) return idx;
          }
          return null;
        }

        setState(() {
          _rawGenericCsv = content;
          _genericHeaders = headers;
          _dateCol = findCol(['date', 'timestamp', 'time'], ['date']) ?? 0;
          _typeCol = findCol(['type', 'activity', 'action', 'activity_type'],
                  ['type', 'action']) ??
              (headers.length > 1 ? 1 : 0);
          _symbolCol = findCol(['symbol', 'ticker'], ['symbol', 'ticker']) ??
              (headers.length > 2 ? 2 : null);
          _nameCol = findCol(['name', 'asset_name', 'asset', 'title'], ['name']);
          _qtyCol = findCol(['quantity', 'qty', 'shares'], ['qty', 'quant']) ??
              (headers.length > 3 ? 3 : null);
          _priceCol = findCol(['unit_price', 'unit price', 'price'], ['price']);
          _amtCol = findCol(['amount', 'total', 'cash_amount', 'cash amount'],
              ['amount', 'total']);
          _curCol = findCol(['currency', 'cur'], ['curr']);
          _feeCol = findCol(['fee', 'fees', 'commission'], ['fee']);
          _notesCol =
              findCol(['notes', 'note', 'memo', 'description'], ['note', 'memo']);
          _marketPriceCol = findCol(
            ['market_price', 'market price', 'market_value', 'market value'],
            ['market'],
          );
          _metadataCol = findCol(['metadata', 'meta', 'metadata_json'], ['meta']);
          _priceHistoryCol = findCol(
            ['price_history', 'price history', 'history'],
            ['history'],
          );
          _preview = null;
          _wfPreview = null;
        });
      } else {
        final parsed = CsvImporters.parseAuto(
          csvContent: content,
          accountId: _selectedAccountId!,
          existingHashes: existingHashes,
          forceSource: detected,
        );
        setState(() {
          _rawGenericCsv = null;
          _wfPreview = null;
          _preview = parsed;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to read CSV: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyGenericMapping() async {
    if (_rawGenericCsv == null || _selectedAccountId == null) return;
    final db = ref.read(databaseProvider);
    final existingHashes = await db.getAllDedupeHashes();
    final accounts = ref.read(accountsStreamProvider).valueOrNull ?? [];
    final targetAcct =
        accounts.where((a) => a.id == _selectedAccountId).firstOrNull;
    final inferredClass = switch (targetAcct != null
        ? AccountType.fromDb(targetAcct.accountType)
        : AccountType.brokerage) {
      AccountType.collectiblesBinder => AssetClass.collectible,
      AccountType.cryptoExchange ||
      AccountType.selfCustodyWallet =>
        AssetClass.digitalAsset,
      AccountType.physicalVault => AssetClass.preciousMetal,
      AccountType.cashHysa => AssetClass.cash,
      _ => AssetClass.equity,
    };
    final parsed = CsvImporters.parseGenericCsv(
      csvContent: _rawGenericCsv!,
      accountId: _selectedAccountId!,
      existingHashes: existingHashes,
      mapping: GenericCsvMapping(
        dateCol: _dateCol,
        typeCol: _typeCol,
        symbolCol: _symbolCol,
        nameCol: _nameCol,
        quantityCol: _qtyCol,
        priceCol: _priceCol,
        amountCol: _amtCol,
        currencyCol: _curCol,
        feeCol: _feeCol,
        notesCol: _notesCol,
        marketPriceCol: _marketPriceCol,
        metadataCol: _metadataCol,
        priceHistoryCol: _priceHistoryCol,
        defaultCurrency: ref.read(appSettingsProvider).baseCurrency,
        defaultAssetClass: inferredClass,
      ),
    );
    setState(() => _preview = parsed);
  }

  Future<void> _syncKrakenApi() async {
    if (_selectedAccountId == null) return;
    final key = _krakenKeyCtrl.text.trim();
    final secret = _krakenSecretCtrl.text.trim();
    if (key.isEmpty || secret.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your read-only Kraken API Key and Secret.'),
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final storage = ref.read(secureStorageProvider);
      await storage.write(key: 'kraken_api_key', value: key);
      await storage.write(key: 'kraken_api_secret', value: secret);

      final existingHashes =
          await ref.read(databaseProvider).getAllDedupeHashes();
      final parsed = await KrakenApiService().fetchLedgers(
        apiKey: key,
        apiSecret: secret,
        accountId: _selectedAccountId!,
        existingHashes: existingHashes,
      );
      setState(() {
        _rawGenericCsv = null;
        _wfPreview = null;
        _preview = parsed;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kraken sync failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _commitPreview() async {
    if (_preview == null || _selectedAccountId == null) return;
    setState(() => _busy = true);
    try {
      final summary = await ImportUtils.commitRows(
        db: ref.read(databaseProvider),
        accountId: _selectedAccountId!,
        rows: _preview!.rows,
        replaceAccountActivities: _replaceAccountActivities,
      );
      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _replaceAccountActivities
                  ? 'Replaced account history with ${summary.insertedCount} imported activities.'
                  : 'Imported ${summary.insertedCount} activities (${summary.skippedDuplicates} duplicates skipped).',
            ),
          ),
        );
        setState(() {
          _preview = null;
          _rawGenericCsv = null;
          _replaceAccountActivities = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);

    if (accounts.isNotEmpty && _selectedAccountId == null) {
      _selectedAccountId = accounts.first.id;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Import Portfolio Data')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. One-Tap Wealthfolio Full Export ZIP Importer (auto-creates accounts & pairs transfers!)
          const CashewSectionHeader(title: 'Full Portfolio Migration'),
          CashewCard(
            borderColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
            child: _ImporterOptionTile(
              iconName: 'investment.png',
              color: PistachioPalettes.pistachioGreen,
              title: 'Wealthfolio Export (.zip)',
              subtitle:
                  'Auto-creates all accounts, pairs transfers between accounts, imports physical gold & fixes sub-cent cash dust',
              onTap: _busy ? null : _pickWealthfolioZip,
            ),
          ),

          if (_wfPreview != null) ...[
            const SizedBox(height: 12),
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Wealthfolio Export Ready',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CashewPill(
                        label: '${_wfPreview!.accounts.length} Accounts',
                        color: PistachioPalettes.pistachioGreen,
                      ),
                      CashewPill(
                        label: '${_wfPreview!.newActivities.length} Activities',
                        color: const Color(0xFF42A5F5),
                      ),
                      CashewPill(
                        label:
                            '${_wfPreview!.pairedTransfersCount} Paired Transfers',
                        color: pColors.upcoming,
                      ),
                      if (_wfPreview!.preciousMetalsCount > 0)
                        CashewPill(
                          label:
                              '${_wfPreview!.preciousMetalsCount} Gold/Metals',
                          color: pColors.gold,
                        ),
                      if (_wfPreview!.duplicateCount > 0)
                        CashewPill(
                          label: '${_wfPreview!.duplicateCount} Duplicates',
                          color: pColors.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final a in _wfPreview!.accounts)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${a.name} (${a.accountType.label})',
                          style: const TextStyle(fontSize: 13)),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _commitWealthfolio,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: Text(
                        'Import Full Wealthfolio Portfolio (${_wfPreview!.newActivities.length})',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          const CashewSectionHeader(title: 'Single-Account CSV Importers'),
          if (accounts.isEmpty)
            CashewCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Import a Wealthfolio ZIP above (auto-creates accounts), or create an account first to import single CSVs.',
                      style: TextStyle(color: pColors.textMuted, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final created = await showAccountEditorSheet(context);
                      if (created != null && mounted) {
                        setState(() => _selectedAccountId = created.id);
                      }
                    },
                    child: const Text('Add'),
                  ),
                ],
              ),
            )
          else ...[
            CashewCard(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedAccountId,
                decoration:
                    const InputDecoration(labelText: 'Import CSV Into Account'),
                items: accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedAccountId = v;
                  _preview = null;
                }),
              ),
            ),
            const SizedBox(height: 12),
            CashewCard(
              child: Column(
                children: [
                  _ImporterOptionTile(
                    iconName: 'bank.png',
                    color: const Color(0xFF42A5F5),
                    title: 'Charles Schwab Transactions CSV',
                    subtitle:
                        'Handles Buy, Sell, paired DRIP, Stock Splits, Dividends & Transfers',
                    onTap: _busy
                        ? null
                        : () => _pickCsv(forceSource: ImportSource.schwabCsv),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'plant.png',
                    color: const Color(0xFF63A355),
                    title: 'Robinhood Account Activity CSV',
                    subtitle: 'Fractional shares, CDIV, ACH, SLIP, splits & crypto',
                    onTap: _busy
                        ? null
                        : () =>
                            _pickCsv(forceSource: ImportSource.robinhoodCsv),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'crypto.png',
                    color: const Color(0xFF7E57C2),
                    title: 'Kraken Ledgers or Trades CSV',
                    subtitle:
                        'Auto-pairs refid trades, FX swaps & Earn rewards',
                    onTap: _busy ? null : () => _pickCsv(),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'folder.png',
                    color: const Color(0xFF78909C),
                    title: 'Generic CSV (Column Mapper)',
                    subtitle: 'Map columns from any brokerage or spreadsheet',
                    onTap: _busy
                        ? null
                        : () => _pickCsv(forceSource: ImportSource.genericCsv),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Optional Read-Only Kraken API Sync (neatly collapsed)
            CashewCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Kraken Read-Only API Sync (Optional)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                children: [
                  TextField(
                    controller: _krakenKeyCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Kraken API Key'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _krakenSecretCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Kraken Private Key (Base64)'),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _syncKrakenApi,
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Fetch Kraken Ledgers'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],

          if (_rawGenericCsv != null && _genericHeaders.isNotEmpty) ...[
            const SizedBox(height: 16),
            const CashewSectionHeader(title: 'Map Generic CSV Columns'),
            CashewCard(
              child: Column(
                children: [
                  _colDropdown('Date Column *', _dateCol,
                      (v) => setState(() => _dateCol = v!)),
                  const SizedBox(height: 8),
                  _colDropdown('Activity Type Column *', _typeCol,
                      (v) => setState(() => _typeCol = v!)),
                  const SizedBox(height: 8),
                  _colDropdown('Symbol Column', _symbolCol,
                      (v) => setState(() => _symbolCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Quantity Column', _qtyCol,
                      (v) => setState(() => _qtyCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Unit Price Column', _priceCol,
                      (v) => setState(() => _priceCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Total Amount Column', _amtCol,
                      (v) => setState(() => _amtCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Currency Column', _curCol,
                      (v) => setState(() => _curCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Fee Column', _feeCol,
                      (v) => setState(() => _feeCol = v),
                      nullable: true),
                  const SizedBox(height: 8),
                  _colDropdown('Notes Column', _notesCol,
                      (v) => setState(() => _notesCol = v),
                      nullable: true),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _applyGenericMapping,
                      child: const Text('Build Preview'),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_busy) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],

          if (_preview != null) ...[
            const SizedBox(height: 16),
            CashewSectionHeader(title: 'Preview (${_preview!.source.label})'),
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CashewPill(
                        label: '${_preview!.newRows.length} New',
                        color: pColors.gain,
                      ),
                      CashewPill(
                        label: '${_preview!.duplicateCount} Duplicates Skipped',
                        color: pColors.upcoming,
                      ),
                      if (_preview!.warnings.isNotEmpty)
                        CashewPill(
                          label: '${_preview!.warnings.length} Warnings',
                          color: pColors.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final row in _preview!.newRows.take(25))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${row.activityType.label}${(row.assetName ?? row.symbol) != null ? ' · ${row.assetName ?? row.symbol}' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${DateFormat('yyyy-MM-dd').format(row.timestamp)}'
                        '${(row.quantity ?? Decimal.zero) > Decimal.zero ? ' · Qty ${DecimalUtils.formatQuantity(row.quantity!)}' : ''}',
                      ),
                      trailing: Text(
                        DecimalUtils.formatCurrency(
                          row.cashAmount ?? Decimal.zero,
                          row.currency,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'Replace existing transactions in this account',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    subtitle: Text(
                      _replaceAccountActivities
                          ? 'Clears current transactions in the selected account before importing to prevent duplicate holdings'
                          : 'Appends new rows and skips SHA-256 duplicates',
                      style: TextStyle(fontSize: 11.5, color: pColors.textMuted),
                    ),
                    value: _replaceAccountActivities,
                    onChanged: (v) =>
                        setState(() => _replaceAccountActivities = v),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_busy ||
                              (!_replaceAccountActivities &&
                                  _preview!.newRows.isEmpty) ||
                              _preview!.rows.isEmpty)
                          ? null
                          : _commitPreview,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: Text(_replaceAccountActivities
                          ? 'Replace & Import ${_preview!.rows.length} Activities'
                          : 'Import ${_preview!.newRows.length} Activities'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _colDropdown(
    String label,
    int? value,
    ValueChanged<int?> onChanged, {
    bool nullable = false,
  }) {
    return DropdownButtonFormField<int?>(
      key: ValueKey('${label}_${value}_${_genericHeaders.length}'),
      initialValue: value,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        if (nullable) const DropdownMenuItem<int?>(value: null, child: Text('None')),
        for (var i = 0; i < _genericHeaders.length; i++)
          DropdownMenuItem<int?>(
            value: i,
            child: Text('${i + 1}: ${_genericHeaders[i]}'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class _ImporterOptionTile extends StatelessWidget {
  const _ImporterOptionTile({
    required this.iconName,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String iconName;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Row(
        children: [
          CashewIcons.badge(iconName, color: color, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14.5)),
                Text(subtitle,
                    style: TextStyle(fontSize: 12, color: pColors.textMuted)),
              ],
            ),
          ),
          const Icon(Icons.upload_file_rounded),
        ],
      ),
    );
  }
}
