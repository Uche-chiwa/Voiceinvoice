import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/features/voice/domain/voice_parse_result.dart';

void main() {
  test('parses the voice-parse contract', () {
    final result = VoiceParseResult.fromJson({
      'transcript': 'Three bags of rice at twenty thousand each',
      'detected_language': 'en',
      'items': [
        {
          'name': 'Rice',
          'quantity': 3,
          'unit': 'bag',
          'unit_price_kobo': 2000000,
          'confidence': 0.93,
        },
        {'name': 'Beans', 'quantity': 1, 'confidence': 0.6},
      ],
      'warnings': ['missing_price:Beans'],
    });

    expect(result.items, hasLength(2));
    final rice = result.items.first;
    expect(rice.unitPrice, Money.fromNaira(20000));
    expect(rice.needsConfirmation, isFalse);

    final beans = result.items.last;
    expect(beans.unitPrice, isNull);
    expect(beans.needsConfirmation, isTrue);
    expect(result.warnings, ['missing_price:Beans']);
  });
}
