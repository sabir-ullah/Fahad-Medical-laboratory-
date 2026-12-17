import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'seed.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Users,
    Patients,
    Doctors,
    Departments,
    Tests,
    TestParameters,
    ReferenceRanges,
    Orders,
    OrderItems,
    Results,
    Payments,
    AuditLogs,
    AppSettings,
    IdSequences,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.databaseFile});

  AppDatabase.memory() : this(NativeDatabase.memory());

  /// SQLite file under the per-user app-data folder, not beside the exe.
  static Future<AppDatabase> open() async {
    final support = await getApplicationSupportDirectory();
    final folder = Directory(p.join(support.path, 'MediLab'));
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, 'medilab.sqlite'));
    return AppDatabase(NativeDatabase(file), databaseFile: file);
  }

  final File? databaseFile;

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
    onCreate: (m) async {
      await m.createAll();
      await seedLaboratory(this);
    },
    onUpgrade: (m, from, to) async {
      if (from < 3) await m.addColumn(orderItems, orderItems.remarks);
      if (from < 2) await upgradeCbcPanel(this);
      if (from < 4) await removeDroppedCbcParameters(this);
      if (from < 5) await upgradePathologistSignature(this);
      if (from < 6) await upgradeLabContacts(this);
    },
  );
}

class LabException implements Exception {
  LabException(this.message);

  final String message;

  @override
  String toString() => message;
}
