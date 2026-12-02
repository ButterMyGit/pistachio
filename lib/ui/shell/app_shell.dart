import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/ui/screens/activities_screen.dart';
import 'package:pistachio/ui/screens/analytics_screen.dart';
import 'package:pistachio/ui/screens/home_screen.dart';
import 'package:pistachio/ui/screens/more_screen.dart';
import 'package:pistachio/ui/screens/onboarding_screen.dart';
import 'package:pistachio/ui/screens/pin_lock_screen.dart';
import 'package:pistachio/ui/sheets/quick_entry_sheet.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  bool _unlocked = true;
  bool _checkedInitialLock = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = ref.read(appSettingsProvider);
    if (!settings.biometricLock) return;
    if (state == AppLifecycleState.paused) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (_unlocked && pausedAt != null) {
        final elapsed = DateTime.now().difference(pausedAt).inSeconds;
        if (elapsed >= settings.lockTimeoutSeconds) {
          setState(() => _unlocked = false);
          _authenticate();
        }
      } else if (!_unlocked) {
        _authenticate();
      }
    }
  }

  Future<void> _authenticate() async {
    final auth = LocalAuthentication();
    try {
      final can =
          await auth.canCheckBiometrics || await auth.isDeviceSupported();
      if (!can) return;
      final ok = await auth.authenticate(
        localizedReason: 'Unlock Pistachio Portfolio',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      if (ok && mounted) setState(() => _unlocked = true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final accountsAsync = ref.watch(accountsStreamProvider);
    final activitiesAsync = ref.watch(activitiesStreamProvider);

    // Show clean skippable Welcome Setup ONLY on fresh empty installs
    // (never interrupts existing users who already have accounts or transactions!)
    final hasAnyData = (accountsAsync.valueOrNull?.isNotEmpty ?? false) ||
        (activitiesAsync.valueOrNull?.isNotEmpty ?? false);
    if (settings.isLoaded &&
        !settings.hasCompletedOnboarding &&
        !settings.isDemoMode &&
        accountsAsync.hasValue &&
        activitiesAsync.hasValue) {
      if (hasAnyData) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref
              .read(appSettingsProvider.notifier)
              .update(settings.copyWith(hasCompletedOnboarding: true));
        });
      } else {
        return const OnboardingScreen();
      }
    }

    if (!_checkedInitialLock && settings.biometricLock) {
      _checkedInitialLock = true;
      _unlocked = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
    }

    if (settings.biometricLock && !_unlocked) {
      return PinLockScreen(
        mode: PinScreenMode.unlock,
        showBiometricButton: true,
        onRequestBiometric: _authenticate,
        onUnlocked: () {
          if (mounted) setState(() => _unlocked = true);
        },
      );
    }

    final tabIndex = ref.watch(navTabIndexProvider);
    final pages = [
      HomeScreen(
        onNavigateTab: (i) => ref.read(navTabIndexProvider.notifier).state = i,
      ),
      ActivitiesScreen(
        onOpenSettings: () => ref.read(navTabIndexProvider.notifier).state = 3,
      ),
      const AnalyticsScreen(),
      const MoreScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 190),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(
          key: ValueKey(tabIndex),
          child: pages[tabIndex],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          showQuickEntrySheet(
            context,
            initialAccountId: settings.defaultAccountId,
          );
        },
        tooltip: 'Add Transaction',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          ref.read(navTabIndexProvider.notifier).state = i;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
