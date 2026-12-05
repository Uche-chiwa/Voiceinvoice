import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../../summary/data/summary_ai.dart';
import '../../summary/data/summary_repository.dart';
import '../../summary/domain/daily_facts.dart';
import '../domain/app_notification.dart';
import 'notification_store.dart';
import 'system_notifier.dart';

/// The end-of-day summary is written at this hour (7 pm), local time.
const digestHour = 19;

/// How far back missed summaries are filled in.
const digestCatchUpDays = 7;

/// The time, swappable in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Writes each day's summary into the bell at 7 pm.
///
/// A web page can't wake itself up when it's closed, so this works in two
/// ways: while the app is open, a timer fires at 7 pm (and shows a pop-up
/// if the trader allowed them); and every time home opens, any missed days
/// from the last week are filled in. Days with no sales and no payments
/// get no summary.
class DailyDigest {
  DailyDigest(this._ref);

  final Ref _ref;
  Timer? _timer;
  bool _running = false;

  /// The language summaries are written in (the app's, when home opened).
  String language = 'en';

  DateTime Function() get _clock => _ref.read(clockProvider);

  /// Fills in missed days and (once) sets the 7 pm timer.
  void start(String language) {
    this.language = language;
    catchUp();
    if (_timer == null) _scheduleNext();
  }

  void dispose() => _timer?.cancel();

  void _scheduleNext() {
    final now = _clock();
    var next = DateTime(now.year, now.month, now.day, digestHour);
    if (!now.isBefore(next)) {
      next = DateTime(now.year, now.month, now.day + 1, digestHour);
    }
    _timer = Timer(next.difference(now), () {
      catchUp(popUp: true);
      _scheduleNext();
    });
  }

  /// Writes a summary for every day since the last one (up to a week back,
  /// never before the business existed) that has none yet. With [popUp],
  /// today's also shows as a browser notification.
  Future<void> catchUp({bool popUp = false}) async {
    if (_running) return;
    _running = true;
    try {
      final business = _ref.read(currentBusinessProvider).value;
      if (business == null) return;
      final now = _clock();
      final today = _day(now);
      final lastDay = now.hour >= digestHour
          ? today
          : DateTime(today.year, today.month, today.day - 1);
      final created = _day(business.createdAt.toLocal());
      final earliest = DateTime(
        lastDay.year,
        lastDay.month,
        lastDay.day - (digestCatchUpDays - 1),
      );
      var day = created.isAfter(earliest) ? created : earliest;

      final have = {
        for (final n in await _ref.read(notificationsProvider.future)) n.id,
      };
      final l10n = lookupAppLocalizations(Locale(language));

      for (
        ;
        !day.isAfter(lastDay);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final id = AppNotification.summaryId(day);
        if (have.contains(id)) continue;
        final facts = await _ref
            .read(summaryRepositoryProvider)
            .dailyFacts(
              business.id,
              DateTime(day.year, day.month, day.day, 23, 59),
            );
        if (facts.salesToday == Money.zero && facts.paidToday == Money.zero) {
          continue;
        }
        final notification = await _write(id, day, facts, l10n);
        await _ref.read(notificationsProvider.notifier).put(notification);
        if (popUp && day == today) {
          _ref
              .read(systemNotifierProvider)
              .show(l10n.dailySummaryTitle(formatDate(day)), notification.body);
        }
      }
    } finally {
      _running = false;
    }
  }

  /// AI wording when available, else the sentences written on the device.
  Future<AppNotification> _write(
    String id,
    DateTime day,
    DailyFacts facts,
    AppLocalizations l10n,
  ) async {
    final ai = _ref.read(summaryAiProvider);
    final written = ai.isAvailable
        ? await ai.write(
            facts,
            language: language,
            date: formatDate(day),
            isToday: day == _day(_clock()),
          )
        : null;
    return AppNotification(
      id: id,
      day: day,
      body: written?.text ?? localSummary(facts, l10n, forDay: true).join(' '),
      tips: written?.tips ?? const [],
      byAi: written != null,
      createdAt: _clock(),
    );
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
}

final dailyDigestProvider = Provider<DailyDigest>((ref) {
  final digest = DailyDigest(ref);
  ref.onDispose(digest.dispose);
  return digest;
});
