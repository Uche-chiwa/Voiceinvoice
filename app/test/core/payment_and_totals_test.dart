import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/utils/invoice_totals.dart';
import 'package:voice_invoice/core/utils/payment_status.dart';

void main() {
  group('derivePaymentStatus', () {
    final total = Money.fromNaira(60000);

    test('unpaid when nothing paid', () {
      expect(
        derivePaymentStatus(total: total, paid: Money.zero),
        PaymentStatus.unpaid,
      );
    });

    test('partially paid', () {
      expect(
        derivePaymentStatus(total: total, paid: Money.fromNaira(10000)),
        PaymentStatus.partiallyPaid,
      );
    });

    test('paid when exact or overpaid', () {
      expect(
        derivePaymentStatus(total: total, paid: total),
        PaymentStatus.paid,
      );
      expect(
        derivePaymentStatus(total: total, paid: Money.fromNaira(70000)),
        PaymentStatus.paid,
      );
    });

    test('outstanding is never negative', () {
      expect(
        outstandingAmount(total: total, paid: Money.fromNaira(10000)),
        Money.fromNaira(50000),
      );
      expect(
        outstandingAmount(total: total, paid: Money.fromNaira(70000)),
        Money.zero,
      );
    });
  });

  group('totals', () {
    test('three bags of rice at twenty thousand each', () {
      expect(
        lineTotal(quantity: 3, unitPrice: Money.fromNaira(20000)),
        Money.fromNaira(60000),
      );
    });

    test('fractional quantity rounds to the nearest kobo', () {
      expect(
        lineTotal(quantity: 1.5, unitPrice: const Money(333)),
        const Money(500),
      );
    });

    test('subtotal sums lines', () {
      final subtotal = invoiceSubtotal([
        (quantity: 3, unitPrice: Money.fromNaira(20000)),
        (quantity: 2, unitPrice: Money.fromNaira(1500)),
      ]);
      expect(subtotal, Money.fromNaira(63000));
    });
  });
}
