import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/lab_store.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';

final _patientsProvider = FutureProvider.family<List<Patient>, String>((ref, query) {
  return ref.watch(databaseProvider).searchPatients(query, limit: 100);
});

final _doctorsProvider = FutureProvider.family<List<Doctor>, String>((ref, query) {
  return ref.watch(databaseProvider).searchDoctors(query, limit: 100);
});

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});

  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  var _query = '';
  var _doctors = false;

  @override
  Widget build(BuildContext context) {
    final patients = ref.watch(_patientsProvider(_query));
    final doctors = ref.watch(_doctorsProvider(_query));
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Patients')),
                  ButtonSegment(value: true, label: Text('Referring doctors')),
                ],
                selected: {_doctors},
                onSelectionChanged: (value) => setState(() => _doctors = value.first),
              ),
              SizedBox(
                width: 280,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by name, phone, or MRN',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              if (!_doctors)
                FilledButton.icon(
                  onPressed: _register,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('New patient'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Card(
              child: _doctors
                  ? _doctorList(doctors)
                  : _patientList(patients),
            ),
          ),
        ],
      ),
    );
  }

  Widget _patientList(AsyncValue<List<Patient>> patients) {
    return patients.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('$error')),
      data: (rows) {
        if (rows.isEmpty) return const Center(child: Text('No patients yet. They are also created from New Order.'));
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final patient = rows[index];
            return ListTile(
              title: Text(patient.fullName),
              subtitle: Text(
                '${patient.mrn} · ${patient.gender}'
                '${patient.ageYears == null ? '' : ' · ${patient.ageYears}y'}'
                '${(patient.phone ?? '').isEmpty ? '' : ' · ${patient.phone}'}',
              ),
              trailing: TextButton(
                onPressed: () => _edit(patient),
                child: const Text('Edit'),
              ),
              onTap: () => _history(patient),
            );
          },
        );
      },
    );
  }

  Widget _doctorList(AsyncValue<List<Doctor>> doctors) {
    return doctors.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('$error')),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(child: Text('Doctors appear here after you type a new name on an order.'));
        }
        return ListView.separated(
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final doctor = rows[index];
            return ListTile(
              title: Text(doctor.fullName),
              subtitle: Text(doctor.phone ?? 'No phone'),
            );
          },
        );
      },
    );
  }

  Future<void> _register() async {
    final saved = await showDialog<_PersonDraft>(
      context: context,
      builder: (context) => const _PersonDialog(),
    );
    if (saved == null) return;
    try {
      await ref.read(databaseProvider).registerPatient(
        fullName: saved.name,
        gender: saved.gender,
        ageYears: int.tryParse(saved.age),
        phone: saved.phone,
        address: saved.address,
        userId: ref.read(sessionProvider)?.id,
      );
      ref.invalidate(_patientsProvider);
    } on LabException catch (error) {
      if (mounted) showLabMessage(context, error);
    }
  }

  Future<void> _edit(Patient patient) async {
    final saved = await showDialog<_PersonDraft>(
      context: context,
      builder: (context) => _PersonDialog(
        name: patient.fullName,
        gender: patient.gender,
        age: patient.ageYears?.toString() ?? '',
        phone: patient.phone ?? '',
        address: patient.address ?? '',
      ),
    );
    if (saved == null) return;
    await ref.read(databaseProvider).updatePatient(
      id: patient.id,
      fullName: saved.name,
      gender: saved.gender,
      ageYears: int.tryParse(saved.age),
      phone: saved.phone,
      address: saved.address,
      userId: ref.read(sessionProvider)?.id,
    );
    ref.invalidate(_patientsProvider);
  }

  Future<void> _history(Patient patient) async {
    final orders = await ref.read(databaseProvider).ordersForPatient(patient.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(patient.fullName),
          content: SizedBox(
            width: 420,
            child: orders.isEmpty
                ? const Text('No visits yet.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final order in orders)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(order.orderNumber),
                          subtitle: Text('${order.status} · ${order.referredBy ?? 'No doctor'}'),
                        ),
                    ],
                  ),
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        );
      },
    );
  }
}

class _PersonDraft {
  const _PersonDraft(this.name, this.gender, this.age, this.phone, this.address);
  final String name;
  final String gender;
  final String age;
  final String phone;
  final String address;
}

class _PersonDialog extends StatefulWidget {
  const _PersonDialog({
    this.name = '',
    this.gender = 'Male',
    this.age = '',
    this.phone = '',
    this.address = '',
  });

  final String name;
  final String gender;
  final String age;
  final String phone;
  final String address;

  @override
  State<_PersonDialog> createState() => _PersonDialogState();
}

class _PersonDialogState extends State<_PersonDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _age = TextEditingController(text: widget.age);
  late final _phone = TextEditingController(text: widget.phone);
  late final _address = TextEditingController(text: widget.address);
  late var _gender = widget.gender;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.name.isEmpty ? 'New patient' : 'Edit patient'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _name, autofocus: true, decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male')),
                DropdownMenuItem(value: 'Female', child: Text('Female')),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (value) => setState(() => _gender = value ?? 'Male'),
              decoration: const InputDecoration(labelText: 'Gender'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _age, decoration: const InputDecoration(labelText: 'Age (years)')),
            const SizedBox(height: 12),
            TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone')),
            const SizedBox(height: 12),
            TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              _PersonDraft(_name.text, _gender, _age.text, _phone.text, _address.text),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
