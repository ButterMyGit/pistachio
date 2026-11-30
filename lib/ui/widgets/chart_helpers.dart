import 'dart:math' as math;

import 'package:pistachio/core/money.dart';

class NiceAxisBounds {
  const NiceAxisBounds({
    required this.minY,
    required this.maxY,
    required this.interval,
  });

  final double minY;
  final double maxY;
  final double interval;
}

/// Computes evenly-spaced "nice" Y-axis bounds (multiples of 1, 2, 2.5, 5 × 10^n)
/// with slight top/bottom breathing room so line curves and Y labels never clip
/// or overlap.
NiceAxisBounds computeNiceAxis(
  Iterable<double> values, {
  int targetIntervals = 3,
  bool clampMinZero = false,
}) {
  final list = values.where((v) => v.isFinite).toList();
  if (list.isEmpty) {
    return const NiceAxisBounds(minY: 0, maxY: 100, interval: 25);
  }
  var rawMin = list.reduce(math.min);
  var rawMax = list.reduce(math.max);

  if ((rawMax - rawMin).abs() < 1e-6) {
    final pad = rawMax.abs() > 1 ? rawMax.abs() * 0.15 : 10.0;
    rawMin -= pad;
    rawMax += pad;
  } else {
    final span = rawMax - rawMin;
    rawMin -= span * 0.08;
    rawMax += span * 0.10;
  }
  if (clampMinZero && rawMin < 0) rawMin = 0;

  final span = rawMax - rawMin;
  final roughStep = span / math.max(1, targetIntervals);
  final mag = math.pow(10, (math.log(roughStep) / math.ln10).floor()).toDouble();
  final norm = roughStep / mag;
  final niceMult = norm <= 1.0
      ? 1.0
      : norm <= 2.0
          ? 2.0
          : norm <= 2.5
              ? 2.5
              : norm <= 5.0
                  ? 5.0
                  : 10.0;
  final step = niceMult * mag;

  var niceMin = (rawMin / step).floor() * step;
  var niceMax = (rawMax / step).ceil() * step;
  if (clampMinZero && niceMin < 0) niceMin = 0;
  if (niceMax <= niceMin) niceMax = niceMin + step;

  return NiceAxisBounds(minY: niceMin, maxY: niceMax, interval: step);
}

/// Compact currency string for chart Y-axis ticks (e.g. `$0`, `$2.5k`, `$12k`).
String formatCompactAxisCurrency(double value, String currency) {
  final sym = Currencies.metaOf(currency).symbol;
  final neg = value < 0;
  final abs = value.abs();
  String numStr;
  if (abs >= 1000000) {
    final m = abs / 1000000;
    numStr = '${m >= 10 ? m.toStringAsFixed(0) : m.toStringAsFixed(1)}M';
  } else if (abs >= 1000) {
    final k = abs / 1000;
    final rounded = (k - k.roundToDouble()).abs() < 0.05;
    numStr = '${rounded ? k.round().toString() : k.toStringAsFixed(1)}k';
  } else if (abs >= 10 || abs == 0) {
    numStr = abs.toStringAsFixed(0);
  } else {
    numStr = abs.toStringAsFixed(1);
  }
  return '${neg ? '-' : ''}$sym$numStr';
}

/// Clean percentage string for chart Y-axis ticks (e.g. `+25%`, `0%`, `-10%`).
String formatAxisPercent(double value) {
  if (value.abs() < 0.05) return '0%';
  final sign = value > 0 ? '+' : '';
  final isWhole = (value - value.roundToDouble()).abs() < 0.05;
  return '$sign${isWhole ? value.round().toString() : value.toStringAsFixed(1)}%';
}
