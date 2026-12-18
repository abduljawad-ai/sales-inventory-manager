import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';

/// Stock tab (admin) — implemented in Phase 3.
class StockScreen extends StatelessWidget {
  const StockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navStock),
        automaticallyImplyLeading: false,
      ),
      body: EmptyState(
        title: l10n.navStock,
        message: l10n.stockEmpty,
        icon: Icons.inventory_2_outlined,
      ),
    );
  }
}
