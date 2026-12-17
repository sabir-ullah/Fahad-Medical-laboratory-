import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/logic/billing_math.dart';
import '../../../core/printing/documents.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';
import '../../reports/presentation/reports_screen.dart';

class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visits = ref.watch(visitsProvider);
    final profile = ref.watch(databaseProvider).loadProfile();
    return FutureBuilder(
      future: profile,
      builder: (context, snapshot) {
        final symbol = snapshot.data?.currencySymbol ?? 'Rs';
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: visits.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('$error')),
            data: (rows) {
              final due = rows.where((row) => row.balance > 0.009).fold<double>(0, (sum, row) => sum + row.balance);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Outstanding ${formatMoney(due, symbol)}'),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Card(
                      child: rows.isEmpty
                          ? const Center(child: Text('No invoices yet.'))
                          : ListView.separated(
                              itemCount: rows.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final row = rows[index];
                                return ListTile(
                                  title: Text(row.patient.fullName),
                                  subtitle: Text(
                                    '${row.order.orderNumber} · ${row.order.paymentStatus} · paid ${formatMoney(row.paid, symbol)}',
                                  ),
                                  trailing: Wrap(
                                    spacing: 8,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(formatMoney(row.order.total, symbol)),
                                      OutlinedButton(
                                        onPressed: () async {
                                          final detail = await ref.read(databaseProvider).loadVisit(row.order.id);
                                          await printPdf(
                                            await buildReceiptPdf(detail),
                                            name: row.order.orderNumber,
                                          );
                                        },
                                        child: const Text('Receipt'),
                                      ),
                                      if (row.balance > 0.009)
                                        FilledButton(
                                          onPressed: () => _pay(context, ref, row, symbol),
                                          child: const Text('Take payment'),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _pay(BuildContext context, WidgetRef ref, VisitSummary row, String symbol) async {
    final amount = TextEditingController(text: row.balance.toStringAsFixed(0));
    var method = 'Cash';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Record payment'),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: amount,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Amount ($symbol)'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<String>(
                    value: method,
                    items: const [
                      DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'Card', child: Text('Card')),
                      DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                    ],
                    onChanged: (value) => setLocal(() => method = value ?? 'Cash'),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
          ],
        );
      },
    );
    if (ok != true) return;
    await ref.read(databaseProvider).addPayment(
      orderId: row.order.id,
      amount: double.tryParse(amount.text) ?? 0,
      method: method,
      userId: ref.read(sessionProvider)?.id,
    );
    ref.invalidate(visitsProvider);
    amount.dispose();
  }
}
