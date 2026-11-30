import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';

class SymbolSearchResult {
  const SymbolSearchResult({
    required this.symbol,
    required this.name,
    required this.assetClass,
    required this.subType,
    required this.currency,
    this.exchange = '',
    this.metalCode,
    this.coingeckoId,
  });

  final String symbol;
  final String name;
  final AssetClass assetClass;
  final AssetSubType subType;
  final String currency;
  final String exchange;
  final String? metalCode;
  final String? coingeckoId;
}

class DividendEvent {
  const DividendEvent({
    required this.symbol,
    required this.exDate,
    required this.amountPerShare,
    required this.currency,
  });

  final String symbol;
  final DateTime exDate;
  final Decimal amountPerShare;
  final String currency;
}

class SplitEvent {
  const SplitEvent({
    required this.symbol,
    required this.date,
    required this.ratio,
  });

  final String symbol;
  final DateTime date;
  final Decimal ratio;
}

class QuoteFetchResult {
  const QuoteFetchResult({
    required this.symbol,
    required this.currency,
    required this.price,
    required this.previousClose,
    required this.history,
    required this.dividends,
    required this.splits,
    required this.source,
  });

  final String symbol;
  final String currency;
  final Decimal price;
  final Decimal previousClose;
  final Map<String, Decimal> history; // YYYY-MM-DD -> close
  final List<DividendEvent> dividends;
  final List<SplitEvent> splits;
  final String source;
}

class RefreshReport {
  const RefreshReport({
    required this.updatedSymbols,
    required this.failedSymbols,
    required this.dividendsFound,
    required this.splitsFound,
    required this.fxPairsUpdated,
  });

  final List<String> updatedSymbols;
  final List<String> failedSymbols;
  final List<DividendEvent> dividendsFound;
  final List<SplitEvent> splitsFound;
  final int fxPairsUpdated;
}

class MarketDataService {
  MarketDataService({
    http.Client? client,
    this.alphaVantageKey,
    this.finnhubKey,
    this.metalpriceApiKey,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String? alphaVantageKey;
  final String? finnhubKey;
  final String? metalpriceApiKey;

  static const Map<String, String> _headers = {
    'User-Agent': 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36',
    'Accept': 'application/json',
  };

  /// Built-in ETF look-through GICS sector weights for common broad ETFs,
  /// used immediately and as fallback when Yahoo quoteSummary is rate-limited.
  static const Map<String, Map<String, double>> builtInEtfSectorWeights = {
    'VOO': {
      'Technology': 31.5,
      'Financial Services': 13.4,
      'Healthcare': 11.4,
      'Consumer Cyclical': 10.5,
      'Communication Services': 9.1,
      'Industrials': 8.3,
      'Consumer Defensive': 5.8,
      'Energy': 3.4,
      'Utilities': 2.4,
      'Real Estate': 2.2,
      'Basic Materials': 2.0,
    },
    'SPY': {
      'Technology': 31.5,
      'Financial Services': 13.4,
      'Healthcare': 11.4,
      'Consumer Cyclical': 10.5,
      'Communication Services': 9.1,
      'Industrials': 8.3,
      'Consumer Defensive': 5.8,
      'Energy': 3.4,
      'Utilities': 2.4,
      'Real Estate': 2.2,
      'Basic Materials': 2.0,
    },
    'IVV': {
      'Technology': 31.5,
      'Financial Services': 13.4,
      'Healthcare': 11.4,
      'Consumer Cyclical': 10.5,
      'Communication Services': 9.1,
      'Industrials': 8.3,
      'Consumer Defensive': 5.8,
      'Energy': 3.4,
      'Utilities': 2.4,
      'Real Estate': 2.2,
      'Basic Materials': 2.0,
    },
    'VTI': {
      'Technology': 30.2,
      'Financial Services': 13.8,
      'Healthcare': 11.5,
      'Consumer Cyclical': 10.4,
      'Industrials': 9.4,
      'Communication Services': 8.5,
      'Consumer Defensive': 5.6,
      'Energy': 3.6,
      'Real Estate': 2.6,
      'Utilities': 2.4,
      'Basic Materials': 2.0,
    },
    'QQQ': {
      'Technology': 50.8,
      'Communication Services': 15.6,
      'Consumer Cyclical': 13.1,
      'Healthcare': 6.1,
      'Consumer Defensive': 5.9,
      'Industrials': 4.5,
      'Basic Materials': 1.5,
      'Utilities': 1.3,
      'Financial Services': 0.6,
      'Energy': 0.6,
    },
    'QQQM': {
      'Technology': 50.8,
      'Communication Services': 15.6,
      'Consumer Cyclical': 13.1,
      'Healthcare': 6.1,
      'Consumer Defensive': 5.9,
      'Industrials': 4.5,
      'Basic Materials': 1.5,
      'Utilities': 1.3,
      'Financial Services': 0.6,
      'Energy': 0.6,
    },
    'SCHD': {
      'Financial Services': 17.8,
      'Healthcare': 15.7,
      'Consumer Defensive': 14.3,
      'Industrials': 13.2,
      'Energy': 11.4,
      'Technology': 10.2,
      'Consumer Cyclical': 8.8,
      'Communication Services': 5.2,
      'Basic Materials': 2.4,
      'Utilities': 1.0,
    },
    'VXUS': {
      'Financial Services': 21.4,
      'Industrials': 15.2,
      'Technology': 13.6,
      'Consumer Cyclical': 10.8,
      'Healthcare': 9.1,
      'Basic Materials': 7.5,
      'Consumer Defensive': 7.1,
      'Energy': 5.4,
      'Communication Services': 5.1,
      'Utilities': 3.0,
      'Real Estate': 1.8,
    },
    'VT': {
      'Technology': 24.5,
      'Financial Services': 16.4,
      'Industrials': 11.4,
      'Consumer Cyclical': 10.5,
      'Healthcare': 10.4,
      'Communication Services': 7.4,
      'Consumer Defensive': 6.1,
      'Energy': 4.3,
      'Basic Materials': 3.8,
      'Real Estate': 2.6,
      'Utilities': 2.6,
    },
  };

  static const Map<String, String> _metalToYahoo = {
    'XAU': 'GC=F',
    'XAG': 'SI=F',
    'XPT': 'PL=F',
    'XPD': 'PA=F',
  };

  static const Map<String, String> _cryptoToKrakenPair = {
    'BTC': 'XXBTZUSD',
    'ETH': 'XETHZUSD',
    'SOL': 'SOLUSD',
    'XRP': 'XXRPZUSD',
    'ADA': 'ADAUSD',
    'DOGE': 'XDGUSD',
    'DOT': 'DOTUSD',
    'LINK': 'LINKUSD',
    'LTC': 'XLTCZUSD',
    'AVAX': 'AVAXUSD',
    'ATOM': 'ATOMUSD',
    'XMR': 'XXMRZUSD',
    'USDC': 'USDCUSD',
    'USDT': 'USDTZUSD',
  };

  static const List<SymbolSearchResult> _builtInCatalog = [
    SymbolSearchResult(
      symbol: 'XAU',
      name: 'Physical Gold (Troy Oz Spot)',
      assetClass: AssetClass.preciousMetal,
      subType: AssetSubType.metal,
      currency: 'USD',
      metalCode: 'XAU',
    ),
    SymbolSearchResult(
      symbol: 'XAG',
      name: 'Physical Silver (Troy Oz Spot)',
      assetClass: AssetClass.preciousMetal,
      subType: AssetSubType.metal,
      currency: 'USD',
      metalCode: 'XAG',
    ),
    SymbolSearchResult(
      symbol: 'XPT',
      name: 'Physical Platinum (Troy Oz Spot)',
      assetClass: AssetClass.preciousMetal,
      subType: AssetSubType.metal,
      currency: 'USD',
      metalCode: 'XPT',
    ),
    SymbolSearchResult(
      symbol: 'XPD',
      name: 'Physical Palladium (Troy Oz Spot)',
      assetClass: AssetClass.preciousMetal,
      subType: AssetSubType.metal,
      currency: 'USD',
      metalCode: 'XPD',
    ),
    SymbolSearchResult(
      symbol: 'BTC',
      name: 'Bitcoin',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'bitcoin',
    ),
    SymbolSearchResult(
      symbol: 'ETH',
      name: 'Ethereum',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'ethereum',
    ),
    SymbolSearchResult(
      symbol: 'SOL',
      name: 'Solana',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'solana',
    ),
    SymbolSearchResult(
      symbol: 'USDC',
      name: 'USD Coin',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'usd-coin',
    ),
    SymbolSearchResult(
      symbol: 'XRP',
      name: 'XRP',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'ripple',
    ),
    SymbolSearchResult(
      symbol: 'ADA',
      name: 'Cardano',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'cardano',
    ),
    SymbolSearchResult(
      symbol: 'LINK',
      name: 'Chainlink',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'chainlink',
    ),
    SymbolSearchResult(
      symbol: 'LTC',
      name: 'Litecoin',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'litecoin',
    ),
    SymbolSearchResult(
      symbol: 'DOT',
      name: 'Polkadot',
      assetClass: AssetClass.digitalAsset,
      subType: AssetSubType.crypto,
      currency: 'USD',
      coingeckoId: 'polkadot',
    ),
  ];

  /// Search equities, ETFs, crypto, and precious metals.
  Future<List<SymbolSearchResult>> searchSymbols(String query) async {
    final q = query.trim();
    if (q.isEmpty) return _builtInCatalog.take(8).toList();
    final low = q.toLowerCase();

    final results = <SymbolSearchResult>[
      ..._builtInCatalog.where(
        (item) =>
            item.symbol.toLowerCase().contains(low) ||
            item.name.toLowerCase().contains(low),
      ),
    ];

    try {
      final uri = Uri.https('query1.finance.yahoo.com', '/v1/finance/search', {
        'q': q,
        'quotesCount': '10',
        'newsCount': '0',
      });
      final resp = await _client.get(uri, headers: _headers).timeout(
            const Duration(seconds: 8),
          );
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final quotes = (data['quotes'] as List<dynamic>? ?? []);
        for (final item in quotes) {
          final m = item as Map<String, dynamic>;
          final sym = (m['symbol'] ?? '').toString().toUpperCase();
          if (sym.isEmpty) continue;
          final quoteType = (m['quoteType'] ?? '').toString().toUpperCase();
          if (!{'EQUITY', 'ETF', 'MUTUALFUND', 'CRYPTOCURRENCY', 'INDEX'}
              .contains(quoteType)) {
            continue;
          }
          final name =
              (m['shortname'] ?? m['longname'] ?? sym).toString();
          final isCrypto = quoteType == 'CRYPTOCURRENCY';
          final subType = switch (quoteType) {
            'ETF' => AssetSubType.etf,
            'MUTUALFUND' => AssetSubType.mutualFund,
            'CRYPTOCURRENCY' => AssetSubType.crypto,
            _ => AssetSubType.stock,
          };
          final cleanSym = isCrypto && sym.endsWith('-USD')
              ? sym.substring(0, sym.length - 4)
              : sym;
          if (results.any((r) => r.symbol == cleanSym)) continue;
          results.add(
            SymbolSearchResult(
              symbol: cleanSym,
              name: name,
              assetClass: isCrypto ? AssetClass.digitalAsset : AssetClass.equity,
              subType: subType,
              currency: 'USD',
              exchange: (m['exchange'] ?? '').toString(),
            ),
          );
        }
      }
    } catch (_) {}

    return results;
  }

  /// Fetch quote, historical daily closes, dividends, and splits for any [Asset].
  Future<QuoteFetchResult?> fetchAssetMarketData(
    Asset asset, {
    DateTime? historyFrom,
  }) async {
    final cls = AssetClass.fromDb(asset.assetClass);
    final sym = asset.symbol.trim().toUpperCase();

    if (cls == AssetClass.preciousMetal) {
      return _fetchMetalData(asset.metalCode ?? sym, historyFrom: historyFrom);
    }
    if (cls == AssetClass.digitalAsset) {
      return _fetchCryptoData(sym, historyFrom: historyFrom);
    }
    if (cls == AssetClass.equity) {
      return _fetchYahooChart(
        yahooSymbol: sym,
        displaySymbol: sym,
        historyFrom: historyFrom,
      );
    }
    return null;
  }

  /// 1-tap historical price lookup for the Quick Entry date picker.
  Future<Decimal?> fetchHistoricalPriceOnDate(
    Asset asset,
    DateTime date,
  ) async {
    final from = date.subtract(const Duration(days: 7));
    final data = await fetchAssetMarketData(asset, historyFrom: from);
    if (data == null) return null;
    final targetKey = dateKeyOf(date);
    if (data.history.containsKey(targetKey)) return data.history[targetKey];
    // Find nearest earlier trading day (for weekends/holidays)
    final earlier = data.history.keys
        .where((k) => k.compareTo(targetKey) <= 0)
        .toList()
      ..sort();
    if (earlier.isNotEmpty) return data.history[earlier.last];
    return data.price;
  }

  Future<QuoteFetchResult?> _fetchMetalData(
    String metalCode, {
    DateTime? historyFrom,
  }) async {
    final code = metalCode.trim().toUpperCase();
    final yahooSym = _metalToYahoo[code] ?? 'GC=F';
    final yahoo = await _fetchYahooChart(
      yahooSymbol: yahooSym,
      displaySymbol: code,
      historyFrom: historyFrom,
    );
    if (yahoo != null) return yahoo;

    // Fallback: free gold-api.com spot price
    try {
      final uri = Uri.https('api.gold-api.com', '/price/$code');
      final resp = await _client.get(uri, headers: _headers).timeout(
            const Duration(seconds: 8),
          );
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final price = DecimalUtils.parse(json['price']?.toString());
        if (price > Decimal.zero) {
          return QuoteFetchResult(
            symbol: code,
            currency: 'USD',
            price: price,
            previousClose: price,
            history: {dateKeyOf(DateTime.now()): price},
            dividends: const [],
            splits: const [],
            source: 'gold-api',
          );
        }
      }
    } catch (_) {}

    // Optional MetalpriceAPI fallback if user supplied an API key
    if (metalpriceApiKey != null && metalpriceApiKey!.isNotEmpty) {
      try {
        final uri = Uri.https('api.metalpriceapi.com', '/v1/latest', {
          'api_key': metalpriceApiKey!,
          'base': 'USD',
          'currencies': code,
        });
        final resp = await _client.get(uri).timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final rates = json['rates'] as Map<String, dynamic>?;
          final usdPerMetal = rates?['USD$code'];
          final parsed = DecimalUtils.tryParse(usdPerMetal?.toString());
          if (parsed != null && parsed > Decimal.zero) {
            return QuoteFetchResult(
              symbol: code,
              currency: 'USD',
              price: parsed,
              previousClose: parsed,
              history: {dateKeyOf(DateTime.now()): parsed},
              dividends: const [],
              splits: const [],
              source: 'metalpriceapi',
            );
          }
        }
      } catch (_) {}
    }
    return null;
  }

  Future<QuoteFetchResult?> _fetchCryptoData(
    String symbol, {
    DateTime? historyFrom,
  }) async {
    final sym = symbol.trim().toUpperCase();
    if (sym == 'USDC' || sym == 'USDT' || sym == 'DAI' || sym == 'USDG') {
      return QuoteFetchResult(
        symbol: sym,
        currency: 'USD',
        price: Decimal.one,
        previousClose: Decimal.one,
        history: {dateKeyOf(DateTime.now()): Decimal.one},
        dividends: const [],
        splits: const [],
        source: 'peg',
      );
    }

    // 1. Yahoo Finance crypto chart gives multi-year daily history + live price in 1 call
    final yahoo = await _fetchYahooChart(
      yahooSymbol: '$sym-USD',
      displaySymbol: sym,
      historyFrom: historyFrom,
    );

    // 2. Kraken Public Ticker for ultra-fresh spot quote
    Decimal? krakenPrice;
    Decimal? krakenOpen;
    final krakenPair = _cryptoToKrakenPair[sym] ?? '${sym}USD';
    try {
      final uri = Uri.https('api.kraken.com', '/0/public/Ticker', {
        'pair': krakenPair,
      });
      final resp = await _client.get(uri, headers: _headers).timeout(
            const Duration(seconds: 8),
          );
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final result = json['result'] as Map<String, dynamic>?;
        if (result != null && result.isNotEmpty) {
          final first = result.values.first as Map<String, dynamic>;
          final cList = first['c'] as List<dynamic>?;
          if (cList != null && cList.isNotEmpty) {
            krakenPrice = DecimalUtils.tryParse(cList[0].toString());
          }
          krakenOpen = DecimalUtils.tryParse(first['o']?.toString());
        }
      }
    } catch (_) {}

    if (yahoo != null) {
      return QuoteFetchResult(
        symbol: sym,
        currency: 'USD',
        price: krakenPrice ?? yahoo.price,
        previousClose: krakenOpen ?? yahoo.previousClose,
        history: yahoo.history,
        dividends: const [],
        splits: const [],
        source: krakenPrice != null ? 'kraken+yahoo' : 'yahoo',
      );
    }

    if (krakenPrice != null && krakenPrice > Decimal.zero) {
      return QuoteFetchResult(
        symbol: sym,
        currency: 'USD',
        price: krakenPrice,
        previousClose: krakenOpen ?? krakenPrice,
        history: {dateKeyOf(DateTime.now()): krakenPrice},
        dividends: const [],
        splits: const [],
        source: 'kraken',
      );
    }

    return null;
  }

  Future<QuoteFetchResult?> _fetchYahooChart({
    required String yahooSymbol,
    required String displaySymbol,
    DateTime? historyFrom,
  }) async {
    try {
      final start = historyFrom ?? DateTime.now().subtract(const Duration(days: 365 * 3));
      final period1 = (start.millisecondsSinceEpoch ~/ 1000).toString();
      final period2 = (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
      final uri = Uri.https(
        'query1.finance.yahoo.com',
        '/v8/finance/chart/$yahooSymbol',
        {
          'interval': '1d',
          'period1': period1,
          'period2': period2,
          'events': 'div,splits',
        },
      );
      final resp = await _client.get(uri, headers: _headers).timeout(
            const Duration(seconds: 12),
          );
      if (resp.statusCode != 200) return null;

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final chart = json['chart'] as Map<String, dynamic>?;
      final results = chart?['result'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;

      final first = results.first as Map<String, dynamic>;
      final meta = first['meta'] as Map<String, dynamic>? ?? {};
      final currency = (meta['currency'] ?? 'USD').toString().toUpperCase();
      final livePrice = DecimalUtils.parse(
        (meta['regularMarketPrice'] ?? meta['chartPreviousClose'] ?? '0')
            .toString(),
      );
      final prevClose = DecimalUtils.parse(
        (meta['chartPreviousClose'] ?? meta['previousClose'] ?? livePrice)
            .toString(),
        fallback: livePrice,
      );

      final history = <String, Decimal>{};
      final timestamps = first['timestamp'] as List<dynamic>? ?? [];
      final indicators = first['indicators'] as Map<String, dynamic>? ?? {};
      final quoteList = indicators['quote'] as List<dynamic>? ?? [];
      final closes = quoteList.isNotEmpty
          ? (quoteList.first as Map<String, dynamic>)['close'] as List<dynamic>? ?? []
          : <dynamic>[];

      for (var i = 0; i < timestamps.length && i < closes.length; i++) {
        final ts = timestamps[i];
        final c = closes[i];
        if (ts is num && c is num) {
          final dt = DateTime.fromMillisecondsSinceEpoch(
            ts.toInt() * 1000,
            isUtc: true,
          );
          final dec = DecimalUtils.tryParse(c.toString());
          if (dec != null && dec > Decimal.zero) {
            history[dateKeyOf(dt)] = DecimalUtils.quantize(dec, 6);
          }
        }
      }

      final dividends = <DividendEvent>[];
      final splits = <SplitEvent>[];
      final events = first['events'] as Map<String, dynamic>?;
      if (events != null) {
        final divsMap = events['dividends'] as Map<String, dynamic>?;
        if (divsMap != null) {
          for (final v in divsMap.values) {
            final m = v as Map<String, dynamic>;
            final amt = DecimalUtils.tryParse(m['amount']?.toString());
            final ts = m['date'];
            if (amt != null && amt > Decimal.zero && ts is num) {
              dividends.add(
                DividendEvent(
                  symbol: displaySymbol,
                  exDate: DateTime.fromMillisecondsSinceEpoch(
                    ts.toInt() * 1000,
                    isUtc: true,
                  ),
                  amountPerShare: amt,
                  currency: currency,
                ),
              );
            }
          }
        }
        final splitsMap = events['splits'] as Map<String, dynamic>?;
        if (splitsMap != null) {
          for (final v in splitsMap.values) {
            final m = v as Map<String, dynamic>;
            final numVal = DecimalUtils.tryParse(m['numerator']?.toString());
            final denVal = DecimalUtils.tryParse(m['denominator']?.toString());
            final ts = m['date'];
            if (numVal != null &&
                denVal != null &&
                denVal > Decimal.zero &&
                ts is num) {
              splits.add(
                SplitEvent(
                  symbol: displaySymbol,
                  date: DateTime.fromMillisecondsSinceEpoch(
                    ts.toInt() * 1000,
                    isUtc: true,
                  ),
                  ratio: DecimalUtils.div(numVal, denVal, scale: 6),
                ),
              );
            }
          }
        }
      }

      if (livePrice <= Decimal.zero && history.isEmpty) return null;
      final effectivePrice =
          livePrice > Decimal.zero ? livePrice : history.values.last;

      return QuoteFetchResult(
        symbol: displaySymbol,
        currency: currency,
        price: DecimalUtils.quantize(effectivePrice, 6),
        previousClose: DecimalUtils.quantize(prevClose, 6),
        history: history,
        dividends: dividends,
        splits: splits,
        source: 'yahoo',
      );
    } catch (_) {
      return null;
    }
  }

  /// Fetch GICS sector for stocks or look-through sector weights for ETFs.
  Future<({String? sector, Map<String, double>? etfWeights})>
      fetchSectorMetadata(String symbol) async {
    final sym = symbol.trim().toUpperCase();
    final etfBuiltIn = FinancialSectors.lookupEtfWeights(sym);
    if (etfBuiltIn != null) {
      return (sector: 'ETF', etfWeights: etfBuiltIn);
    }
    final stockBuiltIn = FinancialSectors.lookupStockSector(sym);
    if (stockBuiltIn != null) {
      return (sector: stockBuiltIn, etfWeights: null);
    }

    try {
      final uri = Uri.https(
        'query2.finance.yahoo.com',
        '/v10/finance/quoteSummary/$sym',
        {'modules': 'assetProfile,topHoldings'},
      );
      final resp = await _client.get(uri, headers: _headers).timeout(
            const Duration(seconds: 8),
          );
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final qs = json['quoteSummary'] as Map<String, dynamic>?;
        final list = qs?['result'] as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          final profile = first['assetProfile'] as Map<String, dynamic>?;
          final sector = profile?['sector']?.toString();

          final topHoldings = first['topHoldings'] as Map<String, dynamic>?;
          final weightings = topHoldings?['sectorWeightings'] as List<dynamic>?;
          Map<String, double>? weights;
          if (weightings != null && weightings.isNotEmpty) {
            weights = {};
            for (final item in weightings) {
              if (item is Map<String, dynamic>) {
                for (final e in item.entries) {
                  final rawVal = e.value is Map ? e.value['raw'] : e.value;
                  if (rawVal is num && rawVal > 0) {
                    weights[FinancialSectors.normalize(e.key)] =
                        (rawVal * 100).toDouble();
                  }
                }
              }
            }
          }
          return (
            sector: sector != null ? FinancialSectors.normalize(sector) : null,
            etfWeights: (weights != null && weights.isNotEmpty) ? weights : null,
          );
        }
      }
    } catch (_) {}

    return (sector: null, etfWeights: null);
  }

  /// Fetch live + historical FX rates from Frankfurter (ECB, zero API key).
  Future<int> refreshFxRates({
    required AppDatabase db,
    required String baseCurrency,
    required Set<String> activeCurrencies,
    DateTime? historyFrom,
  }) async {
    final base = baseCurrency.trim().toUpperCase();
    final others = activeCurrencies
        .map((c) => c.trim().toUpperCase())
        .where((c) => c.isNotEmpty && c != base)
        .toSet();
    if (others.isEmpty) return 0;

    var updatedCount = 0;

    // 1. Live FX rates
    try {
      final uri = Uri.https('api.frankfurter.app', '/latest', {
        'from': base,
        'to': others.join(','),
      });
      final resp = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final rates = json['rates'] as Map<String, dynamic>? ?? {};
        for (final e in rates.entries) {
          final r = DecimalUtils.tryParse(e.value.toString());
          if (r != null && r > Decimal.zero) {
            // Store both directions for instant lookup
            await db.into(db.fxRates).insertOnConflictUpdate(
                  FxRatesCompanion.insert(
                    baseCurrency: base,
                    quoteCurrency: e.key.toUpperCase(),
                    dateKey: 'LIVE',
                    rate: DecimalUtils.toDbString(r),
                    updatedAt: Value(DateTime.now()),
                  ),
                );
            final inv = DecimalUtils.div(Decimal.one, r, scale: 8);
            await db.into(db.fxRates).insertOnConflictUpdate(
                  FxRatesCompanion.insert(
                    baseCurrency: e.key.toUpperCase(),
                    quoteCurrency: base,
                    dateKey: 'LIVE',
                    rate: DecimalUtils.toDbString(inv),
                    updatedAt: Value(DateTime.now()),
                  ),
                );
            updatedCount++;
          }
        }
      }
    } catch (_) {}

    // 2. Historical FX time-series for accurate historical Net Worth
    try {
      final start = historyFrom ?? DateTime.now().subtract(const Duration(days: 365 * 2));
      final startKey = dateKeyOf(start);
      final uri = Uri.https('api.frankfurter.app', '/$startKey..', {
        'from': base,
        'to': others.join(','),
      });
      final resp = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final ratesByDate = json['rates'] as Map<String, dynamic>? ?? {};
        await db.batch((batch) {
          for (final dayEntry in ratesByDate.entries) {
            final day = dayEntry.key;
            final dayRates = dayEntry.value as Map<String, dynamic>? ?? {};
            for (final curEntry in dayRates.entries) {
              final r = DecimalUtils.tryParse(curEntry.value.toString());
              if (r != null && r > Decimal.zero) {
                final inv = DecimalUtils.div(Decimal.one, r, scale: 8);
                batch.insert(
                  db.fxRates,
                  FxRatesCompanion.insert(
                    baseCurrency: curEntry.key.toUpperCase(),
                    quoteCurrency: base,
                    dateKey: day,
                    rate: DecimalUtils.toDbString(inv),
                    updatedAt: Value(DateTime.now()),
                  ),
                  mode: InsertMode.insertOrReplace,
                );
              }
            }
          }
        });
      }
    } catch (_) {}

    return updatedCount;
  }

  /// Refresh all portfolio assets, cache quotes/history/sectors in Drift,
  /// and return discovered dividend & split events for the Corporate Actions engine.
  Future<RefreshReport> refreshAll({
    required AppDatabase db,
    required String baseCurrency,
    DateTime? earliestActivityDate,
  }) async {
    final allAssets = await db.select(db.assets).get();
    final allAccounts = await db.getAllAccounts();
    final allActivities = await db.getAllActivitiesChronological();

    // Only fetch market data for assets that are referenced in activities or built-in metals
    final referencedAssetIds = <String>{};
    final activeCurrencies = <String>{baseCurrency};
    for (final acct in allAccounts) {
      activeCurrencies.add(acct.defaultCurrency);
    }
    for (final act in allActivities) {
      if (act.assetId != null) referencedAssetIds.add(act.assetId!);
      if (act.counterpartyAssetId != null) {
        referencedAssetIds.add(act.counterpartyAssetId!);
      }
      activeCurrencies.add(act.currency);
      if (act.counterpartyCurrency != null) {
        activeCurrencies.add(act.counterpartyCurrency!);
      }
    }

    final assetsToFetch = allAssets.where((a) {
      final cls = AssetClass.fromDb(a.assetClass);
      if (cls == AssetClass.collectible) return false;
      return referencedAssetIds.contains(a.id) || cls == AssetClass.preciousMetal;
    }).toList();

    for (final a in assetsToFetch) {
      activeCurrencies.add(a.currency);
    }

    final fxCount = await refreshFxRates(
      db: db,
      baseCurrency: baseCurrency,
      activeCurrencies: activeCurrencies,
      historyFrom: earliestActivityDate,
    );

    final updated = <String>[];
    final failed = <String>[];
    final allDivs = <DividendEvent>[];
    final allSplits = <SplitEvent>[];

    // Fetch all network data into memory first so we commit ONE atomic Drift
    // transaction at the end (prevents chart flickering during price refreshes!).
    final fetchedQuotes = <({Asset asset, QuoteFetchResult result})>[];
    final fetchedSectors = <({String assetId, String? sector, Map<String, double>? weights})>[];

    for (final asset in assetsToFetch) {
      final result = await fetchAssetMarketData(
        asset,
        historyFrom: earliestActivityDate,
      );
      if (result == null) {
        failed.add(asset.symbol);
        continue;
      }
      fetchedQuotes.add((asset: asset, result: result));
      updated.add(asset.symbol);
      allDivs.addAll(result.dividends);
      allSplits.addAll(result.splits);

      if (!asset.manualSectorOverride &&
          AssetClass.fromDb(asset.assetClass) == AssetClass.equity &&
          (asset.sector.isEmpty && asset.sectorWeightsJson == null)) {
        final meta = await fetchSectorMetadata(asset.symbol);
        if (meta.sector != null || meta.etfWeights != null) {
          fetchedSectors.add((
            assetId: asset.id,
            sector: meta.sector,
            weights: meta.etfWeights,
          ));
        }
      }
    }

    if (fetchedQuotes.isNotEmpty || fetchedSectors.isNotEmpty) {
      await db.transaction(() async {
        for (final item in fetchedQuotes) {
          final asset = item.asset;
          final result = item.result;
          final changePct = result.previousClose > Decimal.zero
              ? DecimalUtils.percent(
                  result.price - result.previousClose,
                  result.previousClose,
                )
              : Decimal.zero;

          await db.into(db.priceQuotes).insertOnConflictUpdate(
                PriceQuotesCompanion.insert(
                  symbol: asset.symbol.toUpperCase(),
                  currency: Value(result.currency),
                  price: DecimalUtils.toDbString(result.price),
                  previousClose:
                      Value(DecimalUtils.toDbString(result.previousClose)),
                  changePercent: Value(DecimalUtils.toDbString(changePct)),
                  source: Value(result.source),
                  updatedAt: Value(DateTime.now()),
                ),
              );

          if (result.history.isNotEmpty) {
            await db.batch((batch) {
              for (final h in result.history.entries) {
                batch.insert(
                  db.historicalPrices,
                  HistoricalPricesCompanion.insert(
                    symbol: asset.symbol.toUpperCase(),
                    dateKey: h.key,
                    closePrice: DecimalUtils.toDbString(h.value),
                    currency: Value(result.currency),
                    source: Value(result.source),
                  ),
                  mode: InsertMode.insertOrReplace,
                );
              }
            });
          }
        }

        for (final s in fetchedSectors) {
          await (db.update(db.assets)..where((t) => t.id.equals(s.assetId)))
              .write(
            AssetsCompanion(
              sector:
                  s.sector != null ? Value(s.sector!) : const Value.absent(),
              sectorWeightsJson: s.weights != null
                  ? Value(jsonEncode(s.weights))
                  : const Value.absent(),
            ),
          );
        }
      });
    }

    return RefreshReport(
      updatedSymbols: updated,
      failedSymbols: failed,
      dividendsFound: allDivs,
      splitsFound: allSplits,
      fxPairsUpdated: fxCount,
    );
  }

  static String dateKeyOf(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
