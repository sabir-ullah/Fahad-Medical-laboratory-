class BillTotals {
  const BillTotals({
    required this.subtotal,
    required this.discountAmount,
    required this.net,
    required this.taxAmount,
    required this.total,
  });

  final double subtotal;
  final double discountAmount;
  final double net;
  final double taxAmount;
  final double total;
}

/// Prices are computed once, in one place, and stored on the order.
///
/// A percent discount is a percent of the subtotal. Tax is a percent of the
/// amount after discount. Discount never drives the net below zero.
BillTotals calculateBill({
  required double subtotal,
  required double discountValue,
  required bool discountIsPercent,
  required double taxPercent,
}) {
  final safeSubtotal = subtotal < 0 ? 0.0 : subtotal;
  final rawDiscount = discountIsPercent
      ? safeSubtotal * discountValue / 100
      : discountValue;
  final discountAmount = rawDiscount.clamp(0, safeSubtotal).toDouble();
  final net = safeSubtotal - discountAmount;
  final safeTax = taxPercent < 0 ? 0.0 : taxPercent;
  final taxAmount = net * safeTax / 100;
  return BillTotals(
    subtotal: safeSubtotal,
    discountAmount: discountAmount,
    net: net,
    taxAmount: taxAmount,
    total: net + taxAmount,
  );
}

String paymentStatusFor({required double total, required double paid}) {
  if (paid <= 0) return 'unpaid';
  if (paid + 0.009 < total) return 'partial';
  return 'paid';
}

String formatMoney(double value, String symbol) {
  final rounded = (value * 100).round() / 100;
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(2);
  return '$symbol $text';
}
