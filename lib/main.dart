import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/medilab_app.dart';
import 'app/theme/theme_controller.dart';
import 'core/bootstrap.dart';
import 'core/database/app_database.dart';
import 'core/database/lab_store.dart';
import 'core/providers.dart';

Future<void> main() async {
  final preferences = await bootstrap();
  final database = await AppDatabase.open();
  final rememberedId = preferences.getInt('session.userId');
  final remembered = rememberedId == null ? null : await database.findUser(rememberedId);
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        databaseProvider.overrideWithValue(database),
        initialSessionProvider.overrideWithValue(remembered),
      ],
      child: const MediLabApp(),
    ),
  );
}
