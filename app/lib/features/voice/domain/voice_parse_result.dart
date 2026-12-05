import '../../../core/money/money.dart';

/// Items at or above this confidence are added to the draft automatically;
/// lower ones ask the trader to confirm (PRD: 80% threshold).
const kAutoAddConfidence = 0.8;

/// One item extracted by the `voice-parse` edge function.
/// Mirrors `ParsedItem` in supabase/functions/voice-parse/index.ts.
class ParsedItem {
  const ParsedItem({
    required this.name,
    required this.quantity,
    required this.confidence,
    this.unit,
    this.unitPrice,
    this.productId,
  });

  factory ParsedItem.fromJson(Map<String, dynamic> json) => ParsedItem(
    name: json['name'] as String,
    quantity: (json['quantity'] as num).toDouble(),
    unit: json['unit'] as String?,
    unitPrice: json['unit_price_kobo'] == null
        ? null
        : Money((json['unit_price_kobo'] as num).round()),
    productId: json['product_id'] as String?,
    confidence: (json['confidence'] as num).toDouble(),
  );

  final String name;
  final double quantity;
  final String? unit;

  /// Null when the trader didn't say a price and no catalog match was found.
  final Money? unitPrice;

  /// Matched catalog product, if any.
  final String? productId;
  final double confidence;

  bool get needsConfirmation =>
      confidence < kAutoAddConfidence || unitPrice == null;
}

class VoiceParseResult {
  const VoiceParseResult({
    required this.transcript,
    required this.items,
    this.detectedLanguage,
    this.warnings = const [],
  });

  factory VoiceParseResult.fromJson(Map<String, dynamic> json) =>
      VoiceParseResult(
        transcript: json['transcript'] as String,
        detectedLanguage: json['detected_language'] as String?,
        items: (json['items'] as List)
            .map((e) => ParsedItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        warnings: (json['warnings'] as List? ?? const []).cast<String>(),
      );

  final String transcript;

  /// `en` or `pcm` (Nigerian Pidgin).
  final String? detectedLanguage;
  final List<ParsedItem> items;
  final List<String> warnings;
}
