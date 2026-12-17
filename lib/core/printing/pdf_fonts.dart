import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loads a Unicode-capable font for PDF output.
///
/// Default Helvetica cannot draw many glyphs (bullets, dashes, Urdu, etc.).
/// On Windows we prefer Segoe UI from the system fonts folder.
Future<pw.ThemeData> loadPdfTheme() async {
  final regular = await _loadFont(const [
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\arial.ttf',
  ]);
  final bold = await _loadFont(const [
    r'C:\Windows\Fonts\segoeuib.ttf',
    r'C:\Windows\Fonts\arialbd.ttf',
    r'C:\Windows\Fonts\segoeui.ttf',
  ]);

  if (regular == null) {
    return pw.ThemeData.base();
  }

  return pw.ThemeData.withFont(
    base: regular,
    bold: bold ?? regular,
  );
}

Future<pw.Font?> _loadFont(List<String> candidates) async {
  for (final path in candidates) {
    try {
      final file = File(path);
      if (!await file.exists()) continue;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) continue;
      return pw.Font.ttf(ByteData.sublistView(bytes));
    } catch (_) {
      // Try the next candidate.
    }
  }
  return null;
}
