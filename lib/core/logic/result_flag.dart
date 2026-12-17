/// A reference interval used to flag a numeric result.
///
/// [gender] null or "Any" applies to every patient. Age bounds are inclusive
/// and are stored in years.
class RangeRule {
  const RangeRule({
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

  bool get hasNumericBounds => low != null || high != null;
}

enum ResultFlag { normal, low, high, criticalLow, criticalHigh }

extension ResultFlagLabel on ResultFlag {
  /// Short mark printed on the report. Empty means the value is inside range.
  String get code => switch (this) {
    ResultFlag.normal => '',
    ResultFlag.low => 'L',
    ResultFlag.high => 'H',
    ResultFlag.criticalLow => 'CL',
    ResultFlag.criticalHigh => 'CH',
  };

  bool get isCritical =>
      this == ResultFlag.criticalLow || this == ResultFlag.criticalHigh;

  bool get isAbnormal => this != ResultFlag.normal;
}

bool _isAnyGender(String? gender) {
  final value = gender?.trim().toLowerCase() ?? '';
  return value.isEmpty || value == 'any';
}

bool _ageFits(RangeRule rule, int ageYears) {
  return ageYears >= rule.minAge && ageYears <= rule.maxAge;
}

/// Picks the best interval for this patient.
///
/// A gender-specific row wins over an "any" row when both fit the age.
RangeRule? pickReferenceRange({
  required List<RangeRule> ranges,
  required String gender,
  required int ageYears,
}) {
  final specific = ranges.where((rule) {
    if (_isAnyGender(rule.gender)) return false;
    if (rule.gender!.trim().toLowerCase() != gender.trim().toLowerCase()) {
      return false;
    }
    return _ageFits(rule, ageYears);
  });
  if (specific.isNotEmpty) return specific.first;

  final general = ranges.where(
    (rule) => _isAnyGender(rule.gender) && _ageFits(rule, ageYears),
  );
  if (general.isEmpty) return null;
  return general.first;
}

/// Flags a numeric result. Critical bounds are checked before the usual range.
ResultFlag flagNumericValue({
  required double value,
  required RangeRule? rule,
}) {
  if (rule == null) return ResultFlag.normal;
  final criticalLow = rule.criticalLow;
  final criticalHigh = rule.criticalHigh;
  if (criticalLow != null && value < criticalLow) {
    return ResultFlag.criticalLow;
  }
  if (criticalHigh != null && value > criticalHigh) {
    return ResultFlag.criticalHigh;
  }
  final low = rule.low;
  final high = rule.high;
  if (low != null && value < low) return ResultFlag.low;
  if (high != null && value > high) return ResultFlag.high;
  return ResultFlag.normal;
}

/// Counts and concentrations cannot be negative. The screen warns and still saves.
bool isImplausibleLabValue(double value) => value < 0;

String referenceLabel(RangeRule? rule) {
  if (rule == null) return '';
  if (rule.hasNumericBounds) {
    final low = rule.low == null ? '' : formatLabNumber(rule.low!);
    final high = rule.high == null ? '' : formatLabNumber(rule.high!);
    if (low.isEmpty) return '< $high';
    if (high.isEmpty) return '> $low';
    return '$low - $high';
  }
  return rule.text?.trim() ?? '';
}

String formatLabNumber(double value) {
  final fixed = value.toStringAsFixed(2);
  return fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}
