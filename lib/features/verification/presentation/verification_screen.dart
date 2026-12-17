import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';
import '../../results/presentation/results_entry_screen.dart';

class VerificationScreen extends ConsumerWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(visitQueueProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: queue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (rows) {
          final waiting = rows.where((row) => row.order.status == 'resultEntered').toList();
          if (waiting.isEmpty) {
            return const Center(child: Text('Nothing is waiting for verification.'));
          }
          return Card(
            child: ListView.separated(
              itemCount: waiting.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final row = waiting[index];
                return ListTile(
                  title: Text(row.patient.fullName),
                  subtitle: Text('${row.order.orderNumber} · ${row.order.referredBy ?? 'No doctor'}'),
                  trailing: FilledButton(
                    onPressed: () async {
                      final user = ref.read(sessionProvider);
                      if (user == null) return;
                      try {
                        await ref.read(databaseProvider).verifyOrder(row.order.id, user.id);
                        ref.invalidate(visitQueueProvider);
                        if (context.mounted) showLabMessage(context, 'Verified ${row.order.orderNumber}.');
                      } on Exception catch (error) {
                        if (context.mounted) showLabMessage(context, error);
                      }
                    },
                    child: const Text('Approve'),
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
