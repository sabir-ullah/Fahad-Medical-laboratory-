/// Accession numbers are `YYYYMMDD-####`.
///
/// The sequence resets every calendar day and is stored in the `id_sequences`
/// table. Tests that share a specimen type on the same visit share one
/// accession number; a different specimen type takes the next number.
String formatAccession(DateTime day, int sequence) {
  return '${_dayKey(day)}-${sequence.toString().padLeft(4, '0')}';
}

/// Medical record numbers are `MLB-YYYY-000123`, incrementing through the year.
String formatMrn(int year, int sequence) {
  return 'MLB-$year-${sequence.toString().padLeft(6, '0')}';
}

/// Order numbers are `ORD-YYYYMMDD-0001`, reset every day.
String formatOrderNumber(DateTime day, int sequence) {
  return 'ORD-${_dayKey(day)}-${sequence.toString().padLeft(4, '0')}';
}

String dayKey(DateTime day) => _dayKey(day);

String _dayKey(DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year}$month$date';
}
