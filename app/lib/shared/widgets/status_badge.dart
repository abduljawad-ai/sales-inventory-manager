import 'package:flutter/material.dart';

import '../../core/theme.dart';

enum StatusTone { neutral, warning, danger, success, primary }

/// Pill status chip (`Low stock`, `Out of stock`, `Waiting for internet`, …).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final (bg, fg) = switch (tone) {
      StatusTone.warning => (shop.warningContainer, shop.onWarningContainer),
      StatusTone.danger => (colors.errorContainer, colors.onErrorContainer),
      StatusTone.success => (shop.successContainer, shop.onSuccessContainer),
      StatusTone.primary => (colors.primary, colors.onPrimary),
      StatusTone.neutral => (colors.surfaceContainer, colors.onSurfaceVariant),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
