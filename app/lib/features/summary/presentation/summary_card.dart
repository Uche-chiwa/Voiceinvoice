import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../../notifications/data/daily_digest.dart';
import '../../notifications/presentation/report_note.dart';
import '../data/summary_ai.dart';
import '../data/summary_repository.dart';
import '../domain/daily_facts.dart';

/// Today's note in Daily reports: the day's figures so far, in plain
/// sentences.
///
/// The sentences are written on the device from the trader's records, so
/// they show at once and work offline. When online, the AI rewords them
/// with a tip or two; that version is kept until the
/// figures change. It is asked once the figures have settled for a moment,
/// and at most once a minute unless the trader taps refresh.
class SummaryCard extends ConsumerStatefulWidget {
  const SummaryCard({super.key});

  @override
  ConsumerState<SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends ConsumerState<SummaryCard> {
  static const _settle = Duration(seconds: 2);
  static const _minGap = Duration(minutes: 1);

  AiSummary? _ai;
  bool _cacheLoaded = false;
  bool _writing = false;
  DateTime? _lastAsked;
  Timer? _pending;

  /// Everything the app writes is in English (traders may still speak
  /// Pidgin to the voice reader).
  static const _language = 'en';
  String? get _businessId => ref.read(currentBusinessProvider).value?.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCache());
  }

  @override
  void dispose() {
    _pending?.cancel();
    super.dispose();
  }

  Future<void> _loadCache() async {
    final businessId = _businessId;
    if (businessId == null || !mounted) return;
    final cached = await ref
        .read(summaryCacheProvider)
        .read(businessId, _language);
    if (!mounted) return;
    setState(() {
      _ai = cached;
      _cacheLoaded = true;
    });
    _schedule(ref.read(dailyFactsProvider).value);
  }

  /// Asks the AI for these figures once they've stopped changing, unless
  /// it already wrote for them.
  void _schedule(DailyFacts? facts, {bool force = false}) {
    _pending?.cancel();
    if (facts == null || !_cacheLoaded || facts.isQuiet) return;
    if (!ref.read(summaryAiProvider).isAvailable) return;
    if (!force && _ai?.fingerprint == facts.fingerprint) return;

    var wait = force ? Duration.zero : _settle;
    final last = _lastAsked;
    if (!force && last != null) {
      final sinceLast = DateTime.now().difference(last);
      if (sinceLast < _minGap && _minGap - sinceLast > wait) {
        wait = _minGap - sinceLast;
      }
    }
    _pending = Timer(wait, () => _ask(facts));
  }

  Future<void> _ask(DailyFacts facts) async {
    final businessId = _businessId;
    if (businessId == null || !mounted) return;
    final language = _language;
    setState(() => _writing = true);
    _lastAsked = DateTime.now();
    final written = await ref
        .read(summaryAiProvider)
        .write(facts, language: language);
    if (!mounted) return;
    setState(() => _writing = false);
    // Keep it only if the figures haven't moved on meanwhile.
    if (written == null ||
        ref.read(dailyFactsProvider).value?.fingerprint != facts.fingerprint) {
      return;
    }
    setState(() => _ai = written);
    await ref.read(summaryCacheProvider).write(businessId, language, written);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(dailyFactsProvider, (_, next) => _schedule(next.value));
    final facts = ref.watch(dailyFactsProvider).value;
    if (facts == null) return const SizedBox.shrink();

    final ai = _ai;
    final fromAi = ai != null && ai.fingerprint == facts.fingerprint;
    final body = fromAi ? ai.text : localSummary(facts, l10n).join(' ');
    final tips = fromAi ? ai.tips : const <String>[];
    return ReportNote(
      busy: _writing,
      report: DailyReport(
        day: ref.watch(clockProvider)(),
        label: l10n.reportToday,
        body: body,
        tips: tips,
        footer: fromAi
            ? l10n.summaryByAi(formatTime(ai.writtenAt))
            : l10n.summaryOnDevice,
      ),
    );
  }
}
