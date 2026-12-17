import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/printing/documents.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';

final visitsProvider = FutureProvider<List<VisitSummary>>((ref) {
  return ref.watch(databaseProvider).listVisits();
});

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: visits.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (rows) {
          if (rows.isEmpty) return const Center(child: Text('No visits yet.'));
          return Card(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final row = rows[index];
                return ListTile(
                  title: Text('${row.patient.fullName} · ${row.order.orderNumber}'),
                  subtitle: Text('${row.order.status} · ${row.patient.mrn}'),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => openLabReport(
                          context,
                          ref,
                          orderId: row.order.id,
                          sendToPrinter: false,
                        ),
                        child: const Text('Preview'),
                      ),
                      FilledButton(
                        onPressed: () async {
                          await openLabReport(
                            context,
                            ref,
                            orderId: row.order.id,
                            sendToPrinter: true,
                          );
                          ref.invalidate(visitsProvider);
                        },
                        child: const Text('Print'),
                      ),
                      TextButton(
                        onPressed: () async {
                          final database = ref.read(databaseProvider);
                          final detail = await database.loadVisit(row.order.id);
                          final reason = database.printBlockReason(
                            detail,
                            approvalRequired: detail.profile.requireApproval,
                          );
                          if (reason != null) {
                            if (context.mounted) showLabMessage(context, reason);
                            return;
                          }
                          final document = await buildLabReportPdf(detail);
                          await savePdf(
                            document,
                            fileName: '${row.patient.mrn}_${row.order.orderNumber}.pdf',
                          );
                        },
                        child: const Text('Save PDF'),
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
