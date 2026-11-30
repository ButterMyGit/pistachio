import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';

/// Metadata stored as JSON inside [Asset.sectorWeightsJson] for Pokémon cards so
/// zero SQLite schema migration is needed and existing backups stay 100% compatible.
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
  final String? grade; // 10, 9.5, 9, 8, ...

  String get variantLabel => isGraded && grader != null && grade != null
      ? '$grader $grade · $printing'
      : '$condition · $printing';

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
    this.tcgplayerPrices = const {},
  });

  final String cardId;
  final String name;
  final String setName;
  final String number;
  final String? imageUrl;
  /// Printing -> TCGplayer market USD price (e.g. {'holofoil': 412.50})
  final Map<String, Decimal> tcgplayerPrices;
}

/// Trustworthy multi-source Pokémon Card pricing & search engine with aggressive
/// SQLite caching (12-hour TTL + daily historical snapshots):
/// 1. Pokémon TCG API v2 (`api.pokemontcg.io/v2/cards`) — zero-config free TCGplayer raw market prices + artwork
/// 2. JustTCG API (`api.justtcg.com/v1/cards`) — optional free key for exact raw condition (NM/LP/MP/HP/DMG) + history
/// 3. PokemonPriceTracker API (`pokemonpricetracker.com/api/v2/cards`) — optional free key for PSA/BGS/CGC/SGC slabs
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

  /// Search Pokémon cards via official Pokémon TCG API v2 (works zero-config!).
  Future<List<PokemonCardSearchHit>> searchCards(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final safe = q.replaceAll('"', '');
    final uri = Uri.https('api.pokemontcg.io', '/v2/cards', {
      'q': 'name:"*$safe*"',
      'pageSize': '20',
      'orderBy': '-set.releaseDate',
    });
    final headers = <String, String>{
      'Accept': 'application/json',
      if (pokemonTcgApiKey != null && pokemonTcgApiKey!.isNotEmpty)
        'X-Api-Key': pokemonTcgApiKey!,
    };

    try {
      final resp = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return const [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final list = (json['data'] as List?) ?? const [];
      final hits = <PokemonCardSearchHit>[];

      for (final raw in list) {
        if (raw is! Map<String, dynamic>) continue;
        final id = (raw['id'] ?? '').toString();
        final name = (raw['name'] ?? '').toString();
        final setObj = raw['set'] as Map<String, dynamic>?;
        final setName = (setObj?['name'] ?? '').toString();
        final number = (raw['number'] ?? '').toString();
        final images = raw['images'] as Map<String, dynamic>?;
        final img = (images?['small'] ?? images?['large'])?.toString();

        final pricesMap = <String, Decimal>{};
        final tcg = raw['tcgplayer'] as Map<String, dynamic>?;
        final prices = tcg?['prices'] as Map<String, dynamic>?;
        if (prices != null) {
          for (final entry in prices.entries) {
            if (entry.value is Map<String, dynamic>) {
              final m = entry.value as Map<String, dynamic>;
              final market = m['market'] ?? m['mid'] ?? m['low'];
              if (market != null) {
                final d = DecimalUtils.tryParse(market.toString());
                if (d != null && d > Decimal.zero) {
                  pricesMap[entry.key] = DecimalUtils.quantize(d, 2);
                }
              }
            }
          }
        }

        hits.add(PokemonCardSearchHit(
          cardId: id,
          name: name,
          setName: setName,
          number: number,
          imageUrl: img,
          tcgplayerPrices: pricesMap,
        ));
      }
      return hits;
    } catch (_) {
      return const [];
    }
  }

  /// Fetch latest market price (USD) + optional historical points for a specific
  /// card variant using the best available configured API source.
  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      fetchCardValuation(PokemonCardMeta meta) async {
    // 1. Graded slab -> PokemonPriceTracker API (if key provided)
    if (meta.isGraded &&
        priceTrackerApiKey != null &&
        priceTrackerApiKey!.isNotEmpty) {
      final graded = await _fetchFromPriceTracker(meta);
      if (graded != null) return graded;
    }

    // 2. Raw card with specific condition -> JustTCG API (if key provided)
    if (!meta.isGraded &&
        justTcgApiKey != null &&
        justTcgApiKey!.isNotEmpty) {
      final jtcg = await _fetchFromJustTcg(meta);
      if (jtcg != null) return jtcg;
    }

    // 3. Zero-config fallback: Pokémon TCG API v2 (TCGplayer market price)
    return _fetchFromPokemonTcgApi(meta);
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

      // Pick best set match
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
      final list = (json['data'] as List?) ?? (json['cards'] as List?) ?? const [];
      if (list.isEmpty) return null;
      final card = list.first as Map<String, dynamic>;

      // Look for graded PSA/CGC/BGS price entry (e.g. psa10, graded.PSA.10)
      final graderKey = (meta.grader ?? 'PSA').toLowerCase();
      final gradeKey = (meta.grade ?? '10').replaceAll('.', '_');
      final prices = (card['prices'] ?? card['gradedPrices']) as Map<String, dynamic>?;
      Decimal? found;
      if (prices != null) {
        final direct = prices['$graderKey$gradeKey'] ??
            prices['${graderKey}_$gradeKey'] ??
            prices['${meta.grader} ${meta.grade}'];
        if (direct is num) {
          found = DecimalUtils.tryParse(direct.toString());
        } else if (direct is Map<String, dynamic>) {
          found = DecimalUtils.tryParse(
              (direct['market'] ?? direct['avg'] ?? direct['price'])?.toString());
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

  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      _fetchFromPokemonTcgApi(PokemonCardMeta meta) async {
    if (meta.cardId.isEmpty) return null;
    try {
      final uri = Uri.https('api.pokemontcg.io', '/v2/cards/${meta.cardId}');
      final headers = <String, String>{
        'Accept': 'application/json',
        if (pokemonTcgApiKey != null && pokemonTcgApiKey!.isNotEmpty)
          'X-Api-Key': pokemonTcgApiKey!,
      };
      final resp = await _client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      final prices =
          (data?['tcgplayer'] as Map<String, dynamic>?)?['prices'] as Map<String, dynamic>?;
      if (prices == null || prices.isEmpty) return null;

      final variant = (prices[meta.printing] ?? prices.values.first) as Map<String, dynamic>;
      final market = variant['market'] ?? variant['mid'] ?? variant['low'];
      final d = DecimalUtils.tryParse(market?.toString());
      if (d == null || d <= Decimal.zero) return null;
      return (
        price: DecimalUtils.quantize(d, 2),
        source: 'pokemontcg_tcgplayer',
        history: const <String, Decimal>{},
      );
    } catch (_) {
      return null;
    }
  }

  /// Refresh all held Pokémon Card assets with 12-hour SQLite caching so we
  /// respect free-tier quotas and accumulate daily historical price snapshots!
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
