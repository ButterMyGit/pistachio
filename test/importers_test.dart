import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/csv_importers.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/services/importers/kraken_api_service.dart';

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
  });
}
