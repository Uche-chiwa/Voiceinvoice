import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_recorder_stub.dart'
    if (dart.library.js_interop) 'audio_recorder_web.dart';

/// A finished recording.
class RecordedAudio {
  const RecordedAudio(this.bytes, this.mimeType);

  final Uint8List bytes;

  /// e.g. `audio/webm;codecs=opus` (Chrome) or `audio/mp4` (iPhone Safari).
  final String mimeType;
}

enum RecorderStartResult { started, micBlocked, noMic, failed }

/// Records the microphone for the voice service, and reports how loud it
/// is (0–1) while recording, for the ring around the mic.
abstract class AudioRecorder {
  bool get isSupported;

  Future<RecorderStartResult> start();

  /// Loudness while recording, about 20 times a second.
  Stream<double> get levels;

  /// Stops and returns the recording (null if nothing was recorded).
  Future<RecordedAudio?> stop();

  /// Stops without keeping anything.
  void cancel();
}

final audioRecorderProvider = Provider<AudioRecorder>((ref) {
  final recorder = createAudioRecorder();
  ref.onDispose(recorder.cancel);
  return recorder;
});
