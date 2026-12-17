import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  return GoRouter(
    initialLocation: AppRoute.dashboard.path,
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = ref.read(sessionProvider) != null;
      final loggingIn = state.uri.path == '/login';
      if (!signedIn && !loggingIn) return '/login';
      if (signedIn && (loggingIn || state.uri.path == '/')) {
        return AppRoute.dashboard.path;
      }
      if (state.uri.path == '/') return '/login';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(location: state.uri.path, child: child);
        },
        routes: [
          for (final route in AppRoute.values)
            GoRoute(
              path: route.path,
              builder: (context, state) => buildScreen(route),
            ),
        ],
      ),
    ],
  );
});
