import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/money/money.dart';

void main() {
  group('Money', () {
    test('fromNaira converts to kobo with rounding', () {
      expect(Money.fromNaira(20000).kobo, 2000000);
      expect(Money.fromNaira(1250.5).kobo, 125050);
      expect(Money.fromNaira(0.019).kobo, 2);
    });

    test('formats whole naira without decimals', () {
      expect(Money.fromNaira(20000).format(), '₦20,000');
    });

    test('formats kobo when present', () {
      expect(const Money(125050).format(), '₦1,250.50');
    });

    test('arithmetic and comparison', () {
      const a = Money(500);
      const b = Money(200);
      expect(a + b, const Money(700));
      expect(a - b, const Money(300));
      expect(a > b, isTrue);
      expect((b - a).isNegative, isTrue);
    });
  });
}
