import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'auth_providers.dart';

/// Shown when the owner has turned this account off.
class TurnedOffScreen extends ConsumerWidget {
  const TurnedOffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(ShopTokens.page),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.block_outlined, size: 56, color: colors.error),
                  const SizedBox(height: ShopTokens.lg),
                  Text(
                    l10n.accountTurnedOff,
                    style: context.texts.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: ShopTokens.xl),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(authControllerProvider).signOut(),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(l10n.backToSignIn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
