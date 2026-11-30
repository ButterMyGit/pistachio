import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';

/// Metadata stored as JSON inside [Asset.sectorWeightsJson] for Pokémon cards &
/// sealed products so zero SQLite schema migration is needed and existing
/// backups stay 100% compatible.
class PokemonCardMeta {
  const PokemonCardMeta({
    required this.cardId,
    required this.cardName,
    required this.setName,
    required this.number,
    this.imageUrl,
    this.tcgplayerId,
    this.printing = 'holofoil',
    this.condition = 'Near Mint',
    this.isGraded = false,
    this.grader,
    this.grade,
    this.certNumber,
    this.isSealed = false,
    this.sealedKind,
  });

  final String cardId;
  final String cardName;
  final String setName;
  final String number;
  final String? imageUrl;
  final String? tcgplayerId;
  final String printing; // normal, holofoil, reverseHolofoil, 1stEditionHolofoil
  final String condition; // Near Mint, Lightly Played, Moderately Played, Heavily Played, Damaged
  final bool isGraded;
  final String? grader; // PSA, BGS, CGC, SGC
  final String? grade; // 10, 9.5, 9, ...
  final String? certNumber; // Slab certification #
  final bool isSealed;
  final String? sealedKind; // PC ETB, ETB, Booster Box, Booster Bundle, Case, ...

  String get shortTitle => isSealed
      ? cardName
      : (number.isNotEmpty ? '$cardName #$number' : cardName);

  String get variantLabel {
    if (isSealed) {
      return [
        if (sealedKind != null && sealedKind!.isNotEmpty) sealedKind!,
        if (condition.isNotEmpty) condition,
      ].join(' · ');
    }
    if (isGraded && grader != null && grade != null) {
      final cert = (certNumber != null && certNumber!.isNotEmpty)
          ? ' · Cert #$certNumber'
          : '';
      return '$grader $grade$cert';
    }
    return '$condition · $printing';
  }

  String toJsonString() => jsonEncode({
        'kind': 'pokemon',
        'cardId': cardId,
        'cardName': cardName,
        'setName': setName,
        'number': number,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (tcgplayerId != null) 'tcgplayerId': tcgplayerId,
        'printing': printing,
        'condition': condition,
        'isGraded': isGraded,
        if (grader != null) 'grader': grader,
        if (grade != null) 'grade': grade,
        if (certNumber != null && certNumber!.isNotEmpty)
          'certNumber': certNumber,
        'isSealed': isSealed,
        if (sealedKind != null && sealedKind!.isNotEmpty)
          'sealedKind': sealedKind,
      });

  static PokemonCardMeta? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['kind'] != 'pokemon') {
        return null;
      }
      return PokemonCardMeta(
        cardId: (decoded['cardId'] ?? '').toString(),
        cardName: (decoded['cardName'] ?? '').toString(),
        setName: (decoded['setName'] ?? '').toString(),
        number: (decoded['number'] ?? '').toString(),
        imageUrl: decoded['imageUrl']?.toString(),
        tcgplayerId: decoded['tcgplayerId']?.toString(),
        printing: (decoded['printing'] ?? 'holofoil').toString(),
        condition: (decoded['condition'] ?? 'Near Mint').toString(),
        isGraded: decoded['isGraded'] == true,
        grader: decoded['grader']?.toString(),
        grade: decoded['grade']?.toString(),
        certNumber: decoded['certNumber']?.toString(),
        isSealed: decoded['isSealed'] == true,
        sealedKind: decoded['sealedKind']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }
}

class PokemonCardSearchHit {
  const PokemonCardSearchHit({
    required this.cardId,
    required this.name,
    required this.setName,
    required this.number,
    this.imageUrl,
    this.tcgplayerId,
    this.tcgplayerPrices = const {},
    this.isSealed = false,
    this.sealedKind,
    this.source = 'tcgdex',
  });

  final String cardId;
  final String name;
  final String setName;
  final String number;
  final String? imageUrl;
  final String? tcgplayerId;
  final Map<String, Decimal> tcgplayerPrices;
  final bool isSealed;
  final String? sealedKind;
  final String source;
}

/// Trustworthy multi-source Pokémon Card & Sealed Product pricing engine with
/// 12-hour SQLite caching + daily historical price snapshot persistence:
/// 1. TCGdex v2 (`api.tcgdex.net/v2/en/cards`) — zero-config, fast (~200ms),
///    searches by name ("Umbreon & Darkrai GX") AND number ("SM241"), returns
///    live TCGplayer USD market prices + exact `tcgplayerId`!
/// 2. JustTCG API (`api.justtcg.com/v1/cards` & `/v1/sealed`) — optional free
///    key for exact raw conditions (NM/LP/MP/HP/DMG), sealed products (PC ETBs,
///    Booster Boxes), and historical price series!
/// 3. PokemonPriceTracker API (`pokemonpricetracker.com/api/v2/cards` &
///    `/api/v2/sealed-products`) — optional free key for graded PSA/BGS/CGC/SGC
///    slab values and sealed products!
class PokemonCardService {
  PokemonCardService({
    http.Client? client,
    this.pokemonTcgApiKey,
    this.justTcgApiKey,
    this.priceTrackerApiKey,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String? pokemonTcgApiKey;
  final String? justTcgApiKey;
  final String? priceTrackerApiKey;

  static const Duration cacheTtl = Duration(hours: 12);

  static const List<String> rawConditions = [
    'Near Mint',
    'Lightly Played',
    'Moderately Played',
    'Heavily Played',
    'Damaged',
  ];

  static const List<String> sealedConditions = [
    'Sealed / Mint',
    'Case Fresh',
    'Minor Wrap Tear / Ding',
  ];

  static const List<String> sealedKinds = [
    'PC ETB',
    'Elite Trainer Box (ETB)',
    'Booster Box',
    'Booster Bundle',
    'Collection Box',
    'Tin',
    'Blister / Pack',
    'Case',
    'Other Sealed',
  ];

  static const List<String> graders = ['PSA', 'CGC', 'BGS', 'SGC'];

  static const List<String> grades = [
    '10',
    '9.5',
    '9',
    '8.5',
    '8',
    '7',
    '6',
    '5',
    '4',
    '3',
    '2',
    '1',
  ];

  /// Fast, zero-config card search using TCGdex v2 — matches card names
  /// ("Umbreon", "Umbreon & Darkrai GX") AND card numbers ("SM241", "215")!
  Future<List<PokemonCardSearchHit>> searchCards(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final hitsById = <String, PokemonCardSearchHit>{};
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    // Detect number-like token (e.g. SM241, SWSH241, 215, 215/203, TG22, GG70)
    String? numberToken;
    for (final tok in tokens) {
      final cleaned = tok.replaceAll('#', '').split('/').first;
      if (RegExp(r'^[A-Za-z]{0,4}\d{1,4}[A-Za-z]?$').hasMatch(cleaned)) {
        numberToken = cleaned;
        break;
      }
    }

    Future<void> queryTcgDex(Map<String, String> params) async {
      try {
        final uri = Uri.https('api.tcgdex.net', '/v2/en/cards', params);
        final resp = await _client
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 10));
        if (resp.statusCode != 200) return;
        final decoded = jsonDecode(resp.body);
        if (decoded is! List) return;
        for (final raw in decoded.take(30)) {
          if (raw is! Map<String, dynamic>) continue;
          final id = (raw['id'] ?? '').toString();
          if (id.isEmpty || hitsById.containsKey(id)) continue;
          final name = (raw['name'] ?? '').toString();
          final localId = (raw['localId'] ?? '').toString();
          final imgBase = raw['image']?.toString();
          final setPrefix = id.contains('-') ? id.split('-').first.toUpperCase() : '';
          hitsById[id] = PokemonCardSearchHit(
            cardId: id,
            name: name,
            setName: setPrefix,
            number: localId,
            imageUrl: imgBase != null && imgBase.isNotEmpty
                ? '$imgBase/low.png'
                : null,
            source: 'tcgdex',
          );
        }
      } catch (_) {
        // Non-fatal; other query paths may still return hits
      }
    }

    final futures = <Future<void>>[
      queryTcgDex({'name': q}),
      if (numberToken != null) queryTcgDex({'localId': numberToken}),
      // If user typed "Umbreon SM241", also search the non-number name portion
      if (numberToken != null && tokens.length > 1)
        queryTcgDex({
          'name': tokens
              .where((t) =>
                  t.replaceAll('#', '').split('/').first.toLowerCase() !=
                  numberToken!.toLowerCase())
              .join(' '),
        }),
    ];
    await Future.wait(futures);

    final qLower = q.toLowerCase();
    final sorted = hitsById.values.toList()
      ..sort((a, b) {
        int score(PokemonCardSearchHit h) {
          var s = 0;
          final hay = '${h.name} ${h.number} ${h.cardId}'.toLowerCase();
          if (numberToken != null &&
              h.number.toLowerCase() == numberToken.toLowerCase()) {
            s += 100;
          }
          if (h.name.toLowerCase() == qLower) s += 80;
          if (h.name.toLowerCase().contains(qLower)) s += 50;
          for (final tok in tokens) {
            if (hay.contains(tok.toLowerCase().replaceAll('#', ''))) s += 15;
          }
          if (h.imageUrl != null) s += 5;
          return s;
        }

        return score(b).compareTo(score(a));
      });

    return sorted.take(25).toList();
  }

  /// Fetch full card detail + live TCGplayer USD market prices & productId from TCGdex v2.
  Future<PokemonCardSearchHit?> fetchTcgDexCardDetail(String cardId) async {
    if (cardId.isEmpty || cardId.startsWith('custom-')) return null;
    try {
      final uri = Uri.https('api.tcgdex.net', '/v2/en/cards/$cardId');
      final resp = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;
      final raw = jsonDecode(resp.body) as Map<String, dynamic>;
      final name = (raw['name'] ?? '').toString();
      final localId = (raw['localId'] ?? '').toString();
      final setObj = raw['set'] as Map<String, dynamic>?;
      final setName = (setObj?['name'] ?? '').toString();
      final imgBase = raw['image']?.toString();

      final prices = <String, Decimal>{};
      String? tcgplayerId;

      void extractTcgPlayerBlock(dynamic block) {
        if (block is! Map<String, dynamic>) return;
        for (final entry in block.entries) {
          if (entry.value is! Map<String, dynamic>) continue;
          final m = entry.value as Map<String, dynamic>;
          if (m['productId'] != null) {
            tcgplayerId ??= m['productId'].toString();
          }
          final p = m['marketPrice'] ?? m['midPrice'] ?? m['lowPrice'];
          if (p != null) {
            final d = DecimalUtils.tryParse(p.toString());
            if (d != null && d > Decimal.zero) {
              prices[entry.key] = DecimalUtils.quantize(d, 2);
            }
          }
        }
      }

      // Check top-level pricing AND variants_detailed[].pricing.tcgplayer
      final topPricing = raw['pricing'] as Map<String, dynamic>?;
      extractTcgPlayerBlock(topPricing?['tcgplayer']);

      final detailed = (raw['variants_detailed'] as List?) ?? const [];
      for (final vd in detailed) {
        if (vd is! Map<String, dynamic>) continue;
        final tp = vd['thirdParty'] as Map<String, dynamic>?;
        if (tp?['tcgplayer'] != null) {
          tcgplayerId ??= tp!['tcgplayer'].toString();
        }
        final pr = vd['pricing'] as Map<String, dynamic>?;
        extractTcgPlayerBlock(pr?['tcgplayer']);
      }

      return PokemonCardSearchHit(
        cardId: cardId,
        name: name,
        setName: setName,
        number: localId,
        imageUrl:
            imgBase != null && imgBase.isNotEmpty ? '$imgBase/low.png' : null,
        tcgplayerId: tcgplayerId,
        tcgplayerPrices: prices,
        source: 'tcgdex_tcgplayer',
      );
    } catch (_) {
      return null;
    }
  }

  /// Search Sealed Pokémon products (PC ETBs, ETBs, Booster Boxes, Bundles, etc.)
  /// via JustTCG (`/v1/sealed`) and/or PokemonPriceTracker (`/api/v2/sealed-products`).
  Future<List<PokemonCardSearchHit>> searchSealed(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final hits = <PokemonCardSearchHit>[];

    // 1. JustTCG sealed products endpoint (if key configured)
    if (justTcgApiKey != null && justTcgApiKey!.isNotEmpty) {
      try {
        final uri = Uri.https('api.justtcg.com', '/v1/sealed', {
          'q': q,
          'limit': '15',
        });
        final resp = await _client.get(uri, headers: {
          'x-api-key': justTcgApiKey!,
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final list = (json['data'] as List?) ?? const [];
          for (final item in list) {
            if (item is! Map<String, dynamic>) continue;
            final id = (item['id'] ?? '').toString();
            final name = (item['name'] ?? '').toString();
            final setName = (item['set_name'] ?? item['set'] ?? '').toString();
            final kind = (item['kind'] ?? 'Sealed').toString();
            final tcgId = item['tcgplayerId']?.toString();
            final priceVal = item['price'] ?? item['marketPrice'];
            final d = DecimalUtils.tryParse(priceVal?.toString());
            hits.add(PokemonCardSearchHit(
              cardId: 'sealed-jtcg-$id',
              name: name,
              setName: setName,
              number: '',
              imageUrl: item['image']?.toString(),
              tcgplayerId: tcgId,
              tcgplayerPrices: {
                if (d != null && d > Decimal.zero)
                  'sealed': DecimalUtils.quantize(d, 2),
              },
              isSealed: true,
              sealedKind: kind,
              source: 'justtcg_sealed',
            ));
          }
        }
      } catch (_) {}
    }

    // 2. PokemonPriceTracker sealed products endpoint (if key configured)
    if (priceTrackerApiKey != null && priceTrackerApiKey!.isNotEmpty) {
      try {
        final uri = Uri.https(
          'www.pokemonpricetracker.com',
          '/api/v2/sealed-products',
          {'search': q},
        );
        final resp = await _client.get(uri, headers: {
          'Authorization': 'Bearer ${priceTrackerApiKey!}',
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final list =
              (json['data'] as List?) ?? (json['products'] as List?) ?? const [];
          for (final item in list.take(15)) {
            if (item is! Map<String, dynamic>) continue;
            final id = (item['id'] ?? item['tcgplayerId'] ?? '').toString();
            final name = (item['name'] ?? '').toString();
            final setName = (item['setName'] ?? item['set'] ?? '').toString();
            final priceVal = item['marketPrice'] ?? item['price'];
            final d = DecimalUtils.tryParse(priceVal?.toString());
            hits.add(PokemonCardSearchHit(
              cardId: 'sealed-ppt-$id',
              name: name,
              setName: setName,
              number: '',
              imageUrl: item['imageUrl']?.toString(),
              tcgplayerId: item['tcgplayerId']?.toString(),
              tcgplayerPrices: {
                if (d != null && d > Decimal.zero)
                  'sealed': DecimalUtils.quantize(d, 2),
              },
              isSealed: true,
              sealedKind: (item['productType'] ?? 'Sealed').toString(),
              source: 'pokemonpricetracker_sealed',
            ));
          }
        }
      } catch (_) {}
    }

    return hits;
  }

  /// Fetch latest market price (USD) + optional historical points for a specific
  /// card or sealed product using the best configured API source.
  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      fetchCardValuation(PokemonCardMeta meta) async {
    // 1. Sealed product -> JustTCG /v1/sealed or PokemonPriceTracker /api/v2/sealed-products
    if (meta.isSealed) {
      final sealedHits = await searchSealed(meta.cardName);
      for (final h in sealedHits) {
        final p = h.tcgplayerPrices['sealed'];
        if (p != null && p > Decimal.zero) {
          return (
            price: p,
            source: h.source,
            history: const <String, Decimal>{},
          );
        }
      }
      return null;
    }

    // 2. Graded slab -> PokemonPriceTracker API (if key provided)
    if (meta.isGraded &&
        priceTrackerApiKey != null &&
        priceTrackerApiKey!.isNotEmpty) {
      final graded = await _fetchFromPriceTracker(meta);
      if (graded != null) return graded;
    }

    // 3. Raw card with specific condition -> JustTCG API (if key provided)
    if (!meta.isGraded &&
        justTcgApiKey != null &&
        justTcgApiKey!.isNotEmpty) {
      final jtcg = await _fetchFromJustTcg(meta);
      if (jtcg != null) return jtcg;
    }

    // 4. Zero-config default: TCGdex v2 (live TCGplayer USD market prices!)
    final detail = await fetchTcgDexCardDetail(meta.cardId);
    if (detail != null && detail.tcgplayerPrices.isNotEmpty) {
      final chosen =
          detail.tcgplayerPrices[meta.printing] ?? detail.tcgplayerPrices.values.first;
      return (
        price: chosen,
        source: 'tcgdex_tcgplayer',
        history: const <String, Decimal>{},
      );
    }

    return null;
  }

  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      _fetchFromJustTcg(PokemonCardMeta meta) async {
    try {
      final params = <String, String>{
        'game': 'pokemon',
        if (meta.tcgplayerId != null && meta.tcgplayerId!.isNotEmpty)
          'tcgplayerId': meta.tcgplayerId!
        else
          'name': meta.cardName,
      };
      final uri = Uri.https('api.justtcg.com', '/v1/cards', params);
      final resp = await _client.get(uri, headers: {
        'x-api-key': justTcgApiKey!,
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final cards = (json['data'] as List?) ?? const [];
      if (cards.isEmpty) return null;

      Map<String, dynamic>? chosen;
      for (final c in cards) {
        if (c is! Map<String, dynamic>) continue;
        final sn = (c['set_name'] ?? '').toString().toLowerCase();
        if (meta.setName.isNotEmpty &&
            sn.contains(meta.setName.toLowerCase())) {
          chosen = c;
          break;
        }
      }
      chosen ??= cards.first as Map<String, dynamic>;
      final variants = (chosen['variants'] as List?) ?? const [];
      if (variants.isEmpty) return null;

      Map<String, dynamic>? matched;
      for (final v in variants) {
        if (v is! Map<String, dynamic>) continue;
        final cond = (v['condition'] ?? '').toString().toLowerCase();
        final pr = (v['printing'] ?? '').toString().toLowerCase();
        if (cond == meta.condition.toLowerCase() &&
            pr.contains(meta.printing.toLowerCase().replaceAll('holofoil', 'holo'))) {
          matched = v;
          break;
        }
      }
      matched ??= variants.firstWhere(
        (v) =>
            v is Map<String, dynamic> &&
            (v['condition'] ?? '').toString().toLowerCase() ==
                meta.condition.toLowerCase(),
        orElse: () => variants.first,
      ) as Map<String, dynamic>;

      final price = DecimalUtils.tryParse(matched['price']?.toString());
      if (price == null || price <= Decimal.zero) return null;

      final hist = <String, Decimal>{};
      final ph = (matched['priceHistory'] as List?) ?? const [];
      for (final pt in ph) {
        if (pt is! Map<String, dynamic>) continue;
        final t = pt['t'];
        final p = DecimalUtils.tryParse(pt['p']?.toString());
        if (t is num && p != null && p > Decimal.zero) {
          final dt = DateTime.fromMillisecondsSinceEpoch(
            t > 1e12 ? t.toInt() : (t.toInt() * 1000),
            isUtc: true,
          );
          hist[MarketDataService.dateKeyOf(dt)] = DecimalUtils.quantize(p, 2);
        }
      }

      return (
        price: DecimalUtils.quantize(price, 2),
        source: 'justtcg',
        history: hist,
      );
    } catch (_) {
      return null;
    }
  }

  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      _fetchFromPriceTracker(PokemonCardMeta meta) async {
    try {
      final uri = Uri.https('www.pokemonpricetracker.com', '/api/v2/cards', {
        'search': '${meta.cardName} ${meta.number}'.trim(),
        if (meta.setName.isNotEmpty) 'set': meta.setName,
      });
      final resp = await _client.get(uri, headers: {
        'Authorization': 'Bearer ${priceTrackerApiKey!}',
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final list =
          (json['data'] as List?) ?? (json['cards'] as List?) ?? const [];
      if (list.isEmpty) return null;
      final card = list.first as Map<String, dynamic>;

      final graderKey = (meta.grader ?? 'PSA').toLowerCase();
      final gradeKey = (meta.grade ?? '10').replaceAll('.', '_');
      final prices =
          (card['prices'] ?? card['gradedPrices']) as Map<String, dynamic>?;
      Decimal? found;
      if (prices != null) {
        final direct = prices['$graderKey$gradeKey'] ??
            prices['${graderKey}_$gradeKey'] ??
            prices['${meta.grader} ${meta.grade}'];
        if (direct is num) {
          found = DecimalUtils.tryParse(direct.toString());
        } else if (direct is Map<String, dynamic>) {
          found = DecimalUtils.tryParse(
              (direct['market'] ?? direct['avg'] ?? direct['price'])
                  ?.toString());
        }
      }
      if (found == null || found <= Decimal.zero) return null;
      return (
        price: DecimalUtils.quantize(found, 2),
        source: 'pokemonpricetracker',
        history: const <String, Decimal>{},
      );
    } catch (_) {
      return null;
    }
  }

  /// Refresh all held Pokémon Card & Sealed assets with 12-hour SQLite caching.
  Future<int> refreshPokemonCards({
    required AppDatabase db,
    bool force = false,
  }) async {
    final assets = await db.select(db.assets).get();
    final cardAssets = assets
        .where((a) =>
            AssetClass.fromDb(a.assetClass) == AssetClass.collectible &&
            AssetSubType.fromDb(a.subType) == AssetSubType.pokemonCard)
        .toList();
    if (cardAssets.isEmpty) return 0;

    final existingQuotes = {
      for (final q in await db.select(db.priceQuotes).get())
        q.symbol.toUpperCase(): q,
    };

    var updated = 0;
    final now = DateTime.now();
    final todayKey = MarketDataService.dateKeyOf(now);

    for (final asset in cardAssets) {
      final meta = PokemonCardMeta.tryParse(asset.sectorWeightsJson);
      if (meta == null) continue;
      final sym = asset.symbol.toUpperCase();
      final cached = existingQuotes[sym];
      if (!force &&
          cached != null &&
          now.difference(cached.updatedAt) < cacheTtl) {
        continue;
      }

      final val = await fetchCardValuation(meta);
      if (val == null) continue;

      final prevClose = cached != null
          ? DecimalUtils.tryParse(cached.price) ?? val.price
          : val.price;
      final change = val.price - prevClose;
      final pct = prevClose > Decimal.zero
          ? DecimalUtils.percent(change, prevClose)
          : Decimal.zero;

      await db.transaction(() async {
        await db.into(db.priceQuotes).insertOnConflictUpdate(
              PriceQuotesCompanion.insert(
                symbol: sym,
                price: DecimalUtils.toDbString(val.price),
                currency: const Value('USD'),
                previousClose: Value(DecimalUtils.toDbString(prevClose)),
                changePercent: Value(DecimalUtils.toDbString(pct)),
                source: Value(val.source),
                updatedAt: Value(now),
              ),
            );
        await db.into(db.historicalPrices).insertOnConflictUpdate(
              HistoricalPricesCompanion.insert(
                symbol: sym,
                dateKey: todayKey,
                closePrice: DecimalUtils.toDbString(val.price),
                currency: const Value('USD'),
              ),
            );
        for (final entry in val.history.entries) {
          await db.into(db.historicalPrices).insertOnConflictUpdate(
                HistoricalPricesCompanion.insert(
                  symbol: sym,
                  dateKey: entry.key,
                  closePrice: DecimalUtils.toDbString(entry.value),
                  currency: const Value('USD'),
                ),
              );
        }
      });
      updated++;
    }
    return updated;
  }
}
