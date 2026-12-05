import '../../../core/utils/dates.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/report.dart';

/// "This week", "Last month", "Picked dates".
String periodName(AppLocalizations l10n, ReportPeriod period) =>
    kindName(l10n, period.kind);

String kindName(AppLocalizations l10n, PeriodKind kind) => switch (kind) {
  PeriodKind.thisWeek => l10n.periodThisWeek,
  PeriodKind.lastWeek => l10n.periodLastWeek,
  PeriodKind.thisMonth => l10n.periodThisMonth,
  PeriodKind.lastMonth => l10n.periodLastMonth,
  PeriodKind.custom => l10n.periodCustomName,
};

/// `Mon 3 Nov – Sun 9 Nov`, or one day on its own.
String periodRange(ReportPeriod period) {
  final first = formatWeekdayDate(period.start);
  final last = formatWeekdayDate(period.lastDay);
  return first == last ? first : '$first – $last';
}

/// What the sales are compared with, for "12% up on last week".
String _comparedWith(AppLocalizations l10n, ReportPeriod period) =>
    switch (period.kind) {
      PeriodKind.thisWeek => l10n.comparedSameDaysLastWeek,
      PeriodKind.lastWeek => l10n.comparedWeekBefore,
      PeriodKind.thisMonth => l10n.comparedSameDaysLastMonth,
      PeriodKind.lastMonth => l10n.comparedMonthBefore,
      PeriodKind.custom => l10n.comparedDaysBefore(period.days),
    };

/// "12% up on the same days last week", "Same as…", or null when there
/// were no sales to compare with.
String? changeText(AppLocalizations l10n, SalesReport report) {
  final change = report.changePercent;
  final than = _comparedWith(l10n, report.period);
  if (change == null) {
    return report.sales.kobo == 0 ? null : l10n.changeNoneBefore(than);
  }
  if (change > 0) return l10n.changeUp(change, than);
  if (change < 0) return l10n.changeDown(-change, than);
  return l10n.changeSame(than);
}
