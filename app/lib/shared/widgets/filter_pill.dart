import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Fully rounded filter/category/payment pill used across Stock, Sell,
/// Add product and Checkout.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = selected ? colors.primary : colors.surfaceContainerLowest;
    final fg = selected ? colors.onPrimary : colors.onSurface;
    final minHeight = compact ? 36.0 : 40.0;

    return Material(
      color: bg,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 16,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style:
                      (compact
                              ? context.texts.labelSmall
                              : context.texts.labelMedium)
                          ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
