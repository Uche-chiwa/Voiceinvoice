import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'speech_recognizer.dart';

SpeechRecognizer createSpeechRecognizer() => _WebSpeechRecognizer();

/// The Web Speech API (`SpeechRecognition`, `webkitSpeechRecognition` in
/// Chrome and Safari). Firefox has none: [isSupported] is false there.
class _WebSpeechRecognizer implements SpeechRecognizer {
  JSObject? _active;

  JSFunction? get _constructor {
    for (final name in ['SpeechRecognition', 'webkitSpeechRecognition']) {
      if (globalContext.has(name)) return globalContext[name] as JSFunction;
    }
    return null;
  }

  @override
  bool get isSupported => _constructor != null;

  @override
  Stream<SpeechEvent> listen({String locale = 'en-NG'}) {
    final events = StreamController<SpeechEvent>();
    void emit(SpeechEvent event) {
      if (!events.isClosed) events.add(event);
    }

    final constructor = _constructor;
    if (constructor == null || !web.window.navigator.onLine) {
      emit(
        SpeechFailed(
          constructor == null
              ? SpeechErrorKind.unsupported
              : SpeechErrorKind.noInternet,
        ),
      );
      events.close();
      return events.stream;
    }

    final recognition = constructor.callAsConstructor<JSObject>();
    recognition['lang'] = locale.toJS;
    recognition['continuous'] = true.toJS;
    recognition['interimResults'] = true.toJS;

    recognition['onresult'] = ((JSObject event) {
      final results = event['results']! as JSObject;
      final count = (results['length']! as JSNumber).toDartInt;
      // Chrome on Android repeats earlier words in later results; keep the
      // longer version instead of both.
      final parts = <String>[];
      var isFinal = true;
      for (var i = 0; i < count; i++) {
        final result = results.callMethod<JSObject>('item'.toJS, i.toJS);
        final best = result.callMethod<JSObject>('item'.toJS, 0.toJS);
        final text = (best['transcript']! as JSString).toDart.trim();
        if (!(result['isFinal']! as JSBoolean).toDart) isFinal = false;
        if (text.isEmpty) continue;
        if (parts.isNotEmpty && text.startsWith(parts.last)) {
          parts[parts.length - 1] = text;
        } else if (parts.isEmpty || !parts.last.startsWith(text)) {
          parts.add(text);
        }
      }
      emit(SpeechHeard(parts.join(' '), isFinal: isFinal));
    }).toJS;

    // Sound and speech starting/stopping: the browser's only live signal
    // (it doesn't expose loudness).
    void sound(String event, bool active) => recognition[event] = ((
      JSAny? _,
    ) => emit(SpeechSound(active: active))).toJS;
    sound('onsoundstart', true);
    sound('onspeechstart', true);
    sound('onspeechend', false);
    sound('onsoundend', false);

    recognition['onerror'] = ((JSObject event) {
      final code = (event['error']! as JSString).toDart;
      if (code == 'aborted') return;
      emit(
        SpeechFailed(switch (code) {
          'not-allowed' || 'service-not-allowed' => SpeechErrorKind.micBlocked,
          'audio-capture' => SpeechErrorKind.noMic,
          'network' => SpeechErrorKind.noInternet,
          'no-speech' => SpeechErrorKind.noSpeech,
          _ => SpeechErrorKind.other,
        }),
      );
    }).toJS;

    recognition['onend'] = ((JSAny? _) {
      if (identical(_active, recognition)) _active = null;
      emit(const SpeechStopped());
      events.close();
    }).toJS;

    events.onCancel = () => recognition.callMethod('abort'.toJS);
    _active?.callMethod('abort'.toJS);
    _active = recognition;
    try {
      recognition.callMethod('start'.toJS);
    } catch (_) {
      emit(const SpeechFailed(SpeechErrorKind.other));
      events.close();
    }
    return events.stream;
  }

  @override
  void stop() => _active?.callMethod('stop'.toJS);
}
