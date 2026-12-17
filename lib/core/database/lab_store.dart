import 'dart:convert';

import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';

import '../logic/billing_math.dart';
import '../logic/identifiers.dart';
import '../logic/report_rows.dart';
import '../logic/result_flag.dart';
import 'app_database.dart';

/// Signature block printed at the foot of every report. The first line is the
/// name; each following line prints beneath it.
const defaultPathologistSignature = 'Muhammad Adnan\n'
    'Lab Incharge\n'
    'DMLT (Peshawar)';

/// Second signature on the report, printed on the left.
const defaultTechSignature = 'Waseem Khan\n'
    'M.Phil Medical Laboratory Science';

const defaultLabName = 'Fahad Medical Laboratory';
const defaultLabAddress = 'Near Billi Tang Chowk, Billitang, Kohat';
const defaultLabPhone = '03359299910';
const defaultLabEmail = '';
const defaultLabDisclaimer =
    'Fahad Medical Laboratory - Confidential Diagnostic Report';

class NewVisit {
  const NewVisit({
    required this.patientName,
    required this.gender,
    this.ageYears,
    this.phone,
    this.address,
    this.existingPatientId,
    this.doctorName,
    this.doctorPhone,
    this.existingDoctorId,
    required this.testIds,
    required this.discountValue,
    required this.discountIsPercent,
    required this.amountPaid,
    required this.paymentMethod,
    this.userId,
  });

  final String patientName;
  final String gender;
  final int? ageYears;
  final String? phone;
  final String? address;
  final int? existingPatientId;
  final String? doctorName;
  final String? doctorPhone;
  final int? existingDoctorId;
  final List<int> testIds;
  final double discountValue;
  final bool discountIsPercent;
  final double amountPaid;
  final String paymentMethod;
  final int? userId;
}

class CreatedVisit {
  const CreatedVisit({
    required this.orderId,
    required this.orderNumber,
    required this.patientName,
    required this.mrn,
    required this.accessions,
  });

  final int orderId;
  final String orderNumber;
  final String patientName;
  final String mrn;
  final List<String> accessions;
}

class CatalogEntry {
  const CatalogEntry({required this.test, required this.department});

  final Test test;
  final String department;
}

class VisitSummary {
  const VisitSummary({
    required this.order,
    required this.patient,
    required this.itemCount,
    required this.paid,
  });

  final Order order;
  final Patient patient;
  final int itemCount;
  final double paid;

  double get balance => (order.total - paid).clamp(0, double.infinity);
}

class ResultDraft {
  const ResultDraft({
    required this.resultId,
    required this.orderItemId,
    this.numeric,
    required this.text,
    this.flag,
  });

  final int resultId;
  final int orderItemId;
  final double? numeric;
  final String text;
  final ResultFlag? flag;
}

class ResultLine {
  const ResultLine({
    required this.result,
    required this.item,
    required this.test,
    required this.department,
    this.parameter,
    this.rule,
  });

  final Result result;
  final OrderItem item;
  final Test test;
  final String department;
  final TestParameter? parameter;
  final RangeRule? rule;

  String get displayName {
    final parameterName = parameter?.name;
    if (parameterName == null || parameterName.isEmpty) return test.name;
    return '${test.name} — $parameterName';
  }

  bool get qualitative {
    if (parameter != null) return parameter!.isQualitative;
    return test.isQualitative;
  }

  String get unit => parameter?.unit ?? test.unit ?? '';
}

class VisitDetail {
  const VisitDetail({
    required this.order,
    required this.patient,
    required this.doctorName,
    required this.lines,
    required this.paid,
    required this.profile,
  });

  final Order order;
  final Patient patient;
  final String? doctorName;
  final List<ResultLine> lines;
  final double paid;
  final LabProfile profile;

  bool get isVerified =>
      order.status == 'verified' || order.status == 'released';
}

class LabProfile {
  const LabProfile({
    required this.name,
    required this.address,
    required this.phone,
    required this.email,
    required this.tagline,
    required this.isoCertification,
    required this.assistantName,
    required this.techName,
    required this.pathologistName,
    required this.currencySymbol,
    required this.taxPercent,
    required this.requireApproval,
    required this.disclaimer,
  });

  final String name;
  final String address;
  final String phone;
  final String email;
  final String tagline;
  final String isoCertification;
  final String assistantName;
  final String techName;
  final String pathologistName;
  final String currencySymbol;
  final double taxPercent;
  final bool requireApproval;
  final String disclaimer;
}

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.patientsToday,
    required this.pendingSamples,
    required this.completedToday,
    required this.revenueToday,
    required this.currencySymbol,
    required this.week,
  });

  final int patientsToday;
  final int pendingSamples;
  final int completedToday;
  final double revenueToday;
  final String currencySymbol;
  final List<DayVolume> week;
}

class DayVolume {
  const DayVolume({required this.label, required this.orders, required this.revenue});

  final String label;
  final int orders;
  final double revenue;
}

class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.orderCount,
    required this.revenue,
    required this.outstanding,
    required this.testCounts,
    required this.doctorCounts,
  });

  final int orderCount;
  final double revenue;
  final double outstanding;
  final List<CountRow> testCounts;
  final List<CountRow> doctorCounts;
}

class CountRow {
  const CountRow({required this.label, required this.count});

  final String label;
  final int count;
}

extension LabStore on AppDatabase {
  Future<User?> authenticate(String username, String password) async {
    final user = await (select(users)..where(
          (t) => t.username.equals(username.trim()) & t.isActive.equals(true),
        ))
        .getSingleOrNull();
    if (user == null) return null;
    if (!BCrypt.checkpw(password, user.passwordHash)) return null;
    return user;
  }

  Future<User?> findUser(int id) {
    return (select(users)..where((t) => t.id.equals(id) & t.isActive.equals(true)))
        .getSingleOrNull();
  }

  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String nextPassword,
  }) async {
    final user = await findUser(userId);
    if (user == null) throw LabException('Account was not found.');
    if (!BCrypt.checkpw(currentPassword, user.passwordHash)) {
      throw LabException('Current password is wrong.');
    }
    if (nextPassword.trim().length < 6) {
      throw LabException('Use at least 6 characters.');
    }
    final hash = BCrypt.hashpw(nextPassword, BCrypt.gensalt());
    await (update(users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(passwordHash: Value(hash)),
    );
    await _audit(userId: userId, action: 'update', entity: 'users', entityId: '$userId');
  }

  Future<List<Patient>> searchPatients(String query, {int limit = 8}) {
    final like = '%${_like(query)}%';
    final filter = select(patients)..where((t) => t.isActive.equals(true));
    if (query.trim().isNotEmpty) {
      filter.where(
        (t) => t.fullName.like(like) | t.phone.like(like) | t.mrn.like(like),
      );
    }
    filter
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    return filter.get();
  }

  Future<List<Doctor>> searchDoctors(String query, {int limit = 8}) {
    final like = '%${_like(query)}%';
    final filter = select(doctors)..where((t) => t.isActive.equals(true));
    if (query.trim().isNotEmpty) {
      filter.where((t) => t.fullName.like(like) | t.phone.like(like));
    }
    filter
      ..orderBy([(t) => OrderingTerm.asc(t.fullName)])
      ..limit(limit);
    return filter.get();
  }

  Future<List<CatalogEntry>> listCatalog({String query = ''}) async {
    final departmentsById = {
      for (final row in await select(departments).get()) row.id: row.name,
    };
    final like = '%${_like(query)}%';
    final filter = select(tests)..where((t) => t.isActive.equals(true));
    if (query.trim().isNotEmpty) {
      filter.where((t) => t.name.like(like) | t.code.like(like));
    }
    filter.orderBy([(t) => OrderingTerm.asc(t.name)]);
    final rows = await filter.get();
    return [
      for (final test in rows)
        CatalogEntry(
          test: test,
          department: departmentsById[test.departmentId] ?? '',
        ),
    ];
  }

  Future<List<Department>> listDepartments() {
    return (select(departments)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<void> saveTest({
    int? id,
    required String code,
    required String name,
    required int departmentId,
    required String specimen,
    required double price,
    String? unit,
    bool qualitative = false,
    int? userId,
  }) async {
    if (code.trim().isEmpty || name.trim().isEmpty) {
      throw LabException('Code and name are required.');
    }
    if (price < 0) throw LabException('Price cannot be negative.');
    if (id == null) {
      final newId = await into(tests).insert(
        TestsCompanion.insert(
          code: code.trim().toUpperCase(),
          name: name.trim(),
          departmentId: departmentId,
          specimenType: specimen.trim().isEmpty ? 'Blood' : specimen.trim(),
          unit: Value(_blankToNull(unit)),
          price: price,
          isQualitative: Value(qualitative),
        ),
      );
      await _audit(
        userId: userId,
        action: 'create',
        entity: 'tests',
        entityId: '$newId',
        afterJson: name.trim(),
      );
      return;
    }
    await (update(tests)..where((t) => t.id.equals(id))).write(
      TestsCompanion(
        code: Value(code.trim().toUpperCase()),
        name: Value(name.trim()),
        departmentId: Value(departmentId),
        specimenType: Value(specimen.trim().isEmpty ? 'Blood' : specimen.trim()),
        unit: Value(_blankToNull(unit)),
        price: Value(price),
        isQualitative: Value(qualitative),
      ),
    );
    await _audit(userId: userId, action: 'update', entity: 'tests', entityId: '$id');
  }

  Future<void> deactivateTest(int id, int? userId) async {
    await (update(tests)..where((t) => t.id.equals(id))).write(
      const TestsCompanion(isActive: Value(false)),
    );
    await _audit(userId: userId, action: 'archive', entity: 'tests', entityId: '$id');
  }

  Future<CreatedVisit> createVisit(NewVisit request) {
    return transaction(() => _createVisit(request));
  }

  Future<CreatedVisit> _createVisit(NewVisit request) async {
    final name = request.patientName.trim();
    if (name.isEmpty) throw LabException('Enter the patient name.');
    if (request.gender.trim().isEmpty) {
      throw LabException('Choose male or female.');
    }
    if (request.testIds.isEmpty) {
      throw LabException('Add at least one test.');
    }
    final uniqueIds = request.testIds.toSet().toList();
    final chosen = await (select(tests)..where(
          (t) => t.id.isIn(uniqueIds) & t.isActive.equals(true),
        ))
        .get();
    if (chosen.length != uniqueIds.length) {
      throw LabException('One of the selected tests is no longer active.');
    }
    final byId = {for (final test in chosen) test.id: test};
    final orderedTests = [for (final id in uniqueIds) byId[id]!];

    final patient = await _resolvePatient(request);
    final doctor = await _resolveDoctor(request);
    final now = DateTime.now();
    final subtotal = orderedTests.fold<double>(0, (sum, test) => sum + test.price);
    final profile = await loadProfile();
    final bill = calculateBill(
      subtotal: subtotal,
      discountValue: request.discountValue,
      discountIsPercent: request.discountIsPercent,
      taxPercent: profile.taxPercent,
    );
    final paid = request.amountPaid < 0 ? 0.0 : request.amountPaid;
    final orderSequence = await _nextNumber('order', dayKey(now));
    final orderNumber = formatOrderNumber(now, orderSequence);

    final orderId = await into(orders).insert(
      OrdersCompanion.insert(
        orderNumber: orderNumber,
        patientId: patient.id,
        doctorId: Value(doctor?.id),
        referredBy: Value(doctor?.fullName),
        orderDate: now,
        status: 'pending',
        subtotal: bill.subtotal,
        discount: Value(bill.discountAmount),
        discountLabel: Value(
          request.discountIsPercent
              ? '${request.discountValue.toStringAsFixed(0)}%'
              : 'Fixed',
        ),
        tax: Value(bill.taxAmount),
        total: bill.total,
        paymentStatus: paymentStatusFor(total: bill.total, paid: paid),
        createdBy: Value(request.userId),
      ),
    );

    final accessionBySpecimen = <String, String>{};
    final accessions = <String>[];
    for (final test in orderedTests) {
      final specimen = test.specimenType;
      var accession = accessionBySpecimen[specimen];
      if (accession == null) {
        final sequence = await _nextNumber('accession', dayKey(now));
        accession = formatAccession(now, sequence);
        accessionBySpecimen[specimen] = accession;
        accessions.add(accession);
      }
      final itemId = await into(orderItems).insert(
        OrderItemsCompanion.insert(
          orderId: orderId,
          testId: test.id,
          priceAtOrder: test.price,
          accessionNumber: accession,
          specimenType: specimen,
          status: 'pending',
        ),
      );
      final parameters = await (select(testParameters)
            ..where((t) => t.testId.equals(test.id))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();
      if (parameters.isEmpty) {
        await into(results).insert(
          ResultsCompanion.insert(orderItemId: itemId),
        );
      } else {
        for (final parameter in parameters) {
          await into(results).insert(
            ResultsCompanion.insert(
              orderItemId: itemId,
              testParameterId: Value(parameter.id),
            ),
          );
        }
      }
    }

    if (paid > 0) {
      await into(payments).insert(
        PaymentsCompanion.insert(
          orderId: orderId,
          amount: paid,
          method: request.paymentMethod,
          paidAt: now,
          receivedBy: Value(request.userId),
        ),
      );
    }

    await _audit(
      userId: request.userId,
      action: 'create',
      entity: 'orders',
      entityId: '$orderId',
      afterJson: jsonEncode({
        'orderNumber': orderNumber,
        'mrn': patient.mrn,
        'tests': orderedTests.map((test) => test.code).toList(),
      }),
    );

    return CreatedVisit(
      orderId: orderId,
      orderNumber: orderNumber,
      patientName: patient.fullName,
      mrn: patient.mrn,
      accessions: accessions,
    );
  }

  Future<Patient> _resolvePatient(NewVisit request) async {
    if (request.existingPatientId != null) {
      final existing = await (select(patients)..where(
            (t) => t.id.equals(request.existingPatientId!) & t.isActive.equals(true),
          ))
          .getSingleOrNull();
      if (existing == null) throw LabException('That patient is not on file.');
      await _fillPatient(existing.id, request);
      return (select(patients)..where((t) => t.id.equals(existing.id))).getSingle();
    }

    final name = request.patientName.trim();
    final phone = request.phone?.trim() ?? '';
    final sameName = await (select(patients)..where(
          (t) => t.isActive.equals(true) & t.fullName.lower().equals(name.toLowerCase()),
        ))
        .get();
    Patient? match;
    if (phone.isNotEmpty) {
      final byPhone = sameName.where((patient) => (patient.phone ?? '') == phone).toList();
      if (byPhone.length == 1) match = byPhone.single;
      if (byPhone.isEmpty && sameName.isNotEmpty) {
        match = null;
      }
    } else if (sameName.length == 1) {
      match = sameName.single;
    } else if (sameName.length > 1) {
      throw LabException(
        'More than one patient is named $name. Pick the right person from the list, or add a phone number.',
      );
    }

    if (match != null) {
      await _fillPatient(match.id, request);
      return (select(patients)..where((t) => t.id.equals(match!.id))).getSingle();
    }

    final now = DateTime.now();
    final sequence = await _nextNumber('mrn', '${now.year}');
    final id = await into(patients).insert(
      PatientsCompanion.insert(
        mrn: formatMrn(now.year, sequence),
        fullName: name,
        gender: request.gender,
        ageYears: Value(request.ageYears),
        phone: Value(_blankToNull(request.phone)),
        address: Value(_blankToNull(request.address)),
      ),
    );
    await _audit(
      userId: request.userId,
      action: 'create',
      entity: 'patients',
      entityId: '$id',
      afterJson: name,
    );
    return (select(patients)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<void> _fillPatient(int id, NewVisit request) {
    return (update(patients)..where((t) => t.id.equals(id))).write(
      PatientsCompanion(
        gender: Value(request.gender),
        ageYears: request.ageYears == null
            ? const Value.absent()
            : Value(request.ageYears),
        phone: _blankToNull(request.phone) == null
            ? const Value.absent()
            : Value(request.phone!.trim()),
        address: _blankToNull(request.address) == null
            ? const Value.absent()
            : Value(request.address!.trim()),
      ),
    );
  }

  Future<Doctor?> _resolveDoctor(NewVisit request) async {
    if (request.existingDoctorId != null) {
      return (select(doctors)..where((t) => t.id.equals(request.existingDoctorId!)))
          .getSingleOrNull();
    }
    final name = request.doctorName?.trim() ?? '';
    if (name.isEmpty) return null;
    final same = await (select(doctors)..where(
          (t) => t.isActive.equals(true) & t.fullName.lower().equals(name.toLowerCase()),
        ))
        .get();
    if (same.isNotEmpty) {
      final phone = _blankToNull(request.doctorPhone);
      if (phone != null) {
        await (update(doctors)..where((t) => t.id.equals(same.first.id))).write(
          DoctorsCompanion(phone: Value(phone)),
        );
      }
      return (select(doctors)..where((t) => t.id.equals(same.first.id))).getSingle();
    }
    final id = await into(doctors).insert(
      DoctorsCompanion.insert(
        fullName: name,
        phone: Value(_blankToNull(request.doctorPhone)),
      ),
    );
    await _audit(
      userId: request.userId,
      action: 'create',
      entity: 'doctors',
      entityId: '$id',
      afterJson: name,
    );
    return (select(doctors)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<Patient> registerPatient({
    required String fullName,
    required String gender,
    int? ageYears,
    String? phone,
    String? address,
    int? userId,
  }) async {
    final name = fullName.trim();
    if (name.isEmpty) throw LabException('Enter the patient name.');
    if (gender.trim().isEmpty) throw LabException('Choose male or female.');
    final now = DateTime.now();
    return transaction(() async {
      final sequence = await _nextNumber('mrn', '${now.year}');
      final id = await into(patients).insert(
        PatientsCompanion.insert(
          mrn: formatMrn(now.year, sequence),
          fullName: name,
          gender: gender,
          ageYears: Value(ageYears),
          phone: Value(_blankToNull(phone)),
          address: Value(_blankToNull(address)),
        ),
      );
      await _audit(
        userId: userId,
        action: 'create',
        entity: 'patients',
        entityId: '$id',
        afterJson: name,
      );
      return (select(patients)..where((t) => t.id.equals(id))).getSingle();
    });
  }

  Future<void> updatePatient({
    required int id,
    required String fullName,
    required String gender,
    int? ageYears,
    String? phone,
    String? address,
    int? userId,
  }) async {
    if (fullName.trim().isEmpty) throw LabException('Enter the patient name.');
    await (update(patients)..where((t) => t.id.equals(id))).write(
      PatientsCompanion(
        fullName: Value(fullName.trim()),
        gender: Value(gender),
        ageYears: Value(ageYears),
        phone: Value(_blankToNull(phone)),
        address: Value(_blankToNull(address)),
      ),
    );
    await _audit(userId: userId, action: 'update', entity: 'patients', entityId: '$id');
  }

  Future<void> deactivatePatient(int id, int? userId) async {
    await (update(patients)..where((t) => t.id.equals(id))).write(
      const PatientsCompanion(isActive: Value(false)),
    );
    await _audit(userId: userId, action: 'archive', entity: 'patients', entityId: '$id');
  }

  Future<List<Order>> ordersForPatient(int patientId) {
    return (select(orders)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.orderDate)]))
        .get();
  }

  Future<List<VisitSummary>> listVisits({String query = ''}) async {
    final rows = await (select(orders)..orderBy([(t) => OrderingTerm.desc(t.orderDate)])).get();
    final result = <VisitSummary>[];
    for (final order in rows) {
      final patient = await (select(patients)..where((t) => t.id.equals(order.patientId)))
          .getSingle();
      final haystack = '${patient.fullName} ${patient.mrn} ${order.orderNumber} ${order.referredBy ?? ''}'
          .toLowerCase();
      if (query.trim().isNotEmpty && !haystack.contains(query.trim().toLowerCase())) {
        continue;
      }
      final items = await (select(orderItems)..where((t) => t.orderId.equals(order.id))).get();
      final paid = await _paidAmount(order.id);
      result.add(
        VisitSummary(order: order, patient: patient, itemCount: items.length, paid: paid),
      );
    }
    return result;
  }

  Future<VisitDetail> loadVisit(int orderId) async {
    final order = await (select(orders)..where((t) => t.id.equals(orderId))).getSingle();
    final patient = await (select(patients)..where((t) => t.id.equals(order.patientId)))
        .getSingle();
    final doctorName = order.referredBy;
    final items = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
    final itemIds = items.map((item) => item.id).toList();
    final resultRows = itemIds.isEmpty
        ? <Result>[]
        : await (select(results)..where((t) => t.orderItemId.isIn(itemIds))).get();
    final testsById = {
      for (final test in await (select(tests)..where(
            (t) => t.id.isIn(items.map((item) => item.testId).toList()),
          )).get())
        test.id: test,
    };
    final departmentsById = {
      for (final row in await select(departments).get()) row.id: row.name,
    };
    final parameters = await select(testParameters).get();
    final parametersById = {for (final row in parameters) row.id: row};
    final ranges = await select(referenceRanges).get();
    final age = patient.ageYears ?? _ageFromDob(patient.dateOfBirth) ?? 30;
    final lines = <ResultLine>[];
    for (final item in items) {
      final test = testsById[item.testId]!;
      final itemResults = resultRows.where((row) => row.orderItemId == item.id).toList()
        ..sort((a, b) {
          final aOrder = parametersById[a.testParameterId]?.sortOrder ?? 0;
          final bOrder = parametersById[b.testParameterId]?.sortOrder ?? 0;
          return aOrder.compareTo(bOrder);
        });
      for (final result in itemResults) {
        final parameter = parametersById[result.testParameterId];
        final matching = ranges.where((range) {
          if (parameter != null) return range.testParameterId == parameter.id;
          return range.testId == test.id && range.testParameterId == null;
        });
        final rule = pickReferenceRange(
          ranges: matching.map(_ruleFromRow).toList(),
          gender: patient.gender,
          ageYears: age,
        );
        lines.add(
          ResultLine(
            result: result,
            item: item,
            test: test,
            department: departmentsById[test.departmentId] ?? '',
            parameter: parameter,
            rule: rule,
          ),
        );
      }
    }
    return VisitDetail(
      order: order,
      patient: patient,
      doctorName: doctorName,
      lines: lines,
      paid: await _paidAmount(orderId),
      profile: await loadProfile(),
    );
  }

  Future<void> markCollected(int orderId, int? userId) async {
    await transaction(() async {
      await (update(orderItems)..where(
            (t) => t.orderId.equals(orderId) & t.status.equals('pending'),
          ))
          .write(const OrderItemsCompanion(status: Value('collected')));
      final order = await (select(orders)..where((t) => t.id.equals(orderId))).getSingle();
      if (order.status == 'pending') {
        await (update(orders)..where((t) => t.id.equals(orderId))).write(
          const OrdersCompanion(status: Value('collected')),
        );
      }
      await _audit(
        userId: userId,
        action: 'update',
        entity: 'orders',
        entityId: '$orderId',
        afterJson: 'collected',
      );
    });
  }

  Future<void> markUnable(int orderItemId, String reason, int? userId) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) throw LabException('Enter why the test cannot be performed.');
    await (update(orderItems)..where((t) => t.id.equals(orderItemId))).write(
      OrderItemsCompanion(status: const Value('unable'), unableReason: Value(trimmed)),
    );
    await _audit(
      userId: userId,
      action: 'update',
      entity: 'order_items',
      entityId: '$orderItemId',
      afterJson: trimmed,
    );
  }

  Future<void> saveResults({
    required int orderId,
    required List<ResultDraft> drafts,
    Map<int, String> remarks = const {},
    int? userId,
  }) async {
    await transaction(() async {
      final now = DateTime.now();
      for (final entry in remarks.entries) {
        final text = entry.value.trim();
        await (update(orderItems)..where((t) => t.id.equals(entry.key))).write(
          OrderItemsCompanion(remarks: Value(text.isEmpty ? null : text)),
        );
      }
      for (final draft in drafts) {
        await (update(results)..where((t) => t.id.equals(draft.resultId))).write(
          ResultsCompanion(
            valueNumeric: Value(draft.numeric),
            valueText: Value(draft.text.trim().isEmpty ? null : draft.text.trim()),
            flag: Value(draft.flag?.name),
            enteredBy: Value(userId),
            enteredAt: Value(now),
          ),
        );
      }
      final items = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
      final stored = await (select(results)..where(
            (t) => t.orderItemId.isIn(items.map((item) => item.id).toList()),
          ))
          .get();
      for (final item in items) {
        if (item.status == 'unable') continue;
        final rows = stored.where((row) => row.orderItemId == item.id);
        final filled = rows.where(_hasValue).length;
        final status = filled == 0
            ? item.status
            : filled == rows.length
            ? 'resultEntered'
            : 'inProgress';
        await (update(orderItems)..where((t) => t.id.equals(item.id))).write(
          OrderItemsCompanion(status: Value(status)),
        );
      }
      final refreshed = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
      final done = refreshed.every(
        (item) => item.status == 'resultEntered' || item.status == 'unable',
      );
      final started = refreshed.any(
        (item) => item.status == 'inProgress' || item.status == 'resultEntered',
      );
      final orderStatus = done
          ? 'resultEntered'
          : started
          ? 'inProgress'
          : 'collected';
      await (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(status: Value(orderStatus)),
      );
      await _audit(
        userId: userId,
        action: 'update',
        entity: 'results',
        entityId: '$orderId',
      );
    });
  }

  Future<void> verifyOrder(int orderId, int userId) async {
    final detail = await loadVisit(orderId);
    final block = printBlockReason(detail, approvalRequired: false);
    if (block != null) throw LabException(block);
    final now = DateTime.now();
    await transaction(() async {
      final items = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
      await (update(results)..where(
            (t) => t.orderItemId.isIn(items.map((item) => item.id).toList()),
          ))
          .write(ResultsCompanion(verifiedBy: Value(userId), verifiedAt: Value(now)));
      await (update(orders)..where((t) => t.id.equals(orderId))).write(
        const OrdersCompanion(status: Value('verified')),
      );
      await _audit(
        userId: userId,
        action: 'verify',
        entity: 'orders',
        entityId: '$orderId',
      );
    });
  }

  Future<void> markReleased(int orderId, int? userId) async {
    await (update(orders)..where((t) => t.id.equals(orderId))).write(
      const OrdersCompanion(status: Value('released')),
    );
    await _audit(
      userId: userId,
      action: 'print',
      entity: 'orders',
      entityId: '$orderId',
    );
  }

  Future<void> addPayment({
    required int orderId,
    required double amount,
    required String method,
    int? userId,
  }) async {
    if (amount <= 0) throw LabException('Enter an amount greater than zero.');
    await transaction(() async {
      await into(payments).insert(
        PaymentsCompanion.insert(
          orderId: orderId,
          amount: amount,
          method: method,
          paidAt: DateTime.now(),
          receivedBy: Value(userId),
        ),
      );
      final order = await (select(orders)..where((t) => t.id.equals(orderId))).getSingle();
      final paid = await _paidAmount(orderId);
      await (update(orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(
          paymentStatus: Value(paymentStatusFor(total: order.total, paid: paid)),
        ),
      );
      await _audit(
        userId: userId,
        action: 'create',
        entity: 'payments',
        entityId: '$orderId',
        afterJson: amount.toString(),
      );
    });
  }

  Future<LabProfile> loadProfile() async {
    Future<String> read(String key, String fallback) async {
      final row = await (select(appSettings)..where((t) => t.key.equals(key)))
          .getSingleOrNull();
      final value = row?.value.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    return LabProfile(
      name: await read('lab.name', defaultLabName),
      address: await read('lab.address', defaultLabAddress),
      phone: await read('lab.phone', defaultLabPhone),
      email: await read('lab.email', defaultLabEmail),
      tagline: await read('lab.tagline', 'ACCURATE DIAGNOSTICS - TRUSTED CARE'),
      isoCertification: await read('lab.isoCertification', ''),
      assistantName: await read('lab.assistantName', ''),
      techName: await read('lab.techName', defaultTechSignature),
      pathologistName: await read(
        'lab.pathologistName',
        defaultPathologistSignature,
      ),
      currencySymbol: await read('lab.currencySymbol', 'Rs'),
      taxPercent: double.tryParse(await read('lab.taxPercent', '0')) ?? 0,
      requireApproval: (await read('lab.requireApproval', 'false')) == 'true',
      disclaimer: await read('lab.disclaimer', defaultLabDisclaimer),
    );
  }

  Future<void> saveProfile(LabProfile profile, int? userId) async {
    final values = {
      'lab.name': profile.name.trim().isEmpty
          ? defaultLabName
          : profile.name.trim(),
      'lab.address': profile.address.trim(),
      'lab.phone': profile.phone.trim(),
      'lab.email': profile.email.trim(),
      'lab.tagline': profile.tagline.trim(),
      'lab.isoCertification': profile.isoCertification.trim(),
      'lab.assistantName': profile.assistantName.trim(),
      'lab.techName': profile.techName.trim(),
      'lab.pathologistName': profile.pathologistName.trim(),
      'lab.currencySymbol': profile.currencySymbol.trim().isEmpty
          ? 'Rs'
          : profile.currencySymbol.trim(),
      'lab.taxPercent': profile.taxPercent.toString(),
      'lab.requireApproval': profile.requireApproval ? 'true' : 'false',
      'lab.disclaimer': profile.disclaimer.trim(),
    };
    for (final entry in values.entries) {
      await into(appSettings).insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: entry.key, value: entry.value),
      );
    }
    await _audit(userId: userId, action: 'update', entity: 'settings', entityId: 'lab');
  }

  Future<DashboardSnapshot> loadDashboard() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(const Duration(days: 6));
    final profile = await loadProfile();
    final patientRows = await (select(patients)..where(
          (t) => t.createdAt.isBiggerOrEqualValue(today),
        ))
        .get();
    final pending = await (select(orderItems)..where(
          (t) => t.status.isIn(const ['pending', 'collected', 'inProgress']),
        ))
        .get();
    final recentOrders = await (select(orders)..where(
          (t) => t.orderDate.isBiggerOrEqualValue(weekStart),
        ))
        .get();
    final recentPayments = await (select(payments)..where(
          (t) => t.paidAt.isBiggerOrEqualValue(weekStart),
        ))
        .get();
    final completedToday = recentOrders.where((order) {
      return !order.orderDate.isBefore(today) &&
          (order.status == 'resultEntered' ||
              order.status == 'verified' ||
              order.status == 'released');
    }).length;
    double revenueOn(DateTime day) {
      final start = DateTime(day.year, day.month, day.day);
      final end = start.add(const Duration(days: 1));
      return recentPayments
          .where((payment) => !payment.paidAt.isBefore(start) && payment.paidAt.isBefore(end))
          .fold<double>(0, (sum, payment) => sum + payment.amount);
    }

    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final week = <DayVolume>[];
    for (var i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final end = day.add(const Duration(days: 1));
      final count = recentOrders
          .where((order) => !order.orderDate.isBefore(day) && order.orderDate.isBefore(end))
          .length;
      week.add(DayVolume(label: labels[day.weekday - 1], orders: count, revenue: revenueOn(day)));
    }
    return DashboardSnapshot(
      patientsToday: patientRows.length,
      pendingSamples: pending.length,
      completedToday: completedToday,
      revenueToday: revenueOn(today),
      currencySymbol: profile.currencySymbol,
      week: week,
    );
  }

  Future<AnalyticsSnapshot> loadAnalytics(DateTime start, DateTime end) async {
    final rows = await (select(orders)..where(
          (t) =>
              t.orderDate.isBiggerOrEqualValue(start) &
              t.orderDate.isSmallerThanValue(end),
        ))
        .get();
    final paymentsInRange = await (select(payments)..where(
          (t) => t.paidAt.isBiggerOrEqualValue(start) & t.paidAt.isSmallerThanValue(end),
        ))
        .get();
    final revenue = paymentsInRange.fold<double>(0, (sum, row) => sum + row.amount);
    var outstanding = 0.0;
    final doctorCounts = <String, int>{};
    final testCounts = <String, int>{};
    for (final order in rows) {
      final paid = await _paidAmount(order.id);
      outstanding += (order.total - paid).clamp(0, double.infinity);
      final doctor = (order.referredBy ?? '').trim();
      if (doctor.isNotEmpty) {
        doctorCounts[doctor] = (doctorCounts[doctor] ?? 0) + 1;
      }
      final items = await (select(orderItems)..where((t) => t.orderId.equals(order.id))).get();
      for (final item in items) {
        final test = await (select(tests)..where((t) => t.id.equals(item.testId))).getSingle();
        testCounts[test.name] = (testCounts[test.name] ?? 0) + 1;
      }
    }
    List<CountRow> top(Map<String, int> source) {
      final entries = source.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return [
        for (final entry in entries.take(8))
          CountRow(label: entry.key, count: entry.value),
      ];
    }

    return AnalyticsSnapshot(
      orderCount: rows.length,
      revenue: revenue,
      outstanding: outstanding,
      testCounts: top(testCounts),
      doctorCounts: top(doctorCounts),
    );
  }

  Future<List<AuditLog>> recentAudit() {
    return (select(auditLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(40))
        .get();
  }

  Future<String?> verifiedByName(int orderId) async {
    final items = await (select(orderItems)..where((t) => t.orderId.equals(orderId))).get();
    if (items.isEmpty) return null;
    final row = await (select(results)
          ..where((t) => t.orderItemId.isIn(items.map((item) => item.id).toList()))
          ..limit(1))
        .getSingleOrNull();
    final userId = row?.verifiedBy;
    if (userId == null) return null;
    final user = await findUser(userId);
    return user?.fullName;
  }

  List<ReportSection> reportSectionsFor(VisitDetail detail) {
    return buildReportSections([
      for (final line in detail.lines)
        ReportLineInput(
          department: line.department,
          testName: line.test.name,
          parameterName: line.parameter?.name,
          resultText: line.result.valueText ??
              (line.result.valueNumeric == null
                  ? ''
                  : formatLabNumber(line.result.valueNumeric!)),
          unit: line.unit,
          reference: referenceLabel(line.rule),
          flag: _flagFromName(line.result.flag),
          unableReason: line.item.unableReason,
        ),
    ]);
  }

  String? printBlockReason(VisitDetail detail, {required bool approvalRequired}) {
    for (final line in detail.lines) {
      if (line.item.status == 'unable') continue;
      if (!_hasValue(line.result)) {
        return 'Enter every result, or mark ${line.test.name} as unable to perform, before printing.';
      }
    }
    if (approvalRequired && !detail.isVerified) {
      return 'A pathologist still has to verify this report before it can be printed.';
    }
    if (detail.lines.isEmpty) return 'This visit has no results to print.';
    return null;
  }

  Future<int> _nextNumber(String name, String period) async {
    final existing = await (select(idSequences)..where(
          (t) => t.name.equals(name) & t.period.equals(period),
        ))
        .getSingleOrNull();
    final next = (existing?.lastValue ?? 0) + 1;
    if (existing == null) {
      await into(idSequences).insert(
        IdSequencesCompanion.insert(name: name, period: period, lastValue: next),
      );
    } else {
      await (update(idSequences)..where(
            (t) => t.name.equals(name) & t.period.equals(period),
          ))
          .write(IdSequencesCompanion(lastValue: Value(next)));
    }
    return next;
  }

  Future<double> _paidAmount(int orderId) async {
    final rows = await (select(payments)..where((t) => t.orderId.equals(orderId))).get();
    return rows.fold<double>(0, (sum, row) => sum + row.amount);
  }

  Future<void> _audit({
    int? userId,
    required String action,
    required String entity,
    String? entityId,
    String? afterJson,
  }) {
    return into(auditLogs).insert(
      AuditLogsCompanion.insert(
        userId: Value(userId),
        action: action,
        entity: entity,
        entityId: Value(entityId),
        afterJson: Value(afterJson),
      ),
    );
  }
}

bool _hasValue(Result result) {
  if (result.valueNumeric != null) return true;
  return (result.valueText ?? '').trim().isNotEmpty;
}

RangeRule _ruleFromRow(ReferenceRange row) {
  return RangeRule(
    gender: row.gender,
    minAge: row.minAge,
    maxAge: row.maxAge,
    low: row.lowValue,
    high: row.highValue,
    criticalLow: row.criticalLow,
    criticalHigh: row.criticalHigh,
    text: row.textRange,
  );
}

ResultFlag? _flagFromName(String? name) {
  if (name == null || name.isEmpty) return null;
  for (final flag in ResultFlag.values) {
    if (flag.name == name) return flag;
  }
  return null;
}

int? _ageFromDob(DateTime? dob) {
  if (dob == null) return null;
  final now = DateTime.now();
  var age = now.year - dob.year;
  if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
    age -= 1;
  }
  return age < 0 ? 0 : age;
}

String _like(String query) => query.trim().replaceAll('%', '').replaceAll('_', '');

String? _blankToNull(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}
