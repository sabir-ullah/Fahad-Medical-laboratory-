import 'package:drift/drift.dart';

/// Local staff accounts. Passwords are bcrypt hashes, never plaintext.
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get username => text().unique()();
  TextColumn get passwordHash => text()();
  TextColumn get fullName => text()();
  TextColumn get role => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Patients extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mrn => text().unique()();
  TextColumn get fullName => text()();
  TextColumn get gender => text()();
  DateTimeColumn get dateOfBirth => dateTime().nullable()();
  IntColumn get ageYears => integer().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get nationalId => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Doctors extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fullName => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get specialty => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Departments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class Tests extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().unique()();
  TextColumn get name => text()();
  IntColumn get departmentId =>
      integer().references(Departments, #id, onDelete: KeyAction.restrict)();
  TextColumn get specimenType => text()();
  TextColumn get unit => text().nullable()();
  RealColumn get price => real()();
  IntColumn get turnaroundHours => integer().withDefault(const Constant(24))();
  BoolColumn get isPanel => boolean().withDefault(const Constant(false))();
  BoolColumn get isQualitative =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class TestParameters extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get testId =>
      integer().references(Tests, #id, onDelete: KeyAction.restrict)();
  TextColumn get name => text()();
  TextColumn get unit => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isQualitative =>
      boolean().withDefault(const Constant(false))();
}

class ReferenceRanges extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get testId => integer()
      .nullable()
      .references(Tests, #id, onDelete: KeyAction.restrict)();
  IntColumn get testParameterId => integer()
      .nullable()
      .references(TestParameters, #id, onDelete: KeyAction.restrict)();
  TextColumn get gender => text().nullable()();
  IntColumn get minAge => integer().withDefault(const Constant(0))();
  IntColumn get maxAge => integer().withDefault(const Constant(200))();
  TextColumn get ageUnit => text().withDefault(const Constant('years'))();
  RealColumn get lowValue => real().nullable()();
  RealColumn get highValue => real().nullable()();
  TextColumn get textRange => text().nullable()();
  RealColumn get criticalLow => real().nullable()();
  RealColumn get criticalHigh => real().nullable()();
}

class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get orderNumber => text().unique()();
  IntColumn get patientId =>
      integer().references(Patients, #id, onDelete: KeyAction.restrict)();
  IntColumn get doctorId => integer()
      .nullable()
      .references(Doctors, #id, onDelete: KeyAction.restrict)();
  TextColumn get referredBy => text().nullable()();
  DateTimeColumn get orderDate => dateTime()();
  TextColumn get status => text()();
  RealColumn get subtotal => real()();
  RealColumn get discount => real().withDefault(const Constant(0))();
  TextColumn get discountLabel => text().withDefault(const Constant(''))();
  RealColumn get tax => real().withDefault(const Constant(0))();
  RealColumn get total => real()();
  TextColumn get paymentStatus => text()();
  IntColumn get createdBy => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class OrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.restrict)();
  IntColumn get testId =>
      integer().references(Tests, #id, onDelete: KeyAction.restrict)();
  RealColumn get priceAtOrder => real()();
  TextColumn get accessionNumber => text()();
  TextColumn get specimenType => text()();
  TextColumn get status => text()();
  TextColumn get unableReason => text().nullable()();
  TextColumn get remarks => text().nullable()();
}

class Results extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderItemId =>
      integer().references(OrderItems, #id, onDelete: KeyAction.restrict)();
  IntColumn get testParameterId => integer().nullable()();
  RealColumn get valueNumeric => real().nullable()();
  TextColumn get valueText => text().nullable()();
  TextColumn get flag => text().nullable()();
  IntColumn get enteredBy => integer().nullable()();
  DateTimeColumn get enteredAt => dateTime().nullable()();
  IntColumn get verifiedBy => integer().nullable()();
  DateTimeColumn get verifiedAt => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.restrict)();
  RealColumn get amount => real()();
  TextColumn get method => text()();
  DateTimeColumn get paidAt => dateTime()();
  IntColumn get receivedBy => integer().nullable()();
}

class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().nullable()();
  TextColumn get action => text()();
  TextColumn get entity => text()();
  TextColumn get entityId => text().nullable()();
  TextColumn get afterJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('AppSetting')
class AppSettings extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Daily and yearly counters for MRN, accession, and order numbers.
class IdSequences extends Table {
  TextColumn get name => text()();
  TextColumn get period => text()();
  IntColumn get lastValue => integer()();

  @override
  Set<Column> get primaryKey => {name, period};
}
