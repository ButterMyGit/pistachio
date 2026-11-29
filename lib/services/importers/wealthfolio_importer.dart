import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/importers/import_models.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:uuid/uuid.dart';

class WealthfolioAccountCandidate {
  const WealthfolioAccountCandidate({
    required this.externalId,
    required this.name,
    required this.accountType,
    required this.currency,
    required this.iconName,
    required this.colorValue,
    required this.costBasisMethod,
    this.isArchived = false,
  });

  final String externalId;
  final String name;
  final AccountType accountType;
  final String currency;
  final String iconName;
  final int colorValue;
  final CostBasisMethod costBasisMethod;
  final bool isArchived;
}

class WealthfolioActivityCandidate {
  const WealthfolioActivityCandidate({
    required this.accountExternalId,
    required this.activityType,
    required this.timestamp,
    required this.currency,
    required this.dedupeHash,
    this.counterpartyAccountExternalId,
    this.symbol,
    this.assetName,
    this.assetClass = AssetClass.equity,
    this.subType = AssetSubType.stock,
    this.quantity,
    this.unitPrice,
    this.cashAmount,
    this.fxRateToBase,
    this.fee,
    this.tax,
    this.isDrip = false,
    this.metalWeight,
    this.metalWeightUnit,
    this.metalPurity,
    this.externalRef,
    this.notes = '',
  });

  final String accountExternalId;
  final String? counterpartyAccountExternalId;
  final ActivityType activityType;
  final DateTime timestamp;
  final String? symbol;
  final String? assetName;
  final AssetClass assetClass;
  final AssetSubType subType;
  final Decimal? quantity;
  final Decimal? unitPrice;
  final Decimal? cashAmount;
  final String currency;
  final Decimal? fxRateToBase;
  final Decimal? fee;
  final Decimal? tax;
  final bool isDrip;
  final Decimal? metalWeight;
  final MetalWeightUnit? metalWeightUnit;
  final Decimal? metalPurity;
  final String? externalRef;
  final String dedupeHash;
  final String notes;
}

class WealthfolioZipPreview {
  const WealthfolioZipPreview({
    required this.accounts,
    required this.activities,
    required this.pairedTransfersCount,
    required this.preciousMetalsCount,
    required this.duplicateHashes,
    required this.warnings,
  });

  final List<WealthfolioAccountCandidate> accounts;
  final List<WealthfolioActivityCandidate> activities;
  final int pairedTransfersCount;
  final int preciousMetalsCount;
  final Set<String> duplicateHashes;
  final List<String> warnings;

  List<WealthfolioActivityCandidate> get newActivities =>
      activities.where((a) => !duplicateHashes.contains(a.dedupeHash)).toList();

  int get duplicateCount => activities.length - newActivities.length;
}

class WealthfolioCommitSummary {
  const WealthfolioCommitSummary({
    required this.accountsCreated,
    required this.activitiesInserted,
    required this.duplicatesSkipped,
    required this.pairedTransfers,
    required this.preciousMetalsImported,
  });

  final int accountsCreated;
  final int activitiesInserted;
  final int duplicatesSkipped;
  final int pairedTransfers;
  final int preciousMetalsImported;
}

/// Full Wealthfolio Export (.zip) Importer.
/// Reads accounts.csv, activities.csv, and assets-and-liabilities.csv (physical
/// precious metals), pairs cross-account transfers via sourceGroupId into atomic
/// internal transfers (preserving tax lots), and quantizes all cash legs to
/// eliminate Wealthfolio's sub-cent floating-point cash dust!
class WealthfolioImporter {
  static WealthfolioZipPreview parseZipBytes(
    Uint8List zipBytes, {
    Set<String> existingHashes = const {},
  }) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    String? readEntry(String filename) {
      for (final file in archive) {
        if (file.isFile &&
            (file.name == filename || file.name.endsWith('/$filename'))) {
          return utf8.decode(file.content as List<int>, allowMalformed: true);
        }
      }
      return null;
    }

    final accountsCsv = readEntry('accounts.csv');
    final activitiesCsv = readEntry('activities.csv');
    final assetsLiabCsv = readEntry('assets-and-liabilities.csv');

    final warnings = <String>[];
    final accounts = <WealthfolioAccountCandidate>[];
    final accountIds = <String>{};

    // 1. Parse accounts.csv
    if (accountsCsv != null) {
      final rows = _parseCsvDicts(accountsCsv);
      var colorIdx = 0;
      for (final r in rows) {
        final id = (r['id'] ?? '').trim();
        final name = (r['name'] ?? '').trim();
        if (id.isEmpty || name.isEmpty) continue;

        final wfType = (r['accountType'] ?? '').trim().toUpperCase();
        final group = (r['group'] ?? '').trim().toLowerCase();
        final nameLow = name.toLowerCase();
        final cur = (r['currency'] ?? 'USD').trim().toUpperCase();
        final archived = (r['isArchived'] ?? '').toLowerCase() == 'true';

        AccountType mappedType;
        if (nameLow.contains('roth')) {
          mappedType = AccountType.rothIra;
        } else if (group.contains('retire') || nameLow.contains('ira') || nameLow.contains('401')) {
          mappedType = AccountType.traditionalIra;
        } else if (group.contains('cold') ||
            nameLow.contains('trezor') ||
            nameLow.contains('ledger') ||
            nameLow.contains('wallet')) {
          mappedType = AccountType.selfCustodyWallet;
        } else if (wfType.contains('CRYPTO') || nameLow.contains('kraken')) {
          mappedType = AccountType.cryptoExchange;
        } else if (wfType.contains('CASH') || wfType.contains('BANK')) {
          mappedType = AccountType.cashHysa;
        } else {
          mappedType = AccountType.brokerage;
        }

        // Extract cost basis method from meta JSON if present
        var basisMethod = CostBasisMethod.fifo;
        final metaStr = r['meta'] ?? '';
        if (metaStr.toUpperCase().contains('AVERAGE')) {
          basisMethod = CostBasisMethod.averageCost;
        } else if (metaStr.toUpperCase().contains('SPECIFIC')) {
          basisMethod = CostBasisMethod.specificLot;
        }

        final color = PistachioPalettes
            .accentColors[colorIdx % PistachioPalettes.accentColors.length]
            .toARGB32();
        colorIdx++;

        accounts.add(
          WealthfolioAccountCandidate(
            externalId: id,
            name: name,
            accountType: mappedType,
            currency: cur.isEmpty ? 'USD' : cur,
            iconName: mappedType.defaultIcon,
            colorValue: color,
            costBasisMethod: basisMethod,
            isArchived: archived,
          ),
        );
        accountIds.add(id);
      }
    }

    final activities = <WealthfolioActivityCandidate>[];
    var pairedTransfers = 0;

    // 2. Parse activities.csv & pair cross-account transfers via sourceGroupId
    if (activitiesCsv != null) {
      final rows = _parseCsvDicts(activitiesCsv);
      final byGroup = <String, List<Map<String, String>>>{};
      final ungrouped = <Map<String, String>>[];

      for (final r in rows) {
        final t = (r['activityType'] ?? '').trim().toUpperCase();
        final grp = (r['sourceGroupId'] ?? '').trim();
        if ((t == 'TRANSFER_IN' || t == 'TRANSFER_OUT') && grp.isNotEmpty) {
          byGroup.putIfAbsent(grp, () => []).add(r);
        } else {
          ungrouped.add(r);
        }
      }

      // Pair transfer groups sharing sourceGroupId
      for (final entry in byGroup.entries) {
        final legs = entry.value;
        final outLegs = legs
            .where((r) => (r['activityType'] ?? '').toUpperCase() == 'TRANSFER_OUT')
            .toList();
        final inLegs = legs
            .where((r) => (r['activityType'] ?? '').toUpperCase() == 'TRANSFER_IN')
            .toList();

        if (outLegs.length == 1 && inLegs.length == 1) {
          final outR = outLegs.first;
          final inR = inLegs.first;
          final ts = _parseIsoDate(outR['date'] ?? inR['date'] ?? '') ??
              DateTime.now();
          final sym = _cleanSymbol(outR['assetSymbol'] ?? inR['assetSymbol'] ?? '');
          final assetName = (outR['assetName'] ?? inR['assetName'] ?? sym).trim();
          final instType = (outR['instrumentType'] ?? inR['instrumentType'] ?? '')
              .trim()
              .toUpperCase();
          final cur = (outR['currency'] ?? 'USD').trim().toUpperCase();
          final qty = DecimalUtils.parse(outR['quantity'] ?? inR['quantity']).abs();
          final amt = DecimalUtils.quantizeCash(
            DecimalUtils.parse(outR['amount'] ?? inR['amount']).abs(),
            cur,
          );
          final fee = DecimalUtils.quantizeCash(
            DecimalUtils.parse(outR['fee']).abs(),
            cur,
          );
          final fx = DecimalUtils.parse(outR['fxRate'], fallback: Decimal.one);
          final clsInfo = _classifyInstrument(sym, assetName, instType);

          final hash = ImportUtils.computeDedupeHash(
            source: 'wealthfolio_zip',
            accountId: outR['accountId'] ?? '',
            timestamp: ts,
            type: ActivityType.transferInternal,
            symbol: sym.isEmpty ? null : sym,
            quantity: qty,
            cashAmount: amt,
            currency: cur,
            externalRef: 'wf_grp_${entry.key}',
          );

          activities.add(
            WealthfolioActivityCandidate(
              accountExternalId: outR['accountId'] ?? '',
              counterpartyAccountExternalId: inR['accountId'] ?? '',
              activityType: ActivityType.transferInternal,
              timestamp: ts,
              symbol: sym.isEmpty ? null : sym,
              assetName: sym.isEmpty ? null : assetName,
              assetClass: clsInfo.assetClass,
              subType: clsInfo.subType,
              quantity: qty,
              cashAmount: amt,
              currency: cur,
              fxRateToBase: fx > Decimal.zero ? fx : Decimal.one,
              fee: fee,
              externalRef: 'wf_grp_${entry.key}',
              dedupeHash: hash,
              notes:
                  'Transfer ${outR['accountName'] ?? ''} → ${inR['accountName'] ?? ''}',
            ),
          );
          pairedTransfers++;
        } else {
          // Fallback: process individually
          ungrouped.addAll(legs);
        }
      }

      // Process remaining individual rows
      for (final r in ungrouped) {
        final wfId = (r['id'] ?? '').trim();
        final acctId = (r['accountId'] ?? '').trim();
        final wfType = (r['activityType'] ?? '').trim().toUpperCase();
        final ts = _parseIsoDate(r['date'] ?? '');
        if (acctId.isEmpty || ts == null) continue;

        final sym = _cleanSymbol(r['assetSymbol'] ?? '');
        final assetName = (r['assetName'] ?? sym).trim();
        final instType = (r['instrumentType'] ?? '').trim().toUpperCase();
        final cur = (r['currency'] ?? 'USD').trim().toUpperCase();
        final qty = DecimalUtils.parse(r['quantity']).abs();
        final unitPrice = DecimalUtils.parse(r['unitPrice']).abs();
        final rawAmtStr = (r['amount'] ?? '').trim();
        final rawAmt = DecimalUtils.parse(rawAmtStr).abs();
        final fee = DecimalUtils.quantizeCash(DecimalUtils.parse(r['fee']).abs(), cur);
        final tax = DecimalUtils.quantizeCash(DecimalUtils.parse(r['tax']).abs(), cur);
        final fx = DecimalUtils.parse(r['fxRate'], fallback: Decimal.one);
        final comment = (r['comment'] ?? '').trim();
        final clsInfo = _classifyInstrument(sym, assetName, instType);

        // Skip zero-effect manual balance adjustment dust rows if < $0.01
        if (comment.toLowerCase().contains('balance updated manually') &&
            rawAmt < Decimal.parse('0.01')) {
          continue;
        }

        ActivityType? mapped;
        var isDrip = false;
        var effectiveQty = qty;
        var cashAmount = DecimalUtils.quantizeCash(rawAmt, cur);

        switch (wfType) {
          case 'BUY':
            mapped = ActivityType.buy;
            // In Wealthfolio, BUY amount already includes fee + tax.
            if (rawAmtStr.isEmpty && qty > Decimal.zero && unitPrice > Decimal.zero) {
              cashAmount = DecimalUtils.quantizeCash(qty * unitPrice, cur);
            } else if ((fee + tax) > Decimal.zero && cashAmount >= (fee + tax)) {
              cashAmount = DecimalUtils.quantizeCash(cashAmount - fee - tax, cur);
            }
          case 'SELL':
            mapped = ActivityType.sell;
            // In Wealthfolio, SELL amount is already net of fee + tax.
            if (rawAmtStr.isEmpty && qty > Decimal.zero && unitPrice > Decimal.zero) {
              cashAmount = DecimalUtils.quantizeCash(qty * unitPrice, cur);
            } else if ((fee + tax) > Decimal.zero) {
              cashAmount = DecimalUtils.quantizeCash(cashAmount + fee + tax, cur);
            }
          case 'DEPOSIT':
            mapped = ActivityType.deposit;
          case 'WITHDRAWAL':
            mapped = ActivityType.withdrawal;
          case 'DIVIDEND':
            mapped = ActivityType.dividend;
            if (qty > Decimal.zero) {
              isDrip = true;
            }
          case 'INTEREST':
            mapped = ActivityType.interest;
          case 'FEE':
            mapped = ActivityType.fee;
          case 'TAX':
            mapped = ActivityType.tax;
          case 'SPLIT':
            mapped = ActivityType.split;
            // Wealthfolio puts the split ratio (e.g. "6") in amount when quantity is empty
            effectiveQty = qty > Decimal.zero ? qty : rawAmt;
            cashAmount = Decimal.zero;
          case 'TRANSFER_IN':
            mapped = ActivityType.transferExternalIn;
          case 'TRANSFER_OUT':
            // Tiny unpaired crypto withdrawal fees (e.g. 0.000015 BTC or 0.002 LTC) -> Fee
            if (clsInfo.assetClass == AssetClass.digitalAsset &&
                cashAmount == Decimal.zero &&
                qty > Decimal.zero &&
                ((sym == 'BTC' && qty <= Decimal.parse('0.0001')) ||
                    (sym == 'LTC' && qty <= Decimal.parse('0.005')))) {
              mapped = ActivityType.fee;
            } else {
              mapped = ActivityType.transferExternalOut;
            }
          default:
            warnings.add('Skipped Wealthfolio activity type "$wfType"');
            continue;
        }

        final hash = ImportUtils.computeDedupeHash(
          source: 'wealthfolio_zip',
          accountId: acctId,
          timestamp: ts,
          type: mapped,
          symbol: sym.isEmpty ? null : sym,
          quantity: effectiveQty,
          cashAmount: cashAmount,
          currency: cur,
          externalRef: wfId.isNotEmpty ? 'wf_$wfId' : null,
        );

        activities.add(
          WealthfolioActivityCandidate(
            accountExternalId: acctId,
            activityType: mapped,
            timestamp: ts,
            symbol: sym.isEmpty ? null : sym,
            assetName: sym.isEmpty ? null : assetName,
            assetClass: clsInfo.assetClass,
            subType: clsInfo.subType,
            quantity: effectiveQty,
            unitPrice: unitPrice,
            cashAmount: cashAmount,
            currency: cur,
            fxRateToBase: fx > Decimal.zero ? fx : Decimal.one,
            fee: fee,
            tax: tax,
            isDrip: isDrip,
            externalRef: wfId.isNotEmpty ? 'wf_$wfId' : null,
            dedupeHash: hash,
            notes: comment,
          ),
        );
      }
    }

    // 3. Parse assets-and-liabilities.csv (Precious Metals -> Physical Vault account!)
    var metalsCount = 0;
    if (assetsLiabCsv != null) {
      final rows = _parseCsvDicts(assetsLiabCsv);
      final metalRows = rows
          .where((r) => (r['kind'] ?? '').trim().toUpperCase() == 'PRECIOUS_METAL')
          .toList();

      if (metalRows.isNotEmpty) {
        const vaultExtId = 'wf-physical-metals-vault';
        if (!accountIds.contains(vaultExtId)) {
          accounts.add(
            WealthfolioAccountCandidate(
              externalId: vaultExtId,
              name: 'Physical Gold & Metals',
              accountType: AccountType.physicalVault,
              currency: 'USD',
              iconName: 'safe-box.png',
              colorValue: 0xFFD4AF37,
              costBasisMethod: CostBasisMethod.fifo,
            ),
          );
          accountIds.add(vaultExtId);
        }

        for (final m in metalRows) {
          final id = (m['id'] ?? '').trim();
          final name = (m['name'] ?? 'Physical Metal').trim();
          final cur = (m['currency'] ?? 'USD').trim().toUpperCase();
          final purchasePrice = DecimalUtils.quantizeCash(
            DecimalUtils.parse(m['purchasePrice']).abs(),
            cur,
          );
          final purchaseDate =
              _parseIsoDate(m['purchaseDate'] ?? m['valuationDate'] ?? '') ??
                  DateTime.now();

          Map<String, dynamic> details = {};
          try {
            if ((m['details'] ?? '').isNotEmpty) {
              details = jsonDecode(m['details']!) as Map<String, dynamic>;
            }
          } catch (_) {}

          final subType = (details['sub_type'] ?? 'gold').toString().toLowerCase();
          final metalCode = switch (subType) {
            'silver' => 'XAG',
            'platinum' => 'XPT',
            'palladium' => 'XPD',
            _ => 'XAU',
          };
          final rawQty = DecimalUtils.parse(details['quantity']?.toString());
          final unitStr = (details['unit'] ?? 'oz').toString().toLowerCase();
          final weightUnit = unitStr.contains('kg')
              ? MetalWeightUnit.kilogram
              : (unitStr == 'g' || unitStr.contains('gram'))
                  ? MetalWeightUnit.gram
                  : MetalWeightUnit.troyOz;

          // Wealthfolio stores fine metal oz directly in quantity; preserve exact oz!
          final purity = Decimal.one;
          final fineOz = PreciousMetals.toFineTroyOunces(
            weight: rawQty,
            unit: weightUnit,
            purity: purity,
          );
          final unitPrice = fineOz > Decimal.zero
              ? DecimalUtils.div(purchasePrice, fineOz, scale: 4)
              : Decimal.zero;

          // Pair with matching deposit 1s earlier so double-entry vault cash = $0.00
          final depHash = ImportUtils.computeDedupeHash(
            source: 'wealthfolio_metal',
            accountId: vaultExtId,
            timestamp: purchaseDate.subtract(const Duration(seconds: 1)),
            type: ActivityType.deposit,
            cashAmount: purchasePrice,
            currency: cur,
            externalRef: 'wf_metal_dep_$id',
          );
          activities.add(
            WealthfolioActivityCandidate(
              accountExternalId: vaultExtId,
              activityType: ActivityType.deposit,
              timestamp: purchaseDate.subtract(const Duration(seconds: 1)),
              cashAmount: purchasePrice,
              currency: cur,
              externalRef: 'wf_metal_dep_$id',
              dedupeHash: depHash,
              notes: 'Funding for $name',
            ),
          );

          final buyHash = ImportUtils.computeDedupeHash(
            source: 'wealthfolio_metal',
            accountId: vaultExtId,
            timestamp: purchaseDate,
            type: ActivityType.buy,
            symbol: metalCode,
            quantity: fineOz,
            cashAmount: purchasePrice,
            currency: cur,
            externalRef: 'wf_metal_buy_$id',
          );
          activities.add(
            WealthfolioActivityCandidate(
              accountExternalId: vaultExtId,
              activityType: ActivityType.buy,
              timestamp: purchaseDate,
              symbol: metalCode,
              assetName: PreciousMetals.names[metalCode] ?? 'Physical Gold',
              assetClass: AssetClass.preciousMetal,
              subType: AssetSubType.metal,
              quantity: fineOz,
              unitPrice: unitPrice,
              cashAmount: purchasePrice,
              currency: cur,
              metalWeight: rawQty,
              metalWeightUnit: weightUnit,
              metalPurity: purity,
              externalRef: 'wf_metal_buy_$id',
              dedupeHash: buyHash,
              notes: name,
            ),
          );
          metalsCount++;
        }
      }
    }

    activities.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return WealthfolioZipPreview(
      accounts: accounts,
      activities: activities,
      pairedTransfersCount: pairedTransfers,
      preciousMetalsCount: metalsCount,
      duplicateHashes: existingHashes,
      warnings: warnings,
    );
  }

  /// Commit parsed Wealthfolio accounts, assets, transfers, and metals cleanly
  /// into Drift in one atomic transaction!
  static Future<WealthfolioCommitSummary> commitPreview({
    required AppDatabase db,
    required WealthfolioZipPreview preview,
  }) async {
    const uuid = Uuid();
    final existingHashes = await db.getAllDedupeHashes();
    final existingAccounts = await db.getAllAccounts(includeArchived: true);
    final existingAssets = await db.select(db.assets).get();

    final acctIdByName = <String, String>{
      for (final a in existingAccounts) a.name.trim().toLowerCase(): a.id,
    };
    final extToPistachioAcctId = <String, String>{};
    var accountsCreated = 0;

    final assetIdBySym = <String, String>{
      for (final a in existingAssets) a.symbol.trim().toUpperCase(): a.id,
    };

    var inserted = 0;
    var skipped = 0;
    final runningCashByAcct = <String, Decimal>{};

    await db.transaction(() async {
      // 1. Upsert accounts
      for (var i = 0; i < preview.accounts.length; i++) {
        final a = preview.accounts[i];
        final key = a.name.trim().toLowerCase();
        if (acctIdByName.containsKey(key)) {
          extToPistachioAcctId[a.externalId] = acctIdByName[key]!;
        } else {
          final id = uuid.v4();
          await db.into(db.accounts).insert(
                AccountsCompanion.insert(
                  id: id,
                  name: a.name,
                  accountType: Value(a.accountType.dbValue),
                  defaultCurrency: Value(a.currency),
                  iconName: Value(a.iconName),
                  colorValue: Value(a.colorValue),
                  costBasisMethod: Value(a.costBasisMethod.dbValue),
                  isArchived: Value(a.isArchived),
                  sortOrder: Value(existingAccounts.length + i),
                ),
              );
          acctIdByName[key] = id;
          extToPistachioAcctId[a.externalId] = id;
          accountsCreated++;
        }
      }

      // 2. Insert activities & auto-create missing assets
      for (final act in preview.activities) {
        if (existingHashes.contains(act.dedupeHash)) {
          skipped++;
          continue;
        }
        final acctId = extToPistachioAcctId[act.accountExternalId];
        if (acctId == null) continue;
        final counterAcctId = act.counterpartyAccountExternalId != null
            ? extToPistachioAcctId[act.counterpartyAccountExternalId!]
            : null;

        String? assetId;
        if (act.symbol != null && act.symbol!.isNotEmpty) {
          final sym = act.symbol!.toUpperCase();
          if (assetIdBySym.containsKey(sym)) {
            assetId = assetIdBySym[sym];
          } else {
            final newAssetId = uuid.v4();
            await db.into(db.assets).insert(
                  AssetsCompanion.insert(
                    id: newAssetId,
                    symbol: sym,
                    name: act.assetName ?? sym,
                    assetClass: act.assetClass.dbValue,
                    subType: Value(act.subType.dbValue),
                    currency: Value(act.currency),
                    metalCode: Value(
                      act.assetClass == AssetClass.preciousMetal ? sym : null,
                    ),
                  ),
                );
            assetIdBySym[sym] = newAssetId;
            assetId = newAssetId;
          }
        }

        // Clamp manual balance-zeroing withdrawals to avoid -$0.01 rounding dust from Wealthfolio's unrounded cash ledger
        var finalCash = act.cashAmount ?? Decimal.zero;
        if (act.activityType == ActivityType.withdrawal &&
            act.notes.toLowerCase().contains('balance updated manually') &&
            finalCash > Decimal.zero) {
          final running = runningCashByAcct['$acctId|${act.currency}'] ?? Decimal.zero;
          if (running > Decimal.zero && (finalCash - running).abs() <= Decimal.parse('0.05')) {
            finalCash = running;
          }
        }
        // Track running quantized cash per account+currency for dust clamping
        final cashKey = '$acctId|${act.currency}';
        final curBal = runningCashByAcct[cashKey] ?? Decimal.zero;
        final actFee = act.fee ?? Decimal.zero;
        final actTax = act.tax ?? Decimal.zero;
        switch (act.activityType) {
          case ActivityType.deposit:
            runningCashByAcct[cashKey] = curBal + finalCash - actFee - actTax;
          case ActivityType.withdrawal:
          case ActivityType.buy:
            runningCashByAcct[cashKey] = curBal - finalCash - actFee - actTax;
          case ActivityType.sell:
            runningCashByAcct[cashKey] = curBal + finalCash - actFee - actTax;
          case ActivityType.dividend:
            if (!act.isDrip) {
              runningCashByAcct[cashKey] = curBal + finalCash - actFee - actTax;
            }
          case ActivityType.interest:
          case ActivityType.credit:
            if (assetId == null) {
              runningCashByAcct[cashKey] = curBal + finalCash - actFee - actTax;
            }
          case ActivityType.transferInternal:
            if (assetId == null) {
              runningCashByAcct[cashKey] = curBal - finalCash - actFee;
              if (counterAcctId != null) {
                final dstKey = '$counterAcctId|${act.currency}';
                runningCashByAcct[dstKey] =
                    (runningCashByAcct[dstKey] ?? Decimal.zero) + finalCash;
              }
            }
          default:
            break;
        }

        await db.into(db.activities).insert(
              ActivitiesCompanion.insert(
                id: uuid.v4(),
                accountId: acctId,
                counterpartyAccountId: Value(counterAcctId),
                assetId: Value(assetId),
                activityType: act.activityType.dbValue,
                timestamp: act.timestamp,
                quantity: Value(DecimalUtils.toDbString(act.quantity ?? Decimal.zero)),
                unitPrice:
                    Value(DecimalUtils.toDbString(act.unitPrice ?? Decimal.zero)),
                cashAmount: Value(
                  DecimalUtils.toDbString(finalCash),
                ),
                currency: Value(act.currency),
                counterpartyCurrency: Value(act.currency),
                fxRateToBase: Value(
                  DecimalUtils.toDbString(act.fxRateToBase ?? Decimal.one),
                ),
                fee: Value(DecimalUtils.toDbString(act.fee ?? Decimal.zero)),
                tax: Value(DecimalUtils.toDbString(act.tax ?? Decimal.zero)),
                isDrip: Value(act.isDrip),
                metalWeight: Value(
                  act.metalWeight != null
                      ? DecimalUtils.toDbString(act.metalWeight!)
                      : null,
                ),
                metalWeightUnit: Value(act.metalWeightUnit?.dbValue),
                metalPurity: Value(
                  act.metalPurity != null
                      ? DecimalUtils.toDbString(act.metalPurity!)
                      : null,
                ),
                externalRef: Value(act.externalRef),
                dedupeHash: Value(act.dedupeHash),
                source: const Value('wealthfolio_zip'),
                notes: Value(act.notes),
              ),
            );
        existingHashes.add(act.dedupeHash);
        inserted++;
      }
    });

    return WealthfolioCommitSummary(
      accountsCreated: accountsCreated,
      activitiesInserted: inserted,
      duplicatesSkipped: skipped,
      pairedTransfers: preview.pairedTransfersCount,
      preciousMetalsImported: preview.preciousMetalsCount,
    );
  }

  static String _cleanSymbol(String raw) {
    var s = raw.trim().toUpperCase();
    if (s.startsWith(r'$CASH')) return '';
    if (s.endsWith('-USD') && s.length > 4) {
      s = s.substring(0, s.length - 4);
    }
    return s;
  }

  static ({AssetClass assetClass, AssetSubType subType}) _classifyInstrument(
    String sym,
    String name,
    String instType,
  ) {
    if (instType.contains('CRYPTO') ||
        {'BTC', 'ETH', 'LTC', 'SOL', 'XRP', 'ADA', 'DOGE', 'USDC', 'USDT'}
            .contains(sym)) {
      return (assetClass: AssetClass.digitalAsset, subType: AssetSubType.crypto);
    }
    if ({'XAU', 'XAG', 'XPT', 'XPD'}.contains(sym)) {
      return (assetClass: AssetClass.preciousMetal, subType: AssetSubType.metal);
    }
    if (name.toLowerCase().contains('etf') ||
        {'VOO', 'SPY', 'VTI', 'QQQ', 'SPMO', 'SCHD', 'VXUS'}.contains(sym)) {
      return (assetClass: AssetClass.equity, subType: AssetSubType.etf);
    }
    if (name.toLowerCase().contains('index') || sym.endsWith('X') && sym.length == 5) {
      return (assetClass: AssetClass.equity, subType: AssetSubType.mutualFund);
    }
    return (assetClass: AssetClass.equity, subType: AssetSubType.stock);
  }

  static List<Map<String, String>> _parseCsvDicts(String csvText) {
    final normalized = csvText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final table = const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
        .convert(normalized);
    if (table.length < 2) return const [];
    final headers = table.first.map((e) => e.toString().trim()).toList();
    final out = <Map<String, String>>[];
    for (var i = 1; i < table.length; i++) {
      final row = table[i];
      if (row.isEmpty) continue;
      final map = <String, String>{};
      for (var c = 0; c < headers.length && c < row.length; c++) {
        map[headers[c]] = row[c].toString();
      }
      out.add(map);
    }
    return out;
  }

  static DateTime? _parseIsoDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final parsed = DateTime.tryParse(s);
    if (parsed != null) return parsed.toLocal();
    return null;
  }
}
