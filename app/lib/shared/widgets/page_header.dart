import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// Page-level heading used at the top of the workspace on each screen.
/// Headline is 28px on Windows and 22px on Android (design system rules).
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final isWide = context.isWide;
    final titleStyle = isWide
        ? context.texts.headlineLarge
        : context.texts.headlineMedium;
    final subStyle = isWide
        ? context.texts.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          )
        : context.texts.labelSmall;

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[leading!, const SizedBox(height: 2)],
        Text(title, style: titleStyle),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: subStyle),
        ],
      ],
    );

    if (trailing == null) return textBlock;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: textBlock),
        const SizedBox(width: ShopTokens.sm),
        trailing!,
      ],
    );
  }
}

/// Contextual top bar for nested screens (Add product, Product detail, Sale
/// detail): back action + title/actions on the app surface.
class ContextualHeader extends StatelessWidget {
  const ContextualHeader({
    super.key,
    this.backLabel,
    this.onBack,
    required this.title,
    this.trailing,
    this.showThemeToggle = true,
  });

  final String? backLabel;
  final VoidCallback? onBack;
  final String title;
  final Widget? trailing;
  final bool showThemeToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isWide = context.isWide;
    final hasBack = onBack != null;

    final row = Row(
      children: [
        if (hasBack)
          TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, size: 20),
            label: Text(backLabel ?? ''),
            style: TextButton.styleFrom(
              foregroundColor: colors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(44, 44),
            ),
          ),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: isWide
                ? context.texts.titleLarge
                : context.texts.titleMedium,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );

    if (!isWide) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(bottom: false, child: row),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ShopTokens.page,
        ShopTokens.lg,
        ShopTokens.page,
        0,
      ),
      child: row,
    );
  }
}
