import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/env.dart';
import '../domain/voice_parse_result.dart';
import '../domain/voice_parser.dart';

/// Reads a spoken list with AI (the `voice-parse` Edge Function → Claude):
/// better than the on-device rules at ignoring chit-chat and at telling a
/// unit price from a line total.
abstract class VoiceAi {
  bool get isAvailable;

  /// Null when the AI couldn't be reached; the caller keeps its own list.
  Future<VoiceParseResult?> parse(
    String transcript,
    List<CatalogProduct> catalog,
  );
}

class SupabaseVoiceAi implements VoiceAi {
  SupabaseVoiceAi(this._functions);

  final sb.FunctionsClient _functions;

  @override
  bool get isAvailable => true;

  @override
  Future<VoiceParseResult?> parse(
    String transcript,
    List<CatalogProduct> catalog,
  ) async {
    try {
      final response = await _functions
          .invoke(
            'voice-parse',
            body: {
              'transcript': transcript,
              'products': [
                for (final p in catalog)
                  {
                    'id': p.id,
                    'name': p.name,
                    'unit_price_kobo': p.unitPrice.kobo,
                    'unit': p.unit,
                  },
              ],
            },
          )
          .timeout(const Duration(seconds: 20));
      final data = response.data;
      if (data is! Map<String, dynamic> || data['items'] is! List) return null;
      return VoiceParseResult.fromJson(data);
    } catch (e) {
      // Offline, not deployed yet, or the AI is busy: the local list stands.
      debugPrint('voice-parse unavailable: $e');
      return null;
    }
  }
}

class _NoVoiceAi implements VoiceAi {
  const _NoVoiceAi();

  @override
  bool get isAvailable => false;

  @override
  Future<VoiceParseResult?> parse(String _, List<CatalogProduct> _) async =>
      null;
}

final voiceAiProvider = Provider<VoiceAi>(
  (ref) => Env.hasAi
      ? SupabaseVoiceAi(sb.Supabase.instance.client.functions)
      : const _NoVoiceAi(),
);
