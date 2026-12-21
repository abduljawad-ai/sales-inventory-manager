import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme.dart';
import '../../core/offline_actions.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';
import '../auth/auth_providers.dart';
import '../notifications/windows_startup.dart';
import 'update_check.dart';

/// More (uiv2): shop tools, app info, update check and sign out.
class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  late final Future<String> _version = _loadVersion();
  bool _checkingUpdate = false;
  bool? _startWithWindows;

  @override
  void initState() {
    super.initState();
    if (supportsStartWithWindows) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final current = await isStartWithWindows();
        if (mounted) setState(() => _startWithWindows = current);
      });
    }
  }

  Future<void> _toggleStartWithWindows(bool enabled) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _startWithWindows = enabled);
    final ok = await setStartWithWindows(enabled);
    if (!mounted) return;
    if (!ok) {
      setState(() => _startWithWindows = !enabled);
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.startWithWindowsFailed)),
      );
      return;
    }
    setState(() => _startWithWindows = enabled);
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.startWithWindowsSaved)),
    );
  }

  Future<String> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '—';
    }
  }

  Future<void> _checkUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      await checkForUpdates(context, ref);
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;
    final auth = ref.read(authControllerProvider);
    final profile = auth.profile;

    Widget tile({
      required IconData icon,
      required String title,
      String? subtitle,
      required VoidCallback? onTap,
      Widget? trailing,
    }) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          hoverColor: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: colors.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.labelLarge,
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.labelMedium?.copyWith(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing
                else if (onTap != null)
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Widget sectionCard(List<Widget> children) {
      return V2Card(
        padding: EdgeInsets.zero,
        clip: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outlineVariant),
              children[i],
            ],
          ],
        ),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        V2PageHeader(title: l10n.moreTitle, subtitle: l10n.moreAccountHelp),
        SizedBox(height: isWide ? 16 : 10),
        if (profile != null)
          V2Card(
            child: Row(
              children: [
                V2Avatar(name: profile.fullName, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile.isAdmin
                            ? l10n.ownerAdminLabel
                            : l10n.counterLabel,
                        style: context.texts.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                V2Chip(
                  label: profile.isAdmin
                      ? l10n.roleAdminLabel
                      : l10n.roleEmployeePosLabel,
                  tone: V2Tone.primary,
                  outlined: false,
                  dense: true,
                ),
              ],
            ),
          ),
        SizedBox(height: isWide ? 16 : 10),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.accountTitle,
                style: context.texts.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        sectionCard([
          tile(
            icon: Icons.manage_accounts_outlined,
            title: l10n.accountSettingsTitle,
            subtitle: l10n.moreAccountTileHelp,
            onTap: () => context.push('/account-settings'),
          ),
        ]),
        SizedBox(height: isWide ? 16 : 10),
        Text(
          l10n.moreToolsTitle,
          style: context.texts.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        sectionCard([
          tile(
            icon: Icons.group_outlined,
            title: l10n.navEmployees,
            subtitle: l10n.moreTeamHelp,
            onTap: () => context.push('/more/team'),
          ),
          tile(
            icon: Icons.download_outlined,
            title: l10n.exportTitle,
            subtitle: l10n.moreExportHelp,
            onTap: () => context.push('/more/export'),
          ),
        ]),
        SizedBox(height: isWide ? 16 : 10),
        Text(
          l10n.moreAppTitle,
          style: context.texts.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        sectionCard([
          FutureBuilder<String>(
            future: _version,
            builder: (context, snapshot) => tile(
              icon: Icons.info_outline,
              title: l10n.versionLabel,
              subtitle: l10n.brandName,
              onTap: null,
              trailing: Text(
                snapshot.data ?? l10n.loading,
                style: ShopTheme.mono(context, color: colors.onSurfaceVariant),
              ),
            ),
          ),
          tile(
            icon: Icons.system_update_alt,
            title: l10n.checkForUpdate,
            subtitle: _checkingUpdate ? l10n.checkingForUpdate : null,
            onTap: _checkingUpdate ? null : _checkUpdate,
            trailing: _checkingUpdate
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
          if (supportsStartWithWindows)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.power_settings_new,
                      size: 18,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.startWithWindows,
                          style: context.texts.labelLarge,
                        ),
                        Text(
                          l10n.startWithWindowsHelp,
                          style: context.texts.labelMedium?.copyWith(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _startWithWindows ?? false,
                    onChanged: _startWithWindows == null
                        ? null
                        : _toggleStartWithWindows,
                  ),
                ],
              ),
            ),
        ]),
        const SizedBox(height: 16),
        V2Button(
          label: l10n.logout,
          icon: Icons.logout,
          variant: V2ButtonVariant.danger,
          expand: true,
          onPressed: () => signOutWithOutboxGuard(context, ref),
        ),
      ],
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isWide ? 16 : 12,
        isWide ? 16 : 12,
        isWide ? 16 : 12,
        isWide ? 16 : 24,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: content,
          ),
        ),
      ],
    );
  }
}
