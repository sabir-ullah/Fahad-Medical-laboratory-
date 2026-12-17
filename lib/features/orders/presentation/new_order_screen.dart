import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/lab_store.dart';
import '../../../core/logic/billing_math.dart';
import '../../../core/printing/documents.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';
import '../../dashboard/presentation/dashboard_screen.dart';

class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key});

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _doctor = TextEditingController();
  final _doctorPhone = TextEditingController();
  final _testQuery = TextEditingController();
  final _discount = TextEditingController(text: '0');
  final _paid = TextEditingController(text: '0');

  String _gender = 'Male';
  int? _patientId;
  int? _doctorId;
  List<Patient> _patientHits = const [];
  List<Doctor> _doctorHits = const [];
  List<CatalogEntry> _testHits = const [];
  List<CatalogEntry> _catalog = const [];
  final List<CatalogEntry> _selected = [];
  var _discountIsPercent = true;
  var _method = 'Cash';
  var _busy = false;
  CreatedVisit? _saved;

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadCatalog);
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _address.dispose();
    _doctor.dispose();
    _doctorPhone.dispose();
    _testQuery.dispose();
    _discount.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    final rows = await ref.read(databaseProvider).listCatalog();
    if (!mounted) return;
    setState(() => _catalog = rows);
  }

  Future<void> _searchPatients(String value) async {
    _patientId = null;
    final hits = await ref.read(databaseProvider).searchPatients(value);
    if (!mounted) return;
    setState(() => _patientHits = value.trim().isEmpty ? const [] : hits);
  }

  Future<void> _searchDoctors(String value) async {
    _doctorId = null;
    final hits = await ref.read(databaseProvider).searchDoctors(value);
    if (!mounted) return;
    setState(() => _doctorHits = value.trim().isEmpty ? const [] : hits);
  }

  void _searchTests(String value) {
    final needle = value.trim().toLowerCase();
    setState(() {
      _testHits = needle.isEmpty
          ? const []
          : _catalog
                .where(
                  (entry) =>
                      entry.test.name.toLowerCase().contains(needle) ||
                      entry.test.code.toLowerCase().contains(needle),
                )
                .take(8)
                .toList();
    });
  }

  void _addTest(CatalogEntry entry) {
    if (_selected.any((item) => item.test.id == entry.test.id)) return;
    setState(() {
      _selected.add(entry);
      _testQuery.clear();
      _testHits = const [];
    });
  }

  void _addFirstTest() {
    if (_testHits.isNotEmpty) {
      _addTest(_testHits.first);
      return;
    }
    final needle = _testQuery.text.trim().toLowerCase();
    if (needle.isEmpty) return;
    final exact = _catalog.where(
      (entry) =>
          entry.test.code.toLowerCase() == needle || entry.test.name.toLowerCase() == needle,
    );
    if (exact.isNotEmpty) _addTest(exact.first);
  }

  BillTotals _bill(double taxPercent) {
    final subtotal = _selected.fold<double>(0, (sum, entry) => sum + entry.test.price);
    return calculateBill(
      subtotal: subtotal,
      discountValue: double.tryParse(_discount.text) ?? 0,
      discountIsPercent: _discountIsPercent,
      taxPercent: taxPercent,
    );
  }

  Future<void> _save({bool printReceipt = false, bool printLabels = false}) async {
    setState(() => _busy = true);
    try {
      final created = await ref.read(databaseProvider).createVisit(
        NewVisit(
          patientName: _name.text,
          gender: _gender,
          ageYears: int.tryParse(_age.text.trim()),
          phone: _phone.text,
          address: _address.text,
          existingPatientId: _patientId,
          doctorName: _doctor.text,
          doctorPhone: _doctorPhone.text,
          existingDoctorId: _doctorId,
          testIds: _selected.map((entry) => entry.test.id).toList(),
          discountValue: double.tryParse(_discount.text) ?? 0,
          discountIsPercent: _discountIsPercent,
          amountPaid: double.tryParse(_paid.text) ?? 0,
          paymentMethod: _method,
          userId: ref.read(sessionProvider)?.id,
        ),
      );
      ref.invalidate(dashboardProvider);
      if (!mounted) return;
      setState(() => _saved = created);
      if (printReceipt || printLabels) {
        final detail = await ref.read(databaseProvider).loadVisit(created.orderId);
        if (printReceipt) {
          await printPdf(await buildReceiptPdf(detail), name: created.orderNumber);
        }
        if (printLabels) {
          await printPdf(await buildLabelsPdf(detail), name: created.orderNumber);
        }
      }
      if (mounted) {
        showLabMessage(context, 'Saved ${created.orderNumber} for ${created.patientName}.');
      }
    } on LabException catch (error) {
      if (mounted) showLabMessage(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reset() {
    setState(() {
      _name.clear();
      _age.clear();
      _phone.clear();
      _address.clear();
      _doctor.clear();
      _doctorPhone.clear();
      _testQuery.clear();
      _discount.text = '0';
      _paid.text = '0';
      _patientId = null;
      _doctorId = null;
      _patientHits = const [];
      _doctorHits = const [];
      _testHits = const [];
      _selected.clear();
      _saved = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = ref.watch(labProfileProvider);
    final symbol = profile.maybeWhen(data: (value) => value.currencySymbol, orElse: () => 'Rs');
    final taxPercent = profile.maybeWhen(data: (value) => value.taxPercent, orElse: () => 0.0);
    final bill = _bill(taxPercent);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          if (!_busy) _save();
        },
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          if (_saved != null) _SavedBanner(saved: _saved!, onAnother: _reset),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 980;
              final form = _patientCard(theme);
              final tests = _testCard(theme, symbol, bill);
              if (stacked) {
                return Column(children: [form, const SizedBox(height: 16), tests]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: form),
                  const SizedBox(width: 16),
                  Expanded(flex: 6, child: tests),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _patientCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Type a name. Pick a match, or leave it new — saving the order registers the patient.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Full name'),
              onChanged: _searchPatients,
            ),
            _hits(
              _patientHits
                  .map(
                    (patient) => (
                      '${patient.fullName} · ${patient.mrn}',
                      [patient.gender, if (patient.ageYears != null) '${patient.ageYears}y', patient.phone]
                          .whereType<String>()
                          .where((part) => part.isNotEmpty)
                          .join(' · '),
                      () {
                        setState(() {
                          _patientId = patient.id;
                          _name.text = patient.fullName;
                          _gender = patient.gender;
                          _age.text = patient.ageYears?.toString() ?? '';
                          _phone.text = patient.phone ?? '';
                          _address.text = patient.address ?? '';
                          _patientHits = const [];
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Male', label: Text('Male')),
                ButtonSegment(value: 'Female', label: Text('Female')),
                ButtonSegment(value: 'Other', label: Text('Other')),
              ],
              selected: {_gender},
              onSelectionChanged: (value) => setState(() => _gender = value.first),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Age (years)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 18),
            Text('Referring doctor', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'A new doctor name is saved automatically.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _doctor,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Doctor name'),
              onChanged: _searchDoctors,
            ),
            _hits(
              _doctorHits
                  .map(
                    (doctor) => (
                      doctor.fullName,
                      doctor.phone ?? '',
                      () {
                        setState(() {
                          _doctorId = doctor.id;
                          _doctor.text = doctor.fullName;
                          _doctorPhone.text = doctor.phone ?? '';
                          _doctorHits = const [];
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _doctorPhone,
              decoration: const InputDecoration(labelText: 'Doctor phone'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hits(List<(String, String, VoidCallback)> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          for (final row in rows)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(row.$1),
              subtitle: row.$2.isEmpty ? null : Text(row.$2),
              onTap: row.$3,
            ),
        ],
      ),
    );
  }

  Widget _testCard(ThemeData theme, String symbol, BillTotals bill) {
    final quick = _catalog.take(8);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tests', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Type a code such as CBC and press Enter.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _testQuery,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Find a test',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _searchTests,
              onSubmitted: (_) => _addFirstTest(),
            ),
            _hits(
              _testHits
                  .map(
                    (entry) => (
                      '${entry.test.code} · ${entry.test.name}',
                      '${entry.department} · ${formatMoney(entry.test.price, symbol)}',
                      () => _addTest(entry),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in quick)
                  ActionChip(
                    label: Text(entry.test.code),
                    onPressed: () => _addTest(entry),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_selected.isEmpty)
              const Text('No tests yet.')
            else
              for (final entry in _selected)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.test.name),
                  subtitle: Text('${entry.test.code} · ${entry.test.specimenType}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatMoney(entry.test.price, symbol)),
                      IconButton(
                        tooltip: 'Remove',
                        onPressed: () => setState(() => _selected.remove(entry)),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
            const Divider(height: 28),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _discount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Discount'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<bool>(
                  value: _discountIsPercent,
                  items: const [
                    DropdownMenuItem(value: true, child: Text('Percent')),
                    DropdownMenuItem(value: false, child: Text('Fixed')),
                  ],
                  onChanged: (value) => setState(() => _discountIsPercent = value ?? true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _paid,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount received'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _method,
                  items: const [
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'Card', child: Text('Card')),
                    DropdownMenuItem(value: 'Bank', child: Text('Bank')),
                  ],
                  onChanged: (value) => setState(() => _method = value ?? 'Cash'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Total ${formatMoney(bill.total, symbol)}', style: theme.textTheme.titleLarge),
            Text(
              'Discount ${formatMoney(bill.discountAmount, symbol)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _save(),
                  child: const Text('Save order'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _save(printReceipt: true),
                  child: const Text('Save and print receipt'),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _save(printLabels: true),
                  child: const Text('Save and print labels'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedBanner extends StatelessWidget {
  const _SavedBanner({required this.saved, required this.onAnother});

  final CreatedVisit saved;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: ListTile(
          title: Text('${saved.orderNumber} · ${saved.patientName}'),
          subtitle: Text('${saved.mrn} · ${saved.accessions.join(', ')}'),
          trailing: Wrap(
            spacing: 8,
            children: [
              TextButton(onPressed: onAnother, child: const Text('Another order')),
              FilledButton(
                onPressed: () => context.go('${AppRoute.results.path}?order=${saved.orderId}'),
                child: const Text('Enter results'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final labProfileProvider = FutureProvider((ref) {
  return ref.watch(databaseProvider).loadProfile();
});
