import 'package:fahad_medical_lab/core/logic/billing_math.dart';
import 'package:fahad_medical_lab/core/logic/identifiers.dart';
import 'package:fahad_medical_lab/core/logic/report_rows.dart';
import 'package:fahad_medical_lab/core/logic/result_flag.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('identifiers follow the laboratory formats', () {
    final day = DateTime(2026, 9, 23);
    expect(formatAccession(day, 7), '20260923-0007');
    expect(formatOrderNumber(day, 1), 'ORD-20260923-0001');
    expect(formatMrn(2026, 123), 'MLB-2026-000123');
  });

  test('gender-specific ranges win over a general range', () {
    const male = RangeRule(gender: 'Male', low: 13, high: 17);
    const any = RangeRule(low: 11, high: 16);
    expect(
      pickReferenceRange(ranges: [any, male], gender: 'Male', ageYears: 40),
      male,
    );
    expect(
      pickReferenceRange(ranges: [any, male], gender: 'Female', ageYears: 40),
      any,
    );
  });

  test('critical flags are checked before the usual range', () {
    const rule = RangeRule(low: 12, high: 15, criticalLow: 7, criticalHigh: 20);
    expect(flagNumericValue(value: 6, rule: rule), ResultFlag.criticalLow);
    expect(flagNumericValue(value: 10, rule: rule), ResultFlag.low);
    expect(flagNumericValue(value: 13, rule: rule), ResultFlag.normal);
    expect(flagNumericValue(value: 16, rule: rule), ResultFlag.high);
    expect(flagNumericValue(value: 21, rule: rule), ResultFlag.criticalHigh);
    expect(flagNumericValue(value: 13, rule: rule).code, '');
    expect(ResultFlag.low.code, 'L');
  });

  test('bill math applies discount then tax', () {
    final bill = calculateBill(
      subtotal: 1000,
      discountValue: 10,
      discountIsPercent: true,
      taxPercent: 5,
    );
    expect(bill.discountAmount, 100);
    expect(bill.net, 900);
    expect(bill.taxAmount, 45);
    expect(bill.total, 945);
    expect(paymentStatusFor(total: 945, paid: 0), 'unpaid');
    expect(paymentStatusFor(total: 945, paid: 945), 'paid');
    expect(formatMoney(945, 'Rs'), 'Rs 945');
  });

  test('report sections keep a department and skip blank results', () {
    final sections = buildReportSections([
      const ReportLineInput(
        department: 'Hematology',
        testName: 'CBC',
        parameterName: 'Hemoglobin',
        resultText: '13.2',
        unit: 'g/dL',
        reference: '12 – 15',
        flag: ResultFlag.normal,
        unableReason: null,
      ),
      const ReportLineInput(
        department: 'Hematology',
        testName: 'CBC',
        parameterName: 'WBC',
        resultText: '',
        unit: 'x10^9/L',
        reference: '4 – 11',
        flag: null,
        unableReason: null,
      ),
    ]);
    expect(sections, hasLength(1));
    expect(sections.single.title, 'Hematology');
    expect(sections.single.rows, hasLength(1));
    expect(sections.single.rows.single.name, 'Hemoglobin');
  });
}
