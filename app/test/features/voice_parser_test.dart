import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/features/voice/domain/voice_parse_result.dart';
import 'package:voice_invoice/features/voice/domain/voice_parser.dart';

void main() {
  final catalog = [
    CatalogProduct(
      id: 'rice',
      name: 'Rice',
      unitPrice: Money.fromNaira(20000),
      unit: 'bag',
    ),
    CatalogProduct(
      id: 'milk',
      name: 'Peak milk',
      unitPrice: Money.fromNaira(500),
      unit: 'tin',
    ),
    CatalogProduct(
      id: 'indomie',
      name: 'Indomie',
      unitPrice: Money.fromNaira(9000),
      unit: 'carton',
    ),
  ];
  final parser = VoiceParser(catalog);

  /// "Rice 2 bag × 20000" for each item, so failures read like a receipt.
  List<String> lines(String said) => [
    for (final i in parser.parse(said).items)
      '${i.name} ${_q(i.quantity)} ${i.unit ?? '-'} × '
          '${i.unitPrice == null ? '?' : _q(i.unitPrice!.kobo / 100)}',
  ];

  ParsedItem only(String said) => parser.parse(said).items.single;

  group('English', () {
    test('quantity, unit, product and price', () {
      expect(
        lines(
          'two bags of rice for 40,000 and three tins of milk at '
          '500 each',
        ),
        ['Rice 2 bag × 20000', 'Peak milk 3 tin × 500'],
      );
    });

    test('no "and" between items', () {
      expect(lines('2 bags of rice 3 cartons of indomie'), [
        'Rice 2 bag × 20000',
        'Indomie 3 carton × 9000',
      ]);
    });

    test('saved price fills in when none is said', () {
      final rice = only('a bag of rice');
      expect(rice.productId, 'rice');
      expect(rice.unitPrice, Money.fromNaira(20000));
      expect(rice.needsConfirmation, isFalse);
    });

    test('number words, k and naira', () {
      expect(lines('one carton of indomie for nine thousand naira'), [
        'Indomie 1 carton × 9000',
      ]);
      expect(lines('rice 20k'), ['Rice 1 bag × 20000']);
      expect(lines('beans 1.5k'), ['Beans 1 - × 1500']);
      expect(lines('sugar two hundred and fifty naira'), ['Sugar 1 - × 250']);
      expect(lines('₦5,500 for oil'), isNotEmpty);
    });

    test('price per unit with "per"', () {
      expect(lines('three bags of garri 18k per bag'), ['Garri 3 bag × 18000']);
    });

    test('half and "one and half"', () {
      expect(lines('half bag of rice'), ['Rice 0.5 bag × 20000']);
      expect(lines('one and half bag of beans for 30000'), [
        'Beans 1.5 bag × 20000',
      ]);
    });

    test('total vs unit price decided by the saved price', () {
      // 40,000 for two bags is the total (saved price 20,000).
      expect(
        only('2 bags of rice for 40000').unitPrice,
        Money.fromNaira(20000),
      );
      // 20,000 for two bags matches the saved unit price.
      expect(
        only('2 bags of rice for 20000').unitPrice,
        Money.fromNaira(20000),
      );
    });

    test('unknown product with a total asks to be checked', () {
      final item = only('four crates of eggs for 12000');
      expect(item.name, 'Eggs');
      expect(item.unit, 'crate');
      expect(item.unitPrice, Money.fromNaira(3000));
      expect(item.needsConfirmation, isTrue);
    });

    test('unknown product without a price asks for one', () {
      final item = only('two bottles of groundnut oil');
      expect(item.name, 'Groundnut oil');
      expect(item.unitPrice, isNull);
      expect(item.needsConfirmation, isTrue);
    });

    test('a misspelt product still matches', () {
      final item = only('two cartons of indomi');
      expect(item.productId, 'indomie');
      expect(item.name, 'Indomie');
    });

    test('a bare big number after the name is the price', () {
      expect(lines('rice 2 bags 40000, beans 3 bags 15000'), [
        'Rice 2 bag × 20000',
        'Beans 3 bag × 5000',
      ]);
    });

    test('nothing to add', () {
      expect(parser.parse('').items, isEmpty);
      expect(parser.parse('um okay').items, isEmpty);
    });
  });

  group('Pidgin', () {
    test('"abeg", "na", "one one"', () {
      final result = parser.parse(
        'abeg put two bag rice na 40k, three tin milk 500 one one',
      );
      expect(result.detectedLanguage, 'pcm');
      expect(
        lines('abeg put two bag rice na 40k, three tin milk 500 one one'),
        ['Rice 2 bag × 20000', 'Peak milk 3 tin × 500'],
      );
    });

    test('"give am" style with the item first', () {
      expect(lines('rice two bag, indomie one carton'), [
        'Rice 2 bag × 20000',
        'Indomie 1 carton × 9000',
      ]);
    });

    test('misheard "to" and "for" before a unit', () {
      expect(lines('to bags of rice'), ['Rice 2 bag × 20000']);
      expect(lines('for tins of milk'), ['Peak milk 4 tin × 500']);
    });
  });

  group('chit-chat is not an item', () {
    test('talk around the sale is dropped', () {
      expect(
        lines(
          'okay so the customer wants two bags of rice, '
          'and that is all, thank you',
        ),
        ['Rice 2 bag × 20000'],
      );
      expect(lines('hello madam, give her one carton of indomie please'), [
        'Indomie 1 carton × 9000',
      ]);
    });

    test('Pidgin chit-chat is dropped', () {
      expect(lines('oya abeg wetin she buy, she buy three tin milk na 1500'), [
        'Peak milk 3 tin × 500',
      ]);
    });

    test('a new item still needs a quantity or price', () {
      // "beans" was never said with a number or price.
      expect(lines('rice 20k and beans'), ['Rice 1 bag × 20000']);
      // With a quantity it counts, even though it isn't saved.
      expect(lines('two bags of beans'), ['Beans 2 bag × ?']);
    });
  });
  group('real iPhone dictation', () {
    test('"50 K" ends the amount; the next number starts an item', () {
      // Heard on an iPhone: "30 bags of rice for 50 K 20 bag of rice 100".
      // (Rice is saved at 20,000 a bag, so 50K reads as per bag.)
      expect(lines('30 bags of rice for 50 K 20 bag of rice 100'), [
        'Rice 30 bag × 50000',
        'Rice 20 bag × 100',
      ]);
    });

    test('"5 thousand 500" still adds up', () {
      expect(lines('beans 5 thousand 500'), ['Beans 1 - × 5500']);
      expect(lines('two bags of rice for 40 thousand 3 tins of milk'), [
        'Rice 2 bag × 20000',
        'Peak milk 3 tin × 500',
      ]);
    });
  });

  group('payment talk and customer names are not items', () {
    test('what was paid or promised is skipped', () {
      expect(
        lines(
          'Ada bought two bags of rice and three tins of milk, '
          'she paid 20k and will pay the rest on Friday',
        ),
        ['Rice 2 bag × 20000', 'Peak milk 3 tin × 500'],
      );
      expect(lines('abeg two bag rice, she go pay tomorrow'), [
        'Rice 2 bag × 20000',
      ]);
    });

    test('"for" or "to" a name after an item is the customer', () {
      expect(lines('two tins of milk for Chika'), ['Peak milk 2 tin × 500']);
      expect(lines('one bag of rice to Bola, 20k'), ['Rice 1 bag × 20000']);
    });

    test('day names never become items', () {
      expect(lines('one bag rice, will pay on Monday'), ['Rice 1 bag × 20000']);
    });
  });
}

String _q(num n) => n == n.roundToDouble() ? '${n.round()}' : '$n';
