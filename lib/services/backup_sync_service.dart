import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pistachio/data/db/app_database.dart';

/// Pure local-first SQLite & JSON backup/restore service (zero proprietary SDKs).
/// Users can save exported `.sqlite` files anywhere via Android's native Share /
/// Storage Access Framework picker (local folder, Syncthing, Nextcloud, Drive, etc.).
class BackupSyncService {
  /// Create a consistent local SQLite snapshot file ready for sharing/saving.
  static Future<File> exportLocalSqliteBackup(AppDatabase db) async {
    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final outPath = p.join(tempDir.path, 'pistachio_backup_$ts.sqlite');
    final outFile = File(outPath);
    if (await outFile.exists()) await outFile.delete();

    await db.customStatement("VACUUM INTO '${outPath.replaceAll("'", "''")}'");
    return outFile;
  }

  /// Export human-readable JSON snapshot of all accounts, assets, categories & activities.
  static Future<File> exportJsonSnapshot(AppDatabase db) async {
    final accounts = await db.getAllAccounts(includeArchived: true);
    final assets = await db.select(db.assets).get();
    final categories = await db.select(db.categories).get();
    final activities = await db.getAllActivitiesChronological();

    final payload = {
      'app': 'Pistachio',
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'accounts': accounts.map((a) => a.toJson()).toList(),
      'assets': assets.map((a) => a.toJson()).toList(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'activities': activities.map((a) => a.toJson()).toList(),
    };

    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final outFile = File(p.join(tempDir.path, 'pistachio_export_$ts.json'));
    await outFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    return outFile;
  }

  /// Restore SQLite backup over the active database file (caller should reopen DB).
  static Future<void> restoreSqliteFromFile({
    required AppDatabase db,
    required File backupFile,
  }) async {
    final bytes = await backupFile.readAsBytes();
    if (bytes.length < 16 ||
        utf8.decode(bytes.sublist(0, 15), allowMalformed: true) !=
            'SQLite format 3') {
      throw Exception('Selected file is not a valid Pistachio SQLite backup.');
    }
    await db.close();
    final dbFile = await AppDatabase.getDatabaseFile();
    await dbFile.writeAsBytes(bytes, flush: true);
  }
}
