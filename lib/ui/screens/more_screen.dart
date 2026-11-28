import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/services/backup_sync_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/account_detail_screen.dart';
import 'package:pistachio/ui/screens/import_screen.dart';
import 'package:pistachio/ui/sheets/account_editor_sheet.dart';
import 'package:pistachio/ui/sheets/category_editor_sheet.dart';
import 'package:pistachio/ui/sheets/pending_actions_sheet.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';
import 'package:share_plus/share_plus.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  bool _syncBusy = false;

  Future<void> _exportSqlite() async {
    try {
      final file = await BackupSyncService.exportLocalSqliteBackup(
        ref.read(databaseProvider),
      );
      await Share.shareXFiles([XFile(file.path)], text: 'Pistachio SQLite Backup');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  Future<void> _exportJson() async {
    try {
      final file = await BackupSyncService.exportJsonSnapshot(
        ref.read(databaseProvider),
      );
      await Share.shareXFiles([XFile(file.path)], text: 'Pistachio JSON Export');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('JSON export failed: $e')));
      }
    }
  }

  Future<void> _restoreLocalSqlite() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res == null || res.files.single.path == null) return;
    try {
      await BackupSyncService.restoreSqliteFromFile(
        db: ref.read(databaseProvider),
        backupFile: File(res.files.single.path!),
      );
      await ref.read(databaseProvider.notifier).reopen();
      ref.invalidate(netWorthSeriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    }
  }

  Future<void> _uploadGoogleDrive() async {
    setState(() => _syncBusy = true);
    try {
      final info = await BackupSyncService.uploadBackupToGoogleDrive(
        ref.read(databaseProvider),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Uploaded to Google Drive: ${info.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Google Drive sync error (configure Android OAuth SHA-1 in Google Cloud): $e',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  Future<void> _restoreGoogleDrive() async {
    setState(() => _syncBusy = true);
    try {
      final backups = await BackupSyncService.listGoogleDriveBackups();
      if (!mounted) return;
      if (backups.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No Pistachio backups found on Google Drive.')),
        );
        return;
      }
      final chosen = await showModalBottomSheet<DriveBackupInfo>(
        context: context,
        builder: (ctx) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Choose Google Drive Backup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final b in backups)
              ListTile(
                leading: const Icon(Icons.cloud_download_rounded),
                title: Text(b.name),
                subtitle: Text(
                  b.modifiedTime != null
                      ? DateFormat('MMM d, yyyy HH:mm').format(b.modifiedTime!.toLocal())
                      : '',
                ),
                onTap: () => Navigator.pop(ctx, b),
              ),
          ],
        ),
      );
      if (chosen != null) {
        await BackupSyncService.restoreGoogleDriveBackup(
          db: ref.read(databaseProvider),
          fileId: chosen.fileId,
        );
        await ref.read(databaseProvider.notifier).reopen();
        ref.invalidate(netWorthSeriesProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Restored from Google Drive!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Google Drive error: $e')));
      }
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  Future<void> _showApiKeysDialog() async {
    final storage = ref.read(secureStorageProvider);
    final avCtrl = TextEditingController(
        text: await storage.read(key: 'api_alphavantage') ?? '');
    final fhCtrl =
        TextEditingController(text: await storage.read(key: 'api_finnhub') ?? '');
    final mpCtrl = TextEditingController(
        text: await storage.read(key: 'api_metalprice') ?? '');

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Optional Market Data API Keys'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Free zero-config feeds (Yahoo Finance, Kraken, Frankfurter ECB, Gold-API) are enabled by default. Add optional fallback keys below if desired:',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avCtrl,
                decoration:
                    const InputDecoration(labelText: 'Alpha Vantage Key (optional)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: fhCtrl,
                decoration:
                    const InputDecoration(labelText: 'Finnhub Key (optional)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: mpCtrl,
                decoration:
                    const InputDecoration(labelText: 'MetalpriceAPI Key (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await storage.write(
                  key: 'api_alphavantage', value: avCtrl.text.trim());
              await storage.write(key: 'api_finnhub', value: fhCtrl.text.trim());
              await storage.write(
                  key: 'api_metalprice', value: mpCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save Keys'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final accounts = ref.watch(accountsStreamProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final pending = ref.watch(pendingActionsStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('More & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
        children: [
          // Quick Action Cards
          CashewCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: CashewIcons.badge('folder.png',
                      color: const Color(0xFF42A5F5), size: 40),
                  title: const Text('Import Data (Schwab, Robinhood, Kraken)',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('CSV/TSV files & read-only Kraken API'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ImportScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: CashewIcons.badge('clock.png',
                      color: pColors.upcoming, size: 40),
                  title: const Text('Pending Dividends & Splits',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${pending.length} awaiting confirmation'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showPendingActionsSheet(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Accounts Section
          CashewSectionHeader(
            title: 'Accounts (${accounts.length})',
            actionLabel: '+ Add',
            onAction: () => showAccountEditorSheet(context),
          ),
          CashewCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: accounts.isEmpty
                ? const ListTile(title: Text('No accounts yet'))
                : Column(
                    children: accounts.map((a) {
                      return ListTile(
                        leading: CashewIcons.badge(a.iconName,
                            color: Color(a.colorValue), size: 38),
                        title: Text(a.name,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${a.defaultCurrency} · ${a.costBasisMethod.toUpperCase()}'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AccountDetailScreen(accountId: a.id),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 16),

          // Custom Categories / Tags
          CashewSectionHeader(
            title: 'Categories & Tags',
            actionLabel: '+ Add',
            onAction: () => showCategoryEditorSheet(context),
          ),
          CashewCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories
                  .map((c) => CategoryChipBadge(
                        name: c.name,
                        iconName: c.iconName,
                        color: Color(c.colorValue),
                        onTap: () => showCategoryEditorSheet(context, existing: c),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Appearance (Cashew Theme Controls)
          const CashewSectionHeader(title: 'Cashew Appearance'),
          CashewCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: settings.baseCurrency,
                  decoration: const InputDecoration(
                    labelText: 'Base Portfolio Currency',
                  ),
                  items: Currencies.popularCodes
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text('$c (${Currencies.metaOf(c).name})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      ref
                          .read(appSettingsProvider.notifier)
                          .update(settings.copyWith(baseCurrency: v));
                      ref.invalidate(netWorthSeriesProvider);
                    }
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('System')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(themeMode: s.first)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Material You Pastel Surfaces'),
                  value: settings.materialYou,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(materialYou: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('AMOLED Pitch Black Dark Mode'),
                  value: settings.amoledDark,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(amoledDark: v)),
                ),
                const SizedBox(height: 6),
                const Text('Accent Color',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: PistachioPalettes.accentColors.map((c) {
                    final sel = c.toARGB32() == settings.accentColorValue;
                    return GestureDetector(
                      onTap: () => ref.read(appSettingsProvider.notifier).update(
                            settings.copyWith(accentColorValue: c.toARGB32()),
                          ),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: sel
                              ? Border.all(
                                  color: Theme.of(context).colorScheme.onSurface,
                                  width: 3,
                                )
                              : null,
                        ),
                        child: sel
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 17)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Security & Privacy
          const CashewSectionHeader(title: 'Security & Privacy'),
          CashewCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Privacy Blur Mode'),
                  subtitle: const Text('Mask all monetary balances across the app'),
                  value: settings.privacyMode,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(privacyMode: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Biometric / Device PIN Lock'),
                  subtitle: const Text('Require unlock when opening Pistachio'),
                  value: settings.biometricLock,
                  onChanged: (v) async {
                    if (v) {
                      final auth = LocalAuthentication();
                      final can = await auth.canCheckBiometrics ||
                          await auth.isDeviceSupported();
                      if (!can && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'No biometric or device PIN enrolled on this device.')),
                        );
                        return;
                      }
                    }
                    await ref
                        .read(appSettingsProvider.notifier)
                        .update(settings.copyWith(biometricLock: v));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Backup & Google Drive Sync
          const CashewSectionHeader(title: 'Local Backup & Google Drive Sync'),
          CashewCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cloud_upload_rounded),
                  title: const Text('Backup to Google Drive'),
                  subtitle: const Text('Upload encrypted AppData SQLite snapshot'),
                  trailing: _syncBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _syncBusy ? null : _uploadGoogleDrive,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cloud_download_rounded),
                  title: const Text('Restore from Google Drive'),
                  onTap: _syncBusy ? null : _restoreGoogleDrive,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.save_alt_rounded),
                  title: const Text('Export Local SQLite Backup'),
                  onTap: _exportSqlite,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.code_rounded),
                  title: const Text('Export Human-Readable JSON'),
                  onTap: _exportJson,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore Local SQLite Backup'),
                  onTap: _restoreLocalSqlite,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.key_rounded),
                  title: const Text('Market Data API Keys (Optional Fallbacks)'),
                  onTap: _showApiKeysDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Pistachio v1.0 · Inspired by Cashew (GPL-3.0 assets attributed in NOTICE)',
              style: TextStyle(fontSize: 11.5, color: pColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
