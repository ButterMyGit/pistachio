import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/services/importers/kraken_api_service.dart';
import 'package:pistachio/services/importers/wealthfolio_importer.dart';

void main() {
  group('Brokerage CSV Importers & Kraken API Signing', () {
    test('Charles Schwab CSV parser skips banner/footer and parses Buy, DRIP, Dividend, Tax', () {
      const csv = '''
"Transactions for account ...1234 as of 06/04/2026 10:27 ET"
"Date","Action","Symbol","Description","Quantity","Price","Fees & Comm","Amount"
"01/15/2025","MoneyLink Transfer","","Bank Transfer","","","","\$1,000.00"
"01/16/2025","Buy","VOO","VANGUARD S&P 500 ETF","1.5","\$500.00","\$0.00","-\$750.00"
"03/28/2025 as of 03/27/2025","Reinvest Shares","VOO","VANGUARD S&P 500 ETF","0.015","\$510.00","","\$7.65"
"03/29/2025","Foreign Tax Paid","VXUS","VANGUARD TOTAL INTL","","","","-\$1.20"
"Transactions Total","","","","","","","\$256.45"
''';

      expect(CsvImporters.detectSource(csv), ImportSource.schwabCsv);
      final res = CsvImporters.parseSchwabCsv(csvContent: csv, accountId: 'acc1');

      expect(res.rows.length, 4);
      expect(res.rows[0].activityType, ActivityType.deposit);
      expect(res.rows[0].cashAmount, Decimal.parse('1000.00'));
      expect(res.rows[1].activityType, ActivityType.buy);
      expect(res.rows[1].symbol, 'VOO');
      expect(res.rows[1].quantity, Decimal.parse('1.5'));
      expect(res.rows[2].activityType, ActivityType.dividend);
      expect(res.rows[2].isDrip, isTrue);
      expect(res.rows[3].activityType, ActivityType.tax);
      expect(res.rows[3].cashAmount, Decimal.parse('1.20'));

      // Re-importing with existing hashes skips all 4 as duplicates
      final existing = res.rows.map((r) => r.dedupeHash).toSet();
      final res2 = CsvImporters.parseSchwabCsv(
        csvContent: csv,
        accountId: 'acc1',
        existingHashes: existing,
      );
      expect(res2.newRows, isEmpty);
      expect(res2.duplicateCount, 4);
    });

    test('Robinhood CSV parser handles fractional shares, parentheses negatives, CDIV, ACH', () {
      const csv = '''
Activity Date,Process Date,Settle Date,Instrument,Description,Trans Code,Quantity,Price,Amount
02/01/2025,02/01/2025,02/01/2025,,ACH Deposit,ACH,,,\$500.00
02/02/2025,02/02/2025,02/03/2025,AAPL,Apple Inc,Buy,0.451234,\$221.61,(\$100.00)
02/14/2025,02/14/2025,02/14/2025,AAPL,Cash Div,CDIV,,,\$0.45
''';

      expect(CsvImporters.detectSource(csv), ImportSource.robinhoodCsv);
      final res = CsvImporters.parseRobinhoodCsv(csvContent: csv, accountId: 'rh1');

      expect(res.rows.length, 3);
      expect(res.rows[0].activityType, ActivityType.deposit);
      expect(res.rows[1].activityType, ActivityType.buy);
      expect(res.rows[1].quantity, Decimal.parse('0.451234'));
      expect(res.rows[1].cashAmount, Decimal.parse('100.00'));
      expect(res.rows[2].activityType, ActivityType.dividend);
      expect(res.rows[2].cashAmount, Decimal.parse('0.45'));
    });

    test('Kraken Ledgers CSV pairs refid trades, normalizes XXBT/ZUSD, handles staking rewards', () {
      const csv = '''
txid,refid,time,type,subtype,aclass,asset,amount,fee,balance
L1,RDEP1,2025-01-01 10:00:00,deposit,,currency,ZUSD,1000.00,0.00,1000.00
L2,RTRD1,2025-01-02 12:00:00,trade,,currency,ZUSD,-500.00,1.30,498.70
L3,RTRD1,2025-01-02 12:00:00,trade,,currency,XXBT,0.00525000,0.00,0.00525000
L4,RSWP1,2025-01-05 15:00:00,trade,,currency,XXBT,-0.00100000,0.00,0.00425000
L5,RSWP1,2025-01-05 15:00:00,trade,,currency,XETH,0.03200000,0.00,0.03200000
L6,RSTK1,2025-01-10 00:00:00,staking,,currency,ETH.S,0.00012000,0.00,0.03212000
''';

      expect(CsvImporters.detectSource(csv), ImportSource.krakenLedgersCsv);
      final res =
          CsvImporters.parseKrakenLedgersCsv(csvContent: csv, accountId: 'kr1');

      expect(res.rows.length, 4);
      // 1. USD Deposit
      expect(res.rows[0].activityType, ActivityType.deposit);
      expect(res.rows[0].currency, 'USD');
      expect(res.rows[0].cashAmount, Decimal.parse('1000.00'));
      // 2. Paired BTC Buy
      expect(res.rows[1].activityType, ActivityType.buy);
      expect(res.rows[1].symbol, 'BTC');
      expect(res.rows[1].quantity, Decimal.parse('0.00525'));
      expect(res.rows[1].cashAmount, Decimal.parse('500.00'));
      expect(res.rows[1].fee, Decimal.parse('1.30'));
      // 3. Paired BTC -> ETH Fund Conversion
      expect(res.rows[2].activityType, ActivityType.fundConversion);
      expect(res.rows[2].symbol, 'BTC');
      expect(res.rows[2].counterpartySymbol, 'ETH');
      // 4. Staking reward (in-kind ETH interest)
      expect(res.rows[3].activityType, ActivityType.interest);
      expect(res.rows[3].symbol, 'ETH');
      expect(res.rows[3].quantity, Decimal.parse('0.00012'));
    });

    test('Kraken HMAC-SHA512 request signing matches official spec vector', () {
      // Official Kraken REST API documentation test vector
      final sig = KrakenApiService.signRequest(
        path: '/0/private/AddOrder',
        nonce: '1616492376594',
        postData:
            'nonce=1616492376594&ordertype=limit&pair=XBTUSD&price=37500&type=buy&volume=1.25',
        apiSecretBase64:
            'kQH5HW/8p1uGOVjbgWA7FunAmGO8lsSUXNsu3eow76sz84Q18fWxnyRzBHCd3pd5nE9qa99HAZtuZuj6F1huXg==',
      );
      expect(
        sig,
        '4/dpxb3iT4tp/ZCVEwSnEsLxx0bqyhLpdfOpc6fn7OR8+UClSV5n9E6aSS8MPtnRfp32bAb0nmbRn6H8ndwLUQ==',
      );
    });

    test('Schwab CSV deduplicates paired DRIP, uses as-of date, and resolves added-shares split', () {
      const csv = '''
"Date","Action","Symbol","Description","Quantity","Price","Fees & Comm","Amount"
"09/30/2026","Reinvest Shares","VOO","VANGUARD S&P 500 ETF","0.0026","\$706.30","","-\$1.84"
"09/30/2026","Reinvest Dividend","VOO","VANGUARD S&P 500 ETF","","","","\$1.84"
"11/16/2026","Qual Div Reinvest","AAPL","APPLE INC","","","","\$0.01"
"08/15/2025","Stock Split","SWPPX","SCHWAB S&P 500 INDEX","0.76","","",""
"08/14/2025","Buy","SWPPX","SCHWAB S&P 500 INDEX","0.152","\$100.05","","-\$15.17"
"08/15/2025 as of 08/14/2025","MoneyLink Transfer","","Bank Transfer","","","","\$15.17"
''';

      final res = CsvImporters.parseSchwabCsv(csvContent: csv, accountId: 's1');
      // 6 CSV lines -> 5 activities (paired Reinvest Dividend merged into Reinvest Shares!)
      expect(res.rows.length, 5);
      final deposit = res.rows.firstWhere((r) => r.activityType == ActivityType.deposit);
      expect(deposit.timestamp, DateTime(2025, 8, 14)); // "as of" effective date!
      final split = res.rows.firstWhere((r) => r.activityType == ActivityType.split);
      expect(split.quantity, Decimal.fromInt(6)); // (0.152 + 0.76) / 0.152 == 6!
      final aaplDiv = res.rows.firstWhere((r) => r.symbol == 'AAPL');
      expect(aaplDiv.isDrip, isFalse);
      final vooDrip = res.rows.firstWhere((r) => r.symbol == 'VOO');
      expect(vooDrip.isDrip, isTrue);
    });

    test('Wealthfolio ZIP importer pairs cross-account transfers and imports precious metals', () {
      final archive = Archive();
      void addFile(String name, String content) {
        final bytes = utf8.encode(content);
        archive.addFile(ArchiveFile(name, bytes.length, bytes));
      }

      addFile('accounts.csv', '''
"id","name","accountType","group","currency","isArchived","meta"
"acc-k","Kraken","CRYPTOCURRENCY","Brokerage","USD","false","{}"
"acc-t","Trezor","CRYPTOCURRENCY","Cold Storage","USD","false","{}"
''');
      addFile('activities.csv', '''
"id","accountId","accountName","activityType","date","assetSymbol","assetName","instrumentType","quantity","unitPrice","amount","fee","tax","currency","fxRate","sourceGroupId","comment"
"a1","acc-k","Kraken","DEPOSIT","2025-01-01T00:00:00Z","","","","","","100","0","0","USD","1","",""
"a2","acc-k","Kraken","BUY","2025-01-02T00:00:00Z","BTC","Bitcoin","CRYPTO","0.001","100000","100","0","0","USD","1","",""
"a3","acc-k","Kraken","TRANSFER_OUT","2025-01-03T00:00:00Z","BTC","Bitcoin","CRYPTO","0.001","","","0","0","USD","1","wf-grp-1",""
"a4","acc-t","Trezor","TRANSFER_IN","2025-01-03T00:00:00Z","BTC","Bitcoin","CRYPTO","0.001","","","0","0","USD","1","wf-grp-1",""
''');
      addFile('assets-and-liabilities.csv', '''
"id","kind","name","currency","value","valuationDate","purchasePrice","purchaseDate","details"
"m1","PRECIOUS_METAL","Gold Bar","USD","2500","2026-01-01","2400","2025-06-01","{""quantity"":""0.5"",""sub_type"":""gold"",""unit"":""oz""}"
''');

      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive)!);
      final preview = WealthfolioImporter.parseZipBytes(zipBytes);

      expect(preview.accounts.length, 3); // Kraken, Trezor, Physical Gold & Metals
      expect(preview.pairedTransfersCount, 1);
      expect(preview.preciousMetalsCount, 1);
      final internal = preview.activities
          .singleWhere((a) => a.activityType == ActivityType.transferInternal);
      expect(internal.accountExternalId, 'acc-k');
      expect(internal.counterpartyAccountExternalId, 'acc-t');
      expect(internal.symbol, 'BTC');
      expect(internal.quantity, Decimal.parse('0.001'));
    });

    test('Robinhood CSV preserves same-day identical deposits, pairs CDIV+DRIP, and parses options & REC', () {
      const csv = '''
"Activity Date","Process Date","Settle Date","Instrument","Description","Trans Code","Quantity","Price","Amount"
"9/24/2026","9/24/2026","9/25/2026","AVGO","Broadcom
CUSIP: 11135F101
Dividend Reinvestment","Buy","0.000688","\$348.60","(\$0.24)"
"9/23/2026","9/23/2026","9/23/2026","AVGO","Cash Div: R/D 2026-09-21","CDIV","","","\$0.24"
"8/7/2026","8/7/2026","8/10/2026","CCL","Option Expiration for CCL 8/7/2026 Call \$30.00","OEXP","1S","",""
"6/30/2026","6/30/2026","7/1/2026","CCL","CCL 8/7/2026 Call \$30.00","BTO","1","\$1.70","(\$170.04)"
"6/17/2026","6/17/2026","6/18/2026","AVGO","AVGO 6/18/2026 Call \$415.00","STC","1","\$0.71","\$70.94"
"6/17/2026","6/17/2026","6/18/2026","AVGO","AVGO 6/18/2026 Call \$415.00","BTO","1","\$0.59","(\$59.04)"
"6/12/2026","6/12/2026","6/12/2026","","External debit card transfer","DCF","","","\$100.00"
"6/12/2026","6/12/2026","6/12/2026","","Transfer from Brokerage to Brokerage","ITRF","","","\$100.00"
"11/28/2025","11/28/2025","11/28/2025","","External debit card transfer - withdrawal fee","DCF","","","(\$2.52)"
"7/23/2025","7/23/2025","7/23/2025","LLY","Eli Lilly","REC","0.0067","",""
''';

      final res = CsvImporters.parseRobinhoodCsv(csvContent: csv, accountId: 'rh1');
      // 10 CSV rows -> 9 activities (CDIV merged into next-day DRIP Buy)
      expect(res.rows.length, 9);

      // Both same-day $100 deposits MUST have distinct dedupe hashes!
      final sameDayDeposits = res.rows
          .where((r) =>
              r.activityType == ActivityType.deposit &&
              r.cashAmount == Decimal.parse('100.00'))
          .toList();
      expect(sameDayDeposits.length, 2);
      expect(sameDayDeposits[0].dedupeHash, isNot(sameDayDeposits[1].dedupeHash));

      // Options BTO + OEXP share the exact same normalized OCC contract symbol
      final cclRows =
          res.rows.where((r) => r.symbol == 'CCL260807C00030000').toList();
      expect(cclRows.length, 2);
      expect(cclRows[0].symbol, cclRows[1].symbol);
      expect(cclRows.firstWhere((r) => r.activityType == ActivityType.sell).quantity,
          Decimal.one);

      // Withdrawal fee DCF parsed as fee, REC parsed as external transfer in
      expect(res.rows.any((r) => r.activityType == ActivityType.fee), isTrue);
      expect(
        res.rows.any((r) =>
            r.activityType == ActivityType.transferExternalIn &&
            r.symbol == 'LLY'),
        isTrue,
      );
      expect(
        res.rows.any((r) =>
            r.activityType == ActivityType.dividend &&
            r.isDrip &&
            r.symbol == 'AVGO'),
        isTrue,
      );
    });
  });
}
