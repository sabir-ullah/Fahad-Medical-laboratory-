import 'package:file_picker/file_picker.dart';
// printing's PdfPreview still uses the legacy Material library, so its
// buttons need a legacy Material ancestor. Remove once printing migrates.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../database/app_database.dart';
import '../database/lab_store.dart';
import '../providers.dart';
import 'documents.dart';

void showLabMessage(BuildContext context, Object error) {
  final message = error is LabException ? error.message : '$error';
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> previewPdf(BuildContext context, pw.Document document) async {
  final bytes = await document.save();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: SizedBox(
          width: 920,
          height: 720,
          child: legacy.Material(
            type: legacy.MaterialType.transparency,
            child: PdfPreview(
              build: (_) async => bytes,
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
            ),
          ),
        ),
      );
    },
  );
}

Future<void> printPdf(pw.Document document, {required String name}) async {
  final bytes = await document.save();
  await Printing.layoutPdf(name: name, onLayout: (_) async => bytes);
}

Future<void> savePdf(pw.Document document, {required String fileName}) async {
  await FilePicker.saveFile(
    dialogTitle: 'Save PDF',
    fileName: fileName,
    bytes: await document.save(),
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
}

Future<void> openLabReport(
  BuildContext context,
  WidgetRef ref, {
  required int orderId,
  required bool sendToPrinter,
}) async {
  final database = ref.read(databaseProvider);
  final detail = await database.loadVisit(orderId);
  final reason = database.printBlockReason(
    detail,
    approvalRequired: detail.profile.requireApproval,
  );
  if (reason != null) {
    if (context.mounted) showLabMessage(context, reason);
    return;
  }
  final document = await buildLabReportPdf(detail);
  if (sendToPrinter) {
    await printPdf(document, name: detail.order.orderNumber);
    await database.markReleased(orderId, ref.read(sessionProvider)?.id);
  } else if (context.mounted) {
    await previewPdf(context, document);
  }
}
