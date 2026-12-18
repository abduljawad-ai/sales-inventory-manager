import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';

/// Sell tab (employee) — grid + cart + checkout land in Phase 4.
class SellScreen extends StatelessWidget {
  const SellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSell),
        automaticallyImplyLeading: false,
      ),
      body: EmptyState(
        title: l10n.navSell,
        message: l10n.stockEmpty,
        icon: Icons.point_of_sale_outlined,
      ),
    );
  }
}
