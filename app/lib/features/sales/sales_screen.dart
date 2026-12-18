import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';

/// Sales tab (admin) — list + cancel arrive in Demo 2.
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navSales),
        automaticallyImplyLeading: false,
      ),
      body: EmptyState(
        title: l10n.navSales,
        message: l10n.salesEmpty,
        icon: Icons.receipt_long_outlined,
      ),
    );
  }
}
