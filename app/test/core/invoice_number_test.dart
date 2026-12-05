import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/utils/invoice_number.dart';

void main() {
  group('prefixFromBusinessName', () {
    test('uses initials of multi-word names', () {
      expect(
        InvoiceNumber.prefixFromBusinessName('Mama Nkechi Provisions'),
        'MNP',
      );
      expect(InvoiceNumber.prefixFromBusinessName('A & B Stores'), 'ABS');
    });

    test('caps initials at 4 letters', () {
      expect(
        InvoiceNumber.prefixFromBusinessName('One Two Three Four Five'),
        'OTTF',
      );
    });

    test('uses first 3 letters of a single word', () {
      expect(InvoiceNumber.prefixFromBusinessName('Bola'), 'BOL');
      expect(InvoiceNumber.prefixFromBusinessName('Jo'), 'JO');
    });

    test('falls back to INV', () {
      expect(InvoiceNumber.prefixFromBusinessName(''), 'INV');
      expect(InvoiceNumber.prefixFromBusinessName('  & '), 'INV');
      expect(InvoiceNumber.prefixFromBusinessName('X'), 'INV');
    });
  });

  group('format and parse', () {
    test('pads sequence to 4 digits', () {
      const n = InvoiceNumber(prefix: 'BUS', year: 2026, sequence: 1);
      expect(n.toString(), 'BUS-2026-0001');
    });

    test('round-trips', () {
      final n = InvoiceNumber.tryParse('BUS-2026-0042')!;
      expect(n.prefix, 'BUS');
      expect(n.year, 2026);
      expect(n.sequence, 42);
    });

    test('returns null for custom numbers', () {
      expect(InvoiceNumber.tryParse('my invoice 5'), isNull);
    });
  });

  group('next', () {
    test('starts at 1', () {
      final n = InvoiceNumber.next(prefix: 'BUS', year: 2026, existing: []);
      expect(n.toString(), 'BUS-2026-0001');
    });

    test('continues after highest matching sequence, ignoring others', () {
      final n = InvoiceNumber.next(
        prefix: 'BUS',
        year: 2026,
        existing: [
          'BUS-2026-0003',
          'BUS-2026-0010',
          'BUS-2025-0099',
          'ABC-2026-0500',
          'custom-number',
        ],
      );
      expect(n.toString(), 'BUS-2026-0011');
    });

    test('restarts each year', () {
      final n = InvoiceNumber.next(
        prefix: 'BUS',
        year: 2027,
        existing: ['BUS-2026-0150'],
      );
      expect(n.toString(), 'BUS-2027-0001');
    });
  });
}
