import 'package:csv/csv.dart';
import 'package:decimal/decimal.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/import_models.dart';

class GenericCsvMapping {
  const GenericCsvMapping({
    required this.dateCol,
    required this.typeCol,
    this.symbolCol,
    this.nameCol,
    this.quantityCol,
    this.priceCol,
    this.amountCol,
    this.currencyCol,
    this.feeCol,
    this.taxCol,
    this.notesCol,
    this.marketPriceCol,
    this.metadataCol,
    this.priceHistoryCol,
    this.defaultCurrency = 'USD',
    this.defaultAssetClass = AssetClass.equity,
  });

  final int dateCol;
  final int typeCol;
  final int? symbolCol;
  final int? nameCol;
  final int? quantityCol;
  final int? priceCol;
  final int? amountCol;
  final int? currencyCol;
  final int? feeCol;
  final int? taxCol;
  final int? notesCol;
  final int? marketPriceCol;
  final int? metadataCol;
  final int? priceHistoryCol;
  final String defaultCurrency;
  final AssetClass defaultAssetClass;
}

class CsvImporters {
  static const Set<String> _fiatCodes = {
    'USD', 'EUR', 'GBP', 'CAD', 'AUD', 'CHF', 'JPY', 'CNY', 'HKD', 'SGD',
    'NZD', 'SEK', 'NOK', 'DKK', 'INR', 'KRW', 'MXN', 'BRL', 'PLN', 'ZAR', 'AED',
  };

  /// Normalize Kraken asset identifiers (e.g. XXBT -> BTC, ZUSD -> USD, ETH.S -> ETH).
  static ({String symbol, bool isStaked, bool isFiat}) normalizeKrakenAsset(
    String raw,
  ) {
    var s = raw.trim().toUpperCase();
    var isStaked = false;
    // Strip staking / earn / flexible / bonded suffixes (.S, .F, .M, .B, .P, .T, 21.S, etc.)
    final dotIdx = s.indexOf('.');
    if (dotIdx > 0) {
      isStaked = true;
      s = s.substring(0, dotIdx);
    }
    // Strip trailing digits on staking codes like ETH2 / SOL03
    if (s == 'ETH2') {
      isStaked = true;
      s = 'ETH';
    }
    const map = {
      'XXBT': 'BTC',
      'XBT': 'BTC',
      'XETH': 'ETH',
      'XXRP': 'XRP',
      'XLTC': 'LTC',
      'XXDG': 'DOGE',
      'XDG': 'DOGE',
      'XXMR': 'XMR',
      'XXLM': 'XLM',
      'XZEC': 'ZEC',
      'XETC': 'ETC',
      'XREP': 'REP',
      'XICN': 'ICN',
      'XMLN': 'MLN',
      'ZUSD': 'USD',
      'ZEUR': 'EUR',
      'ZGBP': 'GBP',
      'ZCAD': 'CAD',
      'ZJPY': 'JPY',
      'ZAUD': 'AUD',
      'ZCHF': 'CHF',
      'ZKRW': 'KRW',
    };
    final norm = map[s] ?? s;
    return (symbol: norm, isStaked: isStaked, isFiat: _fiatCodes.contains(norm));
  }

  /// Auto-detect CSV broker format from file contents.
  static ImportSource detectSource(String csvContent) {
    final sample = csvContent
        .split('\n')
        .take(5)
        .join('\n')
        .toLowerCase();

    if (sample.contains('activity date') && sample.contains('trans code')) {
      return ImportSource.robinhoodCsv;
    }
    if (sample.contains('fees & comm') ||
        (sample.contains('action') &&
            sample.contains('symbol') &&
            sample.contains('quantity') &&
            sample.contains('amount'))) {
      return ImportSource.schwabCsv;
    }
    if (sample.contains('txid') &&
        sample.contains('refid') &&
        sample.contains('aclass')) {
      return ImportSource.krakenLedgersCsv;
    }
    if (sample.contains('txid') &&
        sample.contains('ordertxid') &&
        sample.contains('pair') &&
        sample.contains('vol')) {
      return ImportSource.krakenTradesCsv;
    }
    return ImportSource.genericCsv;
  }

  static ImportPreviewResult parseAuto({
    required String csvContent,
    required String accountId,
    Set<String> existingHashes = const {},
    ImportSource? forceSource,
  }) {
    final source = forceSource ?? detectSource(csvContent);
    return switch (source) {
      ImportSource.schwabCsv => parseSchwabCsv(
          csvContent: csvContent,
          accountId: accountId,
          existingHashes: existingHashes,
        ),
      ImportSource.robinhoodCsv => parseRobinhoodCsv(
          csvContent: csvContent,
          accountId: accountId,
          existingHashes: existingHashes,
        ),
      ImportSource.krakenLedgersCsv => parseKrakenLedgersCsv(
          csvContent: csvContent,
          accountId: accountId,
          existingHashes: existingHashes,
        ),
      ImportSource.krakenTradesCsv => parseKrakenTradesCsv(
          csvContent: csvContent,
          accountId: accountId,
          existingHashes: existingHashes,
        ),
      _ => ImportPreviewResult(
          source: ImportSource.genericCsv,
          rows: const [],
          warnings: const ['Select column mappings for this custom CSV file.'],
          duplicateHashes: existingHashes,
        ),
    };
  }

  /// Parse Charles Schwab Transactions CSV:
  /// Optional banner line -> `Date,Action,Symbol,Description,Quantity,Price,Fees & Comm,Amount` -> optional `Transactions Total` footer.
  static ImportPreviewResult parseSchwabCsv({
    required String csvContent,
    required String accountId,
    Set<String> existingHashes = const {},
  }) {
    final table = _decodeCsv(csvContent);
    final rows = <ParsedImportRow>[];
    final warnings = <String>[];

    // Find header row index
    var headerIdx = -1;
    for (var i = 0; i < table.length && i < 10; i++) {
      final line = table[i].map((e) => e.toString().trim().toLowerCase()).toList();
      if (line.contains('date') && line.contains('action')) {
        headerIdx = i;
        break;
      }
    }
    if (headerIdx == -1) {
      return ImportPreviewResult(
        source: ImportSource.schwabCsv,
        rows: const [],
        warnings: const ['Could not locate Schwab header row (Date, Action, Symbol, ...).'],
        duplicateHashes: existingHashes,
      );
    }

    final headers =
        table[headerIdx].map((e) => e.toString().trim().toLowerCase()).toList();
    int col(String name) => headers.indexWhere((h) => h.contains(name));

    final dateCol = col('date');
    final actionCol = col('action');
    final symbolCol = col('symbol');
    final descCol = col('description');
    final qtyCol = col('quantity');
    final priceCol = col('price');
    final feeCol = col('fee');
    final amtCol = col('amount');

    // First pass: collect raw rows so we can:
    //  1) use the "as of" effective trade date ("08/11/2026 as of 08/10/2026" -> 08/10/2026)
    //  2) deduplicate paired "Reinvest Dividend"/"Qual Div Reinvest" + "Reinvest Shares" into 1 DRIP
    //  3) convert Schwab's Stock Split added-shares quantity into an exact split multiplier!
    final rawEntries = <({
      int lineNum,
      DateTime ts,
      String actionRaw,
      String action,
      String symbol,
      String desc,
      Decimal qty,
      Decimal price,
      Decimal fee,
      Decimal rawAmt,
    })>[];

    final reinvestShareKeys = <String>{};

    for (var i = headerIdx + 1; i < table.length; i++) {
      final r = table[i];
      if (r.isEmpty) continue;
      final dateStr = _cell(r, dateCol);
      if (dateStr.isEmpty ||
          dateStr.toLowerCase().contains('transactions total')) {
        continue;
      }

      // Prefer the "as of" effective date when Schwab posts delayed settlement dates
      final parts = dateStr.split(' as of ');
      final effectiveDateStr = parts.length > 1 ? parts.last.trim() : parts.first.trim();
      final ts = _parseDate(effectiveDateStr);
      if (ts == null) {
        warnings.add('Row ${i + 1}: Unrecognized date "$dateStr"');
        continue;
      }

      final actionRaw = _cell(r, actionCol);
      final action = actionRaw.toLowerCase();
      final symbol = _cell(r, symbolCol).toUpperCase();
      final desc = _cell(r, descCol);
      final qty = DecimalUtils.parse(_cell(r, qtyCol)).abs();
      final price = DecimalUtils.parse(_cell(r, priceCol)).abs();
      final fee = DecimalUtils.parse(_cell(r, feeCol)).abs();
      final rawAmt = DecimalUtils.parse(_cell(r, amtCol));

      if (action.contains('reinvest shares') && symbol.isNotEmpty) {
        final k = '${ts.toIso8601String().substring(0, 10)}|$symbol|${DecimalUtils.quantizeCash(rawAmt.abs(), 'USD')}';
        reinvestShareKeys.add(k);
      }

      rawEntries.add((
        lineNum: i + 1,
        ts: ts,
        actionRaw: actionRaw,
        action: action,
        symbol: symbol,
        desc: desc,
        qty: qty,
        price: price,
        fee: fee,
        rawAmt: rawAmt,
      ));
    }

    // Sort chronologically so running share quantities are exact when resolving Schwab splits!
    rawEntries.sort((a, b) => a.ts.compareTo(b.ts));
    final runningShares = <String, Decimal>{};
    final rowOccurrence = <String, int>{};

    for (final e in rawEntries) {
      final actionRaw = e.actionRaw;
      final action = e.action;
      final symbol = e.symbol;
      final desc = e.desc;
      final qty = e.qty;
      final price = e.price;
      final fee = e.fee;
      final rawAmt = e.rawAmt;
      final absAmt = rawAmt.abs();
      final ts = e.ts;

      // Skip the cash-credit twin of a paired DRIP ("Reinvest Dividend" / "Qual Div Reinvest")
      // when a matching "Reinvest Shares" row exists for the same day/symbol/amount!
      if ((action.contains('reinvest dividend') ||
              action.contains('qual div reinvest')) &&
          qty == Decimal.zero &&
          symbol.isNotEmpty) {
        final k = '${ts.toIso8601String().substring(0, 10)}|$symbol|${DecimalUtils.quantizeCash(absAmt, 'USD')}';
        if (reinvestShareKeys.contains(k)) {
          continue;
        }
      }

      ActivityType? type;
      var isDrip = false;
      Decimal? tax;

      if (action == 'buy' || action.contains('buy to open')) {
        type = ActivityType.buy;
      } else if (action == 'sell' || action.contains('sell to close')) {
        type = ActivityType.sell;
      } else if (action.contains('reinvest shares')) {
        type = ActivityType.dividend;
        isDrip = true;
      } else if (action.contains('dividend') ||
          action.contains('div') ||
          action.contains('qual div reinvest')) {
        type = ActivityType.dividend;
      } else if (action.contains('interest')) {
        type = ActivityType.interest;
      } else if (action.contains('tax') || action.contains('withholding')) {
        type = ActivityType.tax;
        tax = absAmt;
      } else if (action.contains('split')) {
        type = ActivityType.split;
      } else if (action.contains('fee') || action.contains('adr mgmt')) {
        type = ActivityType.fee;
      } else if (action.contains('moneylink') ||
          action.contains('wire') ||
          action.contains('journal') ||
          action.contains('ach') ||
          action.contains('funds received') ||
          action.contains('transfer')) {
        if (symbol.isNotEmpty && qty > Decimal.zero) {
          type = rawAmt >= Decimal.zero
              ? ActivityType.transferExternalIn
              : ActivityType.transferExternalOut;
        } else {
          type = rawAmt >= Decimal.zero
              ? ActivityType.deposit
              : ActivityType.withdrawal;
        }
      } else if (action.contains('credit') ||
          action.contains('promo') ||
          action.contains('award')) {
        type = ActivityType.credit;
      } else {
        warnings.add('Row ${e.lineNum}: Skipped unsupported Schwab action "$actionRaw"');
        continue;
      }

      // Compute clean authoritative cash amount (excluding fee if Schwab bundled it)
      var cashAmount = absAmt;
      if (type == ActivityType.buy && fee > Decimal.zero && absAmt > fee) {
        cashAmount = absAmt - fee;
      } else if (type == ActivityType.sell && fee > Decimal.zero) {
        cashAmount = absAmt + fee;
      }

      var effectiveQty =
          (type == ActivityType.buy || type == ActivityType.sell) &&
                  qty == Decimal.zero &&
                  price > Decimal.zero &&
                  cashAmount > Decimal.zero
              ? DecimalUtils.div(cashAmount, price, scale: 8)
              : qty;

      // Schwab logs Stock Split Quantity as ADDITIONAL shares issued (e.g. +0.76 on 0.152 held -> 6:1 split).
      if (type == ActivityType.split && symbol.isNotEmpty && qty > Decimal.zero) {
        final heldBefore = runningShares[symbol] ?? Decimal.zero;
        if (heldBefore > Decimal.zero) {
          effectiveQty = DecimalUtils.div(heldBefore + qty, heldBefore, scale: 6);
          runningShares[symbol] = heldBefore + qty;
        }
      } else if (symbol.isNotEmpty && effectiveQty > Decimal.zero) {
        if (type == ActivityType.buy ||
            (type == ActivityType.dividend && isDrip) ||
            type == ActivityType.transferExternalIn) {
          runningShares[symbol] = (runningShares[symbol] ?? Decimal.zero) + effectiveQty;
        } else if (type == ActivityType.sell ||
            type == ActivityType.transferExternalOut) {
          runningShares[symbol] = (runningShares[symbol] ?? Decimal.zero) - effectiveQty;
        }
      }

      final baseSig =
          '${ts.toIso8601String().substring(0, 10)}|${type.dbValue}|$symbol|$effectiveQty|$cashAmount';
      final occ = (rowOccurrence[baseSig] ?? 0) + 1;
      rowOccurrence[baseSig] = occ;
      final hash = ImportUtils.computeDedupeHash(
        source: ImportSource.schwabCsv.dbValue,
        accountId: accountId,
        timestamp: ts,
        type: type,
        symbol: symbol.isEmpty ? null : symbol,
        quantity: effectiveQty,
        cashAmount: cashAmount,
        currency: 'USD',
        externalRef: occ > 1 ? '$baseSig#$occ' : null,
      );

      rows.add(
        ParsedImportRow(
          timestamp: ts,
          activityType: type,
          symbol: symbol.isEmpty ? null : symbol,
          assetName: desc.isNotEmpty ? desc : (symbol.isEmpty ? null : symbol),
          assetClass: AssetClass.equity,
          quantity: effectiveQty,
          unitPrice: price,
          cashAmount: cashAmount,
          currency: 'USD',
          fee: fee,
          tax: tax ?? Decimal.zero,
          isDrip: isDrip,
          dedupeHash: hash,
          source: ImportSource.schwabCsv,
          notes: '$actionRaw${desc.isNotEmpty ? " · $desc" : ""}',
        ),
      );
    }

    return ImportPreviewResult(
      source: ImportSource.schwabCsv,
      rows: rows,
      warnings: warnings,
      duplicateHashes: existingHashes,
    );
  }

  /// Parse Robinhood Account Activity CSV:
  /// `Activity Date,Process Date,Settle Date,Instrument,Description,Trans Code,Quantity,Price,Amount`
  static ImportPreviewResult parseRobinhoodCsv({
    required String csvContent,
    required String accountId,
    Set<String> existingHashes = const {},
  }) {
    final table = _decodeCsv(csvContent);
    final rows = <ParsedImportRow>[];
    final warnings = <String>[];

    var headerIdx = -1;
    for (var i = 0; i < table.length && i < 10; i++) {
      final line = table[i].map((e) => e.toString().trim().toLowerCase()).toList();
      if (line.contains('activity date') && line.contains('trans code')) {
        headerIdx = i;
        break;
      }
    }
    if (headerIdx == -1) {
      return ImportPreviewResult(
        source: ImportSource.robinhoodCsv,
        rows: const [],
        warnings: const ['Could not locate Robinhood Activity CSV headers.'],
        duplicateHashes: existingHashes,
      );
    }

    final headers =
        table[headerIdx].map((e) => e.toString().trim().toLowerCase()).toList();
    int col(String name) => headers.indexWhere((h) => h.contains(name));

    final dateCol = col('activity date');
    final instCol = col('instrument');
    final descCol = col('description');
    final codeCol = col('trans code');
    final qtyCol = col('quantity');
    final priceCol = col('price');
    final amtCol = col('amount');

    // Pass 1: collect rows so we can pair CDIV + next-day "Dividend Reinvestment" Buy into 1 DRIP
    final rawRows = <({
      int lineNum,
      DateTime ts,
      String code,
      String symbol,
      String desc,
      Decimal qty,
      Decimal price,
      Decimal rawAmt,
    })>[];

    final dripBuyMatchKeys = <String>{};

    for (var i = headerIdx + 1; i < table.length; i++) {
      final r = table[i];
      if (r.isEmpty) continue;
      final dateStr = _cell(r, dateCol);
      if (dateStr.isEmpty) continue;
      final ts = _parseDate(dateStr);
      if (ts == null) continue;

      final code = _cell(r, codeCol).toUpperCase();
      final symbol = _cell(r, instCol).toUpperCase();
      final desc = _cell(r, descCol).replaceAll('\n', ' ').trim();
      final qtyRaw = _cell(r, qtyCol).replaceAll(RegExp(r'[Ss]$'), '');
      final qty = DecimalUtils.parse(qtyRaw).abs();
      final price = DecimalUtils.parse(_cell(r, priceCol)).abs();
      final rawAmt = DecimalUtils.parse(_cell(r, amtCol));

      if (code == 'BUY' &&
          desc.toLowerCase().contains('dividend reinvestment') &&
          symbol.isNotEmpty) {
        final keyAmt = DecimalUtils.quantizeCash(rawAmt.abs(), 'USD');
        // CDIV is usually 0 or 1-2 days before the DRIP Buy
        for (var d = 0; d <= 3; d++) {
          final day = ts.subtract(Duration(days: d));
          dripBuyMatchKeys
              .add('${day.toIso8601String().substring(0, 10)}|$symbol|$keyAmt');
        }
      }

      rawRows.add((
        lineNum: i + 1,
        ts: ts,
        code: code,
        symbol: symbol,
        desc: desc,
        qty: qty,
        price: price,
        rawAmt: rawAmt,
      ));
    }

    rawRows.sort((a, b) => a.ts.compareTo(b.ts));
    final rhOccurrence = <String, int>{};

    for (final e in rawRows) {
      final code = e.code;
      var symbol = e.symbol;
      final desc = e.desc;
      final qty = e.qty;
      final price = e.price;
      final rawAmt = e.rawAmt;
      final absAmt = rawAmt.abs();
      final ts = e.ts;

      // Skip CDIV cash credit twin when paired with a "Dividend Reinvestment" Buy
      if (code == 'CDIV' && symbol.isNotEmpty) {
        final k =
            '${ts.toIso8601String().substring(0, 10)}|$symbol|${DecimalUtils.quantizeCash(absAmt, 'USD')}';
        if (dripBuyMatchKeys.contains(k)) {
          continue;
        }
      }

      ActivityType? type;
      var isDrip = false;

      switch (code) {
        case 'BUY':
          if (desc.toLowerCase().contains('dividend reinvestment')) {
            type = ActivityType.dividend;
            isDrip = true;
          } else {
            type = ActivityType.buy;
          }
        case 'SELL':
          type = ActivityType.sell;
        case 'BTO':
          // Option Buy-To-Open: give option contract a unique symbol from description
          type = ActivityType.buy;
          symbol = _robinhoodOptionSymbol(symbol, desc);
        case 'STC':
          type = ActivityType.sell;
          symbol = _robinhoodOptionSymbol(symbol, desc);
        case 'OEXP':
          type = ActivityType.sell;
          symbol = _robinhoodOptionSymbol(symbol, desc);
        case 'CDIV':
          type = ActivityType.dividend;
        case 'DRIP':
          type = ActivityType.dividend;
          isDrip = true;
        case 'REC':
          // Free stock bonus / share receipt (e.g. sign-up bonus LLY)
          type = absAmt == Decimal.zero
              ? ActivityType.transferExternalIn
              : ActivityType.dividend;
          isDrip = absAmt > Decimal.zero;
        case 'INT':
        case 'SLIP':
          type = ActivityType.interest;
        case 'ACH':
        case 'RTP':
        case 'ITRF':
        case 'WIRE':
        case 'DCF':
          if (desc.toLowerCase().contains('fee')) {
            type = ActivityType.fee;
          } else {
            type = rawAmt >= Decimal.zero
                ? ActivityType.deposit
                : ActivityType.withdrawal;
          }
        case 'SPL':
        case 'SPLIT':
          type = ActivityType.split;
        case 'GOLD':
        case 'FEE':
        case 'DFEE':
        case 'AFEE':
          type = ActivityType.fee;
        case 'TAX':
        case 'WHT':
        case 'NRAT':
          type = ActivityType.tax;
        case 'MISC':
        case 'PROMO':
        case 'REB':
        case 'GM':
          type = ActivityType.credit;
        case 'ACATS':
          type = symbol.isNotEmpty
              ? (qty > Decimal.zero
                  ? ActivityType.transferExternalIn
                  : ActivityType.transferExternalOut)
              : (rawAmt >= Decimal.zero
                  ? ActivityType.deposit
                  : ActivityType.withdrawal);
        default:
          if (code.isNotEmpty) {
            warnings.add('Row ${e.lineNum}: Skipped Robinhood code "$code"');
          }
          continue;
      }

      final isCrypto = desc.toLowerCase().contains('crypto') ||
          {'BTC', 'ETH', 'DOGE', 'SOL', 'LTC', 'USDC', 'SHIB', 'AVAX'}
              .contains(symbol);

      final baseSig =
          '${ts.toIso8601String().substring(0, 10)}|${type.dbValue}|$symbol|$qty|$absAmt';
      final occ = (rhOccurrence[baseSig] ?? 0) + 1;
      rhOccurrence[baseSig] = occ;
      final hash = ImportUtils.computeDedupeHash(
        source: ImportSource.robinhoodCsv.dbValue,
        accountId: accountId,
        timestamp: ts,
        type: type,
        symbol: symbol.isEmpty ? null : symbol,
        quantity: qty,
        cashAmount: absAmt,
        currency: 'USD',
        externalRef: occ > 1 ? '$baseSig#$occ' : null,
      );

      rows.add(
        ParsedImportRow(
          timestamp: ts,
          activityType: type,
          symbol: symbol.isEmpty ? null : symbol,
          assetName: symbol.isEmpty ? null : symbol,
          assetClass: isCrypto ? AssetClass.digitalAsset : AssetClass.equity,
          quantity: qty,
          unitPrice: price,
          cashAmount: absAmt,
          currency: 'USD',
          isDrip: isDrip,
          dedupeHash: hash,
          source: ImportSource.robinhoodCsv,
          notes: '$code${desc.isNotEmpty ? " · $desc" : ""}',
        ),
      );
    }

    return ImportPreviewResult(
      source: ImportSource.robinhoodCsv,
      rows: rows,
      warnings: warnings,
      duplicateHashes: existingHashes,
    );
  }

  /// Parse Kraken Ledgers CSV (`txid, refid, time, type, subtype, aclass, asset, amount, fee, balance`)
  /// pairing multi-leg trades/conversions via shared `refid`!
  static ImportPreviewResult parseKrakenLedgersCsv({
    required String csvContent,
    required String accountId,
    Set<String> existingHashes = const {},
  }) {
    final table = _decodeCsv(csvContent);
    if (table.length < 2) {
      return ImportPreviewResult(
        source: ImportSource.krakenLedgersCsv,
        rows: const [],
        warnings: const ['Kraken Ledgers CSV is empty.'],
        duplicateHashes: existingHashes,
      );
    }

    final headers =
        table.first.map((e) => e.toString().trim().toLowerCase()).toList();
    int col(String name) => headers.indexOf(name);

    final txidCol = col('txid');
    final refidCol = col('refid');
    final timeCol = col('time');
    final typeCol = col('type');
    final subtypeCol = col('subtype');
    final assetCol = col('asset');
    final amtCol = col('amount');
    final feeCol = col('fee');

    final rawLedgers = <KrakenLedgerEntry>[];
    for (var i = 1; i < table.length; i++) {
      final r = table[i];
      if (r.isEmpty) continue;
      final txid = _cell(r, txidCol);
      final refid = _cell(r, refidCol);
      final ts = _parseDate(_cell(r, timeCol));
      if (ts == null) continue;
      final type = _cell(r, typeCol).toLowerCase();
      final subtype = subtypeCol >= 0 ? _cell(r, subtypeCol).toLowerCase() : '';
      final assetRaw = _cell(r, assetCol);
      final amount = DecimalUtils.parse(_cell(r, amtCol));
      final fee = DecimalUtils.parse(_cell(r, feeCol)).abs();
      if (assetRaw.isEmpty) continue;

      rawLedgers.add(
        KrakenLedgerEntry(
          txid: txid,
          refid: refid,
          timestamp: ts,
          type: type,
          subtype: subtype,
          assetRaw: assetRaw,
          amount: amount,
          fee: fee,
        ),
      );
    }

    return buildRowsFromKrakenLedgers(
      entries: rawLedgers,
      accountId: accountId,
      source: ImportSource.krakenLedgersCsv,
      existingHashes: existingHashes,
    );
  }

  /// Shared pairing engine used by BOTH Kraken Ledgers CSV and Kraken Read-Only API!
  static ImportPreviewResult buildRowsFromKrakenLedgers({
    required List<KrakenLedgerEntry> entries,
    required String accountId,
    required ImportSource source,
    Set<String> existingHashes = const {},
  }) {
    final rows = <ParsedImportRow>[];
    final warnings = <String>[];

    // Group trade / spend / receive legs by refid
    final groupedTrades = <String, List<KrakenLedgerEntry>>{};
    final singles = <KrakenLedgerEntry>[];

    for (final e in entries) {
      if ({'trade', 'spend', 'receive'}.contains(e.type) &&
          e.refid.isNotEmpty) {
        groupedTrades.putIfAbsent(e.refid, () => []).add(e);
      } else {
        singles.add(e);
      }
    }

    // 1. Pair 2-leg trades & conversions
    for (final group in groupedTrades.entries) {
      final legs = group.value;
      if (legs.length != 2) {
        warnings.add('Kraken refid ${group.key}: expected 2 trade legs, found ${legs.length}.');
        continue;
      }
      final negLeg = legs.firstWhere(
        (l) => l.amount < Decimal.zero,
        orElse: () => legs.first,
      );
      final posLeg = legs.firstWhere(
        (l) => l != negLeg,
        orElse: () => legs.last,
      );

      final outAsset = normalizeKrakenAsset(negLeg.assetRaw);
      final inAsset = normalizeKrakenAsset(posLeg.assetRaw);
      final outAmt = negLeg.amount.abs();
      final inAmt = posLeg.amount.abs();
      final ts = posLeg.timestamp;

      if (outAsset.isFiat && !inAsset.isFiat) {
        // Fiat spent -> Crypto bought (BUY)
        final fiatCur = outAsset.symbol;
        final unitPrice = inAmt > Decimal.zero
            ? DecimalUtils.div(outAmt, inAmt, scale: 8)
            : Decimal.zero;
        final fee = negLeg.fee; // fiat fee if charged on fiat leg
        final hash = ImportUtils.computeDedupeHash(
          source: source.dbValue,
          accountId: accountId,
          timestamp: ts,
          type: ActivityType.buy,
          symbol: inAsset.symbol,
          quantity: inAmt,
          cashAmount: outAmt,
          currency: fiatCur,
          externalRef: group.key,
        );
        rows.add(
          ParsedImportRow(
            timestamp: ts,
            activityType: ActivityType.buy,
            symbol: inAsset.symbol,
            assetName: inAsset.symbol,
            assetClass: AssetClass.digitalAsset,
            quantity: inAmt,
            unitPrice: unitPrice,
            cashAmount: DecimalUtils.quantizeCash(outAmt, fiatCur),
            currency: fiatCur,
            fee: DecimalUtils.quantizeCash(fee, fiatCur),
            externalRef: group.key,
            dedupeHash: hash,
            source: source,
            notes: 'Kraken buy ${inAsset.symbol}',
          ),
        );
      } else if (!outAsset.isFiat && inAsset.isFiat) {
        // Crypto sold -> Fiat received (SELL)
        final fiatCur = inAsset.symbol;
        final unitPrice = outAmt > Decimal.zero
            ? DecimalUtils.div(inAmt, outAmt, scale: 8)
            : Decimal.zero;
        final fee = posLeg.fee;
        final hash = ImportUtils.computeDedupeHash(
          source: source.dbValue,
          accountId: accountId,
          timestamp: ts,
          type: ActivityType.sell,
          symbol: outAsset.symbol,
          quantity: outAmt,
          cashAmount: inAmt,
          currency: fiatCur,
          externalRef: group.key,
        );
        rows.add(
          ParsedImportRow(
            timestamp: ts,
            activityType: ActivityType.sell,
            symbol: outAsset.symbol,
            assetName: outAsset.symbol,
            assetClass: AssetClass.digitalAsset,
            quantity: outAmt,
            unitPrice: unitPrice,
            cashAmount: DecimalUtils.quantizeCash(inAmt, fiatCur),
            currency: fiatCur,
            fee: DecimalUtils.quantizeCash(fee, fiatCur),
            externalRef: group.key,
            dedupeHash: hash,
            source: source,
            notes: 'Kraken sell ${outAsset.symbol}',
          ),
        );
      } else if (outAsset.isFiat && inAsset.isFiat) {
        // Fiat-to-Fiat FX conversion
        final hash = ImportUtils.computeDedupeHash(
          source: source.dbValue,
          accountId: accountId,
          timestamp: ts,
          type: ActivityType.fundConversion,
          cashAmount: outAmt,
          currency: outAsset.symbol,
          externalRef: group.key,
        );
        rows.add(
          ParsedImportRow(
            timestamp: ts,
            activityType: ActivityType.fundConversion,
            cashAmount: DecimalUtils.quantizeCash(outAmt, outAsset.symbol),
            currency: outAsset.symbol,
            counterpartyCurrency: inAsset.symbol,
            counterpartyQuantity: DecimalUtils.quantizeCash(inAmt, inAsset.symbol),
            fee: DecimalUtils.quantizeCash(negLeg.fee, outAsset.symbol),
            externalRef: group.key,
            dedupeHash: hash,
            source: source,
            notes: 'Kraken FX ${outAsset.symbol} -> ${inAsset.symbol}',
          ),
        );
      } else {
        // Crypto-to-Crypto swap (FUND_CONVERSION)
        final hash = ImportUtils.computeDedupeHash(
          source: source.dbValue,
          accountId: accountId,
          timestamp: ts,
          type: ActivityType.fundConversion,
          symbol: outAsset.symbol,
          quantity: outAmt,
          externalRef: group.key,
        );
        rows.add(
          ParsedImportRow(
            timestamp: ts,
            activityType: ActivityType.fundConversion,
            symbol: outAsset.symbol,
            assetName: outAsset.symbol,
            assetClass: AssetClass.digitalAsset,
            counterpartySymbol: inAsset.symbol,
            counterpartyAssetClass: AssetClass.digitalAsset,
            quantity: outAmt,
            counterpartyQuantity: inAmt,
            currency: 'USD',
            externalRef: group.key,
            dedupeHash: hash,
            source: source,
            notes: 'Kraken swap ${outAsset.symbol} -> ${inAsset.symbol}',
          ),
        );
      }
    }

    // 2. Single-leg deposits, withdrawals, staking/earn rewards
    for (final e in singles) {
      // Skip internal Kraken spot<->staking wallet shuffles so holdings don't double-count
      if (e.type == 'transfer' &&
          (e.subtype.contains('staking') ||
              e.subtype.contains('earn') ||
              e.subtype.contains('spot'))) {
        continue;
      }

      final norm = normalizeKrakenAsset(e.assetRaw);
      final absAmt = e.amount.abs();

      ActivityType? type;
      if (e.type == 'deposit') {
        type = norm.isFiat
            ? ActivityType.deposit
            : ActivityType.transferExternalIn;
      } else if (e.type == 'withdrawal') {
        type = norm.isFiat
            ? ActivityType.withdrawal
            : ActivityType.transferExternalOut;
      } else if (e.type == 'staking' ||
          e.type == 'earn' ||
          e.type == 'reward' ||
          e.type == 'dividend') {
        if (e.subtype == 'allocation' || e.subtype == 'deallocation') {
          continue; // Internal earn allocation move
        }
        type = ActivityType.interest;
      } else if (e.type == 'adjustment' || e.type == 'credit') {
        type = ActivityType.credit;
      } else {
        continue;
      }

      final extRef = e.txid.isNotEmpty ? e.txid : '${e.refid}_${e.assetRaw}';
      final hash = ImportUtils.computeDedupeHash(
        source: source.dbValue,
        accountId: accountId,
        timestamp: e.timestamp,
        type: type,
        symbol: norm.isFiat ? null : norm.symbol,
        quantity: norm.isFiat ? Decimal.zero : absAmt,
        cashAmount: norm.isFiat ? absAmt : Decimal.zero,
        currency: norm.isFiat ? norm.symbol : 'USD',
        externalRef: extRef,
      );

      rows.add(
        ParsedImportRow(
          timestamp: e.timestamp,
          activityType: type,
          symbol: norm.isFiat ? null : norm.symbol,
          assetName: norm.isFiat ? null : norm.symbol,
          assetClass: norm.isFiat ? AssetClass.cash : AssetClass.digitalAsset,
          quantity: norm.isFiat ? Decimal.zero : absAmt,
          cashAmount: norm.isFiat
              ? DecimalUtils.quantizeCash(absAmt, norm.symbol)
              : Decimal.zero,
          currency: norm.isFiat ? norm.symbol : 'USD',
          fee: norm.isFiat
              ? DecimalUtils.quantizeCash(e.fee, norm.symbol)
              : Decimal.zero,
          externalRef: extRef,
          dedupeHash: hash,
          source: source,
          notes:
              'Kraken ${e.type}${norm.isStaked ? " (Earn/Staking)" : ""}',
        ),
      );
    }

    rows.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return ImportPreviewResult(
      source: source,
      rows: rows,
      warnings: warnings,
      duplicateHashes: existingHashes,
    );
  }

  /// Parse Kraken Trades CSV (`txid, ordertxid, pair, time, type, ordertype, price, cost, fee, vol, ...`).
  static ImportPreviewResult parseKrakenTradesCsv({
    required String csvContent,
    required String accountId,
    Set<String> existingHashes = const {},
  }) {
    final table = _decodeCsv(csvContent);
    final rows = <ParsedImportRow>[];
    final warnings = <String>[];
    if (table.length < 2) {
      return ImportPreviewResult(
        source: ImportSource.krakenTradesCsv,
        rows: const [],
        warnings: const ['Kraken Trades CSV is empty.'],
        duplicateHashes: existingHashes,
      );
    }

    final headers =
        table.first.map((e) => e.toString().trim().toLowerCase()).toList();
    int col(String name) => headers.indexOf(name);

    final txidCol = col('txid');
    final pairCol = col('pair');
    final timeCol = col('time');
    final typeCol = col('type');
    final priceCol = col('price');
    final costCol = col('cost');
    final feeCol = col('fee');
    final volCol = col('vol');

    for (var i = 1; i < table.length; i++) {
      final r = table[i];
      if (r.isEmpty) continue;
      final txid = _cell(r, txidCol);
      final pair = _cell(r, pairCol).toUpperCase();
      final ts = _parseDate(_cell(r, timeCol));
      if (ts == null || pair.isEmpty) continue;

      final side = _cell(r, typeCol).toLowerCase();
      final price = DecimalUtils.parse(_cell(r, priceCol)).abs();
      final cost = DecimalUtils.parse(_cell(r, costCol)).abs();
      final fee = DecimalUtils.parse(_cell(r, feeCol)).abs();
      final vol = DecimalUtils.parse(_cell(r, volCol)).abs();

      final split = _splitKrakenPair(pair);
      final type = side == 'sell' ? ActivityType.sell : ActivityType.buy;

      final hash = ImportUtils.computeDedupeHash(
        source: ImportSource.krakenTradesCsv.dbValue,
        accountId: accountId,
        timestamp: ts,
        type: type,
        symbol: split.base,
        quantity: vol,
        cashAmount: cost,
        currency: split.quote,
        externalRef: txid.isNotEmpty ? txid : null,
      );

      rows.add(
        ParsedImportRow(
          timestamp: ts,
          activityType: type,
          symbol: split.base,
          assetName: split.base,
          assetClass: AssetClass.digitalAsset,
          quantity: vol,
          unitPrice: price,
          cashAmount: DecimalUtils.quantizeCash(cost, split.quote),
          currency: split.quote,
          fee: DecimalUtils.quantizeCash(fee, split.quote),
          externalRef: txid.isNotEmpty ? txid : null,
          dedupeHash: hash,
          source: ImportSource.krakenTradesCsv,
          notes: 'Kraken trade $pair',
        ),
      );
    }

    return ImportPreviewResult(
      source: ImportSource.krakenTradesCsv,
      rows: rows,
      warnings: warnings,
      duplicateHashes: existingHashes,
    );
  }

  /// Parse any arbitrary CSV file using user-selected column mappings.
  static ImportPreviewResult parseGenericCsv({
    required String csvContent,
    required String accountId,
    required GenericCsvMapping mapping,
    Set<String> existingHashes = const {},
  }) {
    final table = _decodeCsv(csvContent);
    final rows = <ParsedImportRow>[];
    final warnings = <String>[];
    final rowOccurrence = <String, int>{};

    for (var i = 1; i < table.length; i++) {
      final r = table[i];
      if (r.isEmpty) continue;
      final ts = _parseDate(_cell(r, mapping.dateCol));
      if (ts == null) {
        warnings.add('Row ${i + 1}: Invalid date.');
        continue;
      }

      final typeRaw = _cell(r, mapping.typeCol).toLowerCase();
      final type = _guessActivityType(typeRaw);
      final symbol =
          mapping.symbolCol != null ? _cell(r, mapping.symbolCol!).toUpperCase() : '';
      final assetName =
          mapping.nameCol != null ? _cell(r, mapping.nameCol!).trim() : '';
      final qty = mapping.quantityCol != null
          ? DecimalUtils.parse(_cell(r, mapping.quantityCol!)).abs()
          : Decimal.zero;
      final price = mapping.priceCol != null
          ? DecimalUtils.parse(_cell(r, mapping.priceCol!)).abs()
          : Decimal.zero;
      final amt = mapping.amountCol != null
          ? DecimalUtils.parse(_cell(r, mapping.amountCol!)).abs()
          : DecimalUtils.quantizeCash(qty * price, mapping.defaultCurrency);
      final cur = mapping.currencyCol != null &&
              _cell(r, mapping.currencyCol!).isNotEmpty
          ? _cell(r, mapping.currencyCol!).toUpperCase()
          : mapping.defaultCurrency;
      final fee = mapping.feeCol != null
          ? DecimalUtils.parse(_cell(r, mapping.feeCol!)).abs()
          : Decimal.zero;
      final tax = mapping.taxCol != null
          ? DecimalUtils.parse(_cell(r, mapping.taxCol!)).abs()
          : Decimal.zero;
      final notes = mapping.notesCol != null ? _cell(r, mapping.notesCol!) : '';
      final mktPriceRaw = mapping.marketPriceCol != null
          ? _cell(r, mapping.marketPriceCol!)
          : '';
      final mktPrice = mktPriceRaw.isNotEmpty
          ? DecimalUtils.tryParse(mktPriceRaw)?.abs()
          : null;
      final metadataJson = mapping.metadataCol != null
          ? _cell(r, mapping.metadataCol!).trim()
          : '';
      final historyRaw = mapping.priceHistoryCol != null
          ? _cell(r, mapping.priceHistoryCol!).trim()
          : '';
      Map<String, Decimal>? historyPts;
      if (historyRaw.isNotEmpty) {
        final parsedMap = <String, Decimal>{};
        for (final part in historyRaw.split(';')) {
          final sep = part.indexOf(':');
          if (sep <= 0) continue;
          final dk = part.substring(0, sep).trim();
          final pv = DecimalUtils.tryParse(part.substring(sep + 1).trim());
          if (dk.length == 10 && pv != null && pv >= Decimal.zero) {
            parsedMap[dk] = DecimalUtils.quantize(pv, 2);
          }
        }
        if (parsedMap.isNotEmpty) historyPts = parsedMap;
      }

      final baseSig =
          '${ts.toUtc().toIso8601String().substring(0, 10)}|${type.dbValue}|$symbol|$qty|$amt|$cur';
      final occ = (rowOccurrence[baseSig] ?? 0) + 1;
      rowOccurrence[baseSig] = occ;

      final hash = ImportUtils.computeDedupeHash(
        source: ImportSource.genericCsv.dbValue,
        accountId: accountId,
        timestamp: ts,
        type: type,
        symbol: symbol.isEmpty ? null : symbol,
        quantity: qty,
        cashAmount: amt,
        currency: cur,
        externalRef: occ > 1 ? '$baseSig#$occ' : null,
      );

      final resolvedClass = symbol.startsWith('PKM:')
          ? AssetClass.collectible
          : mapping.defaultAssetClass;

      rows.add(
        ParsedImportRow(
          timestamp: ts,
          activityType: type,
          symbol: symbol.isEmpty ? null : symbol,
          assetName: assetName.isNotEmpty
              ? assetName
              : (symbol.isEmpty ? null : symbol),
          assetClass: resolvedClass,
          assetMetadataJson: metadataJson.isNotEmpty ? metadataJson : null,
          marketPrice: (mktPrice != null && mktPrice > Decimal.zero)
              ? mktPrice
              : null,
          priceHistoryPoints: historyPts,
          quantity: qty,
          unitPrice: price,
          cashAmount: DecimalUtils.quantizeCash(amt, cur),
          currency: cur,
          fee: DecimalUtils.quantizeCash(fee, cur),
          tax: DecimalUtils.quantizeCash(tax, cur),
          dedupeHash: hash,
          source: ImportSource.genericCsv,
          notes: notes,
        ),
      );
    }

    return ImportPreviewResult(
      source: ImportSource.genericCsv,
      rows: rows,
      warnings: warnings,
      duplicateHashes: existingHashes,
    );
  }

  static String _robinhoodOptionSymbol(String baseSymbol, String desc) {
    // Match "SOFI 7/17/2026 Call $19.00" or "Option Expiration for CCL 8/7/2026 Call $30.00"
    final m = RegExp(
      r'([A-Z]+)\s+(\d{1,2})/(\d{1,2})/(\d{4})\s+(Call|Put)\s+\$?([\d.]+)',
      caseSensitive: false,
    ).firstMatch(desc);
    if (m == null) return '${baseSymbol}_OPT';
    final sym = m.group(1)!.toUpperCase();
    final mo = m.group(2)!.padLeft(2, '0');
    final dy = m.group(3)!.padLeft(2, '0');
    final yr = m.group(4)!.substring(2);
    final cp = m.group(5)!.toUpperCase().startsWith('C') ? 'C' : 'P';
    final strikeNum = (double.tryParse(m.group(6)!) ?? 0) * 1000;
    final strike = strikeNum.round().toString().padLeft(8, '0');
    return '$sym$yr$mo$dy$cp$strike';
  }

  static List<String> extractHeaders(String csvContent) {
    final table = _decodeCsv(csvContent);
    if (table.isEmpty) return const [];
    return table.first.map((e) => e.toString().trim()).toList();
  }

  static List<List<dynamic>> _decodeCsv(String content) {
    final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
        .convert(normalized);
  }

  static String _cell(List<dynamic> row, int idx) {
    if (idx < 0 || idx >= row.length) return '';
    return row[idx].toString().trim();
  }

  static ({String base, String quote}) _splitKrakenPair(String pair) {
    if (pair.contains('/')) {
      final parts = pair.split('/');
      return (
        base: normalizeKrakenAsset(parts[0]).symbol,
        quote: normalizeKrakenAsset(parts[1]).symbol,
      );
    }
    for (final q in ['ZUSD', 'ZEUR', 'ZGBP', 'ZCAD', 'ZJPY', 'USD', 'EUR', 'GBP', 'CAD']) {
      if (pair.endsWith(q) && pair.length > q.length) {
        final rawBase = pair.substring(0, pair.length - q.length);
        return (
          base: normalizeKrakenAsset(rawBase).symbol,
          quote: normalizeKrakenAsset(q).symbol,
        );
      }
    }
    return (base: normalizeKrakenAsset(pair).symbol, quote: 'USD');
  }

  static ActivityType _guessActivityType(String raw) {
    if (raw.contains('buy')) return ActivityType.buy;
    if (raw.contains('sell')) return ActivityType.sell;
    if (raw.contains('div')) return ActivityType.dividend;
    if (raw.contains('deposit')) return ActivityType.deposit;
    if (raw.contains('withdraw')) return ActivityType.withdrawal;
    if (raw.contains('split')) return ActivityType.split;
    if (raw.contains('fee')) return ActivityType.fee;
    if (raw.contains('tax')) return ActivityType.tax;
    if (raw.contains('interest') || raw.contains('stak')) {
      return ActivityType.interest;
    }
    if (raw.contains('credit') || raw.contains('promo')) {
      return ActivityType.credit;
    }
    if (raw.contains('convert') || raw.contains('swap')) {
      return ActivityType.fundConversion;
    }
    if (raw.contains('transfer')) return ActivityType.transferExternalIn;
    return ActivityType.buy;
  }

  static DateTime? _parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    // ISO-8601 / Kraken "YYYY-MM-DD HH:MM:SS"
    final iso = DateTime.tryParse(s.replaceFirst(' ', 'T'));
    if (iso != null) return iso;
    // US "MM/DD/YYYY" or "M/D/YYYY"
    final slash = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2,4})').firstMatch(s);
    if (slash != null) {
      final m = int.parse(slash.group(1)!);
      final d = int.parse(slash.group(2)!);
      var y = int.parse(slash.group(3)!);
      if (y < 100) y += 2000;
      return DateTime(y, m, d);
    }
    return null;
  }
}

class KrakenLedgerEntry {
  const KrakenLedgerEntry({
    required this.txid,
    required this.refid,
    required this.timestamp,
    required this.type,
    required this.subtype,
    required this.assetRaw,
    required this.amount,
    required this.fee,
  });

  final String txid;
  final String refid;
  final DateTime timestamp;
  final String type;
  final String subtype;
  final String assetRaw;
  final Decimal amount;
  final Decimal fee;
}

/// Expose constructor helper for KrakenApiService to feed live API ledgers
/// through the exact same pairing & deduplication logic as Kraken CSV imports.
class KrakenLedgerBuilder {
  static ImportPreviewResult fromApiLedgerMap({
    required Map<String, dynamic> ledgerMap,
    required String accountId,
    required Set<String> existingHashes,
  }) {
    final entries = <KrakenLedgerEntry>[];
    for (final item in ledgerMap.entries) {
      final m = item.value as Map<String, dynamic>;
      final tsSec = (m['time'] as num?)?.toDouble() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(
        (tsSec * 1000).round(),
        isUtc: true,
      );
      entries.add(
        KrakenLedgerEntry(
          txid: item.key,
          refid: (m['refid'] ?? '').toString(),
          timestamp: dt,
          type: (m['type'] ?? '').toString().toLowerCase(),
          subtype: (m['subtype'] ?? '').toString().toLowerCase(),
          assetRaw: (m['asset'] ?? '').toString(),
          amount: DecimalUtils.parse(m['amount']?.toString()),
          fee: DecimalUtils.parse(m['fee']?.toString()).abs(),
        ),
      );
    }
    return CsvImporters.buildRowsFromKrakenLedgers(
      entries: entries,
      accountId: accountId,
      source: ImportSource.krakenApi,
      existingHashes: existingHashes,
    );
  }
}
