import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/page_header.dart';

/// Sales tab (admin) — list + cancel arrive in Demo 2.
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: context.colors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final pad = compact ? 12.0 : ShopTokens.page;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  pad,
                  compact ? 12 : ShopTokens.page,
                  pad,
                  0,
                ),
                child: PageHeader(title: l10n.navSales),
              ),
              Expanded(
                child: EmptyState(
                  title: l10n.navSales,
                  message: l10n.salesEmpty,
                  icon: Icons.receipt_long_outlined,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
