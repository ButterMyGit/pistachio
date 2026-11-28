import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:pistachio/core/accounting_engine.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/data/models/enums.dart';
import 'package:pistachio/services/market_data_service.dart';
import 'package:uuid/uuid.dart';

class CorporateActionsSyncResult {
  const CorporateActionsSyncResult({
    required this.autoPostedCount,
    required this.queuedPendingCount,
  });

  final int autoPostedCount;
  final int queuedPendingCount;
}

/// Scans fetched dividend and split events against the user's historical holdings
/// on each ex-date, deduplicates against existing ledger entries, and either
/// auto-posts or queues them in the Cashew-style Pending Inbox per account config.
class CorporateActionsService {
  static const _uuid = Uuid();

  static Future<CorporateActionsSyncResult> syncEvents({
    required AppDatabase db,
    required List<DividendEvent> dividends,
    required List<SplitEvent> splits,
    required Map<String, Decimal> liveFxRates,
    required String baseCurrency,
  }) async {
    final accounts = await db.getAllAccounts();
    final assets = await db.select(db.assets).get();
    final activities = await db.getAllActivitiesChronological();
    final existingPending = await db.select(db.pendingCorporateActions).get();
    final existingKeys = existingPending.map((e) => e.externalKey).toSet();

    final assetBySymbol = {
      for (final a in assets) a.symbol.trim().toUpperCase(): a,
    };

    var autoPosted = 0;
    var queued = 0;

    // 1. Process Dividends
    for (final div in dividends) {
      final asset = assetBySymbol[div.symbol.trim().toUpperCase()];
      if (asset == null) continue;

      for (final account in accounts) {
        final heldQty = AccountingEngine.heldQuantityAsOf(
          activities: activities,
          accountId: account.id,
          assetId: asset.id,
          asOf: div.exDate,
        );
        if (heldQty <= Decimal.zero) continue;

        final dateKey = MarketDataService.dateKeyOf(div.exDate);
        final extKey = 'DIV::${account.id}::${asset.id}::$dateKey';
        if (existingKeys.contains(extKey)) continue;

        // Deduplicate against already imported/manual dividends within ±14 days
        final alreadyRecorded = activities.any((a) =>
            a.accountId == account.id &&
            a.assetId == asset.id &&
            a.activityType == ActivityType.dividend.dbValue &&
            a.timestamp.difference(div.exDate).inDays.abs() <= 14);
        if (alreadyRecorded) continue;

        final gross = DecimalUtils.quantizeCash(
          heldQty * div.amountPerShare,
          div.currency,
        );
        if (gross <= Decimal.zero) continue;

        final taxRatePct = DecimalUtils.parse(
          asset.defaultTaxRate ?? account.defaultTaxRate,
        );
        final tax = DecimalUtils.quantizeCash(
          DecimalUtils.div(gross * taxRatePct, DecimalUtils.hundred, scale: 6),
          div.currency,
        );
        final behavior = DividendBehavior.fromDb(account.dividendBehavior);
        final payDate = div.exDate.add(const Duration(days: 14));
        final effectiveDate =
            payDate.isAfter(DateTime.now()) ? div.exDate : payDate;

        if (behavior == DividendBehavior.autoPost &&
            !effectiveDate.isAfter(DateTime.now())) {
          await _postDividendActivity(
            db: db,
            account: account,
            asset: asset,
            date: effectiveDate,
            gross: gross,
            tax: tax,
            currency: div.currency,
            isDrip: account.defaultDrip,
            liveFxRates: liveFxRates,
            baseCurrency: baseCurrency,
            externalRef: extKey,
          );
          await db.into(db.pendingCorporateActions).insertOnConflictUpdate(
                PendingCorporateActionsCompanion.insert(
                  id: _uuid.v4(),
                  accountId: account.id,
                  assetId: asset.id,
                  actionType: PendingActionType.dividend.dbValue,
                  exDate: div.exDate,
                  payDate: effectiveDate,
                  amountPerShare: Value(DecimalUtils.toDbString(div.amountPerShare)),
                  heldQuantityOnExDate: Value(DecimalUtils.toDbString(heldQty)),
                  estimatedGross: Value(DecimalUtils.toDbString(gross)),
                  estimatedTax: Value(DecimalUtils.toDbString(tax)),
                  currency: Value(div.currency),
                  status: const Value('approved'),
                  externalKey: extKey,
                ),
              );
          existingKeys.add(extKey);
          autoPosted++;
        } else {
          await db.into(db.pendingCorporateActions).insertOnConflictUpdate(
                PendingCorporateActionsCompanion.insert(
                  id: _uuid.v4(),
                  accountId: account.id,
                  assetId: asset.id,
                  actionType: PendingActionType.dividend.dbValue,
                  exDate: div.exDate,
                  payDate: effectiveDate,
                  amountPerShare: Value(DecimalUtils.toDbString(div.amountPerShare)),
                  heldQuantityOnExDate: Value(DecimalUtils.toDbString(heldQty)),
                  estimatedGross: Value(DecimalUtils.toDbString(gross)),
                  estimatedTax: Value(DecimalUtils.toDbString(tax)),
                  currency: Value(div.currency),
                  status: const Value('pending'),
                  externalKey: extKey,
                ),
              );
          existingKeys.add(extKey);
          queued++;
        }
      }
    }

    // 2. Process Stock Splits
    for (final split in splits) {
      final asset = assetBySymbol[split.symbol.trim().toUpperCase()];
      if (asset == null || split.ratio == Decimal.one) continue;

      for (final account in accounts) {
        final heldBefore = AccountingEngine.heldQuantityAsOf(
          activities: activities,
          accountId: account.id,
          assetId: asset.id,
          asOf: split.date.subtract(const Duration(hours: 1)),
        );
        if (heldBefore <= Decimal.zero) continue;

        final dateKey = MarketDataService.dateKeyOf(split.date);
        final extKey = 'SPLIT::${account.id}::${asset.id}::$dateKey';
        if (existingKeys.contains(extKey)) continue;

        final alreadyRecorded = activities.any((a) =>
            a.accountId == account.id &&
            a.assetId == asset.id &&
            a.activityType == ActivityType.split.dbValue &&
            a.timestamp.difference(split.date).inDays.abs() <= 5);
        if (alreadyRecorded) continue;

        await db.into(db.pendingCorporateActions).insertOnConflictUpdate(
              PendingCorporateActionsCompanion.insert(
                id: _uuid.v4(),
                accountId: account.id,
                assetId: asset.id,
                actionType: PendingActionType.split.dbValue,
                exDate: split.date,
                payDate: split.date,
                splitRatio: Value(DecimalUtils.toDbString(split.ratio)),
                heldQuantityOnExDate: Value(DecimalUtils.toDbString(heldBefore)),
                currency: Value(asset.currency),
                status: const Value('pending'),
                externalKey: extKey,
              ),
            );
        existingKeys.add(extKey);
        queued++;
      }
    }

    return CorporateActionsSyncResult(
      autoPostedCount: autoPosted,
      queuedPendingCount: queued,
    );
  }

  /// Approve a pending dividend or split from the Pending Inbox (with optional
  /// user tweaks to gross amount, tax withheld, DRIP toggle, or fill price).
  static Future<void> approvePendingAction({
    required AppDatabase db,
    required PendingCorporateAction action,
    required Map<String, Decimal> liveFxRates,
    required String baseCurrency,
    Decimal? overrideGross,
    Decimal? overrideTax,
    bool? overrideDrip,
    Decimal? dripSharePrice,
  }) async {
    final account = await (db.select(db.accounts)
          ..where((a) => a.id.equals(action.accountId)))
        .getSingle();
    final asset = await (db.select(db.assets)
          ..where((a) => a.id.equals(action.assetId)))
        .getSingle();

    final type = PendingActionType.fromDb(action.actionType);
    if (type == PendingActionType.dividend) {
      final gross = overrideGross ?? DecimalUtils.parse(action.estimatedGross);
      final tax = overrideTax ?? DecimalUtils.parse(action.estimatedTax);
      final isDrip = overrideDrip ?? account.defaultDrip;
      await _postDividendActivity(
        db: db,
        account: account,
        asset: asset,
        date: action.payDate,
        gross: gross,
        tax: tax,
        currency: action.currency,
        isDrip: isDrip,
        dripSharePrice: dripSharePrice,
        liveFxRates: liveFxRates,
        baseCurrency: baseCurrency,
        externalRef: action.externalKey,
      );
    } else {
      await db.into(db.activities).insert(
            ActivitiesCompanion.insert(
              id: _uuid.v4(),
              accountId: account.id,
              assetId: Value(asset.id),
              activityType: ActivityType.split.dbValue,
              timestamp: action.payDate,
              quantity: Value(action.splitRatio),
              currency: Value(asset.currency),
              source: const Value('auto_split'),
              externalRef: Value(action.externalKey),
              notes: Value('Auto-detected ${action.splitRatio}:1 split'),
            ),
          );
    }

    await (db.update(db.pendingCorporateActions)
          ..where((p) => p.id.equals(action.id)))
        .write(const PendingCorporateActionsCompanion(status: Value('approved')));
  }

  static Future<void> dismissPendingAction(AppDatabase db, String id) async {
    await (db.update(db.pendingCorporateActions)..where((p) => p.id.equals(id)))
        .write(const PendingCorporateActionsCompanion(status: Value('dismissed')));
  }

  static Future<void> _postDividendActivity({
    required AppDatabase db,
    required Account account,
    required Asset asset,
    required DateTime date,
    required Decimal gross,
    required Decimal tax,
    required String currency,
    required bool isDrip,
    Decimal? dripSharePrice,
    required Map<String, Decimal> liveFxRates,
    required String baseCurrency,
    required String externalRef,
  }) async {
    final net = DecimalUtils.quantizeCash(gross - tax, currency);
    final fx = AccountingEngine.resolveFxRate(currency, baseCurrency, liveFxRates);

    var dripQty = Decimal.zero;
    var effectivePrice = dripSharePrice ?? Decimal.zero;
    if (isDrip) {
      if (effectivePrice <= Decimal.zero) {
        final quote = await (db.select(db.priceQuotes)
              ..where((q) => q.symbol.equals(asset.symbol.toUpperCase())))
            .getSingleOrNull();
        effectivePrice = quote != null ? DecimalUtils.parse(quote.price) : Decimal.zero;
      }
      if (effectivePrice > Decimal.zero && net > Decimal.zero) {
        dripQty = DecimalUtils.div(net, effectivePrice, scale: 8);
      }
    }

    await db.into(db.activities).insert(
          ActivitiesCompanion.insert(
            id: _uuid.v4(),
            accountId: account.id,
            assetId: Value(asset.id),
            activityType: ActivityType.dividend.dbValue,
            timestamp: date,
            quantity: Value(DecimalUtils.toDbString(dripQty)),
            unitPrice: Value(DecimalUtils.toDbString(effectivePrice)),
            cashAmount: Value(DecimalUtils.toDbString(gross)),
            currency: Value(currency),
            fxRateToBase: Value(DecimalUtils.toDbString(fx)),
            tax: Value(DecimalUtils.toDbString(tax)),
            isDrip: Value(isDrip && dripQty > Decimal.zero),
            source: const Value('auto_dividend'),
            externalRef: Value(externalRef),
            notes: Value(
              isDrip ? 'Auto-dividend (DRIP)' : 'Auto-dividend payout',
            ),
          ),
        );
  }
}
