import 'package:fahad_medical_lab/core/database/app_database.dart';
import 'package:fahad_medical_lab/core/database/lab_store.dart';
import 'package:fahad_medical_lab/core/logic/result_flag.dart';
import 'package:fahad_medical_lab/core/printing/documents.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a new name registers the patient and doctor, then a report can print', () async {
    final database = AppDatabase.memory();
    addTearDown(database.close);

    final admin = await database.authenticate('admin', 'admin123');
    expect(admin, isNotNull);

    final cbc = await database.listCatalog(query: 'CBC');
    expect(cbc, isNotEmpty);

    final first = await database.createVisit(
      NewVisit(
        patientName: 'Amina Khan',
        gender: 'Female',
        ageYears: 34,
        phone: '03001234567',
        doctorName: 'Dr Sara Ali',
        testIds: [cbc.first.test.id],
        discountValue: 0,
        discountIsPercent: false,
        amountPaid: 800,
        paymentMethod: 'Cash',
        userId: admin!.id,
      ),
    );
    expect(first.mrn, startsWith('MLB-'));
    expect(first.accessions, isNotEmpty);

    final second = await database.createVisit(
      NewVisit(
        patientName: 'amina khan',
        gender: 'Female',
        ageYears: 34,
        phone: '03001234567',
        doctorName: 'dr sara ali',
        testIds: [cbc.first.test.id],
        discountValue: 0,
        discountIsPercent: false,
        amountPaid: 0,
        paymentMethod: 'Cash',
        userId: admin.id,
      ),
    );
    expect(second.mrn, first.mrn);

    final patients = await database.searchPatients('Amina');
    final doctors = await database.searchDoctors('Sara');
    expect(patients, hasLength(1));
    expect(doctors, hasLength(1));

    final detail = await database.loadVisit(first.orderId);
    expect(detail.lines.length, greaterThan(1));
    expect(
      database.printBlockReason(detail, approvalRequired: false),
      isNotNull,
    );

    await database.saveResults(
      orderId: first.orderId,
      userId: admin.id,
      drafts: [
        for (final line in detail.lines)
          ResultDraft(
            resultId: line.result.id,
            orderItemId: line.item.id,
            numeric: line.displayName.contains('Hemoglobin') ? 13.2 : 5,
            text: '',
            flag: flagNumericValue(
              value: line.displayName.contains('Hemoglobin') ? 13.2 : 5,
              rule: line.rule,
            ),
          ),
      ],
      remarks: {detail.lines.first.item.id: '  Mild anisocytosis.  '},
    );

    final ready = await database.loadVisit(first.orderId);
    expect(database.printBlockReason(ready, approvalRequired: false), isNull);
    expect(ready.lines.first.item.remarks, 'Mild anisocytosis.');
    final hemoglobin = ready.lines.firstWhere(
      (line) => line.displayName.contains('Hemoglobin'),
    );
    expect(hemoglobin.result.flag, ResultFlag.normal.name);

    expect(ready.profile.pathologistName, defaultPathologistSignature);
    final document = await buildLabReportPdf(ready);
    final bytes = await document.save();
    expect(bytes.length, greaterThan(500));
  });
}
