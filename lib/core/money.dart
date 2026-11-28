import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';
import 'package:rational/rational.dart';

/// Currency metadata including exact minor-unit decimal precision for cash
/// quantization (preventing sub-cent floating-point / fractional ghost dust).
class CurrencyMeta {
  const CurrencyMeta({
    required this.code,
    required this.symbol,
    required this.name,
    this.minorUnits = 2,
  });

  final String code;
  final String symbol;
  final String name;
  final int minorUnits;
}

class Currencies {
  static const Map<String, CurrencyMeta> builtIn = {
    'USD': CurrencyMeta(code: 'USD', symbol: r'$', name: 'US Dollar', minorUnits: 2),
    'EUR': CurrencyMeta(code: 'EUR', symbol: '€', name: 'Euro', minorUnits: 2),
    'GBP': CurrencyMeta(code: 'GBP', symbol: '£', name: 'British Pound', minorUnits: 2),
    'CAD': CurrencyMeta(code: 'CAD', symbol: r'CA$', name: 'Canadian Dollar', minorUnits: 2),
    'AUD': CurrencyMeta(code: 'AUD', symbol: r'A$', name: 'Australian Dollar', minorUnits: 2),
    'CHF': CurrencyMeta(code: 'CHF', symbol: 'CHF ', name: 'Swiss Franc', minorUnits: 2),
    'JPY': CurrencyMeta(code: 'JPY', symbol: '¥', name: 'Japanese Yen', minorUnits: 0),
    'CNY': CurrencyMeta(code: 'CNY', symbol: '¥', name: 'Chinese Yuan', minorUnits: 2),
    'HKD': CurrencyMeta(code: 'HKD', symbol: r'HK$', name: 'Hong Kong Dollar', minorUnits: 2),
    'SGD': CurrencyMeta(code: 'SGD', symbol: r'S$', name: 'Singapore Dollar', minorUnits: 2),
    'NZD': CurrencyMeta(code: 'NZD', symbol: r'NZ$', name: 'New Zealand Dollar', minorUnits: 2),
    'SEK': CurrencyMeta(code: 'SEK', symbol: 'kr ', name: 'Swedish Krona', minorUnits: 2),
    'NOK': CurrencyMeta(code: 'NOK', symbol: 'kr ', name: 'Norwegian Krone', minorUnits: 2),
    'DKK': CurrencyMeta(code: 'DKK', symbol: 'kr ', name: 'Danish Krone', minorUnits: 2),
    'INR': CurrencyMeta(code: 'INR', symbol: '₹', name: 'Indian Rupee', minorUnits: 2),
    'KRW': CurrencyMeta(code: 'KRW', symbol: '₩', name: 'South Korean Won', minorUnits: 0),
    'MXN': CurrencyMeta(code: 'MXN', symbol: r'MX$', name: 'Mexican Peso', minorUnits: 2),
    'BRL': CurrencyMeta(code: 'BRL', symbol: r'R$', name: 'Brazilian Real', minorUnits: 2),
    'PLN': CurrencyMeta(code: 'PLN', symbol: 'zł ', name: 'Polish Zloty', minorUnits: 2),
    'ZAR': CurrencyMeta(code: 'ZAR', symbol: 'R ', name: 'South African Rand', minorUnits: 2),
    'AED': CurrencyMeta(code: 'AED', symbol: 'د.إ ', name: 'UAE Dirham', minorUnits: 2),
    'KWD': CurrencyMeta(code: 'KWD', symbol: 'KD ', name: 'Kuwaiti Dinar', minorUnits: 3),
  };

  static CurrencyMeta metaOf(String code) {
    final upper = code.trim().toUpperCase();
    return builtIn[upper] ??
        CurrencyMeta(code: upper, symbol: '$upper ', name: upper, minorUnits: 2);
  }

  static int minorUnitsOf(String code) => metaOf(code).minorUnits;

  static List<String> get popularCodes => builtIn.keys.toList();
}

enum MetalWeightUnit {
  troyOz('troy_oz', 'oz t', 'Troy Ounces'),
  gram('gram', 'g', 'Grams'),
  kilogram('kilogram', 'kg', 'Kilograms');

  const MetalWeightUnit(this.dbValue, this.shortLabel, this.label);
  final String dbValue;
  final String shortLabel;
  final String label;

  static MetalWeightUnit fromDb(String? v) {
    return MetalWeightUnit.values.firstWhere(
      (e) => e.dbValue == v,
      orElse: () => MetalWeightUnit.troyOz,
    );
  }
}

class MetalPurityPreset {
  const MetalPurityPreset(this.label, this.fineness);
  final String label;
  final String fineness;
}

class PreciousMetals {
  /// Exact SI definition: 1 troy ounce = 31.1034768 grams.
  static final Decimal gramsPerTroyOz = Decimal.parse('31.1034768');
  static final Decimal gramsPerKg = Decimal.fromInt(1000);

  static const Map<String, String> names = {
    'XAU': 'Gold',
    'XAG': 'Silver',
    'XPT': 'Platinum',
    'XPD': 'Palladium',
  };

  static const List<MetalPurityPreset> presets = [
    MetalPurityPreset('.9999 Fine (24k Bullion)', '0.9999'),
    MetalPurityPreset('.999 Fine (3-Nines)', '0.999'),
    MetalPurityPreset('.925 Sterling Silver', '0.925'),
    MetalPurityPreset('.9167 (22k Eagle / Krugerrand)', '0.9167'),
    MetalPurityPreset('.900 (90% Coin / Pre-33)', '0.900'),
    MetalPurityPreset('.750 (18k)', '0.750'),
    MetalPurityPreset('.585 (14k)', '0.585'),
    MetalPurityPreset('.400 (40% Silver)', '0.400'),
  ];

  /// Convert a physical weight + purity into exact fine troy ounces.
  static Decimal toFineTroyOunces({
    required Decimal weight,
    required MetalWeightUnit unit,
    required Decimal purity,
  }) {
    final Rational troyOzGross;
    switch (unit) {
      case MetalWeightUnit.troyOz:
        troyOzGross = weight.toRational();
      case MetalWeightUnit.gram:
        troyOzGross = weight.toRational() / gramsPerTroyOz.toRational();
      case MetalWeightUnit.kilogram:
        troyOzGross =
            (weight.toRational() * gramsPerKg.toRational()) / gramsPerTroyOz.toRational();
    }
    final fine = troyOzGross * purity.toRational();
    return DecimalUtils.rationalToDecimal(fine, scale: 8);
  }

  static Decimal meltValue({
    required Decimal weight,
    required MetalWeightUnit unit,
    required Decimal purity,
    required Decimal spotPricePerTroyOz,
    int currencyMinorUnits = 2,
  }) {
    final fineOz = toFineTroyOunces(weight: weight, unit: unit, purity: purity);
    final raw = fineOz * spotPricePerTroyOz;
    return DecimalUtils.quantize(raw, currencyMinorUnits);
  }
}

/// Exact arbitrary-precision arithmetic helpers — zero IEEE-754 drift.
class DecimalUtils {
  static final Decimal zero = Decimal.zero;
  static final Decimal one = Decimal.one;
  static final Decimal hundred = Decimal.fromInt(100);

  static Decimal parse(String? raw, {Decimal? fallback}) {
    if (raw == null) return fallback ?? Decimal.zero;
    var s = raw.trim();
    if (s.isEmpty || s == '-' || s == '--' || s.toLowerCase() == 'n/a') {
      return fallback ?? Decimal.zero;
    }
    var negative = false;
    if (s.startsWith('(') && s.endsWith(')')) {
      negative = true;
      s = s.substring(1, s.length - 1).trim();
    }
    // Strip common currency symbols, spaces, commas, plus signs
    s = s.replaceAll(RegExp(r'[\$,€£¥₹₩,\s+]'), '');
    // Strip trailing/leading alphabetic currency codes if present
    s = s.replaceAll(RegExp(r'^[A-Za-z]+|[A-Za-z]+$'), '');
    if (s.isEmpty) return fallback ?? Decimal.zero;
    final parsed = Decimal.tryParse(s);
    if (parsed == null) return fallback ?? Decimal.zero;
    return negative ? -parsed : parsed;
  }

  static Decimal? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var s = raw.trim();
    var negative = false;
    if (s.startsWith('(') && s.endsWith(')')) {
      negative = true;
      s = s.substring(1, s.length - 1).trim();
    }
    s = s.replaceAll(RegExp(r'[\$,€£¥₹₩,\s+]'), '');
    s = s.replaceAll(RegExp(r'^[A-Za-z]+|[A-Za-z]+$'), '');
    final parsed = Decimal.tryParse(s);
    if (parsed == null) return null;
    return negative ? -parsed : parsed;
  }

  /// Half-away-from-zero quantization to exact [scale] decimal places.
  static Decimal quantize(Decimal value, int scale) {
    if (scale <= 0) {
      return value.round();
    }
    return value.round(scale: scale);
  }

  /// Quantize cash amount to currency's authoritative minor units.
  static Decimal quantizeCash(Decimal value, String currencyCode) {
    return quantize(value, Currencies.minorUnitsOf(currencyCode));
  }

  /// Safe exact division using [Rational] quantized to [scale] decimals.
  static Decimal div(Decimal numerator, Decimal denominator, {int scale = 10}) {
    if (denominator == Decimal.zero) return Decimal.zero;
    final rat = numerator.toRational() / denominator.toRational();
    return rationalToDecimal(rat, scale: scale);
  }

  static Decimal rationalToDecimal(Rational rational, {int scale = 10}) {
    return rational.toDecimal(scaleOnInfinitePrecision: scale + 4).round(scale: scale);
  }

  /// Normalized compact string representation without trailing fractional zeros
  /// (for canonical SQLite TEXT storage).
  static String toDbString(Decimal value) {
    if (value == Decimal.zero) return '0';
    return value.toString();
  }

  /// Compute exact percentage: ((part / whole) * 100) rounded to 2 decimals.
  static Decimal percent(Decimal part, Decimal whole) {
    if (whole == Decimal.zero) return Decimal.zero;
    return quantize(div(part * hundred, whole, scale: 4), 2);
  }

  static String formatCurrency(
    Decimal amount,
    String currencyCode, {
    bool showSign = false,
    bool privacyMode = false,
    bool compact = false,
  }) {
    final meta = Currencies.metaOf(currencyCode);
    if (privacyMode) {
      return '${meta.symbol}•••••';
    }
    final quantized = quantize(amount, meta.minorUnits);
    final isNeg = quantized < Decimal.zero;
    final absVal = quantized.abs();
    final sign = isNeg
        ? '-'
        : (showSign && quantized > Decimal.zero ? '+' : '');

    if (compact && absVal >= Decimal.fromInt(1000000)) {
      final millions = div(absVal, Decimal.fromInt(1000000), scale: 2);
      return '$sign${meta.symbol}${millions.toStringAsFixed(2)}M';
    }
    if (compact && absVal >= Decimal.fromInt(100000)) {
      final thousands = div(absVal, Decimal.fromInt(1000), scale: 1);
      return '$sign${meta.symbol}${thousands.toStringAsFixed(1)}K';
    }

    final fixed = absVal.toStringAsFixed(meta.minorUnits);
    final parts = fixed.split('.');
    final intFormatted = NumberFormat('#,##0', 'en_US')
        .format(BigInt.parse(parts[0]).toInt());
    if (parts.length == 2 && meta.minorUnits > 0) {
      return '$sign${meta.symbol}$intFormatted.${parts[1]}';
    }
    return '$sign${meta.symbol}$intFormatted';
  }

  static String formatQuantity(
    Decimal qty, {
    int maxDecimals = 8,
    bool privacyMode = false,
  }) {
    if (privacyMode) return '••••';
    if (qty == Decimal.zero) return '0';
    final rounded = quantize(qty, maxDecimals);
    var s = rounded.toString();
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      s = s.replaceFirst(RegExp(r'\.$'), '');
    }
    // Add thousands separators to integer part
    final isNeg = s.startsWith('-');
    final body = isNeg ? s.substring(1) : s;
    final parts = body.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    final result = parts.length == 2 ? '$intPart.${parts[1]}' : intPart;
    return isNeg ? '-$result' : result;
  }

  static String formatPercent(Decimal pct, {bool showSign = true}) {
    final q = quantize(pct, 2);
    final sign = showSign && q > Decimal.zero ? '+' : '';
    return '$sign${q.toStringAsFixed(2)}%';
  }
}
