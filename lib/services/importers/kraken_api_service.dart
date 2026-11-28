import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';

/// Optional Read-Only Kraken Private REST API Client.
/// Requires only "Query Funds" & "Query Ledger Entries" read-only permissions.
/// Never requests withdraw/trade permissions.
class KrakenApiService {
  KrakenApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const String _baseUrl = 'https://api.kraken.com';

  /// Compute Kraken's official API-Sign header:
  /// base64(HMAC-SHA512(base64_decode(secret), path + SHA256(nonce + postData)))
  static String signRequest({
    required String path,
    required String nonce,
    required String postData,
    required String apiSecretBase64,
  }) {
    final secretBytes = base64Decode(apiSecretBase64.trim());
    final sha256Digest = sha256.convert(utf8.encode(nonce + postData)).bytes;
    final pathBytes = utf8.encode(path);
    final message = Uint8List(pathBytes.length + sha256Digest.length)
      ..setAll(0, pathBytes)
      ..setAll(pathBytes.length, sha256Digest);
    final hmac = Hmac(sha512, secretBytes).convert(message);
    return base64Encode(hmac.bytes);
  }

  /// Fetch paginated read-only ledger entries from Kraken and build preview rows.
  Future<ImportPreviewResult> fetchLedgers({
    required String apiKey,
    required String apiSecret,
    required String accountId,
    required Set<String> existingHashes,
    int maxPages = 6,
  }) async {
    const path = '/0/private/Ledgers';
    final combined = <String, dynamic>{};
    var offset = 0;

    for (var page = 0; page < maxPages; page++) {
      final nonce = DateTime.now().millisecondsSinceEpoch.toString();
      final postData = 'nonce=$nonce&ofs=$offset';
      final sig = signRequest(
        path: path,
        nonce: nonce,
        postData: postData,
        apiSecretBase64: apiSecret,
      );

      final resp = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {
              'API-Key': apiKey.trim(),
              'API-Sign': sig,
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: postData,
          )
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode != 200) {
        throw Exception('Kraken API HTTP ${resp.statusCode}');
      }

      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final errors = (json['error'] as List<dynamic>? ?? []);
      if (errors.isNotEmpty) {
        throw Exception('Kraken API error: ${errors.join(', ')}');
      }

      final result = json['result'] as Map<String, dynamic>? ?? {};
      final ledger = result['ledger'] as Map<String, dynamic>? ?? {};
      final count = (result['count'] as num?)?.toInt() ?? 0;

      combined.addAll(ledger);
      if (ledger.isEmpty || combined.length >= count) break;
      offset += ledger.length;
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }

    return KrakenLedgerBuilder.fromApiLedgerMap(
      ledgerMap: combined,
      accountId: accountId,
      existingHashes: existingHashes,
    );
  }
}
