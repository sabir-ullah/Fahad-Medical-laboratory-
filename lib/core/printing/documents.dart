import 'package:barcode/barcode.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../database/lab_store.dart';
import '../logic/billing_math.dart';
import '../logic/report_rows.dart';
import '../logic/result_flag.dart';
import 'pdf_fonts.dart';

final _navy = PdfColor.fromInt(0xFF0F2C59);
final _teal = PdfColor.fromInt(0xFF00A896);
final _tealDark = PdfColor.fromInt(0xFF05668D);
final _ink = PdfColor.fromInt(0xFF0F172A);
final _muted = PdfColors.grey700;
final _altRow = PdfColor.fromInt(0xFFE2E8F0);
final _remarksBg = PdfColor.fromInt(0xFFF0FDF4);
final _remarksBorder = PdfColor.fromInt(0xFF20BF55);
final _patientBorder = PdfColor.fromInt(0xFF2DD4BF);

Future<pw.Document> buildLabReportPdf(VisitDetail detail) async {
  final sections = buildReportSectionsFromDetail(detail);
  final profile = detail.profile;
  final pathologist = profile.pathologistName.trim().isEmpty
      ? defaultPathologistSignature
      : profile.pathologistName.trim();

  final theme = await loadPdfTheme();
  final doc = pw.Document(
    title: 'Fahad Medical Laboratory Report',
    theme: theme,
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(28, 24, 28, 28),
      theme: theme,
      header: (context) => _reportHeader(profile),
      footer: (context) => _reportPageFooter(context, profile),
      build: (context) => [
        pw.SizedBox(height: 10),
        _patientBlock(detail),
        pw.SizedBox(height: 14),
        for (final section in sections) ...[
          _sectionTitle(section.title),
          _resultsTable(section.rows),
          pw.SizedBox(height: 12),
        ],
        _remarksBox(detail),
        pw.SizedBox(height: 16),
        _signatureRow(
          pathologist: pathologist,
          technologist: profile.techName.trim(),
        ),
        pw.SizedBox(height: 8),
      ],
    ),
  );
  return doc;
}

List<ReportSection> buildReportSectionsFromDetail(VisitDetail detail) {
  return buildReportSections([
    for (final line in detail.lines)
      ReportLineInput(
        department: line.department,
        testName: line.test.name,
        parameterName: line.parameter?.name,
        resultText: _resultText(line),
        unit: line.unit,
        reference: _reference(line),
        flag: _flag(line.result.flag),
        unableReason: line.item.status == 'unable' ? line.item.unableReason : null,
      ),
  ]);
}

pw.Widget _reportHeader(LabProfile profile) {
  final name = _pdfText(
    profile.name.trim().isEmpty
        ? 'Fahad Medical Laboratory'
        : profile.name.trim(),
  );
  final tagline = _pdfText(
    profile.tagline.trim().isEmpty
        ? 'ACCURATE DIAGNOSTICS - TRUSTED CARE'
        : profile.tagline.trim(),
  );
  final phone = _pdfText(profile.phone.trim());
  final email = _pdfText(profile.email.trim());
  final iso = _pdfText(profile.isoCertification.trim());

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _logoMark(),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  name.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: _navy,
                    letterSpacing: 0.4,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  tagline.toUpperCase(),
                  style: pw.TextStyle(
                    fontSize: 8,
                    color: _muted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              if (phone.isNotEmpty)
                _headerMeta('Phone', phone),
              if (email.isNotEmpty)
                _headerMeta('Email', email),
              if (iso.isNotEmpty)
                _headerMeta('ISO Certified', iso),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 8),
      pw.Container(height: 2.2, color: _teal),
    ],
  );
}

pw.Widget _headerMeta(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 1),
    child: pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(
            text: '$label: ',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: _navy,
            ),
          ),
          pw.TextSpan(
            text: value,
            style: pw.TextStyle(fontSize: 8, color: _ink),
          ),
        ],
      ),
    ),
  );
}

/// Report copy of the Fahad Medical Laboratory emblem
/// (assets/branding/logo.svg), in solid colors for PDF output.
const _logoMarkSvg = '''
<svg viewBox="-200 -200 400 400" xmlns="http://www.w3.org/2000/svg">
    <path d="M0 -170 L147.2 -85 L147.2 85 L0 170 L-147.2 85 L-147.2 -85 Z"
          fill="#F0FDFA" stroke="#0F766E" stroke-width="16" stroke-linejoin="round"/>
    <path d="M0 -140 L121.2 -70 L121.2 70 L0 140 L-121.2 70 L-121.2 -70 Z"
          fill="none" stroke="#0F766E" stroke-width="3" stroke-opacity="0.35" stroke-linejoin="round"/>
    <g fill="#0F2C59">
      <circle cx="0" cy="-170" r="14"/><circle cx="147.2" cy="85" r="14"/><circle cx="-147.2" cy="85" r="14"/>
    </g>
    <g fill="#14B8A6">
      <circle cx="147.2" cy="-85" r="11"/><circle cx="0" cy="170" r="11"/><circle cx="-147.2" cy="-85" r="11"/>
    </g>
    <g transform="rotate(-28)">
      <rect x="-34" y="-112" width="68" height="18" rx="6" fill="#0F2C59"/>
      <path d="M-26 -94 V60 a26 26 0 0 0 52 0 V-94 Z" fill="#FFFFFF" stroke="#0F2C59" stroke-width="9" stroke-linejoin="round"/>
      <path d="M-21.5 -4 H21.5 V60 a21.5 21.5 0 0 1 -43 0 Z" fill="#14B8A6"/>
      <circle cx="-6" cy="22" r="6" fill="#FFFFFF" opacity="0.85"/>
      <circle cx="8" cy="48" r="4" fill="#FFFFFF" opacity="0.85"/>
      <line x1="-26" y1="-60" x2="-8" y2="-60" stroke="#0F2C59" stroke-width="5" stroke-linecap="round"/>
      <line x1="-26" y1="-34" x2="-14" y2="-34" stroke="#0F2C59" stroke-width="5" stroke-linecap="round"/>
    </g>
    <g transform="translate(64 -62)">
      <rect x="-11" y="-32" width="22" height="64" rx="5" fill="#0F766E"/>
      <rect x="-32" y="-11" width="64" height="22" rx="5" fill="#0F766E"/>
    </g>
    <path d="M-70 40 c0 -16 -14 -26 -14 -40 c-0 0 -14 24 -14 40 a14 14 0 0 0 28 0 Z" fill="#0EA5E9" transform="translate(4 -6)"/>
</svg>
''';

pw.Widget _logoMark() {
  return pw.SizedBox(
    width: 48,
    height: 48,
    child: pw.SvgImage(svg: _logoMarkSvg),
  );
}

pw.Widget _patientBlock(VisitDetail detail) {
  final patient = detail.patient;
  final age = patient.ageYears == null ? '-' : '${patient.ageYears}';
  final gender = patient.gender.trim().isEmpty ? '-' : patient.gender.trim();
  final ageGender = '$age Y / $gender';
  final doctor = () {
    final name = (detail.doctorName ?? '').trim();
    if (name.isEmpty) return '-';
    final lower = name.toLowerCase();
    if (lower.startsWith('dr.') || lower.startsWith('dr ')) return name;
    return 'Dr. $name';
  }();

  return pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 8),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: _patientBorder, width: 1.2),
      borderRadius: pw.BorderRadius.circular(4),
      color: PdfColor.fromInt(0xFFF0FDFA),
    ),
    child: pw.Column(
      children: [
        _patientPair(
          'Patient Name',
          _pdfText(patient.fullName),
          'Lab Reference No',
          _pdfText(detail.order.orderNumber),
        ),
        _patientPair(
          'Age / Gender',
          _pdfText(ageGender),
          'Registration Date',
          _reportDate(detail.order.orderDate),
        ),
        _patientPair(
          'Referred By',
          _pdfText(doctor),
          'Reporting Date',
          _reportDate(DateTime.now()),
        ),
      ],
    ),
  );
}

pw.Widget _patientPair(
  String leftLabel,
  String leftValue,
  String rightLabel,
  String rightValue,
) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: _patientField(leftLabel, leftValue)),
        pw.SizedBox(width: 16),
        pw.Expanded(child: _patientField(rightLabel, rightValue)),
      ],
    ),
  );
}

pw.Widget _patientField(String label, String value) {
  return pw.RichText(
    text: pw.TextSpan(
      children: [
        pw.TextSpan(
          text: '$label: ',
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            color: _navy,
          ),
        ),
        pw.TextSpan(
          text: value,
          style: pw.TextStyle(fontSize: 9.5, color: _ink),
        ),
      ],
    ),
  );
}

pw.Widget _sectionTitle(String title) {
  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: pw.BoxDecoration(color: _navy),
    child: pw.Text(
      _pdfText(title).toUpperCase(),
      style: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.4,
      ),
    ),
  );
}

pw.Widget _resultsTable(List<ReportRow> rows) {
  pw.Widget cell(
    String text, {
    bool bold = false,
    bool header = false,
    PdfColor? color,
    pw.Alignment align = pw.Alignment.centerLeft,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: header ? 9 : 9,
            fontWeight: bold || header ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color ?? (header ? PdfColors.white : _ink),
          ),
        ),
      ),
    );
  }

  PdfColor? resultColor(String flag) {
    if (flag == 'CL' || flag == 'CH') return PdfColors.red;
    if (flag == 'L' || flag == 'H') return PdfColor.fromInt(0xFFC2410C);
    return null;
  }

  String resultText(ReportRow row) {
    if (row.flag.isEmpty) return row.result;
    return '${row.result}  ${row.flag}';
  }

  return pw.Table(
    border: pw.TableBorder(
      left: pw.BorderSide(color: PdfColors.grey300, width: 0.4),
      right: pw.BorderSide(color: PdfColors.grey300, width: 0.4),
      bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.4),
      horizontalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.3),
      verticalInside: pw.BorderSide(color: PdfColors.grey300, width: 0.3),
    ),
    columnWidths: {
      0: const pw.FlexColumnWidth(3.4),
      1: const pw.FlexColumnWidth(1.6),
      2: const pw.FlexColumnWidth(1.2),
      3: const pw.FlexColumnWidth(2.0),
    },
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(color: _teal),
        children: [
          cell('Investigation', header: true),
          cell('Result', header: true, align: pw.Alignment.center),
          cell('Unit', header: true, align: pw.Alignment.center),
          cell('Reference Interval', header: true, align: pw.Alignment.center),
        ],
      ),
      for (var i = 0; i < rows.length; i++)
        pw.TableRow(
          decoration: pw.BoxDecoration(color: i.isOdd ? _altRow : PdfColors.white),
          children: [
            cell(_pdfText(rows[i].name)),
            cell(
              _pdfText(resultText(rows[i])),
              bold: rows[i].flag.isNotEmpty,
              color: resultColor(rows[i].flag),
              align: pw.Alignment.center,
            ),
            cell(_pdfText(rows[i].unit), align: pw.Alignment.center),
            cell(_pdfText(rows[i].reference), align: pw.Alignment.center),
          ],
        ),
    ],
  );
}

/// Remarks typed per test on the results screen. With no remarks the box keeps
/// a blank line for a handwritten comment.
pw.Widget _remarksBox(VisitDetail detail) {
  final items = _uniqueItems(detail);
  final remarks = [
    for (final line in items)
      if ((line.item.remarks ?? '').trim().isNotEmpty)
        (test: line.test.name, text: line.item.remarks!.trim()),
  ];
  final showTestNames = items.length > 1;

  return pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 18),
    decoration: pw.BoxDecoration(
      color: _remarksBg,
      border: pw.Border.all(color: _remarksBorder, width: 1),
      borderRadius: pw.BorderRadius.circular(4),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Pathologist Remarks / Comments:',
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            color: _navy,
          ),
        ),
        pw.SizedBox(height: 8),
        if (remarks.isEmpty)
          pw.Text(
            '[____________________________________________________________________________________]',
            style: pw.TextStyle(fontSize: 9, color: _muted),
          )
        else
          for (final remark in remarks)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.RichText(
                text: pw.TextSpan(
                  children: [
                    if (showTestNames)
                      pw.TextSpan(
                        text: '${_pdfText(remark.test)}: ',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: _ink,
                        ),
                      ),
                    pw.TextSpan(
                      text: _pdfText(remark.text),
                      style: pw.TextStyle(fontSize: 9, color: _ink),
                    ),
                  ],
                ),
              ),
            ),
      ],
    ),
  );
}

/// Signature row at the foot of the report. The lab incharge signs on the
/// right. When a medical lab technologist is set in Settings, they sign on
/// the left. In each block the first line is the name; the rest are
/// credentials.
pw.Widget _signatureRow({
  required String pathologist,
  required String technologist,
}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (technologist.isNotEmpty)
        _signatureBlock('MEDICAL LAB TECHNOLOGIST', technologist),
      pw.Spacer(),
      _signatureBlock('LAB INCHARGE', pathologist),
    ],
  );
}

pw.Widget _signatureBlock(String title, String signature) {
  final lines = [
    for (final line in signature.split('\n'))
      if (line.trim().isNotEmpty) _pdfText(line.trim()),
  ];
  return pw.Column(
    children: [
      pw.Container(
        width: 150,
        height: 28,
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400)),
        ),
      ),
      pw.SizedBox(height: 4),
      pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: pw.FontWeight.bold,
          color: _navy,
          letterSpacing: 0.3,
        ),
      ),
      pw.SizedBox(height: 2),
      for (var i = 0; i < lines.length; i++)
        pw.Text(
          lines[i],
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: i == 0 ? 9.5 : 7.5,
            fontWeight: i == 0 ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: i == 0 ? _ink : _muted,
          ),
        ),
    ],
  );
}

pw.Widget _reportPageFooter(pw.Context context, LabProfile profile) {
  final address = _pdfText(profile.address.trim());
  final phone = _pdfText(profile.phone.trim());
  final hotline = phone.isEmpty ? '' : 'Emergency Hotline: $phone';
  final addressLine = [
    if (address.isNotEmpty) 'Address: $address',
    if (hotline.isNotEmpty) hotline,
  ].join('  |  ');
  final disclaimer = _pdfText(
    profile.disclaimer.trim().isEmpty
        ? 'Fahad Medical Laboratory - Confidential Diagnostic Report'
        : profile.disclaimer.trim(),
  );

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      if (addressLine.isNotEmpty)
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: pw.BoxDecoration(color: _navy),
          child: pw.Text(
            addressLine,
            textAlign: pw.TextAlign.center,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.white),
          ),
        ),
      pw.SizedBox(height: 4),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              disclaimer,
              style: pw.TextStyle(fontSize: 7.5, color: _muted),
            ),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 7.5, color: _muted),
          ),
        ],
      ),
    ],
  );
}


/// Compact letterhead used on receipts (not the full diagnostic report).
pw.Widget _letterhead(LabProfile profile) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(bottom: 8),
    decoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _teal, width: 2)),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          profile.name,
          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy),
        ),
        if (profile.address.trim().isNotEmpty)
          pw.Text(profile.address, style: pw.TextStyle(fontSize: 9, color: _muted)),
        if (profile.phone.trim().isNotEmpty)
          pw.Text('Phone ${profile.phone}', style: pw.TextStyle(fontSize: 9, color: _muted)),
      ],
    ),
  );
}

Future<pw.Document> buildReceiptPdf(VisitDetail detail) async {
  final symbol = detail.profile.currencySymbol;
  final theme = await loadPdfTheme();
  final doc = pw.Document(theme: theme);
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(24),
      theme: theme,
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _letterhead(detail.profile),
            pw.SizedBox(height: 10),
            pw.Text('Payment receipt', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            _field('Receipt', detail.order.orderNumber),
            _field('Patient', '${detail.patient.fullName}  (${detail.patient.mrn})'),
            _field('Date', _stamp(detail.order.orderDate)),
            pw.SizedBox(height: 8),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pad('Test'),
                    _pad('Price', right: true),
                  ],
                ),
                for (final line in _uniqueItems(detail))
                  pw.TableRow(
                    children: [
                      _pad(line.test.name),
                      _pad(formatMoney(line.item.priceAtOrder, symbol), right: true),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 8),
            _field('Subtotal', formatMoney(detail.order.subtotal, symbol)),
            _field('Discount ${detail.order.discountLabel}', formatMoney(detail.order.discount, symbol)),
            _field('Tax', formatMoney(detail.order.tax, symbol)),
            _field('Total', formatMoney(detail.order.total, symbol)),
            _field('Paid', formatMoney(detail.paid, symbol)),
            _field('Balance', formatMoney((detail.order.total - detail.paid).clamp(0, double.infinity), symbol)),
          ],
        );
      },
    ),
  );
  return doc;
}

Future<pw.Document> buildLabelsPdf(VisitDetail detail) async {
  final theme = await loadPdfTheme();
  final doc = pw.Document(theme: theme);
  final seen = <String>{};
  final format = PdfPageFormat(
    50 * PdfPageFormat.mm,
    30 * PdfPageFormat.mm,
    marginAll: 2 * PdfPageFormat.mm,
  );
  for (final line in detail.lines) {
    final key = line.item.accessionNumber;
    if (!seen.add(key)) continue;
    doc.addPage(
      pw.Page(
        pageFormat: format,
        theme: theme,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                detail.patient.fullName,
                maxLines: 1,
                style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                '${detail.patient.mrn}   ${line.item.specimenType}',
                style: const pw.TextStyle(fontSize: 7),
              ),
              pw.SizedBox(height: 2),
              pw.BarcodeWidget(
                barcode: Barcode.code128(),
                data: key,
                width: 46 * PdfPageFormat.mm,
                height: 10 * PdfPageFormat.mm,
                drawText: false,
              ),
              pw.Text(key, style: const pw.TextStyle(fontSize: 7)),
              pw.Text(_stamp(detail.order.orderDate), style: const pw.TextStyle(fontSize: 6)),
            ],
          );
        },
      ),
    );
  }
  return doc;
}

List<ResultLine> _uniqueItems(VisitDetail detail) {
  final seen = <int>{};
  return [
    for (final line in detail.lines)
      if (seen.add(line.item.id)) line,
  ];
}

pw.Widget _field(String label, String value) {
  return pw.RichText(
    text: pw.TextSpan(
      children: [
        pw.TextSpan(
          text: '$label: ',
          style: pw.TextStyle(fontSize: 9, color: _muted, fontWeight: pw.FontWeight.bold),
        ),
        pw.TextSpan(
          text: value,
          style: pw.TextStyle(fontSize: 10, color: _ink),
        ),
      ],
    ),
  );
}

pw.Widget _pad(String text, {bool right = false}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(4),
    child: pw.Align(
      alignment: right ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
    ),
  );
}

String _reportDate(DateTime value) {
  return DateFormat('dd-MMM-yyyy').format(value).toUpperCase();
}

/// Helvetica (default PDF font) cannot draw many Unicode glyphs.
String _pdfText(String value) {
  return value
      .replaceAll('•', '-')
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('·', '-');
}

String _stamp(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.year}-$month-$day $hour:$minute';
}

String _resultText(ResultLine line) {
  final text = line.result.valueText?.trim() ?? '';
  if (text.isNotEmpty) return text;
  final numeric = line.result.valueNumeric;
  if (numeric == null) return '';
  return formatLabNumber(numeric);
}

String _reference(ResultLine line) {
  return referenceLabel(line.rule);
}

ResultFlag? _flag(String? name) {
  if (name == null) return null;
  for (final flag in ResultFlag.values) {
    if (flag.name == name) return flag;
  }
  return null;
}
