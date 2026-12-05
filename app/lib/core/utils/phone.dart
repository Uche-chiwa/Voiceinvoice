/// Normalizes a phone number to E.164, defaulting to Nigeria (+234).
///
/// `0803 123 4567`, `803-123-4567`, `2348031234567` → `+2348031234567`.
/// Numbers already starting with `+` are kept for other countries.
/// Returns null if the input can't be a valid phone number.
String? normalizePhone(String input) {
  final trimmed = input.trim();
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;

  if (trimmed.startsWith('+') && !digits.startsWith('234')) {
    return digits.length >= 8 && digits.length <= 15 ? '+$digits' : null;
  }

  final String national;
  if (digits.startsWith('234')) {
    national = digits.substring(3);
  } else if (digits.startsWith('0')) {
    national = digits.substring(1);
  } else {
    national = digits;
  }
  // Nigerian mobile/landline numbers have 10 digits after the country code.
  if (national.length != 10) return null;
  return '+234$national';
}

/// For prefilling a field that already shows `+234`:
/// `+2348031234567` → `803 123 4567`. Non-Nigerian numbers are left as is.
String formatPhoneNational(String e164) {
  if (!e164.startsWith('+234') || e164.length != 14) return e164;
  final n = e164.substring(4);
  return '${n.substring(0, 3)} ${n.substring(3, 6)} ${n.substring(6)}';
}

/// Display form traders recognise: `+2348031234567` → `0803 123 4567`.
/// Non-Nigerian numbers are shown as stored.
String formatPhone(String e164) {
  if (!e164.startsWith('+234') || e164.length != 14) return e164;
  final n = '0${e164.substring(4)}';
  return '${n.substring(0, 4)} ${n.substring(4, 7)} ${n.substring(7)}';
}
