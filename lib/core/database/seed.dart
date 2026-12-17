import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';

import 'app_database.dart';
import 'lab_store.dart';

/// First launch only. Creates the admin account, letterhead defaults, and a
/// starter catalog so reception can book tests immediately.
///
/// Default sign-in is username `admin` and password `admin123`.
Future<void> seedLaboratory(AppDatabase db) async {
  final hash = BCrypt.hashpw('admin123', BCrypt.gensalt());
  await db.into(db.users).insert(
    UsersCompanion.insert(
      username: 'admin',
      passwordHash: hash,
      fullName: 'Laboratory Admin',
      role: 'admin',
    ),
  );

  const settings = {
    'lab.name': defaultLabName,
    'lab.address': defaultLabAddress,
    'lab.phone': defaultLabPhone,
    'lab.email': defaultLabEmail,
    'lab.tagline': 'ACCURATE DIAGNOSTICS - TRUSTED CARE',
    'lab.isoCertification': '',
    'lab.assistantName': '',
    'lab.techName': defaultTechSignature,
    'lab.pathologistName': defaultPathologistSignature,
    'lab.currencySymbol': 'Rs',
    'lab.taxPercent': '0',
    'lab.requireApproval': 'false',
    'lab.disclaimer': defaultLabDisclaimer,
  };
  for (final entry in settings.entries) {
    await db.into(db.appSettings).insert(
      AppSettingsCompanion.insert(key: entry.key, value: entry.value),
    );
  }

  Future<int> department(String name) {
    return db.into(db.departments).insert(
      DepartmentsCompanion.insert(name: name),
    );
  }

  final hematology = await department('Hematology');
  final biochemistry = await department('Biochemistry');
  final microbiology = await department('Microbiology');
  final serology = await department('Serology');

  await _panel(
    db,
    departmentId: hematology,
    code: 'CBC',
    name: 'Complete Blood Count',
    specimen: 'EDTA Blood',
    price: 800,
    parameters: _cbcParameters,
  );

  await _simple(
    db,
    departmentId: hematology,
    code: 'ESR',
    name: 'ESR',
    specimen: 'EDTA Blood',
    price: 200,
    unit: 'mm/hr',
    ranges: [
      _Range(gender: 'Male', low: 0, high: 15),
      _Range(gender: 'Female', low: 0, high: 20),
    ],
  );

  await _panel(
    db,
    departmentId: biochemistry,
    code: 'LFT',
    name: 'Liver Function Tests',
    specimen: 'Serum',
    price: 1500,
    parameters: [
      _Param('ALT', 'U/L', ranges: [_Range(low: 0, high: 41)]),
      _Param('AST', 'U/L', ranges: [_Range(low: 0, high: 40)]),
      _Param('ALP', 'U/L', ranges: [_Range(low: 40, high: 129)]),
      _Param('Total Bilirubin', 'mg/dL', ranges: [
        _Range(low: 0.1, high: 1.2, criticalHigh: 15),
      ]),
    ],
  );

  await _panel(
    db,
    departmentId: biochemistry,
    code: 'RFT',
    name: 'Renal Function Tests',
    specimen: 'Serum',
    price: 1200,
    parameters: [
      _Param('Urea', 'mg/dL', ranges: [
        _Range(low: 15, high: 45, criticalHigh: 200),
      ]),
      _Param('Creatinine', 'mg/dL', ranges: [
        _Range(gender: 'Male', low: 0.7, high: 1.3, criticalHigh: 10),
        _Range(gender: 'Female', low: 0.6, high: 1.1, criticalHigh: 10),
      ]),
    ],
  );

  await _panel(
    db,
    departmentId: biochemistry,
    code: 'LIPID',
    name: 'Lipid Profile',
    specimen: 'Serum',
    price: 1800,
    parameters: [
      _Param('Cholesterol', 'mg/dL', ranges: [_Range(low: 0, high: 200)]),
      _Param('Triglycerides', 'mg/dL', ranges: [_Range(low: 0, high: 150)]),
      _Param('HDL', 'mg/dL', ranges: [_Range(low: 40, high: 60)]),
      _Param('LDL', 'mg/dL', ranges: [_Range(low: 0, high: 100)]),
    ],
  );

  await _simple(
    db,
    departmentId: biochemistry,
    code: 'FBS',
    name: 'Fasting Blood Sugar',
    specimen: 'Fluoride Plasma',
    price: 200,
    unit: 'mg/dL',
    ranges: [_Range(low: 70, high: 100, criticalLow: 50, criticalHigh: 400)],
  );

  await _simple(
    db,
    departmentId: biochemistry,
    code: 'HBA1C',
    name: 'HbA1c',
    specimen: 'EDTA Blood',
    price: 1200,
    unit: '%',
    ranges: [_Range(low: 4, high: 5.6)],
  );

  await _simple(
    db,
    departmentId: biochemistry,
    code: 'CA',
    name: 'Calcium',
    specimen: 'Serum',
    price: 500,
    unit: 'mg/dL',
    ranges: [_Range(low: 8.5, high: 10.5, criticalLow: 6, criticalHigh: 13)],
  );

  await _simple(
    db,
    departmentId: biochemistry,
    code: 'TSH',
    name: 'TSH',
    specimen: 'Serum',
    price: 1000,
    unit: 'uIU/mL',
    ranges: [_Range(low: 0.4, high: 4.5)],
  );

  await _panel(
    db,
    departmentId: microbiology,
    code: 'URE',
    name: 'Urine R/E',
    specimen: 'Urine',
    price: 400,
    parameters: [
      _Param('Color', null, qualitative: true),
      _Param('Appearance', null, qualitative: true),
      _Param('Protein', null, qualitative: true),
      _Param('Glucose', null, qualitative: true),
      _Param('Pus cells', '/HPF', ranges: [_Range(low: 0, high: 5)]),
    ],
  );

  await _simple(
    db,
    departmentId: serology,
    code: 'BG',
    name: 'Blood Group',
    specimen: 'EDTA Blood',
    price: 300,
    qualitative: true,
    textRange: 'A+, A-, B+, B-, AB+, AB-, O+, O-',
  );

  await _simple(
    db,
    departmentId: serology,
    code: 'HBSAG',
    name: 'HBsAg',
    specimen: 'Serum',
    price: 600,
    qualitative: true,
    textRange: 'Negative / Positive',
  );

  await _simple(
    db,
    departmentId: serology,
    code: 'HCV',
    name: 'Anti-HCV',
    specimen: 'Serum',
    price: 700,
    qualitative: true,
    textRange: 'Negative / Positive',
  );

  await _simple(
    db,
    departmentId: serology,
    code: 'WIDAL',
    name: 'Widal Test',
    specimen: 'Serum',
    price: 600,
    qualitative: true,
    textRange: 'Non-reactive / Reactive',
  );
}

/// Full analyzer CBC in report order. Aliases match names used by older
/// catalogs so [upgradeCbcPanel] renames those rows instead of duplicating.
const _cbcParameters = [
  _Param('Total WBC Count (WBC)', 'x10^9/L', aliases: ['WBC'], ranges: [
    _Range(low: 4, high: 11, criticalLow: 1, criticalHigh: 30),
  ]),
  _Param('Neutrophils (NEU%)', '%', aliases: ['Neutrophils', 'NEU%'], ranges: [
    _Range(low: 40, high: 75),
  ]),
  _Param('Lymphocytes (LYM%)', '%', aliases: ['Lymphocytes', 'LYM%'], ranges: [
    _Range(low: 20, high: 45),
  ]),
  _Param('Monocytes (MON%)', '%', aliases: ['Monocytes', 'MON%'], ranges: [
    _Range(low: 2, high: 10),
  ]),
  _Param('Eosinophils (EOS%)', '%', aliases: ['Eosinophils', 'EOS%'], ranges: [
    _Range(low: 1, high: 6),
  ]),
  _Param('Basophils (BAS%)', '%', aliases: ['Basophils', 'BAS%'], ranges: [
    _Range(low: 0, high: 1),
  ]),
  _Param('Total RBC Count (RBC)', 'x10^12/L', aliases: ['RBC'], ranges: [
    _Range(gender: 'Male', low: 4.5, high: 5.9),
    _Range(gender: 'Female', low: 4.0, high: 5.2),
  ]),
  _Param('Hemoglobin (HGB)', 'g/dL', aliases: ['Hemoglobin', 'HGB', 'Hb'], ranges: [
    _Range(low: 11, high: 16, criticalLow: 7, criticalHigh: 20, maxAge: 17),
    _Range(gender: 'Male', low: 13, high: 17, criticalLow: 7, criticalHigh: 20, minAge: 18),
    _Range(gender: 'Female', low: 12, high: 15, criticalLow: 7, criticalHigh: 20, minAge: 18),
  ]),
  _Param('Hematocrit (HCT)', '%', aliases: ['Hematocrit', 'HCT', 'PCV'], ranges: [
    _Range(gender: 'Male', low: 40, high: 52),
    _Range(gender: 'Female', low: 36, high: 46),
  ]),
  _Param('Mean Cell Volume (MCV)', 'fL', aliases: ['MCV'], ranges: [
    _Range(low: 80, high: 100),
  ]),
  _Param('Mean Cell Hemoglobin (MCH)', 'pg', aliases: ['MCH'], ranges: [
    _Range(low: 27, high: 32),
  ]),
  _Param('Mean Cell Hb Concentration (MCHC)', 'g/dL', aliases: ['MCHC'], ranges: [
    _Range(low: 32, high: 36),
  ]),
  _Param('RDW-CV', '%', aliases: ['RDW'], ranges: [
    _Range(low: 11.5, high: 14.5),
  ]),
  _Param('RDW-SD', 'fL', ranges: [
    _Range(low: 39, high: 46),
  ]),
  _Param('Platelet Count (PLT)', 'x10^9/L', aliases: ['Platelets', 'PLT'], ranges: [
    _Range(low: 150, high: 450, criticalLow: 20, criticalHigh: 1000),
  ]),
  _Param('Plateletcrit (PCT)', '%', aliases: ['PCT'], ranges: [
    _Range(low: 0.17, high: 0.35),
  ]),
  _Param('Platelet Large Cell Ratio (P-LCR)', '%', aliases: ['P-LCR'], ranges: [
    _Range(low: 13, high: 43),
  ]),
];

/// Brings an existing CBC panel up to [_cbcParameters]: renames and reorders
/// rows it recognises, adds the missing ones with their reference ranges.
/// Ranges already on recognised rows are left alone in case the lab edited
/// them.
Future<void> upgradeCbcPanel(AppDatabase db) async {
  final test = await (db.select(db.tests)
        ..where((t) => t.code.equals('CBC')))
      .getSingleOrNull();
  if (test == null) return;

  final existing = await (db.select(db.testParameters)
        ..where((p) => p.testId.equals(test.id)))
      .get();
  final byName = {for (final row in existing) row.name.toLowerCase(): row};

  for (var i = 0; i < _cbcParameters.length; i++) {
    final param = _cbcParameters[i];
    final match = [param.name, ...param.aliases]
        .map((name) => byName[name.toLowerCase()])
        .nonNulls
        .firstOrNull;
    if (match != null) {
      await (db.update(db.testParameters)
            ..where((p) => p.id.equals(match.id)))
          .write(
        TestParametersCompanion(
          name: Value(param.name),
          unit: Value(param.unit),
          sortOrder: Value(i),
        ),
      );
      continue;
    }
    final paramId = await db.into(db.testParameters).insert(
      TestParametersCompanion.insert(
        testId: test.id,
        name: param.name,
        unit: Value(param.unit),
        sortOrder: Value(i),
        isQualitative: Value(param.qualitative),
      ),
    );
    for (final range in param.ranges) {
      await _insertRange(db, range, parameterId: paramId);
    }
  }
}

/// Parameters dropped from the CBC panel after [upgradeCbcPanel] had already
/// added them on some installs.
const _droppedCbcParameters = [
  'Neutrophils Absolute (NEU#)', 'NEU#',
  'Lymphocytes Absolute (LYM#)', 'LYM#',
  'Monocytes Absolute (MON#)', 'MON#',
  'Eosinophils Absolute (EOS#)', 'EOS#',
  'Basophils Absolute (BAS#)', 'BAS#',
  'Mean Platelet Volume (MPV)', 'MPV',
  'Platelet Distribution Width (PDW)', 'PDW',
];

/// Deletes [_droppedCbcParameters] from the CBC panel along with their
/// reference ranges and any result rows booked against them, then closes the
/// gaps in sort order.
Future<void> removeDroppedCbcParameters(AppDatabase db) async {
  final test = await (db.select(db.tests)
        ..where((t) => t.code.equals('CBC')))
      .getSingleOrNull();
  if (test == null) return;

  final dropped = {for (final name in _droppedCbcParameters) name.toLowerCase()};
  final existing = await (db.select(db.testParameters)
        ..where((p) => p.testId.equals(test.id))
        ..orderBy([(p) => OrderingTerm(expression: p.sortOrder)]))
      .get();

  var order = 0;
  for (final row in existing) {
    if (!dropped.contains(row.name.toLowerCase())) {
      await (db.update(db.testParameters)..where((p) => p.id.equals(row.id)))
          .write(TestParametersCompanion(sortOrder: Value(order++)));
      continue;
    }
    await (db.delete(db.results)
          ..where((r) => r.testParameterId.equals(row.id)))
        .go();
    await (db.delete(db.referenceRanges)
          ..where((r) => r.testParameterId.equals(row.id)))
        .go();
    await (db.delete(db.testParameters)..where((p) => p.id.equals(row.id)))
        .go();
  }
}

/// Replaces the original one-line pathologist name with the full signature
/// block, unless the lab already typed its own.
Future<void> upgradePathologistSignature(AppDatabase db) async {
  await (db.update(db.appSettings)
        ..where(
          (s) =>
              s.key.equals('lab.pathologistName') &
              s.value.equals('Ahmad Islam (BS MLT, MPhil)'),
        ))
      .write(const AppSettingsCompanion(value: Value(defaultPathologistSignature)));
}

/// Swaps the placeholder phone and email for the lab's real contacts, unless
/// the lab already entered its own in Settings.
Future<void> upgradeLabContacts(AppDatabase db) async {
  const placeholders = {
    'lab.phone': ('+92 300 0000000', defaultLabPhone),
    'lab.email': ('info@advancelab.com', defaultLabEmail),
  };
  for (final MapEntry(:key, value: (old, current)) in placeholders.entries) {
    await (db.update(db.appSettings)
          ..where((s) => s.key.equals(key) & s.value.equals(old)))
        .write(AppSettingsCompanion(value: Value(current)));
  }
}

class _Range {
  const _Range({
    this.gender,
    this.minAge = 0,
    this.maxAge = 200,
    this.low,
    this.high,
    this.criticalLow,
    this.criticalHigh,
    this.text,
  });

  final String? gender;
  final int minAge;
  final int maxAge;
  final double? low;
  final double? high;
  final double? criticalLow;
  final double? criticalHigh;
  final String? text;
}

class _Param {
  const _Param(
    this.name,
    this.unit, {
    this.ranges = const [],
    this.qualitative = false,
    this.aliases = const [],
  });

  final String name;
  final String? unit;
  final List<_Range> ranges;
  final bool qualitative;
  final List<String> aliases;
}

Future<void> _simple(
  AppDatabase db, {
  required int departmentId,
  required String code,
  required String name,
  required String specimen,
  required double price,
  String? unit,
  bool qualitative = false,
  String? textRange,
  List<_Range> ranges = const [],
}) async {
  final testId = await db.into(db.tests).insert(
    TestsCompanion.insert(
      code: code,
      name: name,
      departmentId: departmentId,
      specimenType: specimen,
      unit: Value(unit),
      price: price,
      isQualitative: Value(qualitative),
    ),
  );
  for (final range in ranges) {
    await _insertRange(db, range, testId: testId);
  }
  if (textRange != null) {
    await _insertRange(db, _Range(text: textRange), testId: testId);
  }
}

Future<void> _panel(
  AppDatabase db, {
  required int departmentId,
  required String code,
  required String name,
  required String specimen,
  required double price,
  required List<_Param> parameters,
}) async {
  final testId = await db.into(db.tests).insert(
    TestsCompanion.insert(
      code: code,
      name: name,
      departmentId: departmentId,
      specimenType: specimen,
      price: price,
      isPanel: const Value(true),
    ),
  );
  for (var i = 0; i < parameters.length; i++) {
    final param = parameters[i];
    final paramId = await db.into(db.testParameters).insert(
      TestParametersCompanion.insert(
        testId: testId,
        name: param.name,
        unit: Value(param.unit),
        sortOrder: Value(i),
        isQualitative: Value(param.qualitative),
      ),
    );
    for (final range in param.ranges) {
      await _insertRange(db, range, parameterId: paramId);
    }
  }
}

Future<void> _insertRange(
  AppDatabase db,
  _Range range, {
  int? testId,
  int? parameterId,
}) {
  return db.into(db.referenceRanges).insert(
    ReferenceRangesCompanion.insert(
      testId: Value(testId),
      testParameterId: Value(parameterId),
      gender: Value(range.gender),
      minAge: Value(range.minAge),
      maxAge: Value(range.maxAge),
      lowValue: Value(range.low),
      highValue: Value(range.high),
      textRange: Value(range.text),
      criticalLow: Value(range.criticalLow),
      criticalHigh: Value(range.criticalHigh),
    ),
  );
}
