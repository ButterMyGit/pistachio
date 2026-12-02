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
    this.tcgcsvGroupId,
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
  final int? tcgcsvGroupId;
  final String printing; // normal, holofoil, reverseHolofoil, 1stEditionHolofoil
  final String condition; // Near Mint, Lightly Played, Moderately Played, Heavily Played, Damaged
  final bool isGraded;
  final String? grader; // PSA, BGS, CGC, SGC
  final String? grade; // 10, 9.5, 9, ...
  final String? certNumber; // Slab certification #
  final bool isSealed;
  final String? sealedKind; // PC ETB, ETB, Booster Box, Booster Bundle, Case, ...

  /// Raw cards and low-grade slabs (grade ≤ 6, e.g. PSA 6) track raw market
  /// prices just like regular ungraded cards.
  bool get tracksRawPrice {
    if (isSealed) return false;
    if (!isGraded) return true;
    final g = double.tryParse((grade ?? '').trim());
    return g != null && g <= 6.0;
  }

  String get shortTitle => isSealed
      ? cardName
      : (number.isNotEmpty ? '$cardName #$number' : cardName);

  /// Always returns a reliable artwork URL — uses stored [imageUrl], falls back
  /// to TCGplayer's public product CDN (using [tcgplayerId]), or Pokémon TCG CDN
  /// (`images.pokemontcg.io/{setId}/{number}.png` — fixes `smp-SM241`!).
  String? get resolvedImageUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) return imageUrl;
    if (tcgplayerId != null && tcgplayerId!.isNotEmpty) {
      return 'https://tcgplayer-cdn.tcgplayer.com/product/${tcgplayerId}_in_400x400.jpg';
    }
    if (!isSealed && cardId.contains('-') && !cardId.startsWith('custom-')) {
      final parts = cardId.split('-');
      if (parts.length == 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
        return 'https://images.pokemontcg.io/${parts[0]}/${parts[1]}.png';
      }
    }
    return null;
  }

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
        if (resolvedImageUrl != null) 'imageUrl': resolvedImageUrl,
        if (tcgplayerId != null) 'tcgplayerId': tcgplayerId,
        if (tcgcsvGroupId != null) 'tcgcsvGroupId': tcgcsvGroupId,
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
        tcgcsvGroupId: decoded['tcgcsvGroupId'] is int
            ? decoded['tcgcsvGroupId'] as int
            : int.tryParse(decoded['tcgcsvGroupId']?.toString() ?? ''),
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
    this.tcgcsvGroupId,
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
  final int? tcgcsvGroupId;
  final Map<String, Decimal> tcgplayerPrices;
  final bool isSealed;
  final String? sealedKind;
  final String source;
}

class _TcgCsvGroup {
  const _TcgCsvGroup(this.groupId, this.name, this.publishedOn);
  final int groupId;
  final String name;
  final String publishedOn;
}

/// Trustworthy zero-config + optional-key Pokémon Card & Sealed pricing engine:
/// 1. TCGdex v2 (`api.tcgdex.net/v2/en/cards`) — fast card search by name or #
///    ("Umbreon & Darkrai GX", "SM241") with live TCGplayer USD market prices
/// 2. TCGCSV (`tcgcsv.com/tcgplayer/3/...`) — ZERO-CONFIG daily TCGplayer mirror
///    of ALL 222+ Pokémon sets (including "ME: Ascended Heroes", "Prismatic Evolutions",
///    "151", PC ETBs, Booster Boxes, Booster Bundles, Cases, & cards with official
///    TCGplayer photos and market prices!)
/// 3. Optional JustTCG (raw NM–DMG condition pricing + history) &
///    PokemonPriceTracker (PSA/CGC/BGS/SGC graded slab pricing).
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

  // In-memory cache of the 222+ Pokémon sets on tcgcsv.com so repeated searches are instant!
  static List<_TcgCsvGroup>? _cachedGroups;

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

  /// Fetch (and cache in memory) all Pokémon expansion groups from tcgcsv.com.
  Future<List<_TcgCsvGroup>> _getTcgCsvGroups() async {
    if (_cachedGroups != null && _cachedGroups!.isNotEmpty) {
      return _cachedGroups!;
    }
    try {
      final uri = Uri.https('tcgcsv.com', '/tcgplayer/3/groups');
      final resp = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return const [];
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final list = (json['results'] as List?) ?? const [];
      final groups = <_TcgCsvGroup>[];
      for (final g in list) {
        if (g is! Map<String, dynamic>) continue;
        final id = g['groupId'];
        if (id is int) {
          groups.add(_TcgCsvGroup(
            id,
            (g['name'] ?? '').toString(),
            (g['publishedOn'] ?? '').toString(),
          ));
        }
      }
      // Newest sets first!
      groups.sort((a, b) => b.publishedOn.compareTo(a.publishedOn));
      _cachedGroups = groups;
      return groups;
    } catch (_) {
      return const [];
    }
  }

  /// Fetch products + live TCGplayer prices for a specific tcgcsv Pokémon set group.
  Future<List<PokemonCardSearchHit>> _fetchTcgCsvGroupItems(
    _TcgCsvGroup group, {
    required bool sealedOnly,
    required List<String> filterTokens,
  }) async {
    try {
      final prodUri =
          Uri.https('tcgcsv.com', '/tcgplayer/3/${group.groupId}/products');
      final priceUri =
          Uri.https('tcgcsv.com', '/tcgplayer/3/${group.groupId}/prices');
      final responses = await Future.wait([
        _client.get(prodUri).timeout(const Duration(seconds: 12)),
        _client.get(priceUri).timeout(const Duration(seconds: 12)),
      ]);
      if (responses[0].statusCode != 200) return const [];

      final prodJson = jsonDecode(responses[0].body) as Map<String, dynamic>;
      final products = (prodJson['results'] as List?) ?? const [];

      // Map productId -> {subTypeName -> marketPrice}
      final pricesByPid = <int, Map<String, Decimal>>{};
      if (responses[1].statusCode == 200) {
        final priceJson = jsonDecode(responses[1].body) as Map<String, dynamic>;
        final priceRows = (priceJson['results'] as List?) ?? const [];
        for (final r in priceRows) {
          if (r is! Map<String, dynamic>) continue;
          final pid = r['productId'];
          if (pid is! int) continue;
          final rawP = r['marketPrice'] ?? r['midPrice'] ?? r['lowPrice'];
          if (rawP == null) continue;
          final d = DecimalUtils.tryParse(rawP.toString());
          if (d != null && d > Decimal.zero) {
            final sub = (r['subTypeName'] ?? 'Normal').toString();
            pricesByPid.putIfAbsent(pid, () => {})[sub] =
                DecimalUtils.quantize(d, 2);
          }
        }
      }

      const sealedKeywords = [
        'elite trainer',
        'booster box',
        'booster bundle',
        'booster pack',
        'collection',
        'tin',
        'blister',
        'case',
        'build & battle',
        'box',
        'bundle',
        'chest',
      ];

      String inferSealedKind(String nLower) {
        if (nLower.contains('pokemon center') && nLower.contains('elite trainer')) {
          return 'PC ETB';
        }
        if (nLower.contains('elite trainer')) return 'Elite Trainer Box (ETB)';
        if (nLower.contains('case')) return 'Case';
        if (nLower.contains('booster box')) return 'Booster Box';
        if (nLower.contains('booster bundle')) return 'Booster Bundle';
        if (nLower.contains('tin')) return 'Tin';
        if (nLower.contains('blister') || nLower.contains('booster pack')) {
          return 'Blister / Pack';
        }
        if (nLower.contains('collection')) return 'Collection Box';
        return 'Other Sealed';
      }

      final hits = <PokemonCardSearchHit>[];
      for (final item in products) {
        if (item is! Map<String, dynamic>) continue;
        final pid = item['productId'];
        if (pid is! int) continue;
        final name = (item['name'] ?? '').toString();
        final nLower = name.toLowerCase();
        // Skip digital PTCGL code cards!
        if (nLower.contains('code card')) continue;

        final extData = (item['extendedData'] as List?) ?? const [];
        String cardNum = '';
        for (final ed in extData) {
          if (ed is Map<String, dynamic> &&
              (ed['name'] ?? '').toString().toLowerCase() == 'number') {
            cardNum = (ed['value'] ?? '').toString().split('/').first.trim();
          }
        }

        final looksSealed = cardNum.isEmpty &&
            sealedKeywords.any((kw) => nLower.contains(kw));
        if (sealedOnly && !looksSealed) continue;
        if (!sealedOnly && looksSealed) continue;

        final hay = '$nLower ${group.name.toLowerCase()} ${cardNum.toLowerCase()}';
        if (filterTokens.isNotEmpty &&
            !filterTokens.every((t) => hay.contains(t))) {
          continue;
        }

        final pMap = pricesByPid[pid] ?? const <String, Decimal>{};
        final img = item['imageUrl']?.toString() ??
            'https://tcgplayer-cdn.tcgplayer.com/product/${pid}_in_400x400.jpg';

        hits.add(PokemonCardSearchHit(
          cardId: 'tcgcsv-$pid',
          name: name,
          setName: group.name,
          number: cardNum,
          imageUrl: img,
          tcgplayerId: '$pid',
          tcgcsvGroupId: group.groupId,
          tcgplayerPrices: sealedOnly
              ? {
                  if (pMap.isNotEmpty) 'sealed': pMap.values.first,
                }
              : pMap,
          isSealed: sealedOnly,
          sealedKind: sealedOnly ? inferSealedKind(nLower) : null,
          source: 'tcgcsv_tcgplayer',
        ));
      }
      return hits;
    } catch (_) {
      return const [];
    }
  }

  /// Expands common collector shorthand ("pc etb" -> "pokemon center elite trainer",
  /// "etb" -> "elite trainer", "bb" -> "booster box") for matching!
  static List<String> _expandCollectorTokens(String query) {
    var expanded = query.toLowerCase().trim();
    expanded = expanded
        .replaceAll(RegExp(r'\bpc\s+etb\b'), 'pokemon center elite trainer')
        .replaceAll(RegExp(r'\bpc\b'), 'pokemon center')
        .replaceAll(RegExp(r'\betbs?\b'), 'elite trainer')
        .replaceAll(RegExp(r'\bbb\b'), 'booster box');
    return expanded
        .split(RegExp(r'[\s,/]+'))
        .where((t) => t.isNotEmpty && t != '&' && t != '-')
        .toList();
  }

  /// Returns true if a TCGdex card belongs to the digital-only **Pokémon TCG Pocket**
  /// mobile game (`tcgp` series: `A1`, `A1a`, `A2`, `A2a`, `A2b`, `A3`, `B1`, `B2a`, `P-A`, etc.)
  /// so ONLY physical collectible cards ever appear in search!
  static bool isDigitalPocketCard(String cardId, {String? imageUrl}) {
    if (imageUrl != null && imageUrl.toLowerCase().contains('/tcgp/')) {
      return true;
    }
    return RegExp(r'^([AB]\d+[a-z]?|P-[A-Z])-', caseSensitive: false)
        .hasMatch(cardId.trim());
  }

  /// Fast, zero-config card search combining **TCGdex v2** (name + number like `SM241`)
  /// AND **TCGCSV** (when query mentions a set name like `"Ascended"` → *ME: Ascended Heroes*!).
  Future<List<PokemonCardSearchHit>> searchCards(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final hitsById = <String, PokemonCardSearchHit>{};
    final tokens = q.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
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
        for (final raw in decoded.take(60)) {
          if (raw is! Map<String, dynamic>) continue;
          final id = (raw['id'] ?? '').toString();
          final imgBase = raw['image']?.toString();
          if (id.isEmpty ||
              hitsById.containsKey(id) ||
              isDigitalPocketCard(id, imageUrl: imgBase)) {
            continue;
          }
          final name = (raw['name'] ?? '').toString();
          final localId = (raw['localId'] ?? '').toString();
          final setPrefix =
              id.contains('-') ? id.split('-').first : '';
          // Fallback to images.pokemontcg.io when TCGdex omits image (fixes SM241!)
          final resolvedImg = (imgBase != null && imgBase.isNotEmpty)
              ? '$imgBase/low.png'
              : (setPrefix.isNotEmpty && localId.isNotEmpty
                  ? 'https://images.pokemontcg.io/$setPrefix/$localId.png'
                  : null);
          hitsById[id] = PokemonCardSearchHit(
            cardId: id,
            name: name,
            setName: setPrefix.toUpperCase(),
            number: localId,
            imageUrl: resolvedImg,
            source: 'tcgdex',
          );
        }
      } catch (_) {}
    }

    // Also check if query matches any Pokémon Set name on tcgcsv.com (e.g. "Ascended")!
    Future<void> queryMatchingSetCards() async {
      final groups = await _getTcgCsvGroups();
      final qTokens = _expandCollectorTokens(q);
      final matchingGroups = groups
          .where((g) {
            final gn = g.name.toLowerCase();
            return qTokens.any((t) => t.length >= 4 && gn.contains(t));
          })
          .take(2)
          .toList();
      for (final g in matchingGroups) {
        final remaining = qTokens
            .where((t) => !g.name.toLowerCase().contains(t))
            .toList();
        final setHits = await _fetchTcgCsvGroupItems(
          g,
          sealedOnly: false,
          filterTokens: remaining,
        );
        // Sort most valuable cards first when browsing a whole set like "Ascended"!
        setHits.sort((a, b) {
          final pa = a.tcgplayerPrices.values.firstOrNull ?? Decimal.zero;
          final pb = b.tcgplayerPrices.values.firstOrNull ?? Decimal.zero;
          return pb.compareTo(pa);
        });
        for (final h in setHits.take(20)) {
          hitsById.putIfAbsent(h.cardId, () => h);
        }
      }
    }

    await Future.wait([
      queryTcgDex({'name': q}),
      if (numberToken != null) queryTcgDex({'localId': numberToken}),
      if (numberToken != null && tokens.length > 1)
        queryTcgDex({
          'name': tokens
              .where((t) =>
                  t.replaceAll('#', '').split('/').first.toLowerCase() !=
                  numberToken!.toLowerCase())
              .join(' '),
        }),
      queryMatchingSetCards(),
    ]);

    final qLower = q.toLowerCase();
    final sorted = hitsById.values.toList()
      ..sort((a, b) {
        int score(PokemonCardSearchHit h) {
          var s = 0;
          final hay = '${h.name} ${h.setName} ${h.number} ${h.cardId}'.toLowerCase();
          if (numberToken != null &&
              h.number.toLowerCase() == numberToken.toLowerCase()) {
            s += 120;
          }
          if (h.name.toLowerCase() == qLower) s += 80;
          if (h.name.toLowerCase().contains(qLower)) s += 50;
          if (h.setName.toLowerCase().contains(qLower)) s += 45;
          for (final tok in tokens) {
            if (hay.contains(tok.toLowerCase().replaceAll('#', ''))) s += 15;
          }
          if (h.tcgplayerPrices.isNotEmpty) s += 10;
          if (h.imageUrl != null) s += 5;
          return s;
        }

        return score(b).compareTo(score(a));
      });

    return sorted.take(25).toList();
  }

  /// Fetch full card detail + live TCGplayer USD market prices, productId & photo from TCGdex v2.
  Future<PokemonCardSearchHit?> fetchTcgDexCardDetail(String cardId) async {
    if (cardId.isEmpty ||
        cardId.startsWith('custom-') ||
        cardId.startsWith('tcgcsv-')) {
      return null;
    }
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
      final setId = (setObj?['id'] ?? '').toString();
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

      // Guaranteed crisp photo: TCGdex -> TCGplayer CDN -> images.pokemontcg.io!
      final resolvedImg = (imgBase != null && imgBase.isNotEmpty)
          ? '$imgBase/low.png'
          : (tcgplayerId != null && tcgplayerId!.isNotEmpty
              ? 'https://tcgplayer-cdn.tcgplayer.com/product/${tcgplayerId}_in_400x400.jpg'
              : (setId.isNotEmpty && localId.isNotEmpty
                  ? 'https://images.pokemontcg.io/$setId/$localId.png'
                  : null));

      return PokemonCardSearchHit(
        cardId: cardId,
        name: name,
        setName: setName,
        number: localId,
        imageUrl: resolvedImg,
        tcgplayerId: tcgplayerId,
        tcgplayerPrices: prices,
        source: 'tcgdex_tcgplayer',
      );
    } catch (_) {
      return null;
    }
  }

  /// ZERO-CONFIG Sealed Product Search (PC ETBs, ETBs, Booster Boxes, Bundles, Cases)
  /// using **TCGCSV (`tcgcsv.com/tcgplayer/3/...`)** + optional JustTCG / PokemonPriceTracker!
  Future<List<PokemonCardSearchHit>> searchSealed(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final hits = <PokemonCardSearchHit>[];
    final tokens = _expandCollectorTokens(q);

    // 1. ZERO-CONFIG TCGplayer mirror via tcgcsv.com!
    final groups = await _getTcgCsvGroups();
    if (groups.isNotEmpty) {
      // Find groups matching any non-generic set word in the query (e.g. "ascended", "prismatic", "151")
      const genericWords = {
        'pokemon',
        'center',
        'elite',
        'trainer',
        'box',
        'booster',
        'bundle',
        'case',
        'tin',
        'pack',
        'blister',
        'collection',
        'sealed',
        'exclusive',
      };
      final setTokens =
          tokens.where((t) => !genericWords.contains(t) && t.length >= 2).toList();

      List<_TcgCsvGroup> candidateGroups;
      if (setTokens.isNotEmpty) {
        candidateGroups = groups.where((g) {
          final gn = g.name.toLowerCase();
          return setTokens.every((t) => gn.contains(t));
        }).toList();
        if (candidateGroups.isEmpty) {
          candidateGroups = groups.where((g) {
            final gn = g.name.toLowerCase();
            return setTokens.any((t) => gn.contains(t));
          }).toList();
        }
        candidateGroups = candidateGroups.take(4).toList();
      } else {
        // User searched generic "pc etb" or "booster box" -> scan 10 newest sets!
        candidateGroups = groups.take(10).toList();
      }

      final perGroupResults = await Future.wait(
        candidateGroups.map((g) => _fetchTcgCsvGroupItems(
              g,
              sealedOnly: true,
              filterTokens: tokens,
            )),
      );
      for (final list in perGroupResults) {
        hits.addAll(list);
      }
    }

    // 2. Optional JustTCG sealed products endpoint (if key configured)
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

    // 3. Optional PokemonPriceTracker sealed endpoint (if key configured)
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
          final list = (json['data'] as List?) ??
              (json['products'] as List?) ??
              const [];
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

    // Sort priced items first, deduplicating by tcgplayerId or name
    final dedup = <String, PokemonCardSearchHit>{};
    for (final h in hits) {
      final k = (h.tcgplayerId != null && h.tcgplayerId!.isNotEmpty)
          ? 'pid:${h.tcgplayerId}'
          : 'name:${h.name.toLowerCase()}';
      dedup.putIfAbsent(k, () => h);
    }
    final out = dedup.values.toList()
      ..sort((a, b) {
        final pa = a.tcgplayerPrices.values.firstOrNull ?? Decimal.zero;
        final pb = b.tcgplayerPrices.values.firstOrNull ?? Decimal.zero;
        return pb.compareTo(pa);
      });
    return out.take(25).toList();
  }

  /// Fetch live market price (USD) for a card or sealed product.
  /// Raw cards and low-grade slabs (PSA/CGC/BGS/SGC ≤ 6) track live TCGplayer
  /// raw market prices (preferring TCGCSV's daily TCGplayer mirror over TCGdex).
  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      fetchCardValuation(PokemonCardMeta meta) async {
    final useRaw = meta.tracksRawPrice;

    // 1. Direct TCGCSV lookup when groupId + tcgplayerId are known (sealed & raw/≤6 cards!)
    if (meta.tcgcsvGroupId != null &&
        meta.tcgplayerId != null &&
        meta.tcgplayerId!.isNotEmpty &&
        (meta.isSealed || useRaw)) {
      final tcgcsvVal = await _fetchFromTcgCsvPrice(
        meta.tcgcsvGroupId!,
        int.tryParse(meta.tcgplayerId!) ?? -1,
        meta.printing,
      );
      if (tcgcsvVal != null) return tcgcsvVal;
    }

    // 2. Sealed product lookup via TCGCSV searchSealed (daily TCGplayer mirror)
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

    // 3. High-grade slabs (grade > 6, e.g. PSA 7/8/9/10) -> PokemonPriceTracker API only.
    // Never fall through to raw prices and overwrite a PSA 8/9/10 slab valuation!
    if (meta.isGraded && !useRaw) {
      if (priceTrackerApiKey != null && priceTrackerApiKey!.isNotEmpty) {
        return _fetchFromPriceTracker(meta);
      }
      return null;
    }

    // 4. Raw card (or PSA ≤ 6 slab) with JustTCG API key (condition-aware TCGplayer pricing)
    if (justTcgApiKey != null && justTcgApiKey!.isNotEmpty) {
      final jtcg = await _fetchFromJustTcg(meta);
      if (jtcg != null) return jtcg;
    }

    // 5. Direct TCGCSV daily TCGplayer mirror by set + card number/name (most accurate zero-config TCGplayer price!)
    final tcgcsvDirect = await _lookupCardOnTcgCsv(meta);
    if (tcgcsvDirect != null) return tcgcsvDirect;

    // 6. Fallback: TCGdex v2 (TCGplayer USD market prices)
    final detail = await fetchTcgDexCardDetail(meta.cardId);
    if (detail != null && detail.tcgplayerPrices.isNotEmpty) {
      final chosen = detail.tcgplayerPrices[meta.printing] ??
          detail.tcgplayerPrices.values.first;
      return (
        price: chosen,
        source: 'tcgdex_tcgplayer',
        history: const <String, Decimal>{},
      );
    }

    return null;
  }

  /// Resolves a raw card (or PSA ≤ 6) on TCGCSV's daily TCGplayer mirror using
  /// its set name + card number/name for accurate live TCGplayer marketPrice.
  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      _lookupCardOnTcgCsv(PokemonCardMeta meta) async {
    try {
      final groups = await _getTcgCsvGroups();
      if (groups.isEmpty) return null;
      final setTokens = _expandCollectorTokens(meta.setName)
          .where((t) => t.length >= 2 && t != 'pokemon' && t != 'sv' && t != 'swsh')
          .toList();
      if (setTokens.isEmpty) return null;

      final matchingGroups = groups.where((g) {
        final gn = g.name.toLowerCase();
        return setTokens.every((t) => gn.contains(t));
      }).take(2).toList();
      if (matchingGroups.isEmpty) return null;

      final numClean = meta.number.trim().split('/').first.toLowerCase();
      final nameTokens = _expandCollectorTokens(meta.cardName)
          .where((t) => t.length >= 3)
          .take(2)
          .toList();

      for (final g in matchingGroups) {
        final hits = await _fetchTcgCsvGroupItems(
          g,
          sealedOnly: false,
          filterTokens: numClean.isNotEmpty ? [numClean] : nameTokens,
        );
        for (final h in hits) {
          final hNum = h.number.trim().split('/').first.toLowerCase();
          final nameMatches = nameTokens.isEmpty ||
              nameTokens.every((t) => h.name.toLowerCase().contains(t));
          if ((numClean.isEmpty || hNum == numClean) && nameMatches) {
            final chosen = h.tcgplayerPrices[meta.printing] ??
                h.tcgplayerPrices['holofoil'] ??
                h.tcgplayerPrices.values.firstOrNull;
            if (chosen != null && chosen > Decimal.zero) {
              return (
                price: chosen,
                source: 'tcgcsv_tcgplayer',
                history: const <String, Decimal>{},
              );
            }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<({Decimal price, String source, Map<String, Decimal> history})?>
      _fetchFromTcgCsvPrice(
          int groupId, int productId, String printing) async {
    if (productId <= 0) return null;
    try {
      final uri = Uri.https('tcgcsv.com', '/tcgplayer/3/$groupId/prices');
      final resp = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return null;
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final rows = (json['results'] as List?) ?? const [];
      Decimal? fallback;
      for (final r in rows) {
        if (r is! Map<String, dynamic> || r['productId'] != productId) continue;
        final rawP = r['marketPrice'] ?? r['midPrice'] ?? r['lowPrice'];
        if (rawP == null) continue;
        final d = DecimalUtils.tryParse(rawP.toString());
        if (d == null || d <= Decimal.zero) continue;
        final sub = (r['subTypeName'] ?? '').toString().toLowerCase();
        fallback ??= DecimalUtils.quantize(d, 2);
        if (sub.contains(printing.toLowerCase().replaceAll('holofoil', 'holo'))) {
          return (
            price: DecimalUtils.quantize(d, 2),
            source: 'tcgcsv_tcgplayer',
            history: const <String, Decimal>{},
          );
        }
      }
      if (fallback != null) {
        return (
          price: fallback,
          source: 'tcgcsv_tcgplayer',
          history: const <String, Decimal>{},
        );
      }
      return null;
    } catch (_) {
      return null;
    }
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
      // Respect user-locked custom valuations on high-grade slabs (PSA 7-10),
      // while allowing raw cards, sealed products, and PSA ≤ 6 slabs to refresh live!
      if (!force &&
          cached != null &&
          cached.source == 'manual_curve' &&
          !meta.tracksRawPrice) {
        continue;
      }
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

      final existingHistRows = await (db.select(db.historicalPrices)
            ..where((t) => t.symbol.equals(sym)))
          .get();
      final manualDateKeys = <String>{
        for (final r in existingHistRows)
          if (r.source == 'manual_anchor' || r.source == 'manual_interp')
            r.dateKey,
      };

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
                source: Value(val.source),
              ),
            );
        for (final entry in val.history.entries) {
          // Never overwrite user-drawn manual history curves on past dates
          if (entry.key != todayKey && manualDateKeys.contains(entry.key)) {
            continue;
          }
          await db.into(db.historicalPrices).insertOnConflictUpdate(
                HistoricalPricesCompanion.insert(
                  symbol: sym,
                  dateKey: entry.key,
                  closePrice: DecimalUtils.toDbString(entry.value),
                  currency: const Value('USD'),
                  source: Value(val.source),
                ),
              );
        }
      });
      updated++;
    }
    return updated;
  }
}
