import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/printing/documents.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';
import '../../results/presentation/results_entry_screen.dart';

class PendingSamplesScreen extends ConsumerWidget {
  const PendingSamplesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(visitQueueProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: queue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (rows) {
          final pending = rows.where((row) => row.order.status == 'pending').toList();
          if (pending.isEmpty) {
            return const Center(child: Text('No samples are waiting for collection.'));
          }
          return Card(
            child: ListView.separated(
              itemCount: pending.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final row = pending[index];
                return ListTile(
                  title: Text(row.patient.fullName),
                  subtitle: Text('${row.order.orderNumber} · ${row.itemCount} tests'),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () async {
                          final detail = await ref.read(databaseProvider).loadVisit(row.order.id);
                          await printPdf(await buildLabelsPdf(detail), name: row.order.orderNumber);
                        },
                        child: const Text('Labels'),
                      ),
                      FilledButton(
                        onPressed: () async {
                          await ref.read(databaseProvider).markCollected(
                            row.order.id,
                            ref.read(sessionProvider)?.id,
                          );
                          ref.invalidate(visitQueueProvider);
                        },
                        child: const Text('Collected'),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
