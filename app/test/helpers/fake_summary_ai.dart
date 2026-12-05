import 'package:voice_invoice/features/summary/data/summary_ai.dart';
import 'package:voice_invoice/features/summary/domain/daily_facts.dart';

/// Stands in for the `ai-summary` Edge Function.
class FakeSummaryAi implements SummaryAi {
  FakeSummaryAi(this.reply);

  /// What the "AI" says; null means it couldn't be reached.
  final String? reply;
  final calls = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<AiSummary?> write(
    DailyFacts facts, {
    required String language,
    String? date,
    bool isToday = true,
  }) async {
    calls.add(language);
    final text = reply;
    return text == null
        ? null
        : AiSummary(
            text: text,
            tips: const ['Remind Ada Obi about the ₦40,000.'],
            fingerprint: facts.fingerprint,
            writtenAt: DateTime(2026, 10, 19, 15, 4),
          );
  }
}

/// In-memory summary cache.
class FakeSummaryCache implements SummaryCache {
  final _saved = <String, AiSummary>{};

  @override
  Future<AiSummary?> read(String businessId, String language) async =>
      _saved['$businessId.$language'];

  @override
  Future<void> write(
    String businessId,
    String language,
    AiSummary summary,
  ) async => _saved['$businessId.$language'] = summary;
}
