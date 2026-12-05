import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'audio_recorder.dart';

AudioRecorder createAudioRecorder() => _WebAudioRecorder();

/// MediaRecorder for the audio, and an AnalyserNode for the level.
class _WebAudioRecorder implements AudioRecorder {
  web.MediaStream? _stream;
  web.MediaRecorder? _recorder;
  web.AudioContext? _context;
  Timer? _meter;
  final _chunks = <web.Blob>[];
  String _mime = '';
  final _levels = StreamController<double>.broadcast();

  @override
  bool get isSupported =>
      globalContext.has('MediaRecorder') &&
      web.window.navigator.has('mediaDevices');

  /// The first format this browser can record: webm/opus (Chrome, Android)
  /// or mp4 (iPhone Safari). Groq's Whisper accepts both.
  static String _pickMime() {
    for (final type in [
      'audio/webm;codecs=opus',
      'audio/webm',
      'audio/mp4',
      'audio/ogg;codecs=opus',
    ]) {
      if (web.MediaRecorder.isTypeSupported(type)) return type;
    }
    return '';
  }

  @override
  Future<RecorderStartResult> start() async {
    cancel();
    try {
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
          .toDart;
      _stream = stream;
      _mime = _pickMime();
      final recorder = _mime.isEmpty
          ? web.MediaRecorder(stream)
          : web.MediaRecorder(
              stream,
              web.MediaRecorderOptions(mimeType: _mime),
            );
      if (_mime.isEmpty) _mime = recorder.mimeType;
      _chunks.clear();
      recorder.ondataavailable = ((web.BlobEvent event) {
        if (event.data.size > 0) _chunks.add(event.data);
      }).toJS;
      recorder.start(250);
      _recorder = recorder;
      _startMeter(stream);
      return RecorderStartResult.started;
    } catch (e) {
      cancel();
      // e.g. "NotAllowedError: Permission denied" (the browser's error name).
      final name = '$e';
      if (name.contains('NotAllowed') || name.contains('Security')) {
        return RecorderStartResult.micBlocked;
      }
      if (name.contains('NotFound')) return RecorderStartResult.noMic;
      return RecorderStartResult.failed;
    }
  }

  void _startMeter(web.MediaStream stream) {
    try {
      final context = web.AudioContext();
      _context = context;
      // iPhone Safari starts it suspended; this runs inside the tap.
      context.resume();
      final analyser = context.createAnalyser()..fftSize = 512;
      context.createMediaStreamSource(stream).connect(analyser);
      final buffer = JSUint8Array.withLength(analyser.fftSize);
      _meter = Timer.periodic(const Duration(milliseconds: 50), (_) {
        analyser.getByteTimeDomainData(buffer);
        final samples = buffer.toDart;
        var sum = 0.0;
        for (final s in samples) {
          final v = (s - 128) / 128;
          sum += v * v;
        }
        final rms = math.sqrt(sum / samples.length);
        // Speech is quiet in RMS terms; scale so talking reads ~0.5–1.
        _levels.add(math.min(1, rms * 6));
      });
    } catch (_) {
      // No level, still recording: the ring just won't move.
    }
  }

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<RecordedAudio?> stop() async {
    final recorder = _recorder;
    if (recorder == null) return null;
    final stopped = Completer<void>();
    recorder.onstop = ((web.Event _) {
      if (!stopped.isCompleted) stopped.complete();
    }).toJS;
    if (recorder.state != 'inactive') recorder.stop();
    await stopped.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    final mime = _mime;
    final blob = web.Blob(
      _chunks.toJS,
      web.BlobPropertyBag(type: mime.split(';').first),
    );
    _release();
    if (blob.size == 0) return null;
    final buffer = await blob.arrayBuffer().toDart;
    return RecordedAudio(Uint8List.view(buffer.toDart), mime);
  }

  @override
  void cancel() {
    final recorder = _recorder;
    if (recorder != null && recorder.state != 'inactive') recorder.stop();
    _release();
  }

  void _release() {
    _meter?.cancel();
    _meter = null;
    _context?.close();
    _context = null;
    final stream = _stream;
    if (stream != null) {
      for (final track in stream.getTracks().toDart) {
        track.stop();
      }
    }
    _stream = null;
    _recorder = null;
  }
}
