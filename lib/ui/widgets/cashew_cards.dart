import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:pistachio/core/money.dart';
import 'package:pistachio/theme/cashew_icons.dart';
import 'package:pistachio/theme/cashew_theme.dart';

class CashewCard extends StatelessWidget {
  const CashewCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
    this.borderRadius = 20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final bg = color ?? pColors.cardSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(borderRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          decoration: borderColor != null
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  border: Border.all(color: borderColor!, width: 1.5),
                )
              : null,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class CashewSectionHeader extends StatelessWidget {
  const CashewSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class CashewPill extends StatelessWidget {
  const CashewPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 12 : 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 11 : 12,
            ),
          ),
        ],
      ),
    );
  }
}

class GainLossBadge extends StatelessWidget {
  const GainLossBadge({
    super.key,
    required this.amountBase,
    required this.currency,
    this.percent,
    this.privacyMode = false,
    this.compact = false,
  });

  final Decimal amountBase;
  final String currency;
  final Decimal? percent;
  final bool privacyMode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    final isNeg = amountBase < Decimal.zero;
    final color = isNeg ? pColors.loss : pColors.gain;
    final amtText = DecimalUtils.formatCurrency(
      amountBase,
      currency,
      showSign: true,
      privacyMode: privacyMode,
    );
    final pctText = percent != null
        ? ' (${DecimalUtils.formatPercent(percent!)})'
        : '';

    return CashewPill(
      label: '$amtText$pctText',
      color: color,
      icon: isNeg ? Icons.trending_down_rounded : Icons.trending_up_rounded,
      compact: compact,
    );
  }
}

class CategoryChipBadge extends StatelessWidget {
  const CategoryChipBadge({
    super.key,
    required this.name,
    required this.iconName,
    required this.color,
    this.selected = false,
    this.onTap,
  });

  final String name;
  final String iconName;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.25) : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              CashewIcons.assetPath(iconName),
              width: 16,
              height: 16,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.label_rounded, size: 15, color: color),
            ),
            const SizedBox(width: 6),
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.iconName,
    required this.title,
    required this.subtitle,
    this.buttonLabel,
    this.onButtonTap,
  });

  final String iconName;
  final String title;
  final String subtitle;
  final String? buttonLabel;
  final VoidCallback? onButtonTap;

  @override
  Widget build(BuildContext context) {
    final pColors = PistachioColors.of(context);
    return CashewCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CashewIcons.badge(
            iconName,
            color: Theme.of(context).colorScheme.primary,
            size: 64,
            borderRadius: 20,
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(color: pColors.textMuted, fontSize: 13.5),
            textAlign: TextAlign.center,
          ),
          if (buttonLabel != null && onButtonTap != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onButtonTap,
              icon: const Icon(Icons.add_rounded),
              label: Text(buttonLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
