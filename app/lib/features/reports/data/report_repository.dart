import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../business/data/business_repository.dart';
import '../../notifications/data/daily_digest.dart';
import '../domain/report.dart';

/// Builds sales reports from the records on this device, so they work
/// offline, and rebuilds them as invoices, payments and stock change.
class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  static const lowStockAt = 5.0;

  Stream<SalesReport> watch(String businessId, ReportPeriod period) =>
      Stream.multi((controller) {
        var active = true;
        Future<void> emit() async {
          final report = await build(businessId, period);
          if (active) controller.add(report);
        }

        emit();
        final updates = _db
            .tableUpdates(
              TableUpdateQuery.onAllTables([
                _db.invoices,
                _db.invoiceItems,
                _db.payments,
                _db.products,
                _db.customers,
              ]),
            )
            .listen((_) => emit());
        controller.onCancel = () {
          active = false;
          return updates.cancel();
        };
      });

  Future<SalesReport> build(String businessId, ReportPeriod period) async {
    final id = Variable.withString(businessId);
    final from = Variable.withInt(_seconds(period.start));
    final to = Variable.withInt(_seconds(period.end));

    final invoiceRows = await _db
        .customSelect(
          'SELECT i.issued_at, i.invoice_number, i.total_kobo, '
          'CASE WHEN c.is_walk_in = 0 THEN c.name END AS customer, '
          'COALESCE((SELECT SUM(p.amount_kobo) FROM payments p '
          '  WHERE p.invoice_id = i.id AND p.deleted_at IS NULL), 0) AS paid '
          'FROM invoices i LEFT JOIN customers c ON c.id = i.customer_id '
          'WHERE i.business_id = ? AND i.deleted_at IS NULL '
          "AND i.status != 'draft' AND i.issued_at >= ? AND i.issued_at < ? "
          'ORDER BY i.issued_at',
          variables: [id, from, to],
        )
        .get();
    final invoices = [
      for (final r in invoiceRows)
        ReportInvoice(
          issuedAt: _time(r.read<int>('issued_at')),
          number: r.readNullable<String>('invoice_number') ?? '',
          customer: r.readNullable<String>('customer'),
          total: Money(r.read<int>('total_kobo')),
          paid: Money(r.read<int>('paid')),
        ),
    ];

    final previous = period.previous;
    final previousRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(total_kobo), 0) AS sales FROM invoices '
          'WHERE business_id = ? AND deleted_at IS NULL '
          "AND status != 'draft' AND issued_at >= ? AND issued_at < ?",
          variables: [
            id,
            Variable.withInt(_seconds(previous.start)),
            Variable.withInt(_seconds(previous.end)),
          ],
        )
        .getSingle();

    final collectedRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(p.amount_kobo), 0) AS paid FROM payments p '
          'JOIN invoices i ON i.id = p.invoice_id '
          'WHERE i.business_id = ? AND p.deleted_at IS NULL '
          'AND i.deleted_at IS NULL AND p.paid_at >= ? AND p.paid_at < ?',
          variables: [id, from, to],
        )
        .getSingle();

    final sellerRows = await _db
        .customSelect(
          'SELECT COALESCE(pr.name, MIN(ii.description)) AS name, '
          'SUM(ii.quantity) AS quantity, MAX(ii.unit) AS unit, '
          'SUM(ii.quantity * ii.unit_price_kobo) AS revenue '
          'FROM invoice_items ii JOIN invoices i ON i.id = ii.invoice_id '
          'LEFT JOIN products pr ON pr.id = ii.product_id '
          'WHERE i.business_id = ? AND i.deleted_at IS NULL '
          "AND ii.deleted_at IS NULL AND i.status != 'draft' "
          'AND i.issued_at >= ? AND i.issued_at < ? '
          'GROUP BY COALESCE(ii.product_id, LOWER(ii.description)) '
          'ORDER BY revenue DESC LIMIT 5',
          variables: [id, from, to],
        )
        .get();

    final lowRows = await _db
        .customSelect(
          'SELECT name, stock_quantity, unit FROM products '
          'WHERE business_id = ? AND deleted_at IS NULL '
          'AND stock_quantity IS NOT NULL AND stock_quantity <= ? '
          'ORDER BY stock_quantity ASC LIMIT 5',
          variables: [id, Variable.withReal(lowStockAt)],
        )
        .get();

    return SalesReport(
      period: period,
      sales: invoices.fold(Money.zero, (sum, i) => sum + i.total),
      previousSales: Money(previousRow.read<int>('sales')),
      collected: Money(collectedRow.read<int>('paid')),
      buckets: _buckets(period, invoices),
      bestSellers: [
        for (final r in sellerRows)
          ProductFigure(
            name: r.read<String>('name'),
            quantity: r.read<double>('quantity'),
            unit: r.readNullable<String>('unit'),
            revenue: Money(r.read<double>('revenue').round()),
          ),
      ],
      topCustomers: _topCustomers(invoices),
      lowStock: [
        for (final r in lowRows)
          ProductFigure(
            name: r.read<String>('name'),
            quantity: r.read<double>('stock_quantity'),
            unit: r.readNullable<String>('unit'),
          ),
      ],
      invoices: invoices,
    );
  }

  /// One bucket per day (or per week from the period's start), empty ones
  /// included so the chart shows quiet days.
  static List<SalesBucket> _buckets(
    ReportPeriod period,
    List<ReportInvoice> invoices,
  ) {
    final step = period.byWeek ? 7 : 1;
    final starts = <DateTime>[];
    for (
      var d = period.start;
      d.isBefore(period.end);
      d = DateTime(d.year, d.month, d.day + step)
    ) {
      starts.add(d);
    }
    final sales = List<int>.filled(starts.length, 0);
    final counts = List<int>.filled(starts.length, 0);
    for (final invoice in invoices) {
      // The last start on or before the invoice's day.
      var index = starts.length - 1;
      while (index > 0 && invoice.issuedAt.isBefore(starts[index])) {
        index--;
      }
      sales[index] += invoice.total.kobo;
      counts[index]++;
    }
    return [
      for (var i = 0; i < starts.length; i++)
        SalesBucket(
          start: starts[i],
          sales: Money(sales[i]),
          invoices: counts[i],
        ),
    ];
  }

  /// Named customers by what they bought (walk-ins can't be followed up).
  static List<CustomerFigure> _topCustomers(List<ReportInvoice> invoices) {
    final bought = <String, int>{};
    final unpaid = <String, int>{};
    for (final invoice in invoices) {
      final name = invoice.customer;
      if (name == null) continue;
      bought[name] = (bought[name] ?? 0) + invoice.total.kobo;
      unpaid[name] = (unpaid[name] ?? 0) + invoice.balance.kobo;
    }
    final names = bought.keys.toList()
      ..sort((a, b) => bought[b]!.compareTo(bought[a]!));
    return [
      for (final name in names.take(5))
        CustomerFigure(
          name: name,
          bought: Money(bought[name]!),
          unpaid: Money(unpaid[name]!),
        ),
    ];
  }

  static int _seconds(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  static DateTime _time(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
}

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(ref.watch(appDatabaseProvider)),
);

/// The period picked on the Reports page (this week to start with).
class ReportPeriodNotifier extends Notifier<ReportPeriod> {
  @override
  ReportPeriod build() =>
      ReportPeriod.of(PeriodKind.thisWeek, ref.read(clockProvider)());

  void pick(PeriodKind kind) =>
      state = ReportPeriod.of(kind, ref.read(clockProvider)());

  void pickDates(DateTime first, DateTime last) =>
      state = ReportPeriod.custom(first, last);
}

final reportPeriodProvider =
    NotifierProvider.autoDispose<ReportPeriodNotifier, ReportPeriod>(
      ReportPeriodNotifier.new,
    );

final salesReportProvider = StreamProvider.autoDispose<SalesReport?>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(null);
  final period = ref.watch(reportPeriodProvider);
  return ref.watch(reportRepositoryProvider).watch(business.id, period);
});
