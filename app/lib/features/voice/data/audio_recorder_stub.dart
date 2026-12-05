import 'audio_recorder.dart';

/// Native apps get recording with the Android milestone.
AudioRecorder createAudioRecorder() => const _NoRecorder();

class _NoRecorder implements AudioRecorder {
  const _NoRecorder();

  @override
  bool get isSupported => false;

  @override
  Future<RecorderStartResult> start() async => RecorderStartResult.failed;

  @override
  Stream<double> get levels => const Stream.empty();

  @override
  Future<RecordedAudio?> stop() async => null;

  @override
  void cancel() {}
}
