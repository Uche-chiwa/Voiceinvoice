import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/env.dart';
import '../domain/voice_parse_result.dart';
import '../domain/voice_parser.dart';
import 'audio_recorder.dart';

enum TranscribeFailure { offline, busy, failed }

/// What the voice service made of a recording.
class Transcription {
  const Transcription.ok(this.transcript, this.items) : failure = null;

  const Transcription.failed(this.failure) : transcript = '', items = null;

  final String transcript;

  /// The items it picked, or null to let the app read [transcript] itself.
  final List<ParsedItem>? items;
  final TranscribeFailure? failure;
}

/// Writes down a recording (Groq Whisper) and picks out the items, through
/// the voice-transcribe Edge Function.
abstract class VoiceTranscriber {
  bool get isAvailable;

  Future<Transcription> transcribe(
    RecordedAudio audio,
    List<CatalogProduct> catalog,
  );
}

class SupabaseVoiceTranscriber implements VoiceTranscriber {
  SupabaseVoiceTranscriber(this._functions);

  final sb.FunctionsClient _functions;

  @override
  bool get isAvailable => true;

  @override
  Future<Transcription> transcribe(
    RecordedAudio audio,
    List<CatalogProduct> catalog,
  ) async {
    try {
      final response = await _functions
          .invoke(
            'voice-transcribe',
            body: {
              'audio_base64': base64Encode(audio.bytes),
              'mime_type': audio.mimeType,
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
          .timeout(const Duration(seconds: 45));
      final data = response.data;
      if (data is! Map<String, dynamic> || data['transcript'] is! String) {
        return const Transcription.failed(TranscribeFailure.failed);
      }
      final items = data['items'];
      return Transcription.ok(
        data['transcript'] as String,
        items is List
            ? [
                for (final item in items)
                  ParsedItem.fromJson(item as Map<String, dynamic>),
              ]
            : null,
      );
    } on sb.FunctionException catch (e) {
      debugPrint('voice-transcribe failed: ${e.status} ${e.details}');
      return Transcription.failed(
        e.status == 429 ? TranscribeFailure.busy : TranscribeFailure.failed,
      );
    } on TimeoutException {
      return const Transcription.failed(TranscribeFailure.offline);
    } catch (e) {
      debugPrint('voice-transcribe unreachable: $e');
      return const Transcription.failed(TranscribeFailure.offline);
    }
  }
}

class _NoTranscriber implements VoiceTranscriber {
  const _NoTranscriber();

  @override
  bool get isAvailable => false;

  @override
  Future<Transcription> transcribe(
    RecordedAudio audio,
    List<CatalogProduct> catalog,
  ) async => const Transcription.failed(TranscribeFailure.failed);
}

final voiceTranscriberProvider = Provider<VoiceTranscriber>(
  (ref) => Env.hasVoiceAi
      ? SupabaseVoiceTranscriber(sb.Supabase.instance.client.functions)
      : const _NoTranscriber(),
);
