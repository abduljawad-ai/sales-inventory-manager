import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';

/// Compact list/grid switch used on Stock (admin) and Sell (employee).
class ViewToggle extends StatelessWidget {
  const ViewToggle({
    super.key,
    required this.grid,
    required this.compact,
    required this.onChanged,
  });

  final bool grid;
  final bool compact;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    Widget button({
      required bool selected,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Tooltip(
          message: label,
          child: Material(
            color: selected
                ? colors.surfaceContainerHighest
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: 40,
                  minHeight: 40,
                  maxHeight: 40,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: selected
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 4),
                        Text(
                          label,
                          style: context.texts.labelMedium?.copyWith(
                            color: selected
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            selected: !grid,
            icon: Icons.view_list_outlined,
            label: l10n.viewList,
            onTap: () => onChanged(false),
          ),
          button(
            selected: grid,
            icon: Icons.grid_view_outlined,
            label: l10n.viewGrid,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}
