import 'result_flag.dart';

class ReportLineInput {
  const ReportLineInput({
    required this.department,
    required this.testName,
    required this.parameterName,
    required this.resultText,
    required this.unit,
    required this.reference,
    required this.flag,
    required this.unableReason,
  });

  final String department;
  final String testName;
  final String? parameterName;
  final String resultText;
  final String unit;
  final String reference;
  final ResultFlag? flag;
  final String? unableReason;
}

class ReportRow {
  const ReportRow({
    required this.name,
    required this.result,
    required this.unit,
    required this.reference,
    required this.flag,
  });

  final String name;
  final String result;
  final String unit;
  final String reference;
  final String flag;
}

class ReportSection {
  const ReportSection({required this.title, required this.rows});

  final String title;
  final List<ReportRow> rows;
}

/// Groups result lines by department for the printed report.
///
/// A test marked unable to perform is printed with the reason instead of a
/// blank result. Empty required results are omitted here; the print action
/// refuses to run until they are filled or marked unable.
List<ReportSection> buildReportSections(List<ReportLineInput> lines) {
  final grouped = <String, List<ReportRow>>{};
  final order = <String>[];
  for (final line in lines) {
    final reason = line.unableReason?.trim() ?? '';
    if (reason.isEmpty && line.resultText.trim().isEmpty) continue;
    grouped.putIfAbsent(line.department, () {
      order.add(line.department);
      return <ReportRow>[];
    });
    final parameter = line.parameterName?.trim() ?? '';
    final name = parameter.isEmpty ? line.testName : parameter;
    grouped[line.department]!.add(
      ReportRow(
        name: name,
        result: reason.isEmpty ? line.resultText.trim() : 'Not performed',
        unit: reason.isEmpty ? line.unit : '',
        reference: reason.isEmpty ? line.reference : reason,
        flag: reason.isEmpty ? (line.flag?.code ?? '') : '',
      ),
    );
  }
  return [
    for (final title in order)
      ReportSection(title: title, rows: grouped[title]!),
  ];
}
