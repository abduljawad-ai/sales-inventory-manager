import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import '../auth/auth_providers.dart';
import 'team_providers.dart';

/// Team (admin): add employees, turn access on/off, reset passwords.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final profilesAsync = ref.watch(teamProfilesProvider);
    final myId = ref.watch(authProfileProvider)?.id;

    Future<void> refresh() async {
      try {
        await ref.read(teamProfilesProvider.notifier).refresh();
      } catch (_) {}
    }

    Future<void> setAccess(AppProfile p, bool active) async {
      final l10n = AppLocalizations.of(context);
      if (!active) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.turnOffTitle),
            content: Text(l10n.turnOffBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancelButton),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: dialogContext.colors.error,
                  foregroundColor: dialogContext.colors.onError,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.turnOffConfirm),
              ),
            ],
          ),
        );
        if (ok != true || !context.mounted) return;
      }
      final messenger = ScaffoldMessenger.maybeOf(context);
      try {
        await ref
            .read(teamRepositoryProvider)
            .setActive(p.id, active);
        await refresh();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              active ? l10n.employeeTurnedOn : l10n.employeeTurnedOff,
            ),
          ),
        );
      } catch (e) {
        messenger?.showSnackBar(
          SnackBar(content: Text(friendlyError(e, l10n))),
        );
      }
    }

    Widget body;
    if (!profilesAsync.hasValue) {
      if (profilesAsync.hasError) {
        body = ErrorState(
          title: l10n.teamLoadFailed,
          message: friendlyError(profilesAsync.error!, l10n),
          onRetry: refresh,
          retryLabel: l10n.tryAgain,
        );
      } else {
        body = Center(
          child: Semantics(
            label: l10n.loading,
            child: const CircularProgressIndicator(),
          ),
        );
      }
    } else {
      final profiles = profilesAsync.requireValue;
      final employees = profiles.where((p) => !p.isAdmin).toList();
      final admins = profiles.where((p) => p.isAdmin).toList();
      final ordered = [...admins, ...employees];
      body = RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            ShopTokens.md,
            ShopTokens.md,
            ShopTokens.md,
            ShopTokens.section,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: ShopTokens.tapTarget,
                      child: FilledButton.icon(
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const _AddEmployeeDialog(),
                        ),
                        icon: const Icon(Icons.person_add_alt_1, size: 20),
                        label: Text(l10n.addEmployee),
                      ),
                    ),
                    const SizedBox(height: ShopTokens.lg),
                    if (ordered.isEmpty)
                      Text(
                        l10n.noEmployeesYet,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      )
                    else
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < ordered.length; i++) ...[
                              if (i > 0) const Divider(height: 1),
                              _ProfileRow(
                                profile: ordered[i],
                                isSelf: ordered[i].id == myId,
                                onResetPassword: () => showDialog<void>(
                                  context: context,
                                  builder: (_) => _ResetPasswordDialog(
                                    profile: ordered[i],
                                  ),
                                ),
                                onSetAccess: (active) =>
                                    setAccess(ordered[i], active),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: Column(
        children: [
          ContextualHeader(
            title: l10n.teamTitle,
            backLabel: l10n.backLabel,
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/more');
              }
            },
            trailing: const ThemeToggleButton(compact: true),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.profile,
    required this.isSelf,
    required this.onResetPassword,
    required this.onSetAccess,
  });

  final AppProfile profile;
  final bool isSelf;
  final VoidCallback onResetPassword;
  final ValueChanged<bool> onSetAccess;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShopTokens.md,
        vertical: ShopTokens.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials(profile.fullName),
              style: context.texts.labelMedium?.copyWith(
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(width: ShopTokens.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.fullName,
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      profile.username != null &&
                              profile.username!.isNotEmpty
                          ? '@${profile.username}'
                          : (profile.isAdmin
                                ? l10n.ownerLabel
                                : l10n.employeeLabel),
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    StatusBadge(
                      label: profile.isAdmin
                          ? l10n.ownerLabel
                          : l10n.employeeLabel,
                      tone: profile.isAdmin
                          ? StatusTone.primary
                          : StatusTone.neutral,
                    ),
                    StatusBadge(
                      label: profile.active
                          ? l10n.employeeActiveBadge
                          : l10n.employeeTurnedOffBadge,
                      tone: profile.active
                          ? StatusTone.success
                          : StatusTone.danger,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!profile.isAdmin) ...[
            const SizedBox(width: ShopTokens.xs),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.resetPasswordButton,
                  onPressed: onResetPassword,
                  icon: const Icon(Icons.lock_reset, size: 22),
                ),
                TextButton(
                  onPressed: () => onSetAccess(!profile.active),
                  style: TextButton.styleFrom(
                    foregroundColor: profile.active
                        ? colors.error
                        : colors.primary,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    profile.active
                        ? l10n.turnOffAccess
                        : l10n.turnOnAccess,
                    style: context.texts.labelSmall,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AddEmployeeDialog extends ConsumerStatefulWidget {
  const _AddEmployeeDialog();

  @override
  ConsumerState<_AddEmployeeDialog> createState() => _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends ConsumerState<_AddEmployeeDialog> {
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  String? _fullNameError;
  String? _usernameError;
  String? _passwordError;
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _usernameRe = RegExp(r'^[a-z0-9][a-z0-9._-]{1,29}$');

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final name = _fullName.text.trim();
    final username = _username.text.trim().toLowerCase();
    final password = _password.text;

    String? nameErr;
    String? userErr;
    String? passErr;
    if (name.isEmpty) nameErr = l10n.errFullNameRequired;
    if (username.isEmpty) {
      userErr = l10n.errUsernameInvalid;
    } else if (!_usernameRe.hasMatch(username)) {
      userErr = l10n.errUsernameInvalid;
    }
    if (password.isEmpty) {
      passErr = l10n.errPasswordRequired;
    } else if (password.length < 6) {
      passErr = l10n.errPasswordShort;
    }
    if (nameErr != null || userErr != null || passErr != null) {
      setState(() {
        _fullNameError = nameErr;
        _usernameError = userErr;
        _passwordError = passErr;
      });
      return;
    }

    setState(() {
      _busy = true;
      _fullNameError = null;
      _usernameError = null;
      _passwordError = null;
    });
    try {
      await ref
          .read(teamRepositoryProvider)
          .addEmployee(
            fullName: name,
            username: username,
            password: password,
          );
      try {
        await ref.read(teamProfilesProvider.notifier).refresh();
      } catch (_) {}
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.employeeAdded)));
    } catch (e) {
      if (!mounted) return;
      final message = _teamErrorMessage(e, l10n);
      setState(() {
        _busy = false;
        if (message == l10n.nameAlreadyUsed ||
            message.toLowerCase().contains('username')) {
          _usernameError = message;
        } else {
          _passwordError = null;
          _fullNameError = message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.addEmployeeTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _fullName,
              enabled: !_busy,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.fullNameLabel,
                errorText: _fullNameError,
              ),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _username,
              enabled: !_busy,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.usernameLabel,
                hintText: l10n.usernameHint,
                errorText: _usernameError,
              ),
            ),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _password,
              enabled: !_busy,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: l10n.passwordLabel,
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.addEmployee),
        ),
      ],
    );
  }
}

class _ResetPasswordDialog extends ConsumerStatefulWidget {
  const _ResetPasswordDialog({required this.profile});

  final AppProfile profile;

  @override
  ConsumerState<_ResetPasswordDialog> createState() =>
      _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends ConsumerState<_ResetPasswordDialog> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final password = _password.text;
    if (password.isEmpty) {
      setState(() => _error = l10n.errPasswordRequired);
      return;
    }
    if (password.length < 6) {
      setState(() => _error = l10n.errPasswordShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(teamRepositoryProvider)
          .resetPassword(
            username: (widget.profile.username ?? '').trim(),
            password: password,
          );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.passwordResetDone)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _teamErrorMessage(e, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.resetPasswordTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.resetPasswordBody(widget.profile.fullName)),
            const SizedBox(height: ShopTokens.md),
            TextField(
              controller: _password,
              enabled: !_busy,
              autofocus: true,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: l10n.newPasswordLabel,
                errorText: _error,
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? l10n.savingLabel : l10n.resetPasswordButton),
        ),
      ],
    );
  }
}

String _teamErrorMessage(Object error, AppLocalizations l10n) {
  if (error is FunctionException && error.details is Map) {
    final raw = (error.details as Map)['error'];
    if (raw is String && raw.trim().isNotEmpty) {
      final msg = raw.trim();
      if (msg.toLowerCase().contains('already used')) return l10n.nameAlreadyUsed;
      if (msg.toLowerCase().contains('not allowed')) {
        return l10n.somethingWentWrong;
      }
      return msg;
    }
  }
  return friendlyError(error, l10n);
}

String _initials(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length >= 2 && parts.last.isNotEmpty) {
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  return trimmed.substring(0, 1).toUpperCase();
}
