import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/lab_store.dart';
import '../../../core/logic/billing_math.dart';
import '../../../core/printing/print_actions.dart';
import '../../../core/providers.dart';

final _catalogProvider = FutureProvider<List<CatalogEntry>>((ref) {
  return ref.watch(databaseProvider).listCatalog();
});

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(_catalogProvider);
    final symbol = ref.watch(databaseProvider).loadProfile().then((profile) => profile.currencySymbol);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _edit(context, ref, null),
              icon: const Icon(Icons.add),
              label: const Text('Add test'),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: catalog.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('$error')),
              data: (rows) {
                return FutureBuilder(
                  future: symbol,
                  builder: (context, snapshot) {
                    final money = snapshot.data ?? 'Rs';
                    return Card(
                      child: ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final entry = rows[index];
                          return ListTile(
                            title: Text('${entry.test.code} · ${entry.test.name}'),
                            subtitle: Text('${entry.department} · ${entry.test.specimenType}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(formatMoney(entry.test.price, money)),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => _edit(context, ref, entry),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, CatalogEntry? entry) async {
    final departments = await ref.read(databaseProvider).listDepartments();
    if (!context.mounted) return;
    final code = TextEditingController(text: entry?.test.code ?? '');
    final name = TextEditingController(text: entry?.test.name ?? '');
    final specimen = TextEditingController(text: entry?.test.specimenType ?? 'Serum');
    final price = TextEditingController(text: entry?.test.price.toStringAsFixed(0) ?? '');
    final unit = TextEditingController(text: entry?.test.unit ?? '');
    var departmentId = entry?.test.departmentId ?? departments.first.id;
    var qualitative = entry?.test.isQualitative ?? false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(entry == null ? 'Add test' : 'Edit test'),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: code, decoration: const InputDecoration(labelText: 'Code')),
                    TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
                    DropdownButton<int>(
                      value: departmentId,
                      items: [
                        for (final department in departments)
                          DropdownMenuItem(value: department.id, child: Text(department.name)),
                      ],
                      onChanged: (value) => setLocal(() => departmentId = value ?? departmentId),
                    ),
                    TextField(controller: specimen, decoration: const InputDecoration(labelText: 'Specimen')),
                    TextField(controller: price, decoration: const InputDecoration(labelText: 'Price')),
                    TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit')),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: qualitative,
                      onChanged: (value) => setLocal(() => qualitative = value ?? false),
                      title: const Text('Text result (Positive / Negative)'),
                    ),
                  ],
                ),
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
    if (ok == true) {
      try {
        await ref.read(databaseProvider).saveTest(
          id: entry?.test.id,
          code: code.text,
          name: name.text,
          departmentId: departmentId,
          specimen: specimen.text,
          price: double.tryParse(price.text) ?? 0,
          unit: unit.text,
          qualitative: qualitative,
          userId: ref.read(sessionProvider)?.id,
        );
        ref.invalidate(_catalogProvider);
      } on LabException catch (error) {
        if (context.mounted) showLabMessage(context, error);
      }
    }
    code.dispose();
    name.dispose();
    specimen.dispose();
    price.dispose();
    unit.dispose();
  }
}
