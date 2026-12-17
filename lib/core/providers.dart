import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/theme_controller.dart';
import 'database/app_database.dart';
import 'database/lab_store.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw StateError('The local database is opened in main before the app starts.');
});

/// Restored account, if "remember me" was on at the last sign-in.
final initialSessionProvider = Provider<User?>((ref) => null);

final sessionProvider = NotifierProvider<SessionController, User?>(
  SessionController.new,
);

class SessionController extends Notifier<User?> {
  @override
  User? build() => ref.watch(initialSessionProvider);

  Future<String?> signIn(
    String username,
    String password, {
    required bool remember,
  }) async {
    final user = await ref.read(databaseProvider).authenticate(username, password);
    if (user == null) return 'Username or password is wrong.';
    state = user;
    final preferences = ref.read(sharedPreferencesProvider);
    if (remember) {
      await preferences.setInt('session.userId', user.id);
    } else {
      await preferences.remove('session.userId');
    }
    return null;
  }

  Future<void> signOut() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove('session.userId');
  }
}
