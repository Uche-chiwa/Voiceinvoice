import 'dart:async';
import 'dart:typed_data';

import 'package:voice_invoice/features/voice/data/audio_recorder.dart';
import 'package:voice_invoice/features/voice/data/voice_transcriber.dart';
import 'package:voice_invoice/features/voice/domain/voice_parse_result.dart';
import 'package:voice_invoice/features/voice/domain/voice_parser.dart';

/// A microphone that records nothing real; [level] fakes how loud it is.
class FakeAudioRecorder implements AudioRecorder {
  final _levels = StreamController<double>.broadcast();
  bool recording = false;

  @override
  bool get isSupported => true;

  @override
  Future<RecorderStartResult> start() async {
    recording = true;
    return RecorderStartResult.started;
  }

  void level(double value) => _levels.add(value);

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<RecordedAudio?> stop() async {
    recording = false;
    return RecordedAudio(Uint8List.fromList([1, 2, 3]), 'audio/mp4');
  }

  @override
  void cancel() => recording = false;
}

/// Stands in for the voice-transcribe Edge Function.
class FakeVoiceTranscriber implements VoiceTranscriber {
  FakeVoiceTranscriber(this.reply);

  final Transcription Function(List<CatalogProduct> catalog) reply;
  final heard = <RecordedAudio>[];

  @override
  bool get isAvailable => true;

  @override
  Future<Transcription> transcribe(
    RecordedAudio audio,
    List<CatalogProduct> catalog,
  ) async {
    heard.add(audio);
    return reply(catalog);
  }
}

/// A transcription that picked one saved product.
Transcription heardOne(
  List<CatalogProduct> catalog,
  String words, {
  required double quantity,
}) => Transcription.ok(words, [
  ParsedItem(
    name: catalog.first.name,
    quantity: quantity,
    unit: catalog.first.unit,
    unitPrice: catalog.first.unitPrice,
    productId: catalog.first.id,
    confidence: 0.95,
  ),
]);
