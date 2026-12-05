import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/env.dart';
import '../domain/daily_facts.dart';

/// The summary as the AI wrote it, for one set of figures.
class AiSummary {
  const AiSummary({
    required this.text,
    required this.tips,
    required this.fingerprint,
    required this.writtenAt,
  });

  factory AiSummary.fromJson(Map<String, dynamic> json) => AiSummary(
    text: json['text'] as String,
    tips: (json['tips'] as List).cast<String>(),
    fingerprint: json['fingerprint'] as String,
    writtenAt: DateTime.parse(json['written_at'] as String),
  );

  final String text;
  final List<String> tips;

  /// [DailyFacts.fingerprint] of the figures it was written from.
  final String fingerprint;
  final DateTime writtenAt;

  Map<String, Object?> toJson() => {
    'text': text,
    'tips': tips,
    'fingerprint': fingerprint,
    'written_at': writtenAt.toIso8601String(),
  };
}

/// Rewords the day's figures with AI (the `ai-summary` Edge Function →
/// Claude), in English or Pidgin.
abstract class SummaryAi {
  bool get isAvailable;

  /// Null when the AI couldn't be reached; the card keeps its own wording.
  /// [date] and [isToday] say which day the figures are for, so a summary
  /// of yesterday doesn't say "today".
  Future<AiSummary?> write(
    DailyFacts facts, {
    required String language,
    String? date,
    bool isToday = true,
  });
}

class SupabaseSummaryAi implements SummaryAi {
  SupabaseSummaryAi(this._functions);

  final sb.FunctionsClient _functions;

  @override
  bool get isAvailable => true;

  @override
  Future<AiSummary?> write(
    DailyFacts facts, {
    required String language,
    String? date,
    bool isToday = true,
  }) async {
    try {
      final response = await _functions
          .invoke(
            'ai-summary',
            body: {
              'language': language,
              'facts': facts.toJson(),
              'date': ?date,
              'is_today': isToday,
            },
          )
          .timeout(const Duration(seconds: 25));
      final data = response.data;
      if (data is! Map<String, dynamic> || data['summary'] is! String) {
        return null;
      }
      return AiSummary(
        text: data['summary'] as String,
        tips: (data['tips'] as List? ?? const []).cast<String>(),
        fingerprint: facts.fingerprint,
        writtenAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('ai-summary unavailable: $e');
      return null;
    }
  }
}

class _NoSummaryAi implements SummaryAi {
  const _NoSummaryAi();

  @override
  bool get isAvailable => false;

  @override
  Future<AiSummary?> write(
    DailyFacts _, {
    required String language,
    String? date,
    bool isToday = true,
  }) async => null;
}

final summaryAiProvider = Provider<SummaryAi>(
  (ref) => Env.hasAi
      ? SupabaseSummaryAi(sb.Supabase.instance.client.functions)
      : const _NoSummaryAi(),
);

/// Keeps the last AI summary per business and language on this device, so
/// reopening the app doesn't ask again for the same figures. A convenience:
/// if storage is unavailable the AI is simply asked again.
abstract class SummaryCache {
  Future<AiSummary?> read(String businessId, String language);
  Future<void> write(String businessId, String language, AiSummary summary);
}

class PrefsSummaryCache implements SummaryCache {
  static String _key(String businessId, String language) =>
      'ai_summary.$businessId.$language';

  @override
  Future<AiSummary?> read(String businessId, String language) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        _key(businessId, language),
      );
      return raw == null
          ? null
          : AiSummary.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Summary cache unavailable: $e');
      return null;
    }
  }

  @override
  Future<void> write(
    String businessId,
    String language,
    AiSummary summary,
  ) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key(businessId, language),
        jsonEncode(summary.toJson()),
      );
    } catch (e) {
      debugPrint('Summary cache unavailable: $e');
    }
  }
}

final summaryCacheProvider = Provider<SummaryCache>(
  (ref) => PrefsSummaryCache(),
);
