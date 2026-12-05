import '../money/money.dart';

enum PaymentStatus { unpaid, partiallyPaid, paid }

enum PaymentMethod { cash, bankTransfer, pos, mobileMoney }

/// Payment status is always derived from the invoice total and the sum of
/// recorded payments — it is never stored as the source of truth.
PaymentStatus derivePaymentStatus({required Money total, required Money paid}) {
  if (paid >= total) return PaymentStatus.paid;
  if (paid.kobo <= 0) return PaymentStatus.unpaid;
  return PaymentStatus.partiallyPaid;
}

/// Amount still owed; never negative (overpayment counts as fully paid).
Money outstandingAmount({required Money total, required Money paid}) {
  final remaining = total - paid;
  return remaining.isNegative ? Money.zero : remaining;
}
