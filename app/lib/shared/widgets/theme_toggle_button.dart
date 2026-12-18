import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/theme_controller.dart';
import '../../l10n/gen/app_localizations.dart';

/// Compact square light/dark toggle used in the shell and contextual headers.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.watch(themeControllerProvider);
    final colors = context.colors;
    final size = compact ? 44.0 : 48.0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: isDark ? l10n.toggleLightMode : l10n.toggleDarkMode,
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: controller.toggle,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: compact ? 18 : 20,
              color: colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
