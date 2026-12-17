import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/providers.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  late DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  late DateTime _end = DateTime.now().add(const Duration(days: 1));

  @override
  Widget build(BuildContext context) {
    final inclusiveEnd = _end.subtract(const Duration(days: 1));
    final report = ref.watch(_analyticsProvider((_start, _end)));
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: report.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (data) {
          return ListView(
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 1)),
                        initialDate: _start,
                      );
                      if (picked != null) setState(() => _start = picked);
                    },
                    child: Text('From ${_start.year}-${_start.month}-${_start.day}'),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialDate: _end.subtract(const Duration(days: 1)),
                      );
                      if (picked != null) {
                        setState(() => _end = picked.add(const Duration(days: 1)));
                      }
                    },
                    child: Text('To ${inclusiveEnd.year}-${inclusiveEnd.month}-${inclusiveEnd.day}'),
                  ),
                  FilledButton(
                    onPressed: () => _export(data),
                    child: const Text('Export CSV'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Orders ${data.orderCount}'),
              Text('Collected ${data.revenue.toStringAsFixed(0)}'),
              Text('Outstanding ${data.outstanding.toStringAsFixed(0)}'),
              const SizedBox(height: 16),
              Text('Most ordered tests', style: Theme.of(context).textTheme.titleMedium),
              for (final row in data.testCounts) ListTile(title: Text(row.label), trailing: Text('${row.count}')),
              Text('Referring doctors', style: Theme.of(context).textTheme.titleMedium),
              for (final row in data.doctorCounts) ListTile(title: Text(row.label), trailing: Text('${row.count}')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _export(AnalyticsSnapshot data) async {
    final buffer = StringBuffer('section,name,count\n');
    for (final row in data.testCounts) {
      buffer.writeln('test,"${row.label}",${row.count}');
    }
    for (final row in data.doctorCounts) {
      buffer.writeln('doctor,"${row.label}",${row.count}');
    }
    await FilePicker.saveFile(
      dialogTitle: 'Export analytics',
      fileName: 'lab-analytics.csv',
      bytes: Uint8List.fromList(buffer.toString().codeUnits),
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
  }
}

final _analyticsProvider = FutureProvider.family<AnalyticsSnapshot, (DateTime, DateTime)>((ref, range) {
  return ref.watch(databaseProvider).loadAnalytics(range.$1, range.$2);
});
