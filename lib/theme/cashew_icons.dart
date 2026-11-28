import 'package:flutter/material.dart';

/// Curated Cashew PNG category/account icons bundled in assets/categories/.
class CashewIcons {
  static const List<String> all = [
    'investment.png',
    'charts.png',
    'bank.png',
    'crypto.png',
    'diamond.png',
    'coin.png',
    'dollar-coin.png',
    'safe-box.png',
    'wallet.png',
    'piggy-bank.png',
    'money-bag.png',
    'money-bag2.png',
    'cash-bill-dollar.png',
    'money.png',
    'briefcase.png',
    'credit-card.png',
    'cards.png',
    'calculator.png',
    'target.png',
    'trophy.png',
    'plant.png',
    'tree.png',
    'padlock.png',
    'price-tag.png',
    'internet-globe.png',
    'lightning-bolt.png',
    'house.png',
    'gift.png',
    'folder.png',
    'heart.png',
    'bill.png',
    'bills.png',
    'paper-bill.png',
    'clock.png',
  ];

  static String assetPath(String iconName) => 'assets/categories/$iconName';

  static Widget badge(
    String iconName, {
    required Color color,
    double size = 44,
    double iconScale = 0.56,
    double borderRadius = 14,
  }) {
    final safeIcon = all.contains(iconName) ? iconName : 'investment.png';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Image.asset(
        assetPath(safeIcon),
        width: size * iconScale,
        height: size * iconScale,
        errorBuilder: (_, __, ___) => Icon(
          Icons.account_balance_wallet_rounded,
          color: color,
          size: size * iconScale,
        ),
      ),
    );
  }
}
