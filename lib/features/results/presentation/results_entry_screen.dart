import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/database/lab_store.dart';
import '../../../core/logic/result_flag.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';

final visitQueueProvider = FutureProvider<List<VisitSummary>>((ref) async {
  final rows = await ref.watch(databaseProvider).listVisits();
  return rows.where((row) => row.order.status != 'released').toList();
});

class ResultsEntryScreen extends ConsumerStatefulWidget {
  const ResultsEntryScreen({super.key});

  @override
  ConsumerState<ResultsEntryScreen> createState() => _ResultsEntryScreenState();
}

class _ResultsEntryScreenState extends ConsumerState<ResultsEntryScreen> {
  int? _orderId;
  VisitDetail? _detail;
  final Map<int, TextEditingController> _fields = {};
  final Map<int, TextEditingController> _remarks = {};
  var _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requested = int.tryParse(GoRouterState.of(context).uri.queryParameters['order'] ?? '');
    if (requested != null && requested != _orderId && _detail == null) {
      _open(requested);
    }
  }

  @override
  void dispose() {
    for (final controller in [..._fields.values, ..._remarks.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _open(int orderId) async {
    setState(() => _loading = true);
    final detail = await ref.read(databaseProvider).loadVisit(orderId);
    for (final controller in [..._fields.values, ..._remarks.values]) {
      controller.dispose();
    }
    _fields.clear();
    _remarks.clear();
    for (final line in detail.lines) {
      final text = line.result.valueText ??
          (line.result.valueNumeric == null ? '' : formatLabNumber(line.result.valueNumeric!));
      _fields[line.result.id] = TextEditingController(text: text);
      _remarks.putIfAbsent(
        line.item.id,
        () => TextEditingController(text: line.item.remarks ?? ''),
      );
    }
    if (!mounted) return;
    setState(() {
      _orderId = orderId;
      _detail = detail;
      _loading = false;
    });
  }

  ResultFlag? _flagFor(ResultLine line) {
    if (line.qualitative || line.rule == null || !line.rule!.hasNumericBounds) return null;
    final value = double.tryParse(_fields[line.result.id]?.text.trim() ?? '');
    if (value == null) return null;
    return flagNumericValue(value: value, rule: line.rule);
  }

  Future<void> _save() async {
    final detail = _detail;
    if (detail == null) return;
    final drafts = <ResultDraft>[];
    for (final line in detail.lines) {
      if (line.item.status == 'unable') continue;
      final raw = _fields[line.result.id]?.text.trim() ?? '';
      final numeric = line.qualitative ? null : double.tryParse(raw);
      drafts.add(
        ResultDraft(
          resultId: line.result.id,
          orderItemId: line.item.id,
          numeric: numeric,
          text: numeric == null ? raw : formatLabNumber(numeric),
          flag: numeric == null ? null : flagNumericValue(value: numeric, rule: line.rule),
        ),
      );
    }
    await ref.read(databaseProvider).saveResults(
      orderId: detail.order.id,
      drafts: drafts,
      remarks: {
        for (final entry in _remarks.entries) entry.key: entry.value.text,
      },
      userId: ref.read(sessionProvider)?.id,
    );
    ref.invalidate(visitQueueProvider);
    await _open(detail.order.id);
    if (mounted) showLabMessage(context, 'Results saved.');
  }

  Future<void> _unable(ResultLine line) async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Unable to perform ${line.test.name}'),
        content: TextField(
          controller: reason,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Mark')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(databaseProvider).markUnable(
      line.item.id,
      reason.text,
      ref.read(sessionProvider)?.id,
    );
    reason.dispose();
    await _open(line.item.orderId);
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(visitQueueProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Row(
        children: [
          SizedBox(
            width: 320,
            child: Card(
              child: queue.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(child: Text('$error')),
                data: (rows) {
                  if (rows.isEmpty) {
                    return const Center(child: Text('No open visits.'));
                  }
                  return ListView.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      return ListTile(
                        selected: row.order.id == _orderId,
                        title: Text(row.patient.fullName),
                        subtitle: Text('${row.order.orderNumber} · ${row.order.status}'),
                        onTap: () => _open(row.order.id),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: _editor(context)),
        ],
      ),
    );
  }

  Widget _editor(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final detail = _detail;
    if (detail == null) {
      return const Center(child: Text('Select a visit, then type the results. Enter moves to the next value.'));
    }
    final theme = Theme.of(context);
    return Card(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(detail.patient.fullName, style: theme.textTheme.headlineSmall),
          Text(
            '${detail.patient.mrn} · ${detail.patient.gender}'
            '${detail.patient.ageYears == null ? '' : ' · ${detail.patient.ageYears}y'}'
            ' · ${detail.doctorName ?? 'No referring doctor'}',
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < detail.lines.length; i++) ...[
            _line(detail.lines[i]),
            if (i == detail.lines.length - 1 ||
                detail.lines[i + 1].item.id != detail.lines[i].item.id)
              _remarksField(detail.lines[i]),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(onPressed: _save, child: const Text('Save results')),
              OutlinedButton(
                onPressed: () => openLabReport(context, ref, orderId: detail.order.id, sendToPrinter: false),
                child: const Text('Preview report'),
              ),
              FilledButton.tonal(
                onPressed: () => openLabReport(context, ref, orderId: detail.order.id, sendToPrinter: true),
                child: const Text('Print report'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One remarks box per test, shown after that test's last value.
  Widget _remarksField(ResultLine line) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: _remarks[line.item.id],
        minLines: 1,
        maxLines: 4,
        decoration: InputDecoration(
          labelText: 'Remarks for ${line.test.name}',
          hintText: 'Optional. Printed on the report.',
          prefixIcon: const Icon(Icons.comment_outlined),
        ),
      ),
    );
  }

  Widget _line(ResultLine line) {
    if (line.item.status == 'unable') {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(line.displayName),
        subtitle: Text('Not performed: ${line.item.unableReason ?? ''}'),
      );
    }
    final controller = _fields[line.result.id]!;
    final flag = _flagFor(line);
    final numeric = double.tryParse(controller.text.trim());
    final warn = numeric != null && isImplausibleLabValue(numeric);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: line.displayName,
                helperText: warn
                    ? 'This value is below zero. Check it before you release the report.'
                    : referenceLabel(line.rule).isEmpty
                    ? line.unit
                    : '${referenceLabel(line.rule)} ${line.unit}'.trim(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: flag == null || flag == ResultFlag.normal
                  ? const SizedBox.shrink()
                  : Chip(
                      label: Text(flag.code),
                      backgroundColor: flag.isCritical
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFFFEDD5),
                      labelStyle: TextStyle(
                        color: flag.isCritical ? const Color(0xFFB91C1C) : const Color(0xFFC2410C),
                        fontWeight: FontWeight.w700,
                      ),
                      side: BorderSide.none,
                    ),
            ),
          ),
          IconButton(
            tooltip: 'Unable to perform',
            onPressed: () => _unable(line),
            icon: const Icon(Icons.block, color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}
