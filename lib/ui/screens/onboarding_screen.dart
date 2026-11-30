import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pistachio/services/backup_sync_service.dart';
import 'package:pistachio/services/demo_portfolio_service.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';
import 'package:pistachio/ui/screens/import_screen.dart';
import 'package:pistachio/ui/widgets/cashew_cards.dart';

/// Clean, fast, completely skippable 3-step Welcome & Quick Setup flow.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({
    super.key,
    this.isReplay = false,
    this.onFinished,
  });

  /// True when launched from Settings to preview the welcome flow.
  final bool isReplay;
  final VoidCallback? onFinished;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pageCtrl = PageController();
  late final AnimationController _logoAnim;
  int _page = 0;
  bool _busy = false;

  static const _currencies = ['USD', 'EUR', 'GBP', 'CAD', 'AUD', 'CHF', 'JPY'];

  @override
  void initState() {
    super.initState();
    _logoAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _logoAnim.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.hasCompletedOnboarding) {
      await ref
          .read(appSettingsProvider.notifier)
          .update(settings.copyWith(hasCompletedOnboarding: true));
    }
    if (widget.onFinished != null) {
      widget.onFinished!();
    } else if (widget.isReplay && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _startDemo() async {
    setState(() => _busy = true);
    try {
      await DemoPortfolioService.enterDemoMode(ref);
      if (mounted) {
        await _finish();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res == null || res.files.single.path == null) return;
    setState(() => _busy = true);
    try {
      await BackupSyncService.restoreSqliteFromFile(
        db: ref.read(databaseProvider),
        backupFile: File(res.files.single.path!),
      );
      await ref.read(databaseProvider.notifier).reopen();
      ref.invalidate(netWorthSeriesProvider);
      ref.invalidate(accountNetWorthSeriesProvider);
      ref.invalidate(assetComparisonProvider);
      if (mounted) {
        await _finish();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openImportCsv() async {
    await _finish();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ImportScreen()),
    );
  }

  void _goToPage(int target) {
    HapticFeedback.selectionClick();
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final cs = Theme.of(context).colorScheme;
    final pColors = PistachioColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: page indicator dots + always-visible Skip button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 4),
              child: Row(
                children: [
                  Row(
                    children: List.generate(3, (i) {
                      final active = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.only(right: 6),
                        width: active ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: active
                              ? cs.primary
                              : pColors.textMuted.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _busy ? null : _finish,
                    child: const Text(
                      'Skip',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: PageView(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _buildWelcomePage(cs, pColors),
                  _buildPreferencesPage(settings, cs, pColors),
                  _buildStartPage(cs, pColors),
                ],
              ),
            ),

            // Bottom navigation bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  if (_page > 0)
                    TextButton.icon(
                      onPressed: _busy ? null : () => _goToPage(_page - 1),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Back'),
                    )
                  else
                    const SizedBox(width: 8),
                  const Spacer(),
                  if (_page < 2)
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _goToPage(_page + 1),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(_page == 0 ? 'Get Started' : 'Continue'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomePage(ColorScheme cs, PistachioColors pColors) {
    final scaleAnim = CurvedAnimation(
      parent: _logoAnim,
      curve: Curves.elasticOut,
    );
    final fadeAnim = CurvedAnimation(
      parent: _logoAnim,
      curve: const Interval(0.15, 0.75, curve: Curves.easeOut),
    );
    final slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _logoAnim,
        curve: const Interval(0.2, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Column(
        children: [
          const SizedBox(height: 24),
          ScaleTransition(
            scale: scaleAnim,
            child: Container(
              width: 112,
              height: 112,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: cs.primary.withValues(alpha: 0.20),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/pistachio_logo.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 28),
          FadeTransition(
            opacity: fadeAnim,
            child: SlideTransition(
              position: slideAnim,
              child: Column(
                children: [
                  const Text(
                    'Welcome to Pistachio',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'A calm, local-first portfolio tracker for stocks, ETFs, crypto, precious metals, and cash — with zero subscriptions or cloud accounts.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.45,
                      color: pColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _WelcomePill(
                        icon: Icons.lock_outline_rounded,
                        label: '100% On-Device SQLite',
                        color: cs.primary,
                      ),
                      const _WelcomePill(
                        icon: Icons.calculate_outlined,
                        label: 'Exact-Decimal Ledger',
                        color: Color(0xFF26A69A),
                      ),
                      const _WelcomePill(
                        icon: Icons.insights_rounded,
                        label: 'TWR, XIRR & ETF Sectors',
                        color: Color(0xFF5C6BC0),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesPage(
    AppSettings settings,
    ColorScheme cs,
    PistachioColors pColors,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Make it yours',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You can change any of these later in Settings.',
            style: TextStyle(fontSize: 13.5, color: pColors.textMuted),
          ),
          const SizedBox(height: 20),

          // Base Currency
          CashewCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Base Reporting Currency',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  'All accounts & foreign holdings convert cleanly to this currency.',
                  style: TextStyle(fontSize: 12, color: pColors.textMuted),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _currencies.map((c) {
                    final sel = settings.baseCurrency == c;
                    return ChoiceChip(
                      label: Text(c,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      showCheckmark: false,
                      selected: sel,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        ref
                            .read(appSettingsProvider.notifier)
                            .update(settings.copyWith(baseCurrency: c));
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Theme & Accent
          CashewCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Theme & Accent',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 12),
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
                    onSelectionChanged: (s) {
                      HapticFeedback.selectionClick();
                      ref
                          .read(appSettingsProvider.notifier)
                          .update(settings.copyWith(themeMode: s.first));
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: PistachioPalettes.accentColors.map((col) {
                    final sel = col.toARGB32() == settings.accentColorValue;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(appSettingsProvider.notifier).update(
                              settings.copyWith(
                                accentColorValue: col.toARGB32(),
                                materialYou: false,
                              ),
                            );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: sel
                              ? Border.all(color: cs.onSurface, width: 2.6)
                              : null,
                        ),
                        child: sel
                            ? const Icon(Icons.check_rounded,
                                size: 18, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartPage(ColorScheme cs, PistachioColors pColors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How would you like to start?',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Explore a sample portfolio first, or dive straight into your own.',
            style: TextStyle(fontSize: 13.5, color: pColors.textMuted),
          ),
          const SizedBox(height: 20),

          // Recommended: Demo Portfolio
          CashewCard(
            onTap: _busy ? null : _startDemo,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CashewIcons.badge('charts.png', color: cs.primary, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Explore Demo Portfolio',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Try it',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Stocks, ETFs, crypto, gold & 14 months of charts offline. Exit anytime with 1 tap.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_busy)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Start Fresh
          CashewCard(
            onTap: _busy ? null : _finish,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CashewIcons.badge('wallet.png',
                    color: const Color(0xFF26A69A), size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Start Fresh',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Begin with a clean portfolio and add your own accounts & transactions.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Import CSV / Wealthfolio
          CashewCard(
            onTap: _busy ? null : _openImportCsv,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CashewIcons.badge('bills.png',
                    color: const Color(0xFF5C6BC0), size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Import Brokerage CSV / Wealthfolio',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Schwab, Robinhood, Kraken, Wealthfolio ZIP, or Generic CSV.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Restore SQLite Backup
          CashewCard(
            onTap: _busy ? null : _restoreBackup,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CashewIcons.badge('padlock.png',
                    color: const Color(0xFFFFA726), size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Restore Pistachio Backup',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Load an existing .sqlite backup file from your device.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomePill extends StatelessWidget {
  const _WelcomePill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
