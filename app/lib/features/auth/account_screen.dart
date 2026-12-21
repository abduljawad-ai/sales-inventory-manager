import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../../shared/widgets/v2_ui.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';

/// Account settings for any signed-in user: profile, change password, log out.
/// Opened as the employee Account tab or from More → Account settings (admin).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key, this.showBack = false});

  final bool showBack;

  Future<void> _changePassword(BuildContext context) async {
    // The widget's ref is read from the enclosing build via the dialog guard.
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
    final isWide = context.isWide;
    final profile =
        ref.watch(authProfileProvider) ??
        ref.read(authControllerProvider).profile;
    final isAdmin = profile?.isAdmin ?? false;

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(isAdmin ? '/more' : '/sell');
      }
    }

    final header = V2PageHeader(
      leading: showBack
          ? Align(
              alignment: Alignment.centerLeft,
              child: V2Link(label: l10n.backLabel, onTap: goBack),
            )
          : null,
      title: l10n.accountTitle,
      subtitle: l10n.accountSubtitle,
      actions: const [ThemeToggleButton(compact: true)],
    );

    final profileCard = V2Card(
      child: Row(
        children: [
          V2Avatar(name: profile?.fullName ?? '', size: 52, primary: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  profile?.fullName ?? '',
                  style: context.texts.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (profile?.username != null &&
                    profile!.username!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '@${profile.username}',
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                V2Chip(
                  label: isAdmin ? l10n.ownerLabel : l10n.employeeLabel,
                  tone: isAdmin ? V2Tone.primary : V2Tone.neutral,
                  dense: true,
                  outlined: !isAdmin,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final securityCard = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
            ),
            child: Icon(Icons.lock_reset, size: 20, color: colors.primary),
          ),
          title: Text(
            l10n.changePasswordTitle,
            style: context.texts.titleSmall,
          ),
          subtitle: Text(
            l10n.changePasswordHelp,
            style: context.texts.labelMedium?.copyWith(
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
    );

    final content = ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 16 : 12,
        isWide ? 16 : 12,
        isWide ? 16 : 12,
        24,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                SizedBox(height: isWide ? 16 : 12),
                profileCard,
                const SizedBox(height: 16),
                V2SectionHeading(title: l10n.accountSecurityTitle),
                const SizedBox(height: 8),
                securityCard,
                const SizedBox(height: 20),
                SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        signOutWithOutboxGuard(context, ref),
                    icon: const Icon(Icons.logout, size: 18),
                    label: Text(l10n.logout),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.outlineVariant),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          ShopTokens.radiusControl,
                        ),
                      ),
                      textStyle: context.texts.labelLarge,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(backgroundColor: colors.surface, body: content);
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
    if (!requireOnline(context, ref)) return;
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
        PasswordChangeError.noInternet => l10n.offlineOnlineOnly,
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
          child: Text(_busy ? l10n.savingLabel : l10n.changePasswordButton),
        ),
      ],
    );
  }
}
