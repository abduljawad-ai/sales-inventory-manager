import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/v2_ui.dart';
import 'reports_providers.dart';

/// Admin Reports: monthly totals, 7-day sales & profit chart and saved
/// statements (downloads marked coming soon locally).
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reportsAsync = ref.watch(reportsControllerProvider);
    final isWide = context.isWide;

    Future<void> refresh() async {
      await ref.read(reportsControllerProvider.notifier).refresh();
    }

    Widget comingSoon(WidgetRef ref, BuildContext context) {
      return V2Link(
        label: l10n.downloadLabel,
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.comingSoonMessage)));
        },
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: reportsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(
          title: l10n.somethingWentWrong,
          message: friendlyError(error, l10n),
          onRetry: () => ref.invalidate(reportsControllerProvider),
          retryLabel: l10n.tryAgain,
        ),
        data: (data) {
          final kpis = <Widget>[
            V2KpiCard(
              title: l10n.monthlyRevenue,
              value: formatMoney(data.monthRevenue),
              brand: true,
              compact: !isWide,
              icon: Icons.trending_up,
              footer: Text(l10n.salesCount(data.monthOrders)),
            ),
            V2KpiCard(
              title: l10n.monthlyNetProfit,
              value: formatMoney(data.monthProfit),
              compact: !isWide,
              icon: Icons.savings_outlined,
              tone: V2Tone.success,
              footer: Text(
                data.monthRevenue > 0
                    ? l10n.marginToday(
                        ((data.monthProfit / data.monthRevenue) * 100)
                            .toStringAsFixed(1),
                      )
                    : l10n.noSalesYet,
              ),
            ),
            V2KpiCard(
              title: l10n.phonesVsParts,
              value: formatMoney(data.phoneRevenue),
              compact: !isWide,
              icon: Icons.smartphone,
              tone: V2Tone.primary,
              footer: Text(
                '${l10n.filterSpareParts} ${formatMoney(data.partsRevenue)}',
              ),
            ),
            V2KpiCard(
              title: l10n.udharRecovery,
              value: formatMoney(data.recovered),
              compact: !isWide,
              icon: Icons.account_balance_wallet_outlined,
              tone: V2Tone.warning,
              footer: Text(l10n.pendingAccounts(data.recoveryCount)),
            ),
          ];

          final chartCard = V2Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                V2SectionHeading(
                  title: l10n.sevenDaySalesProfit,
                  subtitle: l10n.salesProfitChartSummary,
                ),
                const SizedBox(height: 16),
                _SevenDayChart(data: data),
              ],
            ),
          );

          final statementsCard = V2Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.savedStatements, style: context.texts.headlineMedium),
                const SizedBox(height: 8),
                _StatementRow(
                  title: l10n.dailyClosingPdf,
                  subtitle: l10n.statementDailySubtitle,
                  trailing: comingSoon(ref, context),
                ),
                Divider(height: 1, color: context.colors.outlineVariant),
                _StatementRow(
                  title: l10n.udharAgingCsv,
                  subtitle: l10n.statementUdharSubtitle,
                  trailing: comingSoon(ref, context),
                ),
                Divider(height: 1, color: context.colors.outlineVariant),
                _StatementRow(
                  title: l10n.inventoryValuationCsv,
                  subtitle: l10n.statementInventorySubtitle,
                  trailing: comingSoon(ref, context),
                ),
              ],
            ),
          );

          final header = V2PageHeader(
            title: l10n.navReports,
            subtitle: l10n.reportsSubtitle,
            actions: [
              V2Button(
                label: l10n.exportCsv,
                icon: Icons.file_download_outlined,
                small: !isWide,
                onPressed: () => context.push('/more/export'),
              ),
              V2Button(
                label: l10n.downloadPdf,
                icon: Icons.picture_as_pdf_outlined,
                variant: V2ButtonVariant.primary,
                small: !isWide,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.comingSoonMessage)),
                  );
                },
              ),
            ],
          );

          return ListView(
            padding: EdgeInsets.all(isWide ? 16 : 12),
            children: [
              header,
              SizedBox(height: isWide ? 16 : 10),
              V2KpiGrid(desktopColumns: 4, firstFlex: 1, children: kpis),
              SizedBox(height: isWide ? 16 : 10),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 8, child: chartCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 4, child: statementsCard),
                  ],
                )
              else ...[
                chartCard,
                const SizedBox(height: 10),
                statementsCard,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatementRow extends StatelessWidget {
  const _StatementRow({
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _SevenDayChart extends StatelessWidget {
  const _SevenDayChart({required this.data});

  final ReportsData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final days = data.days;
    if (days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          l10n.noReportData,
          textAlign: TextAlign.center,
          style: context.texts.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }
    final maxValue = days.fold<double>(
      0,
      (max, d) => [max, d.gross, d.profit].reduce((a, b) => a > b ? a : b),
    );
    const chartHeight = 120.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          verticalDirection: VerticalDirection.up,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final day in days) ...[
              if (day != days.first) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: chartHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: _Bar(
                              height: maxValue <= 0
                                  ? 0
                                  : (day.gross / maxValue) * chartHeight,
                              color: const Color(0xFF93C5FD),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _Bar(
                              height: maxValue <= 0
                                  ? 0
                                  : (day.profit.clamp(0, double.infinity) /
                                            maxValue) *
                                        chartHeight,
                              color: ShopTokens.brandBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      DateFormat('EEE', 'en_US').format(day.date),
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendDot(color: const Color(0xFF93C5FD), label: l10n.grossShort),
            const SizedBox(width: 16),
            _LegendDot(color: ShopTokens.brandBlue, label: l10n.netProfitShort),
          ],
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: height < 4 ? 4 : height,
      decoration: BoxDecoration(
        color: height <= 0 ? colors.surfaceContainer : color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: context.texts.labelMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
