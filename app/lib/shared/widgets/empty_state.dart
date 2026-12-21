import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 26, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: ShopTokens.md),
              Text(
                title,
                style: context.texts.headlineMedium,
                textAlign: TextAlign.center,
              ),
              if (message != null && message!.trim().isNotEmpty) ...[
                const SizedBox(height: ShopTokens.xs),
                Text(
                  message!,
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: ShopTokens.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    this.message,
    this.onRetry,
    this.retryLabel,
  });

  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(ShopTokens.page),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(ShopTokens.radiusCard),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.error_outline,
                  size: 26,
                  color: colors.onErrorContainer,
                ),
              ),
              const SizedBox(height: ShopTokens.md),
              Text(
                title,
                style: context.texts.headlineMedium,
                textAlign: TextAlign.center,
              ),
              if (message != null && message!.trim().isNotEmpty) ...[
                const SizedBox(height: ShopTokens.xs),
                Text(
                  message!,
                  style: context.texts.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: ShopTokens.lg),
                OutlinedButton(
                  onPressed: onRetry,
                  child: Text(
                    retryLabel ??
                        AppLocalizations.of(context).tryAgain,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
