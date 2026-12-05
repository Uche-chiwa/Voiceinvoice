import 'dart:async';

import 'package:voice_invoice/features/voice/data/speech_recognizer.dart';

/// A microphone the test speaks into: [hear] sends words to whoever is
/// listening.
class FakeSpeechRecognizer implements SpeechRecognizer {
  StreamController<SpeechEvent>? _events;
  int listens = 0;

  bool get isListening => _events != null;

  @override
  bool get isSupported => true;

  @override
  Stream<SpeechEvent> listen({String locale = 'en-NG'}) {
    listens++;
    final events = _events = StreamController<SpeechEvent>();
    return events.stream;
  }

  void hear(String text, {bool isFinal = true}) =>
      _events!.add(SpeechHeard(text, isFinal: isFinal));

  @override
  void stop() {
    final events = _events;
    _events = null;
    events
      ?..add(const SpeechStopped())
      ..close();
  }
}
