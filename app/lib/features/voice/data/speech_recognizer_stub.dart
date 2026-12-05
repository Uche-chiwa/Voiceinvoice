import 'speech_recognizer.dart';

/// Native apps get speech recognition with the Android milestone.
SpeechRecognizer createSpeechRecognizer() => const _UnsupportedRecognizer();

class _UnsupportedRecognizer implements SpeechRecognizer {
  const _UnsupportedRecognizer();

  @override
  bool get isSupported => false;

  @override
  Stream<SpeechEvent> listen({String locale = 'en-NG'}) =>
      Stream.value(const SpeechFailed(SpeechErrorKind.unsupported));

  @override
  void stop() {}
}
