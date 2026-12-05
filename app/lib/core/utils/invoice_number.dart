/// Invoice numbers have the form `{PREFIX}-{YEAR}-{SEQUENCE}`, e.g. `MNP-2026-0001`.
///
/// The prefix is derived from the business name (editable in the profile).
/// Sequences are generated on-device — safe because the MVP allows one
/// account per device — and the server enforces uniqueness per business.
class InvoiceNumber {
  const InvoiceNumber({
    required this.prefix,
    required this.year,
    required this.sequence,
  });

  static const fallbackPrefix = 'INV';
  static const _sequencePadding = 4;
  static final _pattern = RegExp(r'^([A-Z0-9]+)-(\d{4})-(\d+)$');

  final String prefix;
  final int year;
  final int sequence;

  /// `Mama Nkechi Provisions` → `MNP`, `Bola` → `BOL`, `A & B Stores` → `ABS`.
  static String prefixFromBusinessName(String name) {
    final words = name
        .toUpperCase()
        .split(RegExp(r'[^A-Z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return fallbackPrefix;

    if (words.length == 1) {
      final word = words.single;
      if (word.length < 2) return fallbackPrefix;
      return word.substring(0, word.length < 3 ? word.length : 3);
    }
    return words.take(4).map((w) => w[0]).join();
  }

  /// Parses a number in the standard format; returns null for custom
  /// (user-edited) numbers that don't follow it.
  static InvoiceNumber? tryParse(String value) {
    final match = _pattern.firstMatch(value.trim().toUpperCase());
    if (match == null) return null;
    return InvoiceNumber(
      prefix: match.group(1)!,
      year: int.parse(match.group(2)!),
      sequence: int.parse(match.group(3)!),
    );
  }

  /// The next number for [prefix] in [year], given numbers already issued.
  /// The sequence restarts at 1 every year.
  static InvoiceNumber next({
    required String prefix,
    required int year,
    required Iterable<String> existing,
  }) {
    var maxSequence = 0;
    for (final value in existing) {
      final parsed = tryParse(value);
      if (parsed == null || parsed.prefix != prefix || parsed.year != year) {
        continue;
      }
      if (parsed.sequence > maxSequence) maxSequence = parsed.sequence;
    }
    return InvoiceNumber(prefix: prefix, year: year, sequence: maxSequence + 1);
  }

  @override
  String toString() =>
      '$prefix-$year-${sequence.toString().padLeft(_sequencePadding, '0')}';
}
