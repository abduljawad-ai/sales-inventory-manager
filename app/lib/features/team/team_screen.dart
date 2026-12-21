import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import 'team_providers.dart';

/// Employees (uiv2): staff KPIs and directory with add/disable/reset actions.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final profilesAsync = ref.watch(teamProfilesProvider);
    final todayStats =
        ref.watch(teamTodaySalesProvider).value ??
        const <String, TeamTodayStat>{};
    final myId = ref.watch(authProfileProvider)?.id;

    Future<void> refresh() async {
      try {
        await ref.read(teamProfilesProvider.notifier).refresh();
      } catch (_) {}
      ref.invalidate(teamTodaySalesProvider);
    }

    Future<void> setAccess(AppProfile p, bool active) async {
      if (!requireOnline(context, ref)) return;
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
        await ref.read(teamRepositoryProvider).setActive(p.id, active);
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
          SnackBar(content: Text(setupError(e, l10n))),
        );
      }
    }

    if (!profilesAsync.hasValue) {
      if (profilesAsync.hasError) {
        return ErrorState(
          title: l10n.teamLoadFailed,
          message: friendlyError(profilesAsync.error!, l10n),
          onRetry: refresh,
          retryLabel: l10n.tryAgain,
        );
      }
      return Center(
        child: Semantics(
          label: l10n.loading,
          child: const CircularProgressIndicator(),
        ),
      );
    }

    final profiles = profilesAsync.requireValue;
    final ordered = [
      ...profiles.where((p) => p.isAdmin),
      ...profiles.where((p) => !p.isAdmin),
    ];
    final staff = profiles.where((p) => !p.isAdmin).toList();
    final activeStaff = staff.where((p) => p.active).length;
    final totalItems = staff.fold<int>(
      0,
      (sum, p) => sum + (todayStats[p.id]?.items ?? 0),
    );
    final totalSales = staff.fold<double>(
      0,
      (sum, p) => sum + (todayStats[p.id]?.total ?? 0),
    );
    final totalOrders = staff.fold<int>(
      0,
      (sum, p) => sum + (todayStats[p.id]?.orders ?? 0),
    );
    AppProfile? top;
    var topTotal = -1.0;
    for (final p in profiles) {
      final total = todayStats[p.id]?.total ?? 0;
      if (total > topTotal) {
        topTotal = total;
        top = p;
      }
    }
    final hasTop = top != null && topTotal > 0;
    final avg = staff.isEmpty ? 0.0 : totalSales / staff.length;
    final topItems = hasTop ? (todayStats[top.id]?.items ?? 0) : 0;

    final header = V2PageHeader(
      title: l10n.navEmployees,
      subtitle: l10n.employeesSubtitle,
      actions: [
        V2Button(
          label: l10n.addStaffButton,
          icon: Icons.person_add_alt_1,
          variant: V2ButtonVariant.primary,
          small: !isWide,
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const _AddEmployeeDialog(),
          ),
        ),
      ],
    );

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.activeStaff,
        value: '$activeStaff',
        brand: true,
        compact: !isWide,
        icon: Icons.group_outlined,
        footer: Text(l10n.registeredAccounts(profiles.length)),
      ),
      V2KpiCard(
        title: l10n.topPerformer,
        value: hasTop ? top.fullName : '—',
        compact: !isWide,
        icon: Icons.emoji_events_outlined,
        tone: V2Tone.success,
        footer: Text(
          hasTop
              ? l10n.topPerformerSummary(formatMoney(topTotal), topItems)
              : l10n.noTopPerformer,
        ),
      ),
      V2KpiCard(
        title: l10n.totalItemsSold,
        value: l10n.unitsCountShort(totalItems),
        compact: !isWide,
        icon: Icons.inventory_2_outlined,
        tone: V2Tone.primary,
        footer: Text(l10n.salesCount(totalOrders)),
      ),
      V2KpiCard(
        title: l10n.avgPerStaff,
        value: formatMoney(avg),
        compact: !isWide,
        icon: Icons.insights_outlined,
        tone: V2Tone.warning,
        footer: Text(l10n.dailySalesAverage),
      ),
    ];

    Widget manageButton(AppProfile p) {
      return PopupMenuButton<String>(
        tooltip: l10n.manageButton,
        color: colors.surfaceContainerLowest,
        onSelected: (value) {
          if (value == 'reset') {
            showDialog<void>(
              context: context,
              builder: (_) => _ResetPasswordDialog(profile: p),
            );
          } else if (value == 'toggle') {
            setAccess(p, !p.active);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem<String>(
            value: 'reset',
            height: 36,
            child: Text(
              l10n.resetPasswordButton,
              style: context.texts.bodySmall,
            ),
          ),
          PopupMenuItem<String>(
            value: 'toggle',
            height: 36,
            child: Text(
              p.active ? l10n.turnOffAccess : l10n.turnOnAccess,
              style: context.texts.bodySmall?.copyWith(
                color: p.active ? colors.error : colors.primary,
              ),
            ),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.manageButton,
                style: context.texts.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.expand_more, size: 14, color: colors.primary),
            ],
          ),
        ),
      );
    }

    final directory = V2Card(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isWide ? 16 : 12,
              12,
              isWide ? 16 : 12,
              12,
            ),
            child: Text(l10n.staffDirectory, style: context.texts.titleMedium),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (ordered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.noEmployeesYet,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            )
          else if (isWide) ...[
            V2TableScroll(
              minWidth: 860,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: colors.surfaceContainerLow,
                    child: Row(
                      children: [
                        V2Th(l10n.colEmployee, width: 230),
                        V2Th(l10n.colRole, width: 110),
                        V2Th(l10n.colTerminal, width: 92),
                        V2Th(
                          l10n.colItemsSold,
                          width: 96,
                          align: TextAlign.right,
                        ),
                        V2Th(
                          l10n.colTodaysSales,
                          width: 116,
                          align: TextAlign.right,
                        ),
                        V2Th(l10n.colStatus, width: 96),
                        V2Th(l10n.colAction, width: 96, align: TextAlign.right),
                      ],
                    ),
                  ),
                  for (var i = 0; i < ordered.length; i++) ...[
                    Divider(height: 1, color: colors.outlineVariant),
                    _StaffRow(
                      profile: ordered[i],
                      stat: todayStats[ordered[i].id],
                      isSelf: ordered[i].id == myId,
                      manage: ordered[i].isAdmin
                          ? null
                          : manageButton(ordered[i]),
                    ),
                  ],
                ],
              ),
            ),
          ] else
            for (var i = 0; i < ordered.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              _StaffMobileRow(
                profile: ordered[i],
                stat: todayStats[ordered[i].id],
                manage: ordered[i].isAdmin ? null : manageButton(ordered[i]),
              ),
            ],
        ],
      ),
    );

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 12,
          isWide ? 16 : 24,
        ),
        children: [
          header,
          SizedBox(height: isWide ? 16 : 10),
          V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
          SizedBox(height: isWide ? 16 : 10),
          directory,
        ],
      ),
    );
  }
}

class _StaffRow extends StatelessWidget {
  const _StaffRow({
    required this.profile,
    required this.stat,
    required this.isSelf,
    required this.manage,
  });

  final AppProfile profile;
  final TeamTodayStat? stat;
  final bool isSelf;
  final Widget? manage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          V2Td(
            Row(
              children: [
                V2Avatar(name: profile.fullName, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge,
                      ),
                      if (profile.username != null &&
                          profile.username!.isNotEmpty)
                        Text(
                          '@${profile.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelMedium?.copyWith(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            width: 230,
          ),
          V2Td(
            V2CellText(
              profile.isAdmin ? l10n.ownerLabel : l10n.roleStaffLabel,
              color: colors.onSurfaceVariant,
            ),
            width: 110,
          ),
          V2Td(
            V2CellText(
              profile.isAdmin ? '—' : 'POS-01',
              mono: true,
              color: colors.onSurfaceVariant,
            ),
            width: 92,
          ),
          V2Td(
            V2CellText('${stat?.items ?? 0}', align: TextAlign.right),
            width: 96,
          ),
          V2Td(
            V2CellText(
              formatMoney(stat?.total ?? 0),
              align: TextAlign.right,
              bold: true,
            ),
            width: 116,
          ),
          V2Td(
            Align(
              alignment: Alignment.centerLeft,
              child: V2Chip(
                label: profile.active
                    ? l10n.employeeActiveBadge
                    : l10n.employeeTurnedOffBadge,
                tone: profile.active ? V2Tone.success : V2Tone.danger,
                outlined: false,
                dense: true,
              ),
            ),
            width: 96,
          ),
          V2Td(
            Align(
              alignment: Alignment.centerRight,
              child: manage ?? const SizedBox.shrink(),
            ),
            width: 96,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          ),
        ],
      ),
    );
  }
}

class _StaffMobileRow extends StatelessWidget {
  const _StaffMobileRow({
    required this.profile,
    required this.stat,
    required this.manage,
  });

  final AppProfile profile;
  final TeamTodayStat? stat;
  final Widget? manage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          V2Avatar(name: profile.fullName, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge,
                      ),
                    ),
                    const SizedBox(width: 6),
                    V2Chip(
                      label: profile.active
                          ? l10n.employeeActiveBadge
                          : l10n.employeeTurnedOffBadge,
                      tone: profile.active ? V2Tone.success : V2Tone.danger,
                      outlined: false,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.isAdmin ? l10n.ownerLabel : l10n.roleStaffLabel} · ${stat?.items ?? 0} ${l10n.colItemsSold.toLowerCase()} · ${formatMoney(stat?.total ?? 0)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(
                    fontSize: 11,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (manage != null) ...[const SizedBox(width: 8), manage!],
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
    if (!requireOnline(context, ref)) return;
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
          .addEmployee(fullName: name, username: username, password: password);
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
    if (!requireOnline(context, ref)) return;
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
      if (msg.toLowerCase().contains('already used')) {
        return l10n.nameAlreadyUsed;
      }
      if (msg.toLowerCase().contains('not allowed')) {
        return l10n.somethingWentWrong;
      }
      return msg;
    }
  }
  return setupError(error, l10n);
}
