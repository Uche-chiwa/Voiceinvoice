import 'package:intl/intl.dart';

/// An amount of Nigerian Naira stored as integer kobo (1 NGN = 100 kobo).
///
/// All money in the app is stored and calculated in kobo to avoid
/// floating point rounding errors. Multi-currency is out of scope (MVP).
class Money implements Comparable<Money> {
  const Money(this.kobo);

  factory Money.fromNaira(num naira) => Money((naira * 100).round());

  static const zero = Money(0);

  /// Parses user input like `20000`, `20,000`, `₦1,250.50`. Returns null for
  /// empty, invalid or negative input.
  static Money? tryParse(String input) {
    final cleaned = input.replaceAll(RegExp(r'[₦,\s]'), '');
    if (cleaned.isEmpty) return null;
    final value = double.tryParse(cleaned);
    if (value == null || value < 0 || !value.isFinite) return null;
    return Money.fromNaira(value);
  }

  final int kobo;

  double get naira => kobo / 100;

  Money operator +(Money other) => Money(kobo + other.kobo);
  Money operator -(Money other) => Money(kobo - other.kobo);
  bool operator >(Money other) => kobo > other.kobo;
  bool operator <(Money other) => kobo < other.kobo;
  bool operator >=(Money other) => kobo >= other.kobo;
  bool operator <=(Money other) => kobo <= other.kobo;

  bool get isZero => kobo == 0;
  bool get isNegative => kobo < 0;

  /// Formats as `₦20,000` or `₦1,250.50` (kobo shown only when non-zero).
  String format() {
    final hasKobo = kobo % 100 != 0;
    final formatter = NumberFormat.currency(
      locale: 'en',
      symbol: '₦',
      decimalDigits: hasKobo ? 2 : 0,
    );
    return formatter.format(naira);
  }

  /// Plain value for prefilling input fields: `20000` or `1250.5`.
  String toInputString() {
    if (kobo % 100 == 0) return (kobo ~/ 100).toString();
    return naira.toString();
  }

  @override
  int compareTo(Money other) => kobo.compareTo(other.kobo);

  @override
  bool operator ==(Object other) => other is Money && other.kobo == kobo;

  @override
  int get hashCode => kobo.hashCode;

  @override
  String toString() => format();
}
