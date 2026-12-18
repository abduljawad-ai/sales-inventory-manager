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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final auth = ref.read(authControllerProvider);
    final profile = auth.profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moreTitle),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(ShopTokens.page),
        children: [
          if (profile != null)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(
                    profile.fullName.trim().isEmpty
                        ? '?'
                        : profile.fullName.trim().substring(0, 1).toUpperCase(),
                    style: context.texts.titleMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                title: Text(profile.fullName),
                subtitle: Text(
                  profile.isAdmin ? l10n.ownerLabel : l10n.employeeLabel,
                ),
              ),
            ),
          const SizedBox(height: ShopTokens.lg),
          Card(
            child: FutureBuilder<String>(
              future: _version,
              builder: (context, snapshot) {
                return ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(l10n.versionLabel),
                  trailing: Text(
                    snapshot.data ?? l10n.loading,
                    style: ShopTheme.mono(context, color: colors.onSurfaceVariant),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: ShopTokens.section),
          OutlinedButton.icon(
            onPressed: () => auth.signOut(),
            icon: const Icon(Icons.logout),
            label: Text(l10n.logout),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        ],
      ),
    );
  }
}
