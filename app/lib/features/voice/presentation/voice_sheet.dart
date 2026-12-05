import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/invoice_totals.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../../invoices/data/invoice_repository.dart';
import '../../products/data/product_repository.dart';
import '../data/voice_ai.dart';
import '../data/voice_transcriber.dart';
import '../data/audio_recorder.dart';
import '../data/speech_recognizer.dart';
import '../domain/voice_parse_result.dart';
import '../domain/voice_parser.dart';

/// What the voice sheet added, and to which invoice.
typedef VoiceSheetResult = ({String invoiceId, int added});

/// Speak (or type) what was sold. The items found are added to
/// [invoiceId], or, with none (Speak on the home screen), to a new invoice
/// that's only created once there's something to put on it.
Future<VoiceSheetResult?> showVoiceSheet(
  BuildContext context, {
  String? invoiceId,
}) {
  return showModalBottomSheet<VoiceSheetResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => VoiceSheet(invoiceId: invoiceId),
  );
}

/// Items are read from the words as they arrive, so the list fills in
/// while the trader is still talking. Sure items are ticked; anything the
/// parser wasn't sure of (or has no price) waits to be checked.
class VoiceSheet extends ConsumerStatefulWidget {
  const VoiceSheet({super.key, this.invoiceId});

  /// Null: create a new invoice from the list.
  final String? invoiceId;

  @override
  ConsumerState<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<VoiceSheet> {
  final _text = TextEditingController();
  StreamSubscription<SpeechEvent>? _listening;

  /// What was in the box before this round of listening; new words are
  /// added after it, so the trader can pause and carry on.
  String _before = '';
  SpeechErrorKind? _error;

  /// Items the trader corrected or ticked/unticked, by position. Cleared
  /// when the words change, since the items may have moved.
  final _edited = <int, ParsedItem>{};
  final _ticked = <int, bool>{};
  String _parsedText = '';
  bool _adding = false;

  /// The AI's reading of the words in [_aiText]. Shown instead of the
  /// on-device one while the words haven't changed since.
  VoiceParseResult? _aiResult;
  String? _aiText;
  int _aiRequests = 0;
  bool _aiBusy = false;

  /// Typing: check with the AI once the trader pauses.
  Timer? _typingPause;

  /// For the mic ring: whether the browser hears sound right now, and when
  /// the last words arrived.
  bool _soundOn = false;
  DateTime _lastWords = DateTime(0);

  /// With the voice service on, the mic records instead of using the
  /// phone's dictation: the level drives the ring, and on stop the
  /// recording is written down (Groq Whisper) and the items picked.
  StreamSubscription<double>? _levels;
  Timer? _maxLength;
  bool _recording = false;
  bool _transcribing = false;
  TranscribeFailure? _transcribeError;

  bool get _recordMode =>
      ref.read(voiceTranscriberProvider).isAvailable &&
      ref.read(audioRecorderProvider).isSupported;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      if (_text.text == _parsedText) return;
      setState(() {
        _parsedText = _text.text;
        _edited.clear();
        _ticked.clear();
      });
      _typingPause?.cancel();
      if (_listening == null && !_recording) {
        _typingPause = Timer(const Duration(milliseconds: 1200), _checkWithAi);
      }
    });
  }

  @override
  void dispose() {
    _listening?.cancel();
    _typingPause?.cancel();
    _levels?.cancel();
    _maxLength?.cancel();
    if (_recording) ref.read(audioRecorderProvider).cancel();
    _text.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_recordMode) {
      _recording ? _stopRecording() : _startRecording();
    } else {
      _listening == null ? _start() : _stop();
    }
  }

  Future<void> _startRecording() async {
    setState(() {
      _error = null;
      _transcribeError = null;
    });
    final recorder = ref.read(audioRecorderProvider);
    final started = await recorder.start();
    if (!mounted) {
      recorder.cancel();
      return;
    }
    if (started != RecorderStartResult.started) {
      setState(
        () => _error = switch (started) {
          RecorderStartResult.micBlocked => SpeechErrorKind.micBlocked,
          RecorderStartResult.noMic => SpeechErrorKind.noMic,
          _ => SpeechErrorKind.other,
        },
      );
      return;
    }
    _levels = recorder.levels.listen((level) {
      // Loud enough to be speech: the ring bounces, the silence nudge waits.
      _soundOn = level > 0.15;
      if (_soundOn) _lastWords = DateTime.now();
    });
    // Keep recordings short enough to write down quickly.
    _maxLength = Timer(const Duration(seconds: 90), _stopRecording);
    setState(() => _recording = true);
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    _maxLength?.cancel();
    await _levels?.cancel();
    _levels = null;
    setState(() {
      _recording = false;
      _soundOn = false;
      _transcribing = true;
    });
    final audio = await ref.read(audioRecorderProvider).stop();
    if (!mounted) return;
    if (audio == null) {
      setState(() => _transcribing = false);
      return;
    }
    final products = ref.read(productsProvider).value ?? const <Product>[];
    final catalog = _catalog(products);
    final result = await ref
        .read(voiceTranscriberProvider)
        .transcribe(audio, catalog);
    if (!mounted) return;
    final failure = result.failure;
    if (failure != null) {
      setState(() {
        _transcribing = false;
        _transcribeError = failure;
      });
      return;
    }
    // Add to what's already there (the trader may record in parts): the
    // items shown so far, then this recording's.
    final heard = result.transcript.trim();
    final before = _text.text.trim();
    final earlier = before.isEmpty
        ? const <ParsedItem>[]
        : _currentItems(catalog);
    final found = result.items ?? VoiceParser(catalog).parse(heard).items;
    final words = [before, heard].where((s) => s.isNotEmpty).join(' ');
    setState(() {
      _transcribing = false;
      _parsedText = words;
      _text.text = words;
      _aiResult = VoiceParseResult(
        transcript: words,
        items: [...earlier, ...found],
      );
      _aiText = words;
      _edited.clear();
      _ticked.clear();
    });
  }

  void _start() {
    final recognizer = ref.read(speechRecognizerProvider);
    _before = _text.text.trim();
    setState(() {
      _error = null;
      _soundOn = false;
    });
    _listening = recognizer.listen().listen(
      (event) {
        switch (event) {
          case SpeechHeard(:final text):
            _lastWords = DateTime.now();
            _text.text = [_before, text].where((s) => s.isNotEmpty).join(' ');
          case SpeechFailed(:final kind):
            setState(() => _error = kind);
          case SpeechSound(:final active):
            setState(() => _soundOn = active);
          case SpeechStopped():
            setState(() {
              _listening = null;
              _soundOn = false;
            });
            _checkWithAi();
        }
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _listening = null);
        _checkWithAi();
      },
    );
    setState(() {});
  }

  void _stop() => ref.read(speechRecognizerProvider).stop();

  List<CatalogProduct> _catalog(List<Product> products) => [
    for (final p in products)
      CatalogProduct(
        id: p.id,
        name: p.name,
        unitPrice: Money(p.defaultPriceKobo),
        unit: p.unit,
      ),
  ];

  /// Asks the AI to read the words again, once listening has stopped. Its
  /// list replaces the on-device one if the words haven't changed since.
  Future<void> _checkWithAi() async {
    final ai = ref.read(voiceAiProvider);
    final words = _text.text;
    if (!ai.isAvailable ||
        words.trim().isEmpty ||
        _listening != null ||
        words == _aiText) {
      return;
    }
    final request = ++_aiRequests;
    setState(() => _aiBusy = true);
    final products = ref.read(productsProvider).value ?? const <Product>[];
    final result = await ai.parse(words.trim(), _catalog(products));
    if (!mounted || request != _aiRequests) return;
    setState(() {
      _aiBusy = false;
      if (result != null && _text.text == words) {
        _aiResult = result;
        _aiText = words;
        _edited.clear();
        _ticked.clear();
      }
    });
  }

  bool get _showingAi => _aiResult != null && _aiText == _text.text;

  List<ParsedItem> _items() => _currentItems(
    _catalog(ref.watch(productsProvider).value ?? const <Product>[]),
  );

  /// The items shown: the AI's (or the voice service's) for these exact
  /// words, else read on the device; with the trader's corrections.
  List<ParsedItem> _currentItems(List<CatalogProduct> catalog) {
    final found = _showingAi
        ? _aiResult!.items
        : VoiceParser(catalog).parse(_text.text).items;
    return [for (var i = 0; i < found.length; i++) _edited[i] ?? found[i]];
  }

  bool _isTicked(int index, ParsedItem item) =>
      item.unitPrice != null && (_ticked[index] ?? !item.needsConfirmation);

  Future<void> _edit(int index, ParsedItem item) async {
    final edited = await showModalBottomSheet<ParsedItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditFoundItemSheet(item: item),
    );
    if (edited != null) {
      setState(() {
        _edited[index] = edited;
        _ticked[index] = true;
      });
    }
  }

  Future<void> _add(List<ParsedItem> items) async {
    final repo = ref.read(invoiceRepositoryProvider);
    setState(() => _adding = true);
    _listening?.cancel();
    if (_recording) {
      _maxLength?.cancel();
      _levels?.cancel();
      ref.read(audioRecorderProvider).cancel();
      _recording = false;
    }
    _typingPause?.cancel();
    try {
      final invoiceId =
          widget.invoiceId ??
          (await repo.startDraft(ref.read(currentBusinessProvider).value!.id))
              .id;
      for (final item in items) {
        await repo.addItem(
          invoiceId,
          description: item.name,
          quantity: item.quantity,
          unitPrice: item.unitPrice!,
          unit: item.unit,
          productId: item.productId,
          source: ItemSource.voice,
          confidence: item.confidence,
        );
      }
      if (mounted) {
        Navigator.pop(context, (invoiceId: invoiceId, added: items.length));
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final supported =
        _recordMode || ref.watch(speechRecognizerProvider).isSupported;
    final listening = _listening != null || _recording;
    final items = _items();
    final chosen = [
      for (var i = 0; i < items.length; i++)
        if (_isTicked(i, items[i])) items[i],
    ];

    final status = switch (_error) {
      _ when !supported => l10n.voiceUnsupported,
      SpeechErrorKind.micBlocked => l10n.voiceMicBlocked,
      SpeechErrorKind.noMic => l10n.voiceNoMic,
      SpeechErrorKind.noInternet => l10n.voiceNeedsInternet,
      SpeechErrorKind.noSpeech => l10n.voiceNoSpeech,
      SpeechErrorKind.unsupported => l10n.voiceUnsupported,
      SpeechErrorKind.other => l10n.voiceError,
      null => switch (_transcribeError) {
        TranscribeFailure.offline => l10n.voiceTranscribeOffline,
        TranscribeFailure.busy => l10n.voiceTranscribeBusy,
        TranscribeFailure.failed => l10n.voiceTranscribeFailed,
        null => listening ? l10n.voiceListening : l10n.voiceTapToSpeak,
      },
    };
    final problem = _error != null || _transcribeError != null || !supported;

    return FormSheet(
      title: l10n.voiceTitle,
      children: [
        Text(l10n.voiceExample, style: text.bodyMedium),
        const SizedBox(height: AppSpace.xl),
        Center(
          child: _MicRecorder(
            listening: listening && _error == null,
            onTap: supported && !_adding && !_transcribing ? _toggle : null,
            isHearing: () =>
                _soundOn ||
                DateTime.now().difference(_lastWords) <
                    const Duration(milliseconds: 900),
            lastWordsAt: () => _lastWords,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        // While recording, the ring says it all ("Speak now…" / "Hearing
        // you…"); then the recording is written down.
        if (_transcribing)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                l10n.voiceTranscribing,
                style: text.bodyMedium?.copyWith(color: AppColors.brand),
              ),
            ],
          )
        else if (!listening || _error != null)
          Text(
            status,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(
              color: problem ? AppColors.danger : AppColors.inkSecondary,
            ),
          ),
        const SizedBox(height: AppSpace.xl),
        LabeledField(
          label: l10n.voiceHeard,
          child: TextField(
            key: const Key('voiceText'),
            controller: _text,
            readOnly: listening || _transcribing,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.voiceTypeHint),
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        SectionTitle(l10n.voiceItemsFound),
        if (_aiBusy || _showingAi) ...[
          _AiStatus(checking: _aiBusy),
          const SizedBox(height: AppSpace.sm),
        ],
        GroupCard(
          children: [
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Text(l10n.voiceNoItems, style: text.bodyMedium),
              ),
            for (var i = 0; i < items.length; i++)
              _FoundItemRow(
                item: items[i],
                ticked: _isTicked(i, items[i]),
                onTicked: items[i].unitPrice == null
                    ? null
                    : (v) => setState(() => _ticked[i] = v),
                onTap: () => _edit(i, items[i]),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        FilledButton(
          onPressed: chosen.isEmpty || _adding ? null : () => _add(chosen),
          child: _adding
              ? const ButtonSpinner()
              : Text(
                  widget.invoiceId == null
                      ? l10n.voiceCreateInvoice(chosen.length)
                      : l10n.voiceAddItems(chosen.length),
                ),
        ),
      ],
    );
  }
}

/// How long without any words before the trader is asked to speak.
const _silencePrompt = Duration(seconds: 20);

/// The big round mic. While recording: a stop square, a ring of sound
/// bars around the button that bounce while the trader is heard, a short
/// "● 0:07 · Hearing you…" line, and, after [_silencePrompt] without
/// words, a nudge to speak into the mic.
///
/// "Heard" ([isHearing]) is the microphone level when recording for the
/// voice service; with the phone's dictation (no level), it means the
/// browser reported sound or speech, or words arrived just now.
class _MicRecorder extends StatefulWidget {
  const _MicRecorder({
    required this.listening,
    required this.onTap,
    required this.isHearing,
    required this.lastWordsAt,
  });

  final bool listening;
  final VoidCallback? onTap;
  final bool Function() isHearing;
  final DateTime Function() lastWordsAt;

  @override
  State<_MicRecorder> createState() => _MicRecorderState();
}

class _MicRecorderState extends State<_MicRecorder>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _now = Duration.zero;

  /// 0 (quiet) → 1 (talking), eased so the bars swell and settle smoothly.
  double _level = 0;

  /// When words last arrived, on this recording's clock ([_now]); the
  /// timer and the silence nudge both count from the ticker, not the wall.
  DateTime? _lastWordsSeen;
  Duration _wordsAt = Duration.zero;

  static const _size = 168.0;

  @override
  void initState() {
    super.initState();
    if (widget.listening) _startTicker();
  }

  @override
  void didUpdateWidget(_MicRecorder old) {
    super.didUpdateWidget(old);
    if (widget.listening && !_ticker.isActive) {
      _startTicker();
    } else if (!widget.listening && _ticker.isActive) {
      _ticker.stop();
      _level = 0;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _startTicker() {
    _now = Duration.zero;
    _wordsAt = Duration.zero;
    _lastWordsSeen = widget.lastWordsAt();
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final target = widget.isHearing() ? 1.0 : 0.0;
    final words = widget.lastWordsAt();
    setState(() {
      if (words != _lastWordsSeen) {
        _lastWordsSeen = words;
        _wordsAt = elapsed;
      }
      _now = elapsed;
      _level += (target - _level) * (target > _level ? 0.25 : 0.08);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final listening = widget.listening;
    final enabled = widget.onTap != null;
    final still = MediaQuery.disableAnimationsOf(context);
    final t = still ? 0.0 : _now.inMicroseconds / 1e6;
    final hearing = _level > 0.5;

    final seconds = _now.inSeconds;
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final silent = listening && _now - _wordsAt >= _silencePrompt;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: _size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (listening)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RingWaveformPainter(time: t, level: _level),
                  ),
                ),
              Semantics(
                button: true,
                label: listening ? l10n.voiceListening : l10n.voiceTapToSpeak,
                child: Material(
                  color: enabled ? AppColors.brand : AppColors.fillStrong,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onTap,
                    child: SizedBox.square(
                      dimension: 80,
                      child: Icon(
                        listening ? Symbols.stop : Symbols.mic,
                        size: 36,
                        fill: 1,
                        color: enabled
                            ? AppColors.white
                            : AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (listening) ...[
          Semantics(
            liveRegion: true,
            label: '${l10n.voiceRecording} $time',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: still
                      ? 1
                      : 0.55 + 0.45 * (0.5 + 0.5 * math.sin(t * 5)),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(
                  time,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text('  ·  ', style: text.bodyMedium),
                Text(
                  hearing ? l10n.voiceHearingYou : l10n.voiceWaiting,
                  style: text.bodyMedium?.copyWith(
                    color: hearing ? AppColors.brand : AppColors.inkSecondary,
                    fontWeight: hearing ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: silent
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpace.md),
                    child: Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.lg,
                          vertical: AppSpace.md,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(AppRadius.tile),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Symbols.record_voice_over,
                              size: 20,
                              color: AppColors.warningDark,
                            ),
                            const SizedBox(width: AppSpace.sm),
                            Flexible(
                              child: Text(
                                l10n.voiceSilencePrompt,
                                style: text.bodyMedium?.copyWith(
                                  color: AppColors.warningDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }
}

/// Short bars standing out around the mic button. Quiet: a faint, gently
/// breathing ring. Talking: each bar bounces at its own pace.
class _RingWaveformPainter extends CustomPainter {
  const _RingWaveformPainter({required this.time, required this.level});

  final double time;
  final double level;

  static const _bars = 40;
  static const _inner = 47.0; // Just outside the 80px button.

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final paint = Paint()
      ..color = Color.lerp(
        AppColors.fillStrong,
        AppColors.brand,
        0.3 + 0.7 * level,
      )!
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    for (var i = 0; i < _bars; i++) {
      final angle = i * 2 * math.pi / _bars;
      final wobble =
          0.5 +
          0.5 *
              math.sin(time * (6 + (i * 7) % 5) + i * 1.7) *
              math.cos(time * (3 + (i * 3) % 4) + i);
      final quiet = 3 + 1.5 * math.sin(time * 2 + i * 0.5);
      final length = quiet + level * wobble * 14;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        centre + direction * _inner,
        centre + direction * (_inner + length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingWaveformPainter old) =>
      old.time != time || old.level != level;
}

class _FoundItemRow extends StatelessWidget {
  const _FoundItemRow({
    required this.item,
    required this.ticked,
    required this.onTicked,
    required this.onTap,
  });

  final ParsedItem item;
  final bool ticked;
  final ValueChanged<bool>? onTicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final price = item.unitPrice;
    final unit = item.unit;
    final quantity = unit == null
        ? formatQuantity(item.quantity)
        : '${formatQuantity(item.quantity)} $unit';
    final warning = price == null
        ? l10n.voiceAddPrice
        : item.needsConfirmation
        ? l10n.voiceCheckThis
        : null;

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppSpace.sm,
        right: AppSpace.lg,
      ),
      leading: Checkbox(
        value: ticked,
        activeColor: AppColors.brand,
        onChanged: onTicked == null ? null : (v) => onTicked!(v ?? false),
      ),
      title: Text(item.name),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: price == null
                  ? quantity
                  : l10n.quantityTimesPrice(quantity, price.format()),
            ),
            if (warning != null) ...[
              const TextSpan(text: '  ·  '),
              TextSpan(
                text: warning,
                style: const TextStyle(
                  color: AppColors.warningDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      trailing: Text(
        price == null
            ? '—'
            : lineTotal(quantity: item.quantity, unitPrice: price).format(),
        style: text.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: onTap,
    );
  }
}

/// Correct a found item before it's added (it isn't saved until then).
class _EditFoundItemSheet extends StatefulWidget {
  const _EditFoundItemSheet({required this.item});

  final ParsedItem item;

  @override
  State<_EditFoundItemSheet> createState() => _EditFoundItemSheetState();
}

class _EditFoundItemSheetState extends State<_EditFoundItemSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item.name);
  late final _quantity = TextEditingController(
    text: formatQuantity(widget.item.quantity),
  );
  late final _price = TextEditingController(
    text: widget.item.unitPrice?.toInputString(),
  );
  late final _unit = TextEditingController(text: widget.item.unit);

  @override
  void dispose() {
    for (final c in [_name, _quantity, _price, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final unit = _unit.text.trim();
    final name = _name.text.trim();
    Navigator.pop(
      context,
      ParsedItem(
        name: name,
        quantity: parseQuantity(_quantity.text)!,
        unit: unit.isEmpty ? null : unit,
        unitPrice: Money.tryParse(_price.text),
        // A renamed item is no longer the matched product.
        productId: name == widget.item.name ? widget.item.productId : null,
        confidence: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: FormSheet(
        title: l10n.editItem,
        children: [
          LabeledField(
            label: l10n.itemName,
            required: true,
            child: TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: l10n.quantity,
                  required: true,
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(),
                    validator: (v) {
                      final q = parseQuantity(v ?? '');
                      return q == null || q <= 0
                          ? l10n.invalidQuantityPositive
                          : null;
                    },
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: LabeledField(
                  label: l10n.unit,
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(hintText: 'bag'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          LabeledField(
            label: l10n.pricePerUnit,
            required: true,
            child: TextFormField(
              key: const Key('voiceItemPrice'),
              controller: _price,
              autofocus: widget.item.unitPrice == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(hintText: '20,000'),
              validator: (v) =>
                  Money.tryParse(v ?? '') == null ? l10n.invalidPrice : null,
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          FilledButton(onPressed: _save, child: Text(l10n.save)),
        ],
      ),
    );
  }
}

/// "Checking the list…" while the AI reads it, then "Checked by AI".
class _AiStatus extends StatelessWidget {
  const _AiStatus({required this.checking});

  final bool checking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.inkSecondary);
    return Row(
      children: [
        if (checking)
          const SizedBox.square(
            dimension: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brand,
            ),
          )
        else
          const Icon(
            Symbols.auto_awesome,
            size: 16,
            fill: 1,
            color: AppColors.brand,
          ),
        const SizedBox(width: AppSpace.sm),
        Text(
          checking ? l10n.voiceChecking : l10n.voiceCheckedByAi,
          style: style,
        ),
      ],
    );
  }
}
