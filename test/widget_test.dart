import 'package:fahad_medical_lab/app/medilab_app.dart';
import 'package:fahad_medical_lab/app/router/app_routes.dart';
import 'package:fahad_medical_lab/app/theme/theme_controller.dart';
import 'package:fahad_medical_lab/core/database/app_database.dart';
import 'package:fahad_medical_lab/core/database/lab_store.dart';
import 'package:fahad_medical_lab/core/providers.dart';
import 'package:fahad_medical_lab/core/utils/date_label.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(SharedPreferences, AppDatabase, User?)> _signedIn() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final database = AppDatabase.memory();
  addTearDown(database.close);
  final admin = await database.authenticate('admin', 'admin123');
  return (preferences, database, admin);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('dates and greetings use a stable English label', () {
    expect(formatLongDate(DateTime(2026, 9, 23)), 'September 23, 2026');
    expect(greetingFor(DateTime(2026, 9, 23, 9)), 'Good morning');
    expect(greetingFor(DateTime(2026, 9, 23, 14)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 9, 23, 20)), 'Good evening');
  });

  test('navigation paths are unique', () {
    final paths = AppRoute.values.map((route) => route.path).toSet();
    expect(paths.length, AppRoute.values.length);
    expect(AppRoute.match('/missing'), AppRoute.dashboard);
  });

  testWidgets('shell opens on the dashboard and can reach patients', (
    tester,
  ) async {
    final (preferences, database, admin) = await _signedIn();

    tester.view.physicalSize = const Size(1024, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseProvider.overrideWithValue(database),
          initialSessionProvider.overrideWithValue(admin),
        ],
        child: const MediLabApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Patients today'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsWidgets);

    await tester.tap(find.text('Patients').first);
    await tester.pumpAndSettle();

    expect(find.text('New patient'), findsOneWidget);
  });

  testWidgets('wide window shows the search field and local-only label', (
    tester,
  ) async {
    final (preferences, database, admin) = await _signedIn();

    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          databaseProvider.overrideWithValue(database),
          initialSessionProvider.overrideWithValue(admin),
        ],
        child: const MediLabApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Local only'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Ctrl K'), findsOneWidget);
  });
}
