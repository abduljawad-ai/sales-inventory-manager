import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';

/// My sales tab (employee) — list lands in Phase 4.
class MySalesScreen extends StatelessWidget {
  const MySalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navMySales),
        automaticallyImplyLeading: false,
      ),
      body: EmptyState(
        title: l10n.navMySales,
        message: l10n.salesEmpty,
        icon: Icons.receipt_outlined,
      ),
    );
  }
}
