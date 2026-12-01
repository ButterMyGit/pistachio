import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:pistachio/core/money.dart';
import 'package:pistachio/services/backup_sync_service.dart';
import 'package:pistachio/services/demo_portfolio_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/import_screen.dart';
import 'package:pistachio/ui/screens/onboarding_screen.dart';
import 'package:pistachio/ui/screens/pin_lock_screen.dart';
import 'package:pistachio/ui/sheets/category_editor_sheet.dart';
import 'package:pistachio/ui/sheets/manage_accounts_sheet.dart';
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
      final bytes = await file.readAsBytes();
      final fileName = p.basename(file.path);
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Pistachio Backup',
        fileName: fileName,
        bytes: bytes,
      );
      if (!mounted) return;
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved $fileName'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () => Share.shareXFiles(
                [XFile(file.path)],
                text: 'Pistachio SQLite Backup',
              ),
            ),
          ),
        );
      }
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
      final bytes = await file.readAsBytes();
      final fileName = p.basename(file.path);
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Pistachio JSON Export',
        fileName: fileName,
        bytes: bytes,
      );
      if (!mounted) return;
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved $fileName'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () => Share.shareXFiles(
                [XFile(file.path)],
                text: 'Pistachio JSON Export',
              ),
            ),
          ),
        );
      }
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

  Future<void> _confirmDeleteAllData() async {
    final pColors = PistachioColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Data?'),
        content: const Text(
          'This permanently erases all accounts, holdings, transactions, tags, and cached prices on this device.\n\nConsider exporting a .sqlite backup first if you might want to restore later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: pColors.loss),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await DemoPortfolioService.deleteAllDataPermanently(ref);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local portfolio data deleted.')),
      );
    }
  }

  Widget _buildBackupActionRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    final pColors = PistachioColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: pColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Future<void> _showHelpSheet() async {
    const contactEmail = 'akcysec@gmail.com';
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(ctx).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.help_outline_rounded, color: cs.primary),
                const SizedBox(width: 8),
                const Text(
                  'Help & Feedback',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Have feedback, feature ideas, or questions about Pistachio? Reach out anytime by email:',
              style: TextStyle(fontSize: 14, color: pColors.textMuted),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: pColors.softSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.mail_outline_rounded, color: cs.primary, size: 20),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: SelectableText(
                      contactEmail,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                          const ClipboardData(text: contactEmail));
                      HapticFeedback.lightImpact();
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied $contactEmail to clipboard'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy Email'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showApiKeysDialog() async {
    final storage = ref.read(secureStorageProvider);
    final avCtrl = TextEditingController(
        text: await storage.read(key: 'api_alphavantage') ?? '');
    final fhCtrl =
        TextEditingController(text: await storage.read(key: 'api_finnhub') ?? '');
    final mpCtrl = TextEditingController(
        text: await storage.read(key: 'api_metalprice') ?? '');
    final jtcgCtrl =
        TextEditingController(text: await storage.read(key: 'api_justtcg') ?? '');
    final pptCtrl = TextEditingController(
        text: await storage.read(key: 'api_pokemonpricetracker') ?? '');
    final ptcgCtrl = TextEditingController(
        text: await storage.read(key: 'api_pokemontcg') ?? '');
    final showPokemon = ref.read(appSettingsProvider).enablePokemonTracking;

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Optional Market Data API Keys'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Free zero-config feeds (Yahoo Finance, Kraken, ECB FX, Gold-API, Pokémon TCG API) work out of the box. Add optional free-tier keys below:',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avCtrl,
                decoration: const InputDecoration(
                    labelText: 'Alpha Vantage Key (optional)'),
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
                decoration: const InputDecoration(
                    labelText: 'MetalpriceAPI Key (optional)'),
              ),
              if (showPokemon) ...[
                const SizedBox(height: 14),
                const Text(
                  'Pokémon Card Pricing APIs (12h SQLite Cache)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: jtcgCtrl,
                  decoration: const InputDecoration(
                    labelText: 'JustTCG API Key (raw NM/LP/MP/HP/DMG)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pptCtrl,
                  decoration: const InputDecoration(
                    labelText: 'PokemonPriceTracker Key (PSA/BGS/CGC slabs)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ptcgCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Pokémon TCG API Key (optional higher limit)',
                  ),
                ),
              ],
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
              if (showPokemon) {
                await storage.write(
                    key: 'api_justtcg', value: jtcgCtrl.text.trim());
                await storage.write(
                    key: 'api_pokemonpricetracker', value: pptCtrl.text.trim());
                await storage.write(
                    key: 'api_pokemontcg', value: ptcgCtrl.text.trim());
              }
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
    final pColors = PistachioColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
        children: [
          // 1. Compact Manage Accounts Button
          CashewCard(
            onTap: () => showManageAccountsSheet(context),
            child: Row(
              children: [
                CashewIcons.badge('wallet.png',
                    color: Theme.of(context).colorScheme.primary, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manage Accounts',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                      Text(
                        '${accounts.length} account${accounts.length == 1 ? '' : 's'} · Reorder, set default, edit or add',
                        style:
                            TextStyle(fontSize: 12.5, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${accounts.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2b. Safe Demo Portfolio Toggle (auto-stashes & restores real portfolio!)
          CashewCard(
            onTap: _syncBusy
                ? null
                : () async {
                    setState(() => _syncBusy = true);
                    try {
                      if (settings.isDemoMode) {
                        final restored =
                            await DemoPortfolioService.exitDemoMode(ref);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(restored
                                  ? 'Exited Demo Mode — your real portfolio was restored.'
                                  : 'Exited Demo Mode — portfolio reset to clean slate.'),
                            ),
                          );
                        }
                      } else {
                        await DemoPortfolioService.enterDemoMode(ref);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Demo Mode active! Your real portfolio is safely stashed until you exit.',
                              ),
                            ),
                          );
                        }
                      }
                    } finally {
                      if (mounted) setState(() => _syncBusy = false);
                    }
                  },
            child: Row(
              children: [
                CashewIcons.badge(
                  'charts.png',
                  color: settings.isDemoMode
                      ? const Color(0xFFFFA726)
                      : const Color(0xFF5C6BC0),
                  size: 42,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.isDemoMode
                            ? 'Exit Demo Mode'
                            : 'Try Demo Portfolio',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                      Text(
                        settings.isDemoMode
                            ? (settings.hadRealDataBeforeDemo
                                ? 'Active · Tap to restore your real portfolio'
                                : 'Active · Tap to wipe demo & start fresh')
                            : 'Explore sample charts safely (stashes your real data)',
                        style:
                            TextStyle(fontSize: 12, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (settings.isDemoMode)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFA726).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'ON',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFFA726),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Backup, Import & Restore (unified consistent icon-badge style)
          const CashewSectionHeader(title: 'Backup & Restore'),
          CashewCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                _buildBackupActionRow(
                  icon: Icons.file_upload_outlined,
                  color: const Color(0xFF42A5F5),
                  title: 'Import Portfolio Data',
                  subtitle: 'Wealthfolio ZIP, Schwab, Robinhood, Kraken & CSV',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ImportScreen()),
                  ),
                ),
                const Divider(height: 1),
                _buildBackupActionRow(
                  icon: Icons.save_alt_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'Export Backup (.sqlite)',
                  subtitle: 'Save directly to Downloads, Files, or Drive',
                  onTap: _exportSqlite,
                ),
                const Divider(height: 1),
                _buildBackupActionRow(
                  icon: Icons.restore_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  title: 'Restore Backup (.sqlite)',
                  subtitle: 'Load a saved database from Files or cloud storage',
                  onTap: _restoreLocalSqlite,
                ),
                const Divider(height: 1),
                _buildBackupActionRow(
                  icon: Icons.delete_forever_outlined,
                  color: pColors.loss,
                  title: 'Delete All Data',
                  titleColor: pColors.loss,
                  subtitle: 'Permanently wipe all local accounts & transactions',
                  onTap: _confirmDeleteAllData,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. Clean Appearance & Privacy
          const CashewSectionHeader(title: 'Theme & Privacy'),
          CashewCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.system, label: Text('System')),
                      ButtonSegment(
                          value: ThemeMode.light, label: Text('Light')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (s) => ref
                        .read(appSettingsProvider.notifier)
                        .update(settings.copyWith(themeMode: s.first)),
                  ),
                ),
                const SizedBox(height: 12),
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
                        width: 30,
                        height: 30,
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
                                color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('AMOLED Black Dark Mode'),
                  value: settings.amoledDark,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(amoledDark: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Privacy Blur Mode'),
                  value: settings.privacyMode,
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .update(settings.copyWith(privacyMode: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('App Lock (4-Digit PIN & Biometrics)'),
                  subtitle: Text(
                    settings.biometricLock
                        ? 'Biometrics with 4-digit fallback PIN enabled'
                        : 'Set a 4-digit fallback PIN to enable app lock',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  value: settings.biometricLock,
                  onChanged: (v) async {
                    final storage = ref.read(secureStorageProvider);
                    if (v) {
                      final created = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const PinLockScreen(
                            mode: PinScreenMode.setup,
                          ),
                        ),
                      );
                      if (created != true) return;
                      await ref
                          .read(appSettingsProvider.notifier)
                          .update(settings.copyWith(biometricLock: true));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'App Lock enabled with 4-digit fallback PIN.'),
                          ),
                        );
                      }
                    } else {
                      final hasPin = await PinSecurityService.hasPin(storage);
                      if (hasPin && context.mounted) {
                        final verified = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const PinLockScreen(
                              mode: PinScreenMode.unlock,
                              title: 'Verify PIN to Disable',
                              subtitle: 'Enter your current 4-digit PIN',
                            ),
                          ),
                        );
                        if (verified != true) return;
                      }
                      await PinSecurityService.clearPin(storage);
                      await ref
                          .read(appSettingsProvider.notifier)
                          .update(settings.copyWith(biometricLock: false));
                    }
                  },
                ),
                if (settings.biometricLock)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      Icons.pin_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Change 4-Digit PIN',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final ok = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const PinLockScreen(
                            mode: PinScreenMode.setup,
                            title: 'Set New 4-Digit PIN',
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('4-digit PIN updated.')),
                        );
                      }
                    },
                  ),
                if (settings.biometricLock) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Re-lock after leaving app',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: pColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: const [
                      (0, 'Instant'),
                      (60, '1 min'),
                      (300, '5 min'),
                      (900, '15 min'),
                      (1800, '30 min'),
                    ].map((opt) {
                      final sel = settings.lockTimeoutSeconds == opt.$1;
                      return ChoiceChip(
                        label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        selected: sel,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          ref.read(appSettingsProvider.notifier).update(
                                settings.copyWith(lockTimeoutSeconds: opt.$1),
                              );
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 5. Advanced Settings (dedicated clean screen — zero crowded expansion tiles!)
          CashewCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _AdvancedSettingsScreen(
                  onExportJson: _exportJson,
                  onShowApiKeys: _showApiKeysDialog,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Advanced Settings',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                      Text(
                        'Base currency (${settings.baseCurrency}), tags, pending dividends & API keys',
                        style:
                            TextStyle(fontSize: 12.5, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 6. Help & Feedback
          CashewCard(
            onTap: _showHelpSheet,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.help_outline_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Help & Feedback',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5),
                      ),
                      Text(
                        'Questions or ideas? Email akcysec@gmail.com',
                        style:
                            TextStyle(fontSize: 12.5, color: pColors.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/pistachio_logo.png',
                  height: 44,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 8),
                Text(
                  'Pistachio v1.4 · Inspired by Cashew (GPL-3.0 assets attributed in NOTICE)',
                  style: TextStyle(fontSize: 11.5, color: pColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdvancedSettingsScreen extends ConsumerWidget {
  const _AdvancedSettingsScreen({
    required this.onExportJson,
    required this.onShowApiKeys,
  });

  final VoidCallback onExportJson;
  final VoidCallback onShowApiKeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ?? [];
    final pending = ref.watch(pendingActionsStreamProvider).valueOrNull ?? [];
    final pColors = PistachioColors.of(context);
    final cs = Theme.of(context).colorScheme;

    Widget countBadge(int count, {bool highlight = false}) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: highlight
              ? cs.primary.withValues(alpha: 0.16)
              : pColors.softSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$count',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            color: highlight ? cs.primary : pColors.textMuted,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Advanced Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          const CashewSectionHeader(title: 'Portfolio Currency'),
          CashewCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Base Portfolio Currency',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: settings.baseCurrency,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  items: Currencies.popularCodes
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(
                              '$c — ${Currencies.metaOf(c).name}',
                              overflow: TextOverflow.ellipsis,
                            ),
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
                const SizedBox(height: 10),
                Text(
                  'Multi-currency holdings, net worth charts, and analytics convert into this currency using live FX rates.',
                  style: TextStyle(fontSize: 12, color: pColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const CashewSectionHeader(title: 'Portfolio Tools'),
          CashewCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.auto_awesome_rounded, color: cs.primary),
                  title: const Text(
                    'Pending Dividends & Splits',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    pending.isEmpty
                        ? 'All payouts up to date'
                        : 'Review and confirm detected payouts',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      countBadge(pending.length, highlight: pending.isNotEmpty),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  onTap: () => showPendingActionsSheet(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading:
                      Icon(Icons.label_outline_rounded, color: cs.primary),
                  title: const Text(
                    'Manage Custom Tags',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    categories.isEmpty
                        ? 'No custom tags created yet'
                        : 'Organize accounts and transactions with your own tags',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      countBadge(categories.length),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                  onTap: () => showCategoryEditorSheet(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const CashewSectionHeader(title: 'Data & Market Feeds'),
          CashewCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.code_rounded, color: cs.primary),
                  title: const Text(
                    'Export Human-Readable JSON',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Download a portable JSON snapshot of accounts & ledger',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onExportJson,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.key_rounded, color: cs.primary),
                  title: const Text(
                    'Optional Market Data API Keys',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Add fallback keys for Alpha Vantage, Finnhub, or Metalprice',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onShowApiKeys,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading:
                      Icon(Icons.waving_hand_outlined, color: cs.primary),
                  title: const Text(
                    'Replay Welcome Setup',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Preview the first-run setup & currency/theme picker',
                    style: TextStyle(fontSize: 12, color: pColors.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OnboardingScreen(isReplay: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const CashewSectionHeader(title: 'Optional Add-ons (Off by Default)'),
          CashewCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.style_rounded, color: cs.primary),
              title: const Text(
                'Pokémon Card Tracking',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Track raw (Pokémon TCG / JustTCG) & graded slabs (PokemonPriceTracker) with 12h SQLite price caching',
                style: TextStyle(fontSize: 12, color: pColors.textMuted),
              ),
              value: settings.enablePokemonTracking,
              onChanged: (v) => ref
                  .read(appSettingsProvider.notifier)
                  .update(settings.copyWith(enablePokemonTracking: v)),
            ),
          ),
        ],
      ),
    );
  }
}
