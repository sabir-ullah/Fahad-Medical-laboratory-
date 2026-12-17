import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/database/lab_store.dart';
import '../../../core/logic/billing_math.dart';
import '../../../core/providers.dart';
import '../../../core/utils/date_label.dart';

final dashboardProvider = FutureProvider<DashboardSnapshot>((ref) {
  return ref.watch(databaseProvider).loadDashboard();
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(dashboardProvider);
    final theme = Theme.of(context);
    return snapshot.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('$error')),
      data: (data) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          children: [
            Text(greetingFor(DateTime.now()), style: theme.textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              'Book a visit from New Order. A new patient or referring doctor is saved when you save the visit.',
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: () => context.go(AppRoute.newOrder.path),
                  icon: const Icon(Icons.note_add_outlined),
                  label: const Text('New order'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go(AppRoute.results.path),
                  icon: const Icon(Icons.edit_note_outlined),
                  label: const Text('Enter results'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1000 ? 4 : 2;
                final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
                final cards = [
                  ('Patients today', '${data.patientsToday}', Icons.people_alt_outlined),
                  ('Samples pending', '${data.pendingSamples}', Icons.science_outlined),
                  ('Reports ready today', '${data.completedToday}', Icons.task_alt_outlined),
                  (
                    'Collected today',
                    formatMoney(data.revenueToday, data.currencySymbol),
                    Icons.payments_outlined,
                  ),
                ];
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final card in cards)
                      SizedBox(
                        width: width,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(card.$3, color: AppColors.teal),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(card.$2, style: theme.textTheme.headlineSmall),
                                      Text(card.$1, style: theme.textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Orders, last 7 days', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: BarChart(
                        BarChartData(
                          maxY: _maxY(data.week),
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barGroups: [
                            for (var i = 0; i < data.week.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: data.week[i].orders.toDouble(),
                                    color: AppColors.teal,
                                    width: 18,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              ),
                          ],
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  final index = value.toInt();
                                  if (index < 0 || index >= data.week.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(data.week[index].label, style: theme.textTheme.labelSmall),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        duration: Duration.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

double _maxY(List<DayVolume> week) {
  final highest = week.fold<int>(0, (max, day) => day.orders > max ? day.orders : max);
  return highest < 4 ? 4 : highest + 1;
}
