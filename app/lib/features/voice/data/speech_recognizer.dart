import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'speech_recognizer_stub.dart'
    if (dart.library.js_interop) 'speech_recognizer_web.dart';

enum SpeechErrorKind {
  micBlocked,
  noMic,
  noInternet,
  noSpeech,
  unsupported,
  other,
}

sealed class SpeechEvent {
  const SpeechEvent();
}

/// Everything heard since listening started. [isFinal] is false while the
/// engine may still change the last words.
class SpeechHeard extends SpeechEvent {
  const SpeechHeard(this.text, {required this.isFinal});

  final String text;
  final bool isFinal;
}

class SpeechFailed extends SpeechEvent {
  const SpeechFailed(this.kind);

  final SpeechErrorKind kind;
}

/// The microphone started or stopped picking up sound or speech: drives the
/// "hearing you" bars while recording.
class SpeechSound extends SpeechEvent {
  const SpeechSound({required this.active});

  final bool active;
}

/// Listening ended: the trader tapped stop, or went quiet.
class SpeechStopped extends SpeechEvent {
  const SpeechStopped();
}

/// Turns the trader's voice into text. On the web this is the browser's
/// own speech recognition (Chrome sends audio to Google, so it needs
/// internet); nothing is recorded or stored by the app.
abstract class SpeechRecognizer {
  bool get isSupported;

  /// Listens until [stop] or silence, then emits [SpeechStopped] and closes.
  Stream<SpeechEvent> listen({String locale = 'en-NG'});

  void stop();
}

final speechRecognizerProvider = Provider<SpeechRecognizer>(
  (ref) => createSpeechRecognizer(),
);
