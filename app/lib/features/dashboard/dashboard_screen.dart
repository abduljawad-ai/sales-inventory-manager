import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/offline_banner.dart';

/// Home tab (admin) — live tiles + activity feed land in Phase 5.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navHome),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Replaced with live connectivity state in Phase 4/5.
          OfflineBanner(message: l10n.offlineBanner),
          Expanded(
            child: EmptyState(
              title: l10n.navHome,
              message: l10n.homeEmpty,
              icon: Icons.home_outlined,
            ),
          ),
        ],
      ),
    );
  }
}
