import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/v2_ui.dart';

/// Employee Udhar lookup.
///
/// The app's security rules hide customer balances, phone numbers, notes and
/// credit history from employees, so this screen intentionally shows no
/// account data; credit accounts are managed by the owner on the Udhar screen.
class UdharLookupScreen extends StatelessWidget {
  const UdharLookupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWide = context.isWide;

    final kpis = <Widget>[
      V2KpiCard(
        title: l10n.totalStoreUdhar,
        value: '—',
        compact: !isWide,
        icon: Icons.account_balance_wallet_outlined,
        tone: V2Tone.primary,
        subtitle: l10n.comingSoon,
      ),
      V2KpiCard(
        title: l10n.dueThisWeek,
        value: '—',
        compact: !isWide,
        icon: Icons.schedule,
        tone: V2Tone.warning,
        subtitle: l10n.comingSoon,
      ),
      V2KpiCard(
        title: l10n.collectedToday,
        value: '—',
        compact: !isWide,
        icon: Icons.payments_outlined,
        tone: V2Tone.success,
        subtitle: l10n.comingSoon,
      ),
    ];

    return ListView(
      padding: EdgeInsets.all(isWide ? 16 : 12),
      children: [
        V2PageHeader(
          title: l10n.udharLookupTitle,
          subtitle: l10n.udharLookupSubtitle,
        ),
        SizedBox(height: isWide ? 16 : 10),
        V2KpiGrid(desktopColumns: 3, firstFlex: 1, children: kpis),
        SizedBox(height: isWide ? 16 : 10),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.lock_outline,
                  size: 24,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.udharLookupRestricted,
                textAlign: TextAlign.center,
                style: context.texts.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.udharLookupRestrictedBody,
                textAlign: TextAlign.center,
                style: context.texts.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
