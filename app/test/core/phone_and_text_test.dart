import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/utils/phone.dart';
import 'package:voice_invoice/core/utils/phone_input_formatter.dart';
import 'package:voice_invoice/core/utils/quantity.dart';
import 'package:voice_invoice/core/utils/text.dart';

void main() {
  group('normalizePhone', () {
    test('normalizes Nigerian formats to +234', () {
      expect(normalizePhone('0803 123 4567'), '+2348031234567');
      expect(normalizePhone('803-123-4567'), '+2348031234567');
      expect(normalizePhone('2348031234567'), '+2348031234567');
      expect(normalizePhone('+234 803 123 4567'), '+2348031234567');
    });

    test('keeps other international numbers', () {
      expect(normalizePhone('+44 20 7946 0958'), '+442079460958');
    });

    test('rejects invalid numbers', () {
      expect(normalizePhone(''), isNull);
      expect(normalizePhone('12345'), isNull);
      expect(normalizePhone('0803123456'), isNull);
      expect(normalizePhone('abc'), isNull);
    });
  });

  group('formatNationalPhoneInput (after the +234 prefix)', () {
    test('drops the leading 0 and groups 3-3-4', () {
      expect(formatNationalPhoneInput('0'), '');
      expect(formatNationalPhoneInput('080'), '80');
      expect(formatNationalPhoneInput('08031'), '803 1');
      expect(formatNationalPhoneInput('08031234567'), '803 123 4567');
      expect(formatNationalPhoneInput('8031234567'), '803 123 4567');
    });

    test('a pasted international number keeps the part after 234', () {
      expect(formatNationalPhoneInput('+2348031234567'), '803 123 4567');
      expect(formatNationalPhoneInput('234 803 123 4567'), '803 123 4567');
    });

    test('ignores spaces and dashes and caps at 10 digits', () {
      expect(formatNationalPhoneInput('803 123 45678999'), '803 123 4567');
      expect(formatNationalPhoneInput('803-123-4567'), '803 123 4567');
    });

    test('formatted input still normalizes; prefill round-trips', () {
      expect(
        normalizePhone(formatNationalPhoneInput('08031234567')),
        '+2348031234567',
      );
      expect(formatPhoneNational('+2348031234567'), '803 123 4567');
      expect(
        normalizePhone(formatPhoneNational('+2348031234567')),
        '+2348031234567',
      );
    });
  });

  group('quantity', () {
    test('parses and formats', () {
      expect(parseQuantity('30'), 30);
      expect(parseQuantity('2.5'), 2.5);
      expect(parseQuantity('1,000'), 1000);
      expect(parseQuantity('-1'), isNull);
      expect(parseQuantity('abc'), isNull);
      expect(formatQuantity(30), '30');
      expect(formatQuantity(2.5), '2.5');
    });
  });

  test('formatPhone shows Nigerian numbers in local form', () {
    expect(formatPhone('+2348031234567'), '0803 123 4567');
    expect(formatPhone('+442079460958'), '+442079460958');
    expect(normalizePhone(formatPhone('+2348031234567')), '+2348031234567');
  });

  group('Money.tryParse', () {
    test('parses common inputs', () {
      expect(Money.tryParse('20000'), Money.fromNaira(20000));
      expect(Money.tryParse('20,000'), Money.fromNaira(20000));
      expect(Money.tryParse('₦1,250.50'), const Money(125050));
    });

    test('rejects empty, invalid and negative', () {
      expect(Money.tryParse(''), isNull);
      expect(Money.tryParse('abc'), isNull);
      expect(Money.tryParse('-5'), isNull);
    });

    test('toInputString round-trips', () {
      expect(Money.fromNaira(20000).toInputString(), '20000');
      expect(const Money(125050).toInputString(), '1250.5');
    });
  });

  test('blankToNull', () {
    expect(blankToNull(null), isNull);
    expect(blankToNull('   '), isNull);
    expect(blankToNull(' bag '), 'bag');
  });
}
