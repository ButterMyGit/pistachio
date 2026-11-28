import 'package:flutter/material.dart';

/// Color helpers adapted from Cashew (GPL-3.0) so Pistachio matches Cashew's
/// signature Material You + soft-pastel aesthetic in Light, Dark, and AMOLED modes.
Color lightenPastel(Color color, {double amount = 0.1}) {
  return Color.alphaBlend(
    Colors.white.withValues(alpha: amount.clamp(0.0, 1.0)),
    color,
  );
}

Color darkenPastel(Color color, {double amount = 0.1}) {
  return Color.alphaBlend(
    Colors.black.withValues(alpha: amount.clamp(0.0, 1.0)),
    color,
  );
}

Color dynamicPastel(
  BuildContext context,
  Color color, {
  double amount = 0.1,
  bool inverse = false,
  double? amountLight,
  double? amountDark,
}) {
  final lightAmt = (amountLight ?? amount).clamp(0.0, 1.0);
  final darkAmt = (amountDark ?? amount).clamp(0.0, 1.0);
  final isLight = Theme.of(context).brightness == Brightness.light;
  if (inverse) {
    return isLight
        ? darkenPastel(color, amount: darkAmt)
        : lightenPastel(color, amount: lightAmt);
  }
  return isLight
      ? lightenPastel(color, amount: lightAmt)
      : darkenPastel(color, amount: darkAmt);
}

/// Pistachio + Cashew selectable accent palette.
class PistachioPalettes {
  static const Color pistachioGreen = Color(0xFF63A355);
  static const List<Color> accentColors = [
    Color(0xFF63A355), // Pistachio Green
    Color(0xFF26A69A), // Teal / Mint
    Color(0xFF26C6DA), // Cyan
    Color(0xFF42A5F5), // Cashew Blue
    Color(0xFF5C6BC0), // Indigo
    Color(0xFF7E57C2), // Deep Purple
    Color(0xFFAB47BC), // Purple
    Color(0xFFEF5350), // Coral Red
    Color(0xFFFFA726), // Warm Orange
    Color(0xFFD4AF37), // Gold
    Color(0xFF8D6E63), // Earth Brown
    Color(0xFF78909C), // Blue Grey
  ];

  static const List<Color> chartColors = [
    Color(0xFF59A849),
    Color(0xFF42A5F5),
    Color(0xFFAB47BC),
    Color(0xFFFFA726),
    Color(0xFF26A69A),
    Color(0xFFEF5350),
    Color(0xFF5C6BC0),
    Color(0xFFD4AF37),
    Color(0xFF26C6DA),
    Color(0xFF8D6E63),
    Color(0xFFEC407A),
    Color(0xFF78909C),
  ];
}

class PistachioColors extends ThemeExtension<PistachioColors> {
  const PistachioColors({
    required this.gain,
    required this.loss,
    required this.upcoming,
    required this.overdue,
    required this.warning,
    required this.gold,
    required this.cardSurface,
    required this.softSurface,
    required this.divider,
    required this.textMuted,
    required this.navBarBg,
  });

  final Color gain;
  final Color loss;
  final Color upcoming;
  final Color overdue;
  final Color warning;
  final Color gold;
  final Color cardSurface;
  final Color softSurface;
  final Color divider;
  final Color textMuted;
  final Color navBarBg;

  static PistachioColors of(BuildContext context) {
    return Theme.of(context).extension<PistachioColors>()!;
  }

  @override
  PistachioColors copyWith({
    Color? gain,
    Color? loss,
    Color? upcoming,
    Color? overdue,
    Color? warning,
    Color? gold,
    Color? cardSurface,
    Color? softSurface,
    Color? divider,
    Color? textMuted,
    Color? navBarBg,
  }) {
    return PistachioColors(
      gain: gain ?? this.gain,
      loss: loss ?? this.loss,
      upcoming: upcoming ?? this.upcoming,
      overdue: overdue ?? this.overdue,
      warning: warning ?? this.warning,
      gold: gold ?? this.gold,
      cardSurface: cardSurface ?? this.cardSurface,
      softSurface: softSurface ?? this.softSurface,
      divider: divider ?? this.divider,
      textMuted: textMuted ?? this.textMuted,
      navBarBg: navBarBg ?? this.navBarBg,
    );
  }

  @override
  PistachioColors lerp(ThemeExtension<PistachioColors>? other, double t) {
    if (other is! PistachioColors) return this;
    return PistachioColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      upcoming: Color.lerp(upcoming, other.upcoming, t)!,
      overdue: Color.lerp(overdue, other.overdue, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      softSurface: Color.lerp(softSurface, other.softSurface, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
    );
  }
}

class CashewThemeBuilder {
  static ThemeData build({
    required Brightness brightness,
    required Color accentColor,
    bool materialYou = true,
    bool amoledDark = false,
    ColorScheme? dynamicScheme,
  }) {
    final isLight = brightness == Brightness.light;
    final baseScheme = dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: accentColor,
          brightness: brightness,
        );

    final scaffoldBg = isLight
        ? (materialYou
            ? lightenPastel(baseScheme.primary, amount: 0.93)
            : const Color(0xFFF8F9FA))
        : (amoledDark
            ? Colors.black
            : (materialYou
                ? darkenPastel(baseScheme.primary, amount: 0.92)
                : const Color(0xFF101113)));

    final cardSurface = isLight
        ? (materialYou
            ? lightenPastel(baseScheme.secondaryContainer, amount: 0.42)
            : Colors.white)
        : (amoledDark
            ? const Color(0xFF121316)
            : (materialYou
                ? darkenPastel(baseScheme.secondaryContainer, amount: 0.62)
                : const Color(0xFF1C1E22)));

    final softSurface = isLight
        ? lightenPastel(baseScheme.primary, amount: 0.86)
        : (amoledDark
            ? const Color(0xFF1A1C20)
            : darkenPastel(baseScheme.primary, amount: 0.82));

    final navBarBg = isLight
        ? lightenPastel(baseScheme.secondaryContainer, amount: 0.4)
        : (amoledDark
            ? const Color(0xFF0A0A0C)
            : darkenPastel(baseScheme.secondaryContainer, amount: 0.55));

    final ext = PistachioColors(
      gain: isLight ? const Color(0xFF59A849) : const Color(0xFF62CA77),
      loss: isLight ? const Color(0xFFCA5A5A) : const Color(0xFFDA7272),
      upcoming: isLight ? const Color(0xFF58A4C2) : const Color(0xFF7DB6CC),
      overdue: isLight ? const Color(0xFF6577E0) : const Color(0xFF8395FF),
      warning: isLight ? const Color(0xFFCA995A) : const Color(0xFFDA9C72),
      gold: const Color(0xFFD4AF37),
      cardSurface: cardSurface,
      softSurface: softSurface,
      divider: isLight ? const Color(0x12000000) : const Color(0x18FFFFFF),
      textMuted: isLight
          ? Colors.black.withValues(alpha: 0.52)
          : Colors.white.withValues(alpha: 0.55),
      navBarBg: navBarBg,
    );

    final colorScheme = baseScheme.copyWith(
      surface: scaffoldBg,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      fontFamily: 'Avenir',
      fontFamilyFallback: const ['Inter', 'Roboto'],
      extensions: [ext],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Avenir',
          fontWeight: FontWeight.w700,
          fontSize: 22,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: softSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Avenir',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide.none,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBarBg,
        indicatorColor: colorScheme.primary.withValues(alpha: isLight ? 0.18 : 0.28),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
