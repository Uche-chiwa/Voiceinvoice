import 'dart:math' as math;

import 'package:flutter/services.dart';

/// For phone fields that already show `+234` in front (PhonePrefix): the
/// trader types the rest, spaced as they go — `803 123 4567`.
///
/// A leading `0` is dropped (the +234 replaces it), and a pasted
/// `+234…`/`234…` number is trimmed to the part after the country code.
class PhoneInputFormatter extends TextInputFormatter {
  const PhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = formatNationalPhoneInput(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// `08031234567` → `803 123 4567`; `+2348031234567` → `803 123 4567`.
String formatNationalPhoneInput(String input) {
  var digits = input.replaceAll(RegExp(r'\D'), '');
  // A full international number pasted in: keep what follows 234.
  // (Nigerian numbers themselves never start with 234.)
  if (digits.startsWith('234') && digits.length > 10) {
    digits = digits.substring(3);
  }
  digits = digits.replaceFirst(RegExp('^0+'), '');
  return _group(_take(digits, 10), const [3, 3, 4]);
}

String _take(String s, int max) => s.substring(0, math.min(s.length, max));

String _group(String digits, List<int> sizes) {
  final parts = <String>[];
  var start = 0;
  for (final size in sizes) {
    if (start >= digits.length) break;
    final end = math.min(start + size, digits.length);
    parts.add(digits.substring(start, end));
    start = end;
  }
  return parts.join(' ');
}
