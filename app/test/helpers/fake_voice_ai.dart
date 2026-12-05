import 'package:voice_invoice/features/voice/data/voice_ai.dart';
import 'package:voice_invoice/features/voice/domain/voice_parse_result.dart';
import 'package:voice_invoice/features/voice/domain/voice_parser.dart';

/// Stands in for the `voice-parse` Edge Function. [respond] builds the
/// answer from what was sent; null means the AI couldn't be reached.
class FakeVoiceAi implements VoiceAi {
  FakeVoiceAi(this.respond);

  final List<ParsedItem>? Function(String transcript, List<CatalogProduct>)
  respond;
  final calls = <String>[];

  @override
  bool get isAvailable => true;

  @override
  Future<VoiceParseResult?> parse(
    String transcript,
    List<CatalogProduct> catalog,
  ) async {
    calls.add(transcript);
    final items = respond(transcript, catalog);
    return items == null
        ? null
        : VoiceParseResult(transcript: transcript, items: items);
  }
}
