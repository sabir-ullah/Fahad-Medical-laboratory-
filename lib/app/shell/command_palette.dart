import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../router/app_routes.dart';
import '../theme/app_colors.dart';

Future<void> showCommandPalette(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const CommandPaletteDialog(),
  );
}

Future<void> showShortcutHelp(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const ShortcutHelpDialog(),
  );
}

class CommandPaletteDialog extends StatefulWidget {
  const CommandPaletteDialog({super.key});

  @override
  State<CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<CommandPaletteDialog> {
  final _controller = TextEditingController();
  var _query = '';
  var _selected = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<AppRoute> get _matches {
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) return AppRoute.values;
    return AppRoute.values.where((route) {
      return route.label.toLowerCase().contains(needle) ||
          route.summary.toLowerCase().contains(needle) ||
          route.section.label.toLowerCase().contains(needle);
    }).toList();
  }

  void _open(AppRoute route) {
    Navigator.of(context).pop();
    context.go(route.path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matches = _matches;
    if (_selected >= matches.length) _selected = 0;

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(top: 80, left: 24, right: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Jump to a screen',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() {
                  _query = value;
                  _selected = 0;
                }),
                onSubmitted: (_) {
                  if (matches.isNotEmpty) _open(matches[_selected]);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Patient and order lookup is added with the registry.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              if (matches.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No matching screen.'),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final route = matches[index];
                      final selected = index == _selected;
                      return ListTile(
                        selected: selected,
                        selectedTileColor: AppColors.teal.withValues(
                          alpha: 0.08,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: Icon(route.icon),
                        title: Text(route.label),
                        subtitle: Text(route.summary),
                        trailing: Text(
                          route.section.label,
                          style: theme.textTheme.labelSmall,
                        ),
                        onTap: () => _open(route),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShortcutHelpDialog extends StatelessWidget {
  const ShortcutHelpDialog({super.key});

  @override
  Widget build(BuildContext context) {
    const rows = [
      ('Ctrl+K', 'Open search'),
      ('Ctrl+F', 'Open search'),
      ('Ctrl+N', 'Go to New Order'),
      ('Ctrl+B', 'Collapse or expand the sidebar'),
      ('Ctrl+P', 'Print (reserved for reports)'),
      ('Ctrl+/', 'Show this list'),
      ('Esc', 'Close a dialog'),
    ];

    return AlertDialog(
      title: const Text('Keyboard shortcuts'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        row.$1,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(child: Text(row.$2)),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
