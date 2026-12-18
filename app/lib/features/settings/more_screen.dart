import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_providers.dart';

/// More tab (admin) — Team, Settings and Export land in Demo 2.
class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  late final Future<String> _version = _loadVersion();

  Future<String> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '—';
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
                      Card(
                        margin: EdgeInsets.zero,
                        child: FutureBuilder<String>(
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
