import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:pistachio/services/pokemon_card_service.dart';
import 'package:uuid/uuid.dart';

enum ImportSource {
  schwabCsv('schwab_csv', 'Charles Schwab CSV'),
  robinhoodCsv('robinhood_csv', 'Robinhood Activity CSV'),
  krakenLedgersCsv('kraken_ledgers_csv', 'Kraken Ledgers CSV'),
  krakenTradesCsv('kraken_trades_csv', 'Kraken Trades CSV'),
  krakenApi('kraken_api', 'Kraken Read-Only API'),
  genericCsv('generic_csv', 'Generic CSV');

  const ImportSource(this.dbValue, this.label);
  final String dbValue;
  final String label;
}

class ParsedImportRow {
  const ParsedImportRow({
    required this.timestamp,
    required this.activityType,
    required this.currency,
    required this.source,
    required this.dedupeHash,
    this.symbol,
    this.assetName,
    this.assetClass = AssetClass.equity,
    this.assetMetadataJson,
    this.marketPrice,
    this.priceHistoryPoints,
    this.counterpartySymbol,
    this.counterpartyAssetClass,
    this.quantity,
    this.counterpartyQuantity,
    this.unitPrice,
    this.cashAmount,
    this.counterpartyCurrency,
    this.fee,
    this.tax,
    this.isDrip = false,
    this.externalRef,
    this.notes = '',
  });

  final DateTime timestamp;
  final ActivityType activityType;
  final String? symbol;
  final String? assetName;
  final AssetClass assetClass;
  final String? assetMetadataJson;
  final Decimal? marketPrice;
  final Map<String, Decimal>? priceHistoryPoints;
  final String? counterpartySymbol;
  final AssetClass? counterpartyAssetClass;
  final Decimal? quantity;
  final Decimal? counterpartyQuantity;
  final Decimal? unitPrice;
  final Decimal? cashAmount;
  final String currency;
  final String? counterpartyCurrency;
  final Decimal? fee;
  final Decimal? tax;
  final bool isDrip;
  final String? externalRef;
  final String dedupeHash;
  final ImportSource source;
  final String notes;
}

class ImportPreviewResult {
  const ImportPreviewResult({
    required this.source,
    required this.rows,
    required this.warnings,
    required this.duplicateHashes,
  });

  final ImportSource source;
  final List<ParsedImportRow> rows;
  final List<String> warnings;
  final Set<String> duplicateHashes;

  List<ParsedImportRow> get newRows =>
      rows.where((r) => !duplicateHashes.contains(r.dedupeHash)).toList();

  int get duplicateCount => rows.length - newRows.length;
}

class ImportCommitSummary {
  const ImportCommitSummary({
    required this.insertedCount,
    required this.skippedDuplicates,
    required this.createdAssets,
  });

  final int insertedCount;
  final int skippedDuplicates;
  final List<String> createdAssets;
}

class ImportUtils {
  static String computeDedupeHash({
    required String source,
    required String accountId,
    required DateTime timestamp,
    required ActivityType type,
    String? symbol,
    Decimal? quantity,
    Decimal? cashAmount,
    String? currency,
    String? externalRef,
  }) {
    final canonical = externalRef != null && externalRef.trim().isNotEmpty
        ? '$source|$accountId|REF|${externalRef.trim()}'
        : [
            source,
            accountId,
            timestamp.toUtc().toIso8601String().substring(0, 10),
            type.dbValue,
            (symbol ?? '').toUpperCase(),
            DecimalUtils.toDbString(quantity ?? Decimal.zero),
            DecimalUtils.toDbString(cashAmount ?? Decimal.zero),
            (currency ?? 'USD').toUpperCase(),
          ].join('|');
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static String? _collectibleIdentityKey(String? metadataJson) {
    final meta = PokemonCardMeta.tryParse(metadataJson);
    if (meta == null) return null;
    if (meta.isSealed) {
      final normName = meta.cardName
          .toLowerCase()
          .replaceAll('pokémon', 'pokemon')
          .replaceAll(RegExp(r'[^a-z0-9]+'), '');
      return 'SEALED|$normName';
    }
    final cid = meta.cardId.trim().toLowerCase();
    if (cid.isEmpty) return null;
    if (meta.isGraded) {
      final g = (meta.grader ?? '').trim().toUpperCase();
      final gr = (meta.grade ?? '').trim().toUpperCase();
      return 'GRADED|$cid|$g|$gr';
    }
    return 'RAW|$cid';
  }

  static Future<ImportCommitSummary> commitRows({
    required AppDatabase db,
    required String accountId,
    required List<ParsedImportRow> rows,
    bool skipDuplicates = true,
    bool replaceAccountActivities = false,
  }) async {
    const uuid = Uuid();
    if (replaceAccountActivities) {
      await (db.delete(db.activities)
            ..where((t) => t.accountId.equals(accountId)))
          .go();
    }
    final existingHashes = await db.getAllDedupeHashes();
    final allAssets = await db.select(db.assets).get();
    final assetBySym = <String, Asset>{
      for (final a in allAssets) a.symbol.trim().toUpperCase(): a,
    };
    final collectibleByIdentity = <String, Asset>{};
    for (final a in allAssets) {
      if (AssetClass.fromDb(a.assetClass) == AssetClass.collectible) {
        final k = _collectibleIdentityKey(a.sectorWeightsJson);
        if (k != null) collectibleByIdentity[k] = a;
      }
    }

    var inserted = 0;
    var skipped = 0;
    final createdAssets = <String>[];

    Future<({String id, String symbol})?> ensureAsset(
      String? symbol,
      String? name,
      AssetClass cls,
      String currency, {
      String? metadataJson,
    }) async {
      if (symbol == null || symbol.trim().isEmpty) return null;
      final sym = symbol.trim().toUpperCase();
      if (assetBySym.containsKey(sym)) {
        final existing = assetBySym[sym]!;
        if (metadataJson != null &&
            metadataJson.trim().isNotEmpty &&
            (existing.sectorWeightsJson == null ||
                existing.sectorWeightsJson!.trim().isEmpty)) {
          await (db.update(db.assets)..where((t) => t.id.equals(existing.id)))
              .write(AssetsCompanion(
            sectorWeightsJson: Value(metadataJson.trim()),
            name: (name != null && name.trim().isNotEmpty)
                ? Value(name.trim())
                : const Value.absent(),
          ));
        }
        return (id: existing.id, symbol: existing.symbol.trim().toUpperCase());
      }

      // Smart collectible matching: reuse existing collectible with the same
      // cardId + grade (or sealed product name) so symbols like PSA_8 vs PSA8
      // never create duplicate holdings!
      if (cls == AssetClass.collectible && metadataJson != null) {
        final idKey = _collectibleIdentityKey(metadataJson);
        if (idKey != null && collectibleByIdentity.containsKey(idKey)) {
          final existing = collectibleByIdentity[idKey]!;
          assetBySym[sym] = existing;
          return (id: existing.id, symbol: existing.symbol.trim().toUpperCase());
        }
      }

      final id = uuid.v4();
      final subType = switch (cls) {
        AssetClass.digitalAsset => AssetSubType.crypto.dbValue,
        AssetClass.preciousMetal => AssetSubType.metal.dbValue,
        AssetClass.cash => AssetSubType.fiat.dbValue,
        AssetClass.collectible => AssetSubType.pokemonCard.dbValue,
        AssetClass.equity => AssetSubType.stock.dbValue,
      };
      final companion = AssetsCompanion.insert(
        id: id,
        symbol: sym,
        name: (name != null && name.trim().isNotEmpty) ? name.trim() : sym,
        assetClass: cls.dbValue,
        subType: Value(subType),
        currency: Value(currency.toUpperCase()),
        sectorWeightsJson:
            (metadataJson != null && metadataJson.trim().isNotEmpty)
                ? Value(metadataJson.trim())
                : const Value.absent(),
      );
      await db.into(db.assets).insert(companion);
      final created = await (db.select(db.assets)..where((t) => t.id.equals(id)))
          .getSingle();
      assetBySym[sym] = created;
      if (cls == AssetClass.collectible) {
        final idKey = _collectibleIdentityKey(created.sectorWeightsJson);
        if (idKey != null) collectibleByIdentity[idKey] = created;
      }
      createdAssets.add(sym);
      return (id: id, symbol: sym);
    }

    // Sort chronologically before inserting
    final sorted = List<ParsedImportRow>.from(rows)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    for (final row in sorted) {
      if (skipDuplicates &&
          !replaceAccountActivities &&
          existingHashes.contains(row.dedupeHash)) {
        skipped++;
        continue;
      }

      final assetRef = await ensureAsset(
        row.symbol,
        row.assetName,
        row.assetClass,
        row.currency,
        metadataJson: row.assetMetadataJson,
      );
      final counterpartyAssetRef = await ensureAsset(
        row.counterpartySymbol,
        row.counterpartySymbol,
        row.counterpartyAssetClass ?? row.assetClass,
        row.counterpartyCurrency ?? row.currency,
      );

      if (row.marketPrice != null &&
          row.marketPrice! > Decimal.zero &&
          assetRef != null) {
        final sym = assetRef.symbol;
        final priceStr = DecimalUtils.toDbString(
          DecimalUtils.quantize(row.marketPrice!, 2),
        );
        final curUp = row.currency.trim().toUpperCase();
        final pkmMeta = PokemonCardMeta.tryParse(row.assetMetadataJson);
        // Raw cards, sealed products, and PSA ≤ 6 slabs allow live TCGplayer
        // refresh; high-grade slabs (PSA 7-10) stay safely locked as manual_curve.
        final quoteSource = (pkmMeta != null &&
                (pkmMeta.tracksRawPrice || pkmMeta.isSealed))
            ? 'tcgplayer_seed'
            : 'manual_curve';
        await db.into(db.priceQuotes).insertOnConflictUpdate(
              PriceQuotesCompanion.insert(
                symbol: sym,
                price: priceStr,
                previousClose: Value(priceStr),
                currency: Value(curUp),
                source: Value(quoteSource),
                updatedAt: Value(DateTime.now()),
              ),
            );
      }

      if (row.priceHistoryPoints != null &&
          row.priceHistoryPoints!.isNotEmpty &&
          assetRef != null) {
        await _seedSmoothHistoryCurve(
          db: db,
          symbol: assetRef.symbol,
          currency: row.currency.trim().toUpperCase(),
          anchorsByDateKey: row.priceHistoryPoints!,
        );
      }

      final cur = row.currency.trim().toUpperCase();
      final cashQuant = row.cashAmount != null
          ? DecimalUtils.quantizeCash(row.cashAmount!.abs(), cur)
          : Decimal.zero;
      final feeQuant = row.fee != null
          ? DecimalUtils.quantizeCash(row.fee!.abs(), cur)
          : Decimal.zero;
      final taxQuant = row.tax != null
          ? DecimalUtils.quantizeCash(row.tax!.abs(), cur)
          : Decimal.zero;

      await db.into(db.activities).insert(
            ActivitiesCompanion.insert(
              id: uuid.v4(),
              accountId: accountId,
              assetId: Value(assetRef?.id),
              counterpartyAssetId: Value(counterpartyAssetRef?.id),
              activityType: row.activityType.dbValue,
              timestamp: row.timestamp,
              quantity: Value(DecimalUtils.toDbString(row.quantity ?? Decimal.zero)),
              counterpartyQuantity: Value(
                DecimalUtils.toDbString(row.counterpartyQuantity ?? Decimal.zero),
              ),
              unitPrice: Value(DecimalUtils.toDbString(row.unitPrice ?? Decimal.zero)),
              cashAmount: Value(DecimalUtils.toDbString(cashQuant)),
              currency: Value(cur),
              counterpartyCurrency: Value(row.counterpartyCurrency?.toUpperCase()),
              fee: Value(DecimalUtils.toDbString(feeQuant)),
              tax: Value(DecimalUtils.toDbString(taxQuant)),
              isDrip: Value(row.isDrip),
              externalRef: Value(row.externalRef),
              dedupeHash: Value(row.dedupeHash),
              source: Value(row.source.dbValue),
              notes: Value(row.notes),
            ),
          );
      existingHashes.add(row.dedupeHash);
      inserted++;
    }

    return ImportCommitSummary(
      insertedCount: inserted,
      skippedDuplicates: skipped,
      createdAssets: createdAssets,
    );
  }

  /// Writes smooth Fritsch-Carlson monotone-cubic interpolated daily closes
  /// between imported anchor dates into [db.historicalPrices].
  static Future<void> _seedSmoothHistoryCurve({
    required AppDatabase db,
    required String symbol,
    required String currency,
    required Map<String, Decimal> anchorsByDateKey,
  }) async {
    final pts = <({DateTime date, double price})>[];
    for (final e in anchorsByDateKey.entries) {
      final dt = DateTime.tryParse(e.key);
      if (dt == null) continue;
      final d = DateTime(dt.year, dt.month, dt.day);
      final p = e.value.toDouble();
      if (p >= 0) pts.add((date: d, price: p));
    }
    if (pts.isEmpty) return;
    pts.sort((a, b) => a.date.compareTo(b.date));

    final sym = symbol.trim().toUpperCase();
    final anchorKeys =
        pts.map((p) => MarketDataService.dateKeyOf(p.date)).toSet();

    await (db.delete(db.historicalPrices)..where((t) => t.symbol.equals(sym)))
        .go();

    if (pts.length == 1) {
      final dec = DecimalUtils.quantize(
          Decimal.parse(pts.first.price.toStringAsFixed(4)), 2);
      await db.into(db.historicalPrices).insertOnConflictUpdate(
            HistoricalPricesCompanion.insert(
              symbol: sym,
              dateKey: MarketDataService.dateKeyOf(pts.first.date),
              closePrice: DecimalUtils.toDbString(dec),
              currency: Value(currency),
              source: const Value('manual_anchor'),
            ),
          );
      return;
    }

    final origin = pts.first.date;
    final xs =
        pts.map((p) => p.date.difference(origin).inDays.toDouble()).toList();
    final ys = pts.map((p) => p.price).toList();
    final n = xs.length;
    final dSlopes = List<double>.filled(n - 1, 0);
    for (var i = 0; i < n - 1; i++) {
      final dx = xs[i + 1] - xs[i];
      dSlopes[i] = dx.abs() < 1e-9 ? 0.0 : (ys[i + 1] - ys[i]) / dx;
    }
    final m = List<double>.filled(n, 0);
    m[0] = dSlopes[0];
    m[n - 1] = dSlopes[n - 2];
    for (var i = 1; i < n - 1; i++) {
      if (dSlopes[i - 1] * dSlopes[i] <= 0) {
        m[i] = 0;
      } else {
        final w1 = 2 * (xs[i + 1] - xs[i]) + (xs[i] - xs[i - 1]);
        final w2 = (xs[i + 1] - xs[i]) + 2 * (xs[i] - xs[i - 1]);
        m[i] = (w1 + w2) / (w1 / dSlopes[i - 1] + w2 / dSlopes[i]);
      }
    }
    for (var i = 0; i < n - 1; i++) {
      if (dSlopes[i].abs() < 1e-9) {
        m[i] = 0;
        m[i + 1] = 0;
      } else {
        final alpha = m[i] / dSlopes[i];
        final beta = m[i + 1] / dSlopes[i];
        final h = math.sqrt(alpha * alpha + beta * beta);
        if (h > 3.0) {
          final t = 3.0 / h;
          m[i] = t * alpha * dSlopes[i];
          m[i + 1] = t * beta * dSlopes[i];
        }
      }
    }

    double evalSpline(double qx) {
      if (qx <= xs.first) return ys.first;
      if (qx >= xs.last) return ys.last;
      var i = 0;
      while (i < n - 2 && qx > xs[i + 1]) {
        i++;
      }
      final h = xs[i + 1] - xs[i];
      if (h.abs() < 1e-9) return ys[i];
      final t = ((qx - xs[i]) / h).clamp(0.0, 1.0);
      final t2 = t * t;
      final t3 = t2 * t;
      final v = (2 * t3 - 3 * t2 + 1) * ys[i] +
          (t3 - 2 * t2 + t) * h * m[i] +
          (-2 * t3 + 3 * t2) * ys[i + 1] +
          (t3 - t2) * h * m[i + 1];
      return math.max(0.0, v);
    }

    final totalDays = math.max(0, pts.last.date.difference(origin).inDays);
    for (var dayIdx = 0; dayIdx <= totalDays; dayIdx++) {
      final day = origin.add(Duration(days: dayIdx));
      final key = MarketDataService.dateKeyOf(day);
      final val = evalSpline(dayIdx.toDouble());
      final dec =
          DecimalUtils.quantize(Decimal.parse(val.toStringAsFixed(4)), 2);
      await db.into(db.historicalPrices).insertOnConflictUpdate(
            HistoricalPricesCompanion.insert(
              symbol: sym,
              dateKey: key,
              closePrice: DecimalUtils.toDbString(dec),
              currency: Value(currency),
              source: Value(
                  anchorKeys.contains(key) ? 'manual_anchor' : 'manual_interp'),
            ),
          );
    }
  }
}
