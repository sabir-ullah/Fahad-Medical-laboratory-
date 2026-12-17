import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_info.dart';
import '../../core/providers.dart';
import '../../core/widgets/lab_logo.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import 'command_palette.dart';
import 'top_bar.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final route = AppRoute.match(location);

    return Scaffold(
      body: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () {
            showCommandPalette(context);
          },
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
            showCommandPalette(context);
          },
          const SingleActivator(LogicalKeyboardKey.keyB, control: true): () {
            ref.read(sidebarCollapsedProvider.notifier).toggle();
          },
          const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
            context.go(AppRoute.newOrder.path);
          },
          const SingleActivator(LogicalKeyboardKey.keyP, control: true): () {
            showReservedAction(
              context,
              'Print opens once reports, labels, and receipts are connected.',
            );
          },
          const SingleActivator(LogicalKeyboardKey.slash, control: true): () {
            showShortcutHelp(context);
          },
        },
        child: Focus(
          autofocus: true,
          child: Row(
            children: [
              const AppSidebar(),
              Expanded(
                child: Column(
                  children: [
                    AppTopBar(route: route),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final location = GoRouterState.of(context).uri.path;
    final current = AppRoute.match(location);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: collapsed ? 84 : 272,
      clipBehavior: Clip.hardEdge,
      color: isDark ? AppColors.sidebarDark : AppColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: collapsed ? 16 : 18),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 14 : 16),
              child: _BrandMark(collapsed: collapsed),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final section in AppSection.values) ...[
                    if (!collapsed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                        child: Text(
                          section.label.toUpperCase(),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.45),
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      )
                    else
                      const SizedBox(height: 8),
                    for (final route in AppRoute.values.where(
                      (item) => item.section == section,
                    ))
                      _NavTile(
                        route: route,
                        selected: route == current,
                        collapsed: collapsed,
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: _SessionChip(collapsed: collapsed),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final plate = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: LabLogo(height: collapsed ? 40 : 108),
      ),
    );

    if (collapsed) {
      return Tooltip(message: AppInfo.name, child: plate);
    }
    return plate;
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.route,
    required this.selected,
    required this.collapsed,
  });

  final AppRoute route;
  final bool selected;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? Colors.white
        : Colors.white.withValues(alpha: 0.78);
    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: Colors.white.withValues(alpha: 0.06),
          onTap: () => context.go(route.path),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = collapsed || constraints.maxWidth < 72;
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 0 : 12,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: compact
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Icon(
                      selected ? route.selectedIcon : route.icon,
                      size: 20,
                      color: selected ? AppColors.tealBright : color,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          route.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                            color: color,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    if (!collapsed) return tile;
    return Tooltip(message: route.label, child: tile);
  }
}

class _SessionChip extends ConsumerWidget {
  const _SessionChip({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    final name = user?.fullName ?? 'Signed out';
    final role = user?.role ?? '';

    return LayoutBuilder(
      builder: (context, constraints) {
        // During the expand animation width is still narrow while
        // [collapsed] is already false — size the chip from real width.
        final compact = collapsed || constraints.maxWidth < 140;
        final chip = DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 0 : 12,
              vertical: compact ? 6 : 10,
            ),
            child: compact
                ? Center(
                    child: PopupMenuButton<String>(
                      tooltip: name,
                      padding: EdgeInsets.zero,
                      onSelected: (value) {
                        if (value == 'signOut') {
                          ref.read(sessionProvider.notifier).signOut();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          enabled: false,
                          child: Text(name),
                        ),
                        const PopupMenuItem(
                          value: 'signOut',
                          child: Text('Sign out'),
                        ),
                      ],
                      child: const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: Colors.white70,
                      ),
                    ),
                  )
                : Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 18,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              role.isEmpty ? 'Local account' : role,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Sign out',
                        visualDensity: VisualDensity.compact,
                        onPressed: () =>
                            ref.read(sessionProvider.notifier).signOut(),
                        icon: const Icon(
                          Icons.logout,
                          size: 18,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
          ),
        );
        return chip;
      },
    );
  }
}

void showReservedAction(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
