import 'dart:math' as math;

import '../../../core/money/money.dart';
import 'voice_parse_result.dart';

/// A saved product the parser can match spoken names against.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.unitPrice,
    this.unit,
  });

  final String id;
  final String name;
  final Money unitPrice;
  final String? unit;
}

/// Turns what a trader said (English or Pidgin) into invoice lines, on the
/// device, with no AI service: "two bags of rice for 40k and three tins of
/// milk 500 each" → Rice 2 bag × ₦20,000, Milk 3 tin × ₦500.
///
/// Rules, in order of trust:
/// - A price said with "each", "per" or "one one" is the unit price.
/// - Otherwise, with a quantity above 1, the trader's saved price decides
///   whether the amount was per unit or the line total; with no saved
///   product it's taken as the total and the item asks to be checked.
/// - A name that matches a saved product takes its name, unit and price.
/// - A number followed by an item word starts a new item, so "two rice
///   three beans" needs no "and".
class VoiceParser {
  const VoiceParser(this.catalog);

  final List<CatalogProduct> catalog;

  VoiceParseResult parse(String transcript) {
    final tokens = _tokenize(transcript);
    final items = <ParsedItem>[];
    var draft = _Draft();

    void finish() {
      final item = _toItem(draft);
      if (item != null) items.add(item);
      draft = _Draft();
    }

    var i = 0;
    while (i < tokens.length) {
      final token = tokens[i];

      if (_separators.contains(token) && !_isNumberAnd(tokens, i)) {
        if (draft.hasName) finish();
        i++;
        continue;
      }

      // "each" / "per one" / "a piece" / "one one" (Pidgin: each)
      if (_eachWords.contains(token)) {
        draft.priceIsEach = true;
        i++;
        continue;
      }
      if (token == 'a' && _at(tokens, i + 1) == 'piece') {
        draft.priceIsEach = true;
        i += 2;
        continue;
      }
      if (token == 'one' && _at(tokens, i + 1) == 'one') {
        draft.priceIsEach = true;
        i += 2;
        continue;
      }
      if (token == 'per') {
        // "per bag", "per one", "per kilo"
        draft.priceIsEach = true;
        final next = _at(tokens, i + 1);
        i += next != null && (next == 'one' || _unitOf(next) != null) ? 2 : 1;
        continue;
      }

      // Payment talk ("she paid 20k", "will pay the rest on Friday", "go
      // balance tomorrow") is about money, not goods: skip to the next
      // separator.
      if (_paymentWords.contains(token)) {
        if (draft.hasName) finish();
        i++;
        while (i < tokens.length && !_separators.contains(tokens[i])) {
          i++;
        }
        continue;
      }

      // "for Ada", "to Chika" right after an item: the customer, not part
      // of the item's name.
      if ((token == 'for' || token == 'to') && draft.hasName) {
        var j = i + 1;
        while (j < tokens.length && j - i <= 2 && _isNameWord(tokens[j])) {
          j++;
        }
        if (j > i + 1) {
          i = j;
          continue;
        }
      }

      // Price markers: "for 5000", "at 500", "na 2k", "₦500" (→ "naira").
      if (_priceMarkers.contains(token)) {
        final number = _readNumber(tokens, i + 1);
        if (number != null) {
          if (draft.price != null && draft.hasName) finish();
          draft.price = number.value;
          i = _skipNaira(tokens, number.end);
          continue;
        }
        // "for tins": a misheard "four tins".
        final next = _at(tokens, i + 1);
        if (token == 'for' && next != null && _unitOf(next) != null) {
          if (draft.quantity != null || draft.price != null) finish();
          draft.quantity = 4;
        }
        i++;
        continue;
      }

      final number = _readNumber(tokens, i);
      if (number != null) {
        final next = _at(tokens, number.end);
        final saysNaira = next == 'naira';
        final beforeUnit =
            next != null && (_unitOf(next) != null || next == 'of');
        final beforeName = next != null && _isNameWord(next);
        // After a name, a big number not followed by a unit is a price
        // ("rice 20000", "rice 2 bags 20000 beans 3 bags").
        final looksLikePrice =
            draft.hasName && !beforeUnit && number.value >= 100;
        final startsItem = !saysNaira && (beforeUnit || beforeName);
        if (saysNaira ||
            (draft.price == null && looksLikePrice) ||
            (!startsItem && draft.quantity != null)) {
          // An amount: "500 naira", or a bare number after the quantity
          // ("rice 2 bags 20000").
          if (draft.price != null && draft.hasName) finish();
          draft.price = number.value;
          i = _skipNaira(tokens, number.end);
          continue;
        }
        // A quantity. One already set (with a name) means a new item.
        if (draft.quantity != null || draft.price != null) finish();
        draft.quantity = number.value;
        i = number.end;
        continue;
      }

      final unit = _unitOf(token);
      if (unit != null && !draft.hasName) {
        // A unit directly after a name ("rice bag") is still the unit,
        // but a unit word after the name and unit is part of a new item.
        draft.unit ??= unit;
        i++;
        continue;
      }
      if (unit != null && draft.unit == null) {
        draft.unit = unit;
        i++;
        continue;
      }

      if (_isNameWord(token)) {
        // A name word after the price means the next item has begun
        // ("rice 20k beans 3 bags").
        if (draft.price != null && draft.hasName) finish();
        draft.nameWords.add(token);
      }
      i++;
    }
    finish();

    return VoiceParseResult(
      transcript: transcript,
      items: items,
      detectedLanguage: tokens.any(_pidginMarkers.contains) ? 'pcm' : 'en',
    );
  }

  ParsedItem? _toItem(_Draft draft) {
    if (!draft.hasName) return null;
    final spoken = draft.nameWords.join(' ');
    final match = _match(spoken);
    // Chit-chat ("okay so the customer said…") isn't an item: keep a name
    // only if it's a saved product, or came with a quantity or a price.
    if (match == null && draft.quantity == null && draft.price == null) {
      return null;
    }
    final product = match?.product;
    final quantity = draft.quantity ?? 1;
    var confidence = match?.score ?? 0.85;
    if (draft.quantity == null) confidence -= 0.05;

    Money? unitPrice;
    final said = draft.price;
    if (said != null) {
      final amount = Money((said * 100).round());
      if (draft.priceIsEach || quantity == 1) {
        unitPrice = amount;
      } else if (product != null) {
        // Closer to the saved price per unit, or to the saved line total?
        final perUnit = (amount.kobo - product.unitPrice.kobo).abs();
        final asTotal = (amount.kobo - product.unitPrice.kobo * quantity).abs();
        unitPrice = perUnit < asTotal ? amount : _divide(amount, quantity);
      } else {
        // "Two bags for 40,000" usually means the total, but ask.
        unitPrice = _divide(amount, quantity);
        confidence = math.min(confidence, 0.6);
      }
    } else {
      unitPrice = product?.unitPrice;
    }

    return ParsedItem(
      name: product?.name ?? _capitalize(spoken),
      quantity: quantity,
      unit: draft.unit ?? product?.unit,
      unitPrice: unitPrice,
      productId: product?.id,
      confidence: double.parse(confidence.clamp(0, 1).toStringAsFixed(2)),
    );
  }

  static Money _divide(Money total, double quantity) =>
      Money((total.kobo / quantity).round());

  // ---- Matching against saved products ------------------------------------

  ({CatalogProduct product, double score})? _match(String spoken) {
    final said = _words(spoken);
    if (said.isEmpty) return null;
    ({CatalogProduct product, double score})? best;
    for (final product in catalog) {
      final score = _similarity(said, _words(product.name));
      if (score >= 0.75 && (best == null || score > best.score)) {
        best = (product: product, score: score);
      }
    }
    return best;
  }

  /// 1.0 for the same words; 0.9 when one name contains the other
  /// ("rice" ↔ "Mama Gold rice"); otherwise how close the spellings are
  /// ("indomie" ↔ "indomi").
  static double _similarity(List<String> said, List<String> saved) {
    if (saved.isEmpty) return 0;
    if (said.join(' ') == saved.join(' ')) return 1;
    final shared = said.where(saved.contains).length;
    if (shared > 0 && (shared == said.length || shared == saved.length)) {
      return 0.9;
    }
    final a = said.join();
    final b = saved.join();
    final distance = _levenshtein(a, b);
    return 1 - distance / math.max(a.length, b.length);
  }

  static List<String> _words(String text) => [
    for (final w in text.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
      if (w.isNotEmpty && !_fillers.contains(w)) _singular(w),
  ];

  static int _levenshtein(String a, String b) {
    var previous = List<int>.generate(b.length + 1, (j) => j);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0)..[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        current[j] = math.min(
          math.min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + cost,
        );
      }
      previous = current;
    }
    return previous[b.length];
  }
}

class _Draft {
  double? quantity;
  String? unit;
  double? price;
  bool priceIsEach = false;
  final nameWords = <String>[];

  bool get hasName => nameWords.isNotEmpty;
}

// ---- Tokens -----------------------------------------------------------------

/// Lowercase words, with numbers made easy to read: "₦20,000" → "20000
/// naira", "5k" → "5 k", "2bags" → "2 bags".
List<String> _tokenize(String text) {
  var t = text.toLowerCase();
  t = t.replaceAllMapped(RegExp(r'[₦]\s*([\d.,]+)'), (m) => '${m[1]} naira');
  t = t.replaceAllMapped(RegExp(r'\bn(\d[\d.,]*)'), (m) => '${m[1]} naira');
  t = t.replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}');
  t = t.replaceAllMapped(RegExp(r'(\d),(\d{3})'), (m) => '${m[1]}${m[2]}');
  t = t.replaceAllMapped(RegExp(r'(\d)([a-z])'), (m) => '${m[1]} ${m[2]}');
  t = t.replaceAll('@', ' at ');
  // Commas and full stops end an item; keep them as tokens.
  t = t.replaceAllMapped(RegExp(r'[,;.!?](?!\d)'), (_) => ' , ');
  return t
      .split(RegExp(r"[^a-z0-9.,']+|'"))
      .where((w) => w.isNotEmpty)
      .toList();
}

String? _at(List<String> tokens, int i) => i < tokens.length ? tokens[i] : null;

int _skipNaira(List<String> tokens, int i) {
  var j = i;
  if (_at(tokens, j) == 'naira') j++;
  return j;
}

/// "and" inside a number: "two hundred and fifty", "one and half".
bool _isNumberAnd(List<String> tokens, int i) {
  if (tokens[i] != 'and' || i == 0) return false;
  final before = tokens[i - 1];
  final after = _at(tokens, i + 1);
  if (after == null) return false;
  return (_scales.containsKey(before) || _isNumberWord(before)) &&
      (_smallNumbers.containsKey(after) || after == 'half') &&
      (_scales.containsKey(before) || after == 'half');
}

// ---- Numbers ----------------------------------------------------------------

const _smallNumbers = <String, int>{
  'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
  'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11,
  'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
  'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19,
  'twenty': 20, 'thirty': 30, 'forty': 40, 'fourty': 40, 'fifty': 50,
  'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
  // Speech engines often hear these for small numbers.
  'to': 2, 'too': 2, 'for': 4, 'won': 1,
};

const _scales = <String, int>{
  'hundred': 100,
  'thousand': 1000,
  'k': 1000,
  'million': 1000000,
};

bool _isDigits(String w) => RegExp(r'^\d+(\.\d+)?$').hasMatch(w);

/// Words that can start a number. "to", "for" and "won" only count where
/// the parser asks for a number after a price marker, or before a unit.
bool _isNumberWord(String w) =>
    _isDigits(w) ||
    (_smallNumbers.containsKey(w) && !_homophones.contains(w)) ||
    w == 'half' ||
    w == 'a' ||
    w == 'an';

const _homophones = {'to', 'too', 'for', 'won'};

/// Reads a number starting at [start]: "20000", "2.5", "five thousand",
/// "two hundred and fifty", "1.5 k", "one and half", "half", "a" (= 1
/// before an item: "a bag of rice").
({double value, int end})? _readNumber(List<String> tokens, int start) {
  final first = _at(tokens, start);
  if (first == null) return null;

  if (first == 'a' || first == 'an') {
    final next = _at(tokens, start + 1);
    if (next == 'half') return (value: 0.5, end: start + 2);
    if (next != null && _scales.containsKey(next) && next != 'k') {
      // "a hundred", "a thousand": read as "one hundred".
      final n = _readNumber(['one', ...tokens.sublist(start + 1)], 0)!;
      return (value: n.value, end: start + n.end);
    }
    if (next != null &&
        (_unitOf(next) != null || _isNameWord(next) || next == 'dozen')) {
      return (value: 1, end: start + 1);
    }
    return null;
  }
  if (first == 'half') return (value: 0.5, end: start + 1);
  if (_homophones.contains(first)) {
    // "to bags", "for tins": only a number right before a unit.
    final next = _at(tokens, start + 1);
    if (next == null || _unitOf(next) == null) return null;
    return (value: _smallNumbers[first]!.toDouble(), end: start + 1);
  }
  if (!_isDigits(first) && !_smallNumbers.containsKey(first)) return null;

  double total = 0;
  double current = 0;
  var i = start;
  var read = false;
  // Digits are a whole number ("500"); words after them are something
  // else ("500 one one" = 500 each), except a scale ("5 thousand").
  var lastWasDigits = false;
  while (i < tokens.length) {
    final w = tokens[i];
    if (_isDigits(w)) {
      // Two digit numbers in a row are two numbers ("2 500").
      if (read && current != 0) break;
      // After "thousand", digits join ("5 thousand 500") unless they start
      // the next item ("50 thousand 20 bags").
      if (read) {
        final after = _at(tokens, i + 1);
        if (after != null &&
            (_unitOf(after) != null || after == 'of' || _isNameWord(after))) {
          break;
        }
      }
      current += double.parse(w);
      read = true;
      lastWasDigits = true;
      i++;
      continue;
    } else if (_smallNumbers.containsKey(w) && !_homophones.contains(w)) {
      if (lastWasDigits) break;
      final n = _smallNumbers[w]!;
      // "twenty five" adds up; "five five" is two numbers.
      if (read && current % 10 != 0 && current < 100) break;
      if (read && current != 0 && n >= 10 && current % 100 != 0) break;
      current += n;
      read = true;
    } else if (_scales.containsKey(w) && read) {
      lastWasDigits = false;
      final scale = _scales[w]!;
      if (scale == 100) {
        current = (current == 0 ? 1 : current) * 100;
      } else {
        total += (current == 0 ? 1 : current) * scale;
        current = 0;
      }
      // "50k" is a whole amount: what follows is something new ("50 K 20
      // bags of rice").
      if (w == 'k') {
        i++;
        break;
      }
    } else if (w == 'and' && read) {
      final next = _at(tokens, i + 1);
      if (next == 'half' || next == 'a' && _at(tokens, i + 2) == 'half') {
        current += 0.5;
        i += next == 'half' ? 2 : 3;
        continue;
      }
      // Only after "hundred" / "thousand" ("two hundred and fifty"), and
      // not when the next word starts an item ("40,000 and three tins").
      final after = _at(tokens, i + 2);
      final joins =
          _scales.containsKey(tokens[i - 1]) &&
          tokens[i - 1] != 'k' &&
          next != null &&
          _smallNumbers.containsKey(next) &&
          !_homophones.contains(next) &&
          (after == null ||
              (_unitOf(after) == null && !_isNameWord(after) && after != 'of'));
      if (joins) {
        i++;
        continue;
      }
      break;
    } else {
      break;
    }
    i++;
  }
  if (!read) return null;
  return (value: total + current, end: i);
}

// ---- Words ------------------------------------------------------------------

const _separators = {',', 'and', 'plus', 'also', 'then', 'with', 'add', 'put'};

const _priceMarkers = {'for', 'at', 'na', 'price', 'cost', 'costs', 'is'};

/// Start a clause about paying, which is skipped when reading items.
const _paymentWords = {
  'paid',
  'pay',
  'payment',
  'balance',
  'owe',
  'owes',
  'owing',
  'credit',
  'deposit',
  'deposited',
};

const _eachWords = {'each', 'apiece', 'pieces_each'};

/// Ignored when reading item names (English and Pidgin).
const _fillers = {
  'abeg',
  'please',
  'pls',
  'give',
  'me',
  'i',
  'sold',
  'sell',
  'selling',
  'want',
  'buy',
  'bought',
  'make',
  'una',
  'oga',
  'madam',
  'customer',
  'the',
  'of',
  'de',
  'dey',
  'wey',
  'don',
  'e',
  'am',
  'him',
  'so',
  'okay',
  'ok',
  'um',
  'uh',
  'er',
  'my',
  'our',
  'we',
  'some',
  'invoice',
  'let',
  'write',
  'take',
  'collect',
  'carry',
  'sir',
  'ma',
  'oya',
  'just',
  'only',
  'naira',
  'money',
  'total',
  'this',
  'that',
  'these',
  'those',
  'is',
  'are',
  'was',
  'it',
  'go',
  'get',
  'have',
  'has',
  'need',
  'person',
  'one',
  'item',
  'items',
  'thing',
  'things',
  'say',
  'said',
  'add',
  'put',
  'k',
  'per',
  'each',
  // Conversation around the sale (English and Pidgin).
  'yes', 'no', 'thank', 'thanks', 'you', 'today', 'now', 'all',
  'she', 'he', 'they', 'her', 'his', 'them', 'us', 'wants',
  'buying', 'needs', 'hello', 'hi', 'good', 'morning', 'afternoon',
  'evening', 'well', 'right', 'alright', 'sure', 'like', 'see',
  'how', 'much', 'what', 'wetin', 'dem', 'abi', 'sha', 'o', 'oh',
  'ehen', 'come', 'pay', 'paid', 'cash', 'transfer', 'bring',
  'send', 'sorry', 'again', 'another', 'there', 'here', 'but',
  'from', 'in', 'on', 's', 'm', 'll', 're', 've', 't', 'd',
  // Time words (when someone will pay or collect), never item names.
  'will', 'would', 'rest', 'later', 'tomorrow', 'tomorow', 'yesterday',
  'next', 'week', 'weekend', 'month', 'monday', 'tuesday', 'wednesday',
  'thursday', 'friday', 'saturday', 'sunday',
};

const _pidginMarkers = {
  'abeg',
  'dey',
  'wey',
  'una',
  'don',
  'oya',
  'wetin',
  'na',
  'dem',
  'abi',
};

bool _isNameWord(String w) =>
    RegExp(r'^[a-z][a-z0-9]*$').hasMatch(w) &&
    !_fillers.contains(w) &&
    !_separators.contains(w) &&
    !_priceMarkers.contains(w) &&
    !_eachWords.contains(w) &&
    !_scales.containsKey(w) &&
    !_smallNumbers.containsKey(w) &&
    w != 'half' &&
    w != 'a' &&
    w != 'an' &&
    _unitOf(w) == null;

/// Market units, in the singular: "bags" → "bag", "kilos" → "kg".
const _units = <String, String>{
  'bag': 'bag',
  'sack': 'bag',
  'carton': 'carton',
  'crate': 'crate',
  'tin': 'tin',
  'can': 'tin',
  'pack': 'pack',
  'packet': 'pack',
  'piece': 'piece',
  'pc': 'piece',
  'pcs': 'piece',
  'kg': 'kg',
  'kilo': 'kg',
  'kilogram': 'kg',
  'gram': 'g',
  'litre': 'litre',
  'liter': 'litre',
  'bottle': 'bottle',
  'sachet': 'sachet',
  'dozen': 'dozen',
  'basket': 'basket',
  'mudu': 'mudu',
  'paint': 'paint',
  'derica': 'derica',
  'bowl': 'bowl',
  'cup': 'cup',
  'tuber': 'tuber',
  'bunch': 'bunch',
  'roll': 'roll',
  'box': 'box',
  'gallon': 'gallon',
  'jerrycan': 'jerrycan',
  'keg': 'keg',
  'bundle': 'bundle',
  'set': 'set',
  'pair': 'pair',
  'yard': 'yard',
  'metre': 'metre',
  'meter': 'metre',
  'wrap': 'wrap',
  'loaf': 'loaf',
  'bucket': 'bucket',
  'plate': 'plate',
  'portion': 'portion',
  'bale': 'bale',
  'tray': 'tray',
  'tube': 'tube',
};

String? _unitOf(String w) => _units[w] ?? _units[_singular(w)];

String _singular(String w) {
  if (w == 'loaves') return 'loaf';
  if (w.length > 4 && w.endsWith('ies')) {
    return '${w.substring(0, w.length - 3)}y';
  }
  if (w.length > 4 && RegExp(r'(x|ch|sh|ss)es$').hasMatch(w)) {
    return w.substring(0, w.length - 2);
  }
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss')) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
