import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/data/db/app_database.dart';
import 'package:pistachio/state/app_providers.dart';

/// Deletes a single [Activity] and displays a floating 3-second Undo SnackBar
/// that restores the exact activity + its category tags if tapped.
Future<void> deleteActivityWithUndo({
  required BuildContext context,
  required WidgetRef ref,
  required Activity activity,
  String? label,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final db = ref.read(databaseProvider);

  // Snapshot category links before cascade delete
  final links = await (db.select(db.activityCategories)
        ..where((t) => t.activityId.equals(activity.id)))
      .get();

  await (db.delete(db.activities)..where((t) => t.id.equals(activity.id))).go();
  ref.invalidate(netWorthSeriesProvider);
  ref.invalidate(accountNetWorthSeriesProvider);
  ref.invalidate(assetComparisonProvider);

  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      content: Text(
        label != null && label.isNotEmpty
            ? 'Deleted $label'
            : 'Transaction deleted',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          await db.transaction(() async {
            await db.into(db.activities).insertOnConflictUpdate(activity);
            for (final link in links) {
              await db.into(db.activityCategories).insertOnConflictUpdate(link);
            }
          });
          ref.invalidate(netWorthSeriesProvider);
          ref.invalidate(accountNetWorthSeriesProvider);
          ref.invalidate(assetComparisonProvider);
        },
      ),
    ),
  );
}

/// Deletes all activities for a holding inside an account and displays a
/// 3-second Undo SnackBar that restores every deleted transaction + tag link.
Future<void> deleteHoldingActivitiesWithUndo({
  required BuildContext context,
  required WidgetRef ref,
  required String accountId,
  required String assetId,
  required String label,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final db = ref.read(databaseProvider);

  final doomed = await (db.select(db.activities)
        ..where(
            (t) => t.accountId.equals(accountId) & t.assetId.equals(assetId)))
      .get();
  if (doomed.isEmpty) return;

  final doomedIds = doomed.map((a) => a.id).toList();
  final links = await (db.select(db.activityCategories)
        ..where((t) => t.activityId.isIn(doomedIds)))
      .get();

  await (db.delete(db.activities)
        ..where(
            (t) => t.accountId.equals(accountId) & t.assetId.equals(assetId)))
      .go();
  ref.invalidate(netWorthSeriesProvider);
  ref.invalidate(accountNetWorthSeriesProvider);
  ref.invalidate(assetComparisonProvider);

  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      content: Text(
        'Deleted $label',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          await db.transaction(() async {
            for (final act in doomed) {
              await db.into(db.activities).insertOnConflictUpdate(act);
            }
            for (final link in links) {
              await db.into(db.activityCategories).insertOnConflictUpdate(link);
            }
          });
          ref.invalidate(netWorthSeriesProvider);
          ref.invalidate(accountNetWorthSeriesProvider);
          ref.invalidate(assetComparisonProvider);
        },
      ),
    ),
  );
}
