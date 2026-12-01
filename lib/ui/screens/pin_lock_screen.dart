import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pistachio/state/app_providers.dart';
import 'package:pistachio/theme/cashew_theme.dart';

/// Stores and verifies the 4-digit app PIN using a random salt + SHA-256 inside
/// [FlutterSecureStorage] (never plaintext).
class PinSecurityService {
  static const _hashKey = 'app_pin_hash_v1';
  static const _saltKey = 'app_pin_salt_v1';

  static Future<bool> hasPin(FlutterSecureStorage storage) async {
    final hash = await storage.read(key: _hashKey);
    return hash != null && hash.isNotEmpty;
  }

  static Future<void> savePin(FlutterSecureStorage storage, String pin) async {
    final rng = math.Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final salt = base64Url.encode(saltBytes);
    final hash = _digest(salt, pin);
    await storage.write(key: _saltKey, value: salt);
    await storage.write(key: _hashKey, value: hash);
  }

  static Future<bool> verifyPin(
      FlutterSecureStorage storage, String pin) async {
    final salt = await storage.read(key: _saltKey);
    final expected = await storage.read(key: _hashKey);
    if (salt == null || expected == null || expected.isEmpty) return false;
    return _digest(salt, pin) == expected;
  }

  static Future<void> clearPin(FlutterSecureStorage storage) async {
    await storage.delete(key: _saltKey);
    await storage.delete(key: _hashKey);
  }

  static String _digest(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}

enum PinScreenMode { setup, unlock }

/// Clean 10-digit (0-9) keypad screen for setting up or verifying a 4-digit PIN,
/// with optional one-tap Biometric unlock right on the keypad.
class PinLockScreen extends ConsumerStatefulWidget {
  const PinLockScreen({
    super.key,
    required this.mode,
    this.title,
    this.subtitle,
    this.showBiometricButton = false,
    this.onRequestBiometric,
    this.onUnlocked,
  });

  final PinScreenMode mode;
  final String? title;
  final String? subtitle;
  final bool showBiometricButton;
  final VoidCallback? onRequestBiometric;
  final VoidCallback? onUnlocked;

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen>
    with SingleTickerProviderStateMixin {
  static const int _pinLength = 4;

  String _entered = '';
  String? _firstSetupPin;
  String? _errorMsg;
  bool _checking = false;
  bool _hasStoredPin = true;

  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    if (widget.mode == PinScreenMode.unlock) {
      _checkPinExists();
    }
  }

  Future<void> _checkPinExists() async {
    final storage = ref.read(secureStorageProvider);
    final exists = await PinSecurityService.hasPin(storage);
    if (mounted) setState(() => _hasStoredPin = exists);
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _triggerError(String msg) {
    HapticFeedback.heavyImpact();
    setState(() {
      _errorMsg = msg;
      _entered = '';
    });
    _shakeCtrl.forward(from: 0);
  }

  Future<void> _onDigitTap(String digit) async {
    if (_checking || _entered.length >= _pinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMsg = null;
      _entered += digit;
    });
    if (_entered.length == _pinLength) {
      await _handleComplete(_entered);
    }
  }

  void _onBackspace() {
    if (_checking || _entered.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _errorMsg = null;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  Future<void> _handleComplete(String pin) async {
    final storage = ref.read(secureStorageProvider);
    if (widget.mode == PinScreenMode.setup) {
      if (_firstSetupPin == null) {
        setState(() {
          _firstSetupPin = pin;
          _entered = '';
        });
        return;
      }
      if (pin != _firstSetupPin) {
        setState(() => _firstSetupPin = null);
        _triggerError('PINs did not match. Try again.');
        return;
      }
      setState(() => _checking = true);
      try {
        await PinSecurityService.savePin(storage, pin);
        HapticFeedback.mediumImpact();
        if (mounted) Navigator.of(context).pop(true);
      } finally {
        if (mounted) setState(() => _checking = false);
      }
      return;
    }

    // Unlock mode
    setState(() => _checking = true);
    try {
      final ok = await PinSecurityService.verifyPin(storage, pin);
      if (ok) {
        HapticFeedback.mediumImpact();
        if (widget.onUnlocked != null) {
          widget.onUnlocked!();
        } else if (mounted) {
          Navigator.of(context).pop(true);
        }
      } else {
        _triggerError('Incorrect PIN. Try again.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pColors = PistachioColors.of(context);
    final isSetup = widget.mode == PinScreenMode.setup;

    final heading = widget.title ??
        (isSetup
            ? (_firstSetupPin == null
                ? 'Create 4-Digit PIN'
                : 'Confirm 4-Digit PIN')
            : 'Unlock Pistachio');
    final sub = widget.subtitle ??
        (isSetup
            ? (_firstSetupPin == null
                ? 'Used as your app passcode and fallback if biometrics fail.'
                : 'Re-enter your 4-digit PIN to confirm.')
            : (_hasStoredPin
                ? 'Enter your 4-digit PIN or use biometrics'
                : 'Use biometrics to unlock (set a fallback PIN in Settings)'));

    return Scaffold(
      appBar: isSetup
          ? AppBar(
              title: const Text('App PIN'),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            )
          : null,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (_, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 32).clamp(0.0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: cs.primary.withValues(alpha: 0.16),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/images/pistachio_logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text(
                          heading,
                          key: ValueKey(heading),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sub,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: pColors.textMuted),
                      ),
                      const SizedBox(height: 20),

                      // 4 PIN Dots with horizontal shake on error
                      if (_hasStoredPin || isSetup)
                        AnimatedBuilder(
                          animation: _shakeCtrl,
                          builder: (_, child) {
                            final offset =
                                math.sin(_shakeCtrl.value * math.pi * 4) *
                                    10 *
                                    (1 - _shakeCtrl.value);
                            return Transform.translate(
                              offset: Offset(offset, 0),
                              child: child,
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_pinLength, (i) {
                              final filled = i < _entered.length;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                width: filled ? 16 : 14,
                                height: filled ? 16 : 14,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: filled
                                      ? cs.primary
                                      : pColors.textMuted
                                          .withValues(alpha: 0.25),
                                ),
                              );
                            }),
                          ),
                        ),

                      SizedBox(
                        height: 26,
                        child: Center(
                          child: _errorMsg != null
                              ? Text(
                                  _errorMsg!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: pColors.loss,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),

                  // 10-digit (0-9) numeric keypad
                  if (_hasStoredPin || isSetup)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 296),
                      child: Column(
                        children: [
                          for (final row in const [
                            ['1', '2', '3'],
                            ['4', '5', '6'],
                            ['7', '8', '9'],
                          ])
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: row
                                    .map((d) => _PinKeyButton(
                                          label: d,
                                          onTap: () => _onDigitTap(d),
                                        ))
                                    .toList(),
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              if (widget.showBiometricButton &&
                                  widget.onRequestBiometric != null)
                                _PinIconButton(
                                  icon: Icons.fingerprint_rounded,
                                  tooltip: 'Use Biometrics',
                                  color: cs.primary,
                                  onTap: widget.onRequestBiometric!,
                                )
                              else
                                const SizedBox(width: 68, height: 68),
                              _PinKeyButton(
                                label: '0',
                                onTap: () => _onDigitTap('0'),
                              ),
                              _PinIconButton(
                                icon: Icons.backspace_outlined,
                                tooltip: 'Backspace',
                                color: pColors.textMuted,
                                onTap: _onBackspace,
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else if (widget.onRequestBiometric != null)
                    FilledButton.icon(
                      onPressed: widget.onRequestBiometric,
                      icon: const Icon(Icons.fingerprint_rounded),
                      label: const Text('Unlock with Biometrics'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinKeyButton extends StatelessWidget {
  const _PinKeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    return Material(
      color: pColors.softSurface,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 68,
          height: 68,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinIconButton extends StatelessWidget {
  const _PinIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Icon(icon, size: 28, color: color),
          ),
        ),
      ),
    );
  }
}
