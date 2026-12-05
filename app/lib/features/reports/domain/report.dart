import '../../../core/money/money.dart';
import '../../summary/domain/daily_facts.dart';

export '../../summary/domain/daily_facts.dart' show ProductFigure;

enum PeriodKind { thisWeek, lastWeek, thisMonth, lastMonth, custom }

/// The days a report covers: from [start] (midnight) up to, not including,
/// [end] (midnight). Weeks start on Monday.
class ReportPeriod {
  const ReportPeriod._(this.kind, this.start, this.end);

  /// A preset, worked out from [now]. "This week" and "this month" run up to
  /// the end of today.
  factory ReportPeriod.of(PeriodKind kind, DateTime now) {
    final today = _day(now);
    final tomorrow = _addDays(today, 1);
    final monday = _addDays(today, 1 - today.weekday);
    final firstOfMonth = DateTime(today.year, today.month);
    return switch (kind) {
      PeriodKind.thisWeek => ReportPeriod._(kind, monday, tomorrow),
      PeriodKind.lastWeek => ReportPeriod._(kind, _addDays(monday, -7), monday),
      PeriodKind.thisMonth => ReportPeriod._(kind, firstOfMonth, tomorrow),
      PeriodKind.lastMonth => ReportPeriod._(
        kind,
        DateTime(today.year, today.month - 1),
        firstOfMonth,
      ),
      // Not a preset: callers use [ReportPeriod.custom].
      PeriodKind.custom => ReportPeriod._(kind, today, tomorrow),
    };
  }

  /// From [first] to [last], both days included.
  factory ReportPeriod.custom(DateTime first, DateTime last) {
    final a = _day(first);
    final b = _day(last);
    final (from, to) = a.isAfter(b) ? (b, a) : (a, b);
    return ReportPeriod._(PeriodKind.custom, from, _addDays(to, 1));
  }

  final PeriodKind kind;
  final DateTime start;
  final DateTime end;

  /// The last day included.
  DateTime get lastDay => _addDays(end, -1);

  /// Calendar days covered (DST-safe: counts dates, not hours).
  int get days {
    var n = 0;
    for (var d = start; d.isBefore(end); d = _addDays(d, 1)) {
      n++;
    }
    return n;
  }

  /// What to compare with: the same stretch one week or month earlier
  /// ("this week so far" against the same days last week), or for picked
  /// dates the same number of days just before.
  ReportPeriod get previous {
    switch (kind) {
      case PeriodKind.thisWeek:
      case PeriodKind.lastWeek:
        return ReportPeriod._(kind, _addDays(start, -7), _addDays(end, -7));
      case PeriodKind.thisMonth:
      case PeriodKind.lastMonth:
        final prevStart = DateTime(start.year, start.month - 1);
        if (kind == PeriodKind.lastMonth) {
          return ReportPeriod._(kind, prevStart, start);
        }
        // Same number of days into last month, but not past its end.
        final sameSpan = _addDays(prevStart, days);
        return ReportPeriod._(
          kind,
          prevStart,
          sameSpan.isAfter(start) ? start : sameSpan,
        );
      case PeriodKind.custom:
        return ReportPeriod._(kind, _addDays(start, -days), start);
    }
  }

  /// Group by day up to a month; longer ranges by week.
  bool get byWeek => days > 31;

  @override
  bool operator ==(Object other) =>
      other is ReportPeriod &&
      other.kind == kind &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(kind, start, end);

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Adds calendar days (DateTime handles month ends; using the day field
  /// keeps midnight across DST changes).
  static DateTime _addDays(DateTime d, int n) =>
      DateTime(d.year, d.month, d.day + n);
}

/// One bar in the sales chart: a day, or a week starting on [start].
class SalesBucket {
  const SalesBucket({
    required this.start,
    required this.sales,
    required this.invoices,
  });

  final DateTime start;
  final Money sales;
  final int invoices;
}

class CustomerFigure {
  const CustomerFigure({
    required this.name,
    required this.bought,
    required this.unpaid,
  });

  final String name;

  /// Invoiced in the period.
  final Money bought;

  /// Of that, not yet paid.
  final Money unpaid;
}

/// One invoice in the period (the spreadsheet's rows).
class ReportInvoice {
  const ReportInvoice({
    required this.issuedAt,
    required this.number,
    required this.customer,
    required this.total,
    required this.paid,
  });

  final DateTime issuedAt;
  final String number;

  /// Null for a walk-in sale.
  final String? customer;
  final Money total;
  final Money paid;

  Money get balance => total.kobo > paid.kobo ? total - paid : Money.zero;
}

class SalesReport {
  const SalesReport({
    required this.period,
    required this.sales,
    required this.previousSales,
    required this.collected,
    required this.buckets,
    required this.bestSellers,
    required this.topCustomers,
    required this.lowStock,
    required this.invoices,
  });

  final ReportPeriod period;
  final Money sales;
  final Money previousSales;

  /// Payments received in the period, for any invoice.
  final Money collected;
  final List<SalesBucket> buckets;
  final List<ProductFigure> bestSellers;
  final List<CustomerFigure> topCustomers;
  final List<ProductFigure> lowStock;
  final List<ReportInvoice> invoices;

  int get invoiceCount => invoices.length;

  Money get average =>
      invoices.isEmpty ? Money.zero : Money(sales.kobo ~/ invoices.length);

  /// Still owed on the period's invoices.
  Money get unpaid =>
      invoices.fold(Money.zero, (sum, invoice) => sum + invoice.balance);

  /// Whole-number change against the period before; null when there is
  /// nothing to compare with.
  int? get changePercent => previousSales.kobo == 0
      ? null
      : ((sales.kobo - previousSales.kobo) * 100 / previousSales.kobo).round();
}
