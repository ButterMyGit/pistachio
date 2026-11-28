import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/services/importers/kraken_api_service.dart';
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
  String? _rawGenericCsv;
  List<String> _genericHeaders = [];
  int _dateCol = 0;
  int _typeCol = 1;
  int? _symbolCol;
  int? _qtyCol;
  int? _priceCol;
  int? _amtCol;
  int? _curCol;
  int? _feeCol;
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

  Future<void> _pickCsv({ImportSource? forceSource}) async {
    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a target account first.')),
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'tsv', 'txt'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _busy = true);
    try {
      final content = await File(result.files.single.path!).readAsString();
      final db = ref.read(databaseProvider);
      final existingHashes = await db.getAllDedupeHashes();
      final detected = forceSource ?? CsvImporters.detectSource(content);

      if (detected == ImportSource.genericCsv) {
        final headers = CsvImporters.extractHeaders(content);
        setState(() {
          _rawGenericCsv = content;
          _genericHeaders = headers;
          _dateCol = 0;
          _typeCol = headers.length > 1 ? 1 : 0;
          _symbolCol = headers.length > 2 ? 2 : null;
          _qtyCol = headers.length > 3 ? 3 : null;
          _priceCol = headers.length > 4 ? 4 : null;
          _amtCol = headers.length > 5 ? 5 : null;
          _preview = null;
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
    final existingHashes = await ref.read(databaseProvider).getAllDedupeHashes();
    final parsed = CsvImporters.parseGenericCsv(
      csvContent: _rawGenericCsv!,
      accountId: _selectedAccountId!,
      existingHashes: existingHashes,
      mapping: GenericCsvMapping(
        dateCol: _dateCol,
        typeCol: _typeCol,
        symbolCol: _symbolCol,
        quantityCol: _qtyCol,
        priceCol: _priceCol,
        amountCol: _amtCol,
        currencyCol: _curCol,
        feeCol: _feeCol,
        defaultCurrency: ref.read(appSettingsProvider).baseCurrency,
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
      );
      ref.invalidate(netWorthSeriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Imported ${summary.insertedCount} activities (${summary.skippedDuplicates} duplicates skipped).',
            ),
          ),
        );
        setState(() {
          _preview = null;
          _rawGenericCsv = null;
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
          if (accounts.isEmpty)
            EmptyStateCard(
              iconName: 'investment.png',
              title: 'Create a Target Account First',
              subtitle:
                  'Create your Schwab, Robinhood, or Kraken account before importing statements.',
              buttonLabel: 'Create Account',
              onButtonTap: () async {
                final created = await showAccountEditorSheet(context);
                if (created != null && mounted) {
                  setState(() => _selectedAccountId = created.id);
                }
              },
            )
          else ...[
            CashewCard(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedAccountId,
                decoration:
                    const InputDecoration(labelText: 'Import Into Account'),
                items: accounts
                    .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedAccountId = v;
                  _preview = null;
                }),
              ),
            ),
            const SizedBox(height: 14),

            // CSV Import Cards
            const CashewSectionHeader(title: 'CSV / TSV File Importers'),
            CashewCard(
              child: Column(
                children: [
                  _ImporterOptionTile(
                    iconName: 'bank.png',
                    color: const Color(0xFF42A5F5),
                    title: 'Charles Schwab Transactions CSV',
                    subtitle: 'Auto-handles Buy, Sell, DRIP, Dividends, Splits, Tax, Transfers',
                    onTap: _busy ? null : () => _pickCsv(forceSource: ImportSource.schwabCsv),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'plant.png',
                    color: const Color(0xFF63A355),
                    title: 'Robinhood Account Activity CSV',
                    subtitle: 'Supports fractional shares, CDIV, ACH, SLIP, splits & crypto',
                    onTap: _busy ? null : () => _pickCsv(forceSource: ImportSource.robinhoodCsv),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'crypto.png',
                    color: const Color(0xFF7E57C2),
                    title: 'Kraken Ledgers or Trades CSV',
                    subtitle: 'Auto-pairs multi-leg refid trades, FX swaps & Earn rewards',
                    onTap: _busy ? null : () => _pickCsv(),
                  ),
                  const Divider(height: 18),
                  _ImporterOptionTile(
                    iconName: 'folder.png',
                    color: const Color(0xFF78909C),
                    title: 'Generic CSV (Custom Column Mapper)',
                    subtitle: 'Map columns from any other brokerage or spreadsheet',
                    onTap: _busy ? null : () => _pickCsv(forceSource: ImportSource.genericCsv),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Optional Read-Only Kraken API Sync
            const CashewSectionHeader(title: 'Kraken Read-Only API Sync'),
            CashewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Optional: paste a read-only Kraken API key ("Query Funds" + "Query Ledger Entries" only). Stored encrypted in Android Keystore.',
                    style: TextStyle(fontSize: 12.5, color: pColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _krakenKeyCtrl,
                    decoration: const InputDecoration(labelText: 'Kraken API Key'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _krakenSecretCtrl,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: 'Kraken Private Key (Base64)'),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _syncKrakenApi,
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text('Fetch Kraken Ledgers Preview'),
                    ),
                  ),
                ],
              ),
            ),

            // Generic CSV Column Mapper UI
            if (_rawGenericCsv != null && _genericHeaders.isNotEmpty) ...[
              const SizedBox(height: 16),
              const CashewSectionHeader(title: 'Map Generic CSV Columns'),
              CashewCard(
                child: Column(
                  children: [
                    _colDropdown('Date Column *', _dateCol, (v) => setState(() => _dateCol = v!)),
                    const SizedBox(height: 8),
                    _colDropdown('Activity Type Column *', _typeCol, (v) => setState(() => _typeCol = v!)),
                    const SizedBox(height: 8),
                    _colDropdown('Symbol Column', _symbolCol, (v) => setState(() => _symbolCol = v), nullable: true),
                    const SizedBox(height: 8),
                    _colDropdown('Quantity Column', _qtyCol, (v) => setState(() => _qtyCol = v), nullable: true),
                    const SizedBox(height: 8),
                    _colDropdown('Unit Price Column', _priceCol, (v) => setState(() => _priceCol = v), nullable: true),
                    const SizedBox(height: 8),
                    _colDropdown('Total Amount Column', _amtCol, (v) => setState(() => _amtCol = v), nullable: true),
                    const SizedBox(height: 8),
                    _colDropdown('Currency Column', _curCol, (v) => setState(() => _curCol = v), nullable: true),
                    const SizedBox(height: 8),
                    _colDropdown('Fee Column', _feeCol, (v) => setState(() => _feeCol = v), nullable: true),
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

            // Import Preview & Deduplication Summary
            if (_preview != null) ...[
              const SizedBox(height: 18),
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
                    if (_preview!.warnings.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final w in _preview!.warnings.take(4))
                        Text('• $w',
                            style: TextStyle(
                                fontSize: 12, color: pColors.warning)),
                    ],
                    const SizedBox(height: 12),
                    for (final row in _preview!.newRows.take(25))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${row.activityType.label}${row.symbol != null ? ' ${row.symbol}' : ''}'
                          '${row.counterpartySymbol != null ? ' → ${row.counterpartySymbol}' : ''}',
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
                    if (_preview!.newRows.length > 25)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          '...and ${_preview!.newRows.length - 25} more rows',
                          style: TextStyle(color: pColors.textMuted),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            (_busy || _preview!.newRows.isEmpty) ? null : _commitPreview,
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text(
                          'Import ${_preview!.newRows.length} Activities',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
