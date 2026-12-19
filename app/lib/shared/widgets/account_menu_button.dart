import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';

enum AccountMenuAction { account, logout }

/// Profile/avatar button that opens the account menu (account settings +
/// log out). Used in the desktop rail, mobile top bar and compact rail.
class AccountMenuButton extends StatelessWidget {
  const AccountMenuButton({
    super.key,
    required this.profile,
    required this.onAccount,
    required this.onLogout,
    this.avatarOnly = false,
  });

  final AppProfile? profile;
  final VoidCallback onAccount;
  final VoidCallback onLogout;
  final bool avatarOnly;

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
    final name = profile?.fullName ?? '';
    final roleLabel = (profile?.isAdmin ?? false)
        ? l10n.ownerAdminLabel
        : l10n.counterLabel;
    final avatar = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(name),
        style: context.texts.labelMedium?.copyWith(
          color: colors.onPrimaryContainer,
        ),
      ),
    );

    final Widget child;
    if (avatarOnly) {
      child = SizedBox(
        width: 44,
        height: 44,
        child: Center(child: avatar),
      );
    } else {
      child = SizedBox(
        height: ShopTokens.tapTarget,
        child: Row(
          children: [
            avatar,
            const SizedBox(width: ShopTokens.md),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelLarge?.copyWith(height: 1.15),
                  ),
                  Text(
                    roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: ShopTokens.xs),
            Icon(
              Icons.more_vert,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<AccountMenuAction>(
      tooltip: l10n.accountMenu,
      position: PopupMenuPosition.over,
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 260),
      onSelected: (action) {
        switch (action) {
          case AccountMenuAction.account:
            onAccount();
          case AccountMenuAction.logout:
            onLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<AccountMenuAction>(
          enabled: false,
          height: 60,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelLarge,
              ),
              const SizedBox(height: 2),
              Text(
                profile?.username != null && profile!.username!.isNotEmpty
                    ? '@${profile!.username} · $roleLabel'
                    : roleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<AccountMenuAction>(
          value: AccountMenuAction.account,
          child: Row(
            children: [
              const Icon(Icons.person_outline, size: 20),
              const SizedBox(width: ShopTokens.sm),
              Expanded(child: Text(l10n.accountSettingsTitle)),
            ],
          ),
        ),
        PopupMenuItem<AccountMenuAction>(
          value: AccountMenuAction.logout,
          child: Row(
            children: [
              Icon(Icons.logout, size: 20, color: colors.error),
              const SizedBox(width: ShopTokens.sm),
              Expanded(
                child: Text(
                  l10n.logout,
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
          ),
        ),
      ],
      child: child,
    );
  }
}
