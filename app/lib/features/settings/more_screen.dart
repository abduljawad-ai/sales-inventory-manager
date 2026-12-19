import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';
import '../notifications/windows_startup.dart';
import 'update_check.dart';

/// More tab (admin): Team, Settings, Export, app version + update check.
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

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts.last.isNotEmpty) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final auth = ref.read(authControllerProvider);
    final profile = auth.profile;

    Widget toolTile({
      required IconData icon,
      required String title,
      required String subtitle,
      required String route,
    }) {
      return ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(ShopTokens.radiusControl),
          ),
          child: Icon(icon, size: 20, color: colors.primary),
        ),
        title: Text(title, style: context.texts.titleMedium),
        subtitle: Text(
          subtitle,
          style: context.texts.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: 20,
          color: colors.onSurfaceVariant,
        ),
        onTap: () => context.push(route),
      );
    }

    return Scaffold(
      backgroundColor: colors.surface,
      body: LayoutBuilder(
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
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.moreTitle,
                        style: compact
                            ? context.texts.headlineMedium
                            : context.texts.headlineLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.moreAccountHelp,
                        style: compact
                            ? context.texts.labelSmall
                            : context.texts.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                      ),
                      const SizedBox(height: ShopTokens.lg),
                      if (profile != null)
                        Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.all(ShopTokens.lg),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: colors.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    _initials(profile.fullName),
                                    style: context.texts.labelLarge?.copyWith(
                                      color: colors.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: ShopTokens.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.fullName,
                                        style: context.texts.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        profile.isAdmin
                                            ? l10n.ownerAdminLabel
                                            : l10n.counterLabel,
                                        style: context.texts.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: ShopTokens.lg),
                      Text(
                        l10n.accountTitle,
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: ShopTokens.sm),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: toolTile(
                          icon: Icons.manage_accounts_outlined,
                          title: l10n.accountSettingsTitle,
                          subtitle: l10n.moreAccountTileHelp,
                          route: '/account-settings',
                        ),
                      ),
                      const SizedBox(height: ShopTokens.lg),
                      Text(
                        l10n.moreToolsTitle,
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: ShopTokens.sm),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            toolTile(
                              icon: Icons.people_outline,
                              title: l10n.customersTitle,
                              subtitle: l10n.moreCustomersHelp,
                              route: '/more/customers',
                            ),
                            const Divider(height: 1),
                            toolTile(
                              icon: Icons.phone_android_outlined,
                              title: l10n.phoneHistoryTitle,
                              subtitle: l10n.morePhonesHelp,
                              route: '/more/phones',
                            ),
                            const Divider(height: 1),
                            toolTile(
                              icon: Icons.group_outlined,
                              title: l10n.teamTitle,
                              subtitle: l10n.moreTeamHelp,
                              route: '/more/team',
                            ),
                            const Divider(height: 1),
                            toolTile(
                              icon: Icons.tune,
                              title: l10n.settingsTitle,
                              subtitle: l10n.moreSettingsHelp,
                              route: '/more/settings',
                            ),
                            const Divider(height: 1),
                            toolTile(
                              icon: Icons.download_outlined,
                              title: l10n.exportTitle,
                              subtitle: l10n.moreExportHelp,
                              route: '/more/export',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: ShopTokens.lg),
                      Text(
                        l10n.moreAppTitle,
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: ShopTokens.sm),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            FutureBuilder<String>(
                              future: _version,
                              builder: (context, snapshot) {
                                return ListTile(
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
                                      Icons.info_outline,
                                      size: 20,
                                      color: colors.primary,
                                    ),
                                  ),
                                  title: Text(l10n.versionLabel),
                                  subtitle: Text(l10n.appTitle),
                                  trailing: Text(
                                    snapshot.data ?? l10n.loading,
                                    style: ShopTheme.mono(
                                      context,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(
                                    ShopTokens.radiusControl,
                                  ),
                                ),
                                child: _checkingUpdate
                                    ? const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        Icons.system_update_alt,
                                        size: 20,
                                        color: colors.primary,
                                      ),
                              ),
                              title: Text(l10n.checkForUpdate),
                              subtitle: _checkingUpdate
                                  ? Text(l10n.checkingForUpdate)
                                  : null,
                              onTap: _checkingUpdate ? null : _checkUpdate,
                            ),
                            if (supportsStartWithWindows) ...[
                              const Divider(height: 1),
                              SwitchListTile(
                                secondary: Icon(
                                  Icons.power_settings_new,
                                  size: 20,
                                  color: colors.primary,
                                ),
                                title: Text(l10n.startWithWindows),
                                subtitle: Text(l10n.startWithWindowsHelp),
                                value: _startWithWindows ?? false,
                                onChanged: _startWithWindows == null
                                    ? null
                                    : _toggleStartWithWindows,
                              ),
                            ],
                          ],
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
      ),
    );
  }
}
