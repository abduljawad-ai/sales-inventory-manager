import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Pill filter chip used in filter rows (uiv2 rounded-full chips).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
    this.tone = FilterPillTone.neutral,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool compact;
  final FilterPillTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shop = context.shopColors;
    final Color bg;
    final Color fg;
    if (selected) {
      bg = ShopTokens.brandBlue;
      fg = Colors.white;
    } else if (tone == FilterPillTone.danger) {
      bg = colors.errorContainer;
      fg = colors.onErrorContainer;
    } else if (tone == FilterPillTone.success) {
      bg = shop.successContainer;
      fg = shop.onSuccessContainer;
    } else {
      bg = colors.surfaceContainer;
      fg = colors.onSurfaceVariant;
    }
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(ShopTokens.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 28 : 30),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: compact ? 4 : 5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: fg),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: context.texts.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    height: 1.33,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum FilterPillTone { neutral, danger, success }
