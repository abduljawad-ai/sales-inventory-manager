import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';

/// Account settings for any signed-in user: profile, change password, log out.
/// Opened as the employee Account tab or from More → Account settings (admin).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key, this.showBack = false});

  final bool showBack;

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts.last.isNotEmpty) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  Future<void> _changePassword(BuildContext context) async {
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (done == true && context.mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.passwordResetDone)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final profile =
        ref.watch(authProfileProvider) ??
        ref.read(authControllerProvider).profile;
    final auth = ref.read(authControllerProvider);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 600;
        final pad = compact ? 12.0 : ShopTokens.page;
        return ListView(
          padding: EdgeInsets.fromLTRB(
            pad,
            compact ? 12 : ShopTokens.page,
            pad,
            ShopTokens.section,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!showBack) ...[
                      PageHeader(
                        title: l10n.accountTitle,
                        subtitle: l10n.accountSubtitle,
                        trailing: const ThemeToggleButton(compact: true),
                      ),
                      const SizedBox(height: ShopTokens.lg),
                    ],
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(ShopTokens.lg),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                _initials(profile?.fullName ?? ''),
                                style: context.texts.titleMedium?.copyWith(
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: ShopTokens.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile?.fullName ?? '',
                                    style: context.texts.titleLarge,
                                  ),
                                  if (profile?.username != null &&
                                      profile!.username!.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      '@${profile.username}',
                                      style: context.texts.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: ShopTokens.sm),
                                  StatusBadge(
                                    label: (profile?.isAdmin ?? false)
                                        ? l10n.ownerLabel
                                        : l10n.employeeLabel,
                                    tone: (profile?.isAdmin ?? false)
                                        ? StatusTone.primary
                                        : StatusTone.neutral,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.xl),
                    Text(
                      l10n.accountSecurityTitle,
                      style: context.texts.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: ShopTokens.sm),
                    Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(
                              ShopTokens.radiusControl,
                            ),
                          ),
                          child: Icon(
                            Icons.lock_reset,
                            size: 20,
                            color: colors.primary,
                          ),
                        ),
                        title: Text(
                          l10n.changePasswordTitle,
                          style: context.texts.titleMedium,
                        ),
                        subtitle: Text(
                          l10n.changePasswordHelp,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                        onTap: () => _changePassword(context),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.section),
                    SizedBox(
                      height: ShopTokens.tapTarget,
                      child: OutlinedButton.icon(
                        onPressed: () => auth.signOut(),
                        icon: const Icon(Icons.logout, size: 18),
                        label: Text(l10n.logout),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.error,
                          side: BorderSide(color: colors.outlineVariant),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );

    if (!showBack) {
      return Scaffold(backgroundColor: colors.surface, body: content);
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.accountTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                final isAdmin =
                    (ref.read(authProfileProvider) ??
                            ref.read(authControllerProvider).profile)
                        ?.isAdmin ??
                    false;
                context.go(isAdmin ? '/more' : '/sell');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError;
  String? _confirmError;
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final password = _password.text;
    final confirm = _confirm.text;

    String? passwordErr;
    String? confirmErr;
    if (password.isEmpty) {
      passwordErr = l10n.errPasswordRequired;
    } else if (password.length < 6) {
      passwordErr = l10n.errPasswordShort;
    }
    if (confirm.isEmpty) {
      confirmErr = l10n.errPasswordRequired;
    } else if (password != confirm) {
      confirmErr = l10n.passwordMismatch;
    }
    if (passwordErr != null || confirmErr != null) {
      setState(() {
        _passwordError = passwordErr;
        _confirmError = confirmErr;
      });
      return;
    }

    setState(() {
      _busy = true;
      _passwordError = null;
      _confirmError = null;
    });
    final result = await ref
        .read(authControllerProvider)
        .changePassword(password);
    if (!mounted) return;
    if (result == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _passwordError = switch (result) {
        PasswordChangeError.weak => l10n.errPasswordShort,
        PasswordChangeError.noInternet => l10n.noInternetTryAgain,
        PasswordChangeError.problem => l10n.passwordChangeFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.changePasswordTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.changePasswordHelp,
              style: context.texts.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _password,
              enabled: !_busy,
              autofocus: true,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.newPasswordLabel,
                errorText: _passwordError,
                suffixIcon: IconButton(
                  tooltip: _showPassword
                      ? l10n.hidePassword
                      : l10n.showPassword,
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: _busy
                      ? null
                      : () => setState(() => _showPassword = !_showPassword),
                ),
              ),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _confirm,
              enabled: !_busy,
              obscureText: !_showPassword,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.confirmPasswordLabel,
                errorText: _confirmError,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            _busy ? l10n.savingLabel : l10n.changePasswordButton,
          ),
        ),
      ],
    );
  }
}
