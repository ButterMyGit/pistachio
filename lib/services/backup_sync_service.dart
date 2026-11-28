import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pistachio/data/db/app_database.dart';

class DriveBackupInfo {
  const DriveBackupInfo({
    required this.fileId,
    required this.name,
    required this.modifiedTime,
    required this.sizeBytes,
  });

  final String fileId;
  final String name;
  final DateTime? modifiedTime;
  final int sizeBytes;
}

class _GoogleAuthClient extends http.BaseClient {
  _GoogleAuthClient(this._headers);
  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }
}

/// Local SQLite/JSON Backup + Google Drive AppData Backup Sync (like Cashew).
class BackupSyncService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [drive.DriveApi.driveAppdataScope],
  );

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

  // --- Google Drive AppData Sync ---

  static Future<GoogleSignInAccount?> signInGoogle() async {
    return _googleSignIn.signIn();
  }

  static Future<GoogleSignInAccount?> currentGoogleUser() async {
    return _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
  }

  static Future<void> signOutGoogle() => _googleSignIn.signOut();

  static Future<drive.DriveApi> _getDriveApi() async {
    final user = await currentGoogleUser() ?? await signInGoogle();
    if (user == null) {
      throw Exception('Google sign-in cancelled.');
    }
    final headers = await user.authHeaders;
    return drive.DriveApi(_GoogleAuthClient(headers));
  }

  static Future<DriveBackupInfo> uploadBackupToGoogleDrive(
    AppDatabase db,
  ) async {
    final api = await _getDriveApi();
    final snapshot = await exportLocalSqliteBackup(db);
    final bytes = await snapshot.readAsBytes();

    final driveFile = drive.File()
      ..name = 'pistachio_backup_${DateTime.now().toUtc().millisecondsSinceEpoch}.sqlite'
      ..parents = ['appDataFolder'];

    final created = await api.files.create(
      driveFile,
      uploadMedia: drive.Media(Stream.value(bytes), bytes.length),
      $fields: 'id, name, modifiedTime, size',
    );

    return DriveBackupInfo(
      fileId: created.id ?? '',
      name: created.name ?? 'pistachio_backup.sqlite',
      modifiedTime: created.modifiedTime,
      sizeBytes: int.tryParse(created.size ?? '') ?? bytes.length,
    );
  }

  static Future<List<DriveBackupInfo>> listGoogleDriveBackups() async {
    final api = await _getDriveApi();
    final list = await api.files.list(
      spaces: 'appDataFolder',
      orderBy: 'modifiedTime desc',
      pageSize: 15,
      $fields: 'files(id, name, modifiedTime, size)',
    );
    return (list.files ?? [])
        .map(
          (f) => DriveBackupInfo(
            fileId: f.id ?? '',
            name: f.name ?? 'Backup',
            modifiedTime: f.modifiedTime,
            sizeBytes: int.tryParse(f.size ?? '') ?? 0,
          ),
        )
        .toList();
  }

  static Future<void> restoreGoogleDriveBackup({
    required AppDatabase db,
    required String fileId,
  }) async {
    final api = await _getDriveApi();
    final media = await api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;

    final chunks = <int>[];
    await for (final c in media.stream) {
      chunks.addAll(c);
    }

    final tempDir = await getTemporaryDirectory();
    final tempFile = File(p.join(tempDir.path, 'drive_restore.sqlite'));
    await tempFile.writeAsBytes(chunks, flush: true);
    await restoreSqliteFromFile(db: db, backupFile: tempFile);
  }
}
