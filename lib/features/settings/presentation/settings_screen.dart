import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/lab_store.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';
import '../../orders/presentation/new_order_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _tagline = TextEditingController();
  final _iso = TextEditingController();
  final _assistant = TextEditingController();
  final _tech = TextEditingController();
  final _pathologist = TextEditingController();
  final _symbol = TextEditingController();
  final _tax = TextEditingController();
  final _disclaimer = TextEditingController();
  final _currentPassword = TextEditingController();
  final _nextPassword = TextEditingController();
  var _approval = false;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final profile = await ref.read(databaseProvider).loadProfile();
    if (!mounted) return;
    setState(() {
      _name.text = profile.name;
      _address.text = profile.address;
      _phone.text = profile.phone;
      _email.text = profile.email;
      _tagline.text = profile.tagline;
      _iso.text = profile.isoCertification;
      _assistant.text = profile.assistantName;
      _tech.text = profile.techName;
      _pathologist.text = profile.pathologistName;
      _symbol.text = profile.currencySymbol;
      _tax.text = profile.taxPercent.toString();
      _disclaimer.text = profile.disclaimer;
      _approval = profile.requireApproval;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    _tagline.dispose();
    _iso.dispose();
    _assistant.dispose();
    _tech.dispose();
    _pathologist.dispose();
    _symbol.dispose();
    _tax.dispose();
    _disclaimer.dispose();
    _currentPassword.dispose();
    _nextPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Center(child: CircularProgressIndicator());
    final audit = ref.watch(_auditProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text('Letterhead', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Laboratory name')),
        const SizedBox(height: 8),
        TextField(controller: _tagline, decoration: const InputDecoration(labelText: 'Tagline')),
        const SizedBox(height: 8),
        TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _iso,
          decoration: const InputDecoration(labelText: 'ISO certification'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _assistant,
          decoration: const InputDecoration(labelText: 'Lab assistant name'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _tech,
          minLines: 2,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Medical lab technologist signature',
            helperText: 'Prints on the left of the report. First line is the name.',
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _pathologist,
          minLines: 2,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Lab incharge signature',
            helperText: 'First line is the name. Each line below prints under it on the report.',
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _symbol,
                decoration: const InputDecoration(labelText: 'Currency symbol'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _tax,
                decoration: const InputDecoration(labelText: 'Tax percent'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _disclaimer,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Report footer'),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _approval,
          onChanged: (value) => setState(() => _approval = value),
          title: const Text('Require verification before a report can be printed'),
        ),
        FilledButton(
          onPressed: () async {
            await ref.read(databaseProvider).saveProfile(
              LabProfile(
                name: _name.text,
                address: _address.text,
                phone: _phone.text,
                email: _email.text,
                tagline: _tagline.text,
                isoCertification: _iso.text,
                assistantName: _assistant.text,
                techName: _tech.text,
                pathologistName: _pathologist.text,
                currencySymbol: _symbol.text,
                taxPercent: double.tryParse(_tax.text) ?? 0,
                requireApproval: _approval,
                disclaimer: _disclaimer.text,
              ),
              ref.read(sessionProvider)?.id,
            );
            ref.invalidate(labProfileProvider);
            if (context.mounted) showLabMessage(context, 'Letterhead saved.');
          },
          child: const Text('Save letterhead'),
        ),
        const SizedBox(height: 24),
        Text('Password', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _currentPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Current password'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nextPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New password'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final user = ref.read(sessionProvider);
            if (user == null) return;
            try {
              await ref.read(databaseProvider).changePassword(
                userId: user.id,
                currentPassword: _currentPassword.text,
                nextPassword: _nextPassword.text,
              );
              _currentPassword.clear();
              _nextPassword.clear();
              if (context.mounted) showLabMessage(context, 'Password changed.');
            } catch (error) {
              if (context.mounted) showLabMessage(context, error);
            }
          },
          child: const Text('Change password'),
        ),
        const SizedBox(height: 24),
        Text('Backup', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const Text('Copies the database file. Keep it on a USB drive.'),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final source = ref.read(databaseProvider).databaseFile;
            if (source == null) return;
            await ref.read(databaseProvider).customStatement('PRAGMA wal_checkpoint(FULL)');
            final saved = await FilePicker.saveFile(
              dialogTitle: 'Save database backup',
              fileName: 'medilab-backup.sqlite',
              bytes: await source.readAsBytes(),
            );
            if (saved != null && context.mounted) showLabMessage(context, 'Backup saved.');
          },
          child: const Text('Backup now'),
        ),
        const SizedBox(height: 24),
        Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
        audit.when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => Text('$error'),
          data: (rows) => Column(
            children: [
              for (final row in rows)
                ListTile(
                  dense: true,
                  title: Text('${row.action} ${row.entity} ${row.entityId ?? ''}'),
                  subtitle: Text(row.afterJson ?? ''),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

final _auditProvider = FutureProvider((ref) => ref.watch(databaseProvider).recentAudit());
