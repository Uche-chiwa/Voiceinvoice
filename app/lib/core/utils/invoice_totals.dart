import '../money/money.dart';

/// Line total = quantity × unit price. Quantity may be fractional (e.g. 1.5 kg).
Money lineTotal({required double quantity, required Money unitPrice}) =>
    Money((quantity * unitPrice.kobo).round());

/// Subtotal of all lines. Discounts and VAT are out of scope for the MVP,
/// so the invoice total equals the subtotal.
Money invoiceSubtotal(Iterable<({double quantity, Money unitPrice})> lines) =>
    lines.fold(
      Money.zero,
      (sum, line) =>
          sum + lineTotal(quantity: line.quantity, unitPrice: line.unitPrice),
    );
