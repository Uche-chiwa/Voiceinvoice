/// Parses a quantity typed by the user (`30`, `2.5`, `1,000`).
/// Returns null for empty, invalid or negative input.
double? parseQuantity(String input) {
  final cleaned = input.replaceAll(RegExp(r'[,\s]'), '');
  if (cleaned.isEmpty) return null;
  final value = double.tryParse(cleaned);
  if (value == null || value < 0 || !value.isFinite) return null;
  return value;
}

/// `30.0` → `30`, `2.5` → `2.5`.
String formatQuantity(double value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();
