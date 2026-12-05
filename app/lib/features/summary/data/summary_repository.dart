import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../business/data/business_repository.dart';
import '../../invoices/data/invoice_repository.dart';
import '../domain/daily_facts.dart';

/// Works out the day's figures for the summary card from the trader's own
/// records, and keeps them up to date as invoices, payments and stock
/// change.
class SummaryRepository {
  SummaryRepository(this._db, this._invoices);

  final AppDatabase _db;
  final InvoiceRepository _invoices;

  static const lowStockAt = 5.0;

  Stream<DailyFacts> watchFacts(
    String businessId, {
    DateTime Function() now = DateTime.now,
  }) {
    return Stream.multi((controller) {
      var active = true;
      Future<void> emit() async {
        final facts = await dailyFacts(businessId, now());
        if (active) controller.add(facts);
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
  }

  Future<DailyFacts> dailyFacts(String businessId, DateTime now) async {
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(const Duration(days: 6));
    // Up to the end of that day, so a past day's summary (the evening
    // notification) doesn't count what happened after it.
    final dayEnd = DateTime(now.year, now.month, now.day + 1);
    int seconds(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
    final id = Variable.withString(businessId);

    final stats = await _invoices.dashboardStats(businessId, now);

    final todayRow = await _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM invoices '
          'WHERE business_id = ? AND deleted_at IS NULL '
          "AND status != 'draft' AND issued_at >= ? AND issued_at < ?",
          variables: [
            id,
            Variable.withInt(seconds(today)),
            Variable.withInt(seconds(dayEnd)),
          ],
        )
        .getSingle();

    final paidRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(p.amount_kobo), 0) AS paid FROM payments p '
          'JOIN invoices i ON i.id = p.invoice_id '
          'WHERE i.business_id = ? AND p.deleted_at IS NULL '
          'AND i.deleted_at IS NULL AND p.paid_at >= ? AND p.paid_at < ?',
          variables: [
            id,
            Variable.withInt(seconds(today)),
            Variable.withInt(seconds(dayEnd)),
          ],
        )
        .getSingle();

    // Balance per named customer (walk-ins can't be chased), with their
    // oldest unpaid invoice.
    final debtorRows = await _db
        .customSelect(
          'SELECT c.name AS name, SUM(i.total_kobo - COALESCE(('
          '  SELECT SUM(p.amount_kobo) FROM payments p '
          '  WHERE p.invoice_id = i.id AND p.deleted_at IS NULL'
          '), 0)) AS balance, '
          'MIN(CASE WHEN i.total_kobo > COALESCE(('
          '  SELECT SUM(p.amount_kobo) FROM payments p '
          '  WHERE p.invoice_id = i.id AND p.deleted_at IS NULL'
          '), 0) THEN i.issued_at END) AS oldest '
          'FROM invoices i JOIN customers c ON c.id = i.customer_id '
          'WHERE i.business_id = ? AND i.deleted_at IS NULL '
          "AND i.status != 'draft' AND c.is_walk_in = 0 "
          'GROUP BY i.customer_id HAVING balance > 0 '
          'ORDER BY balance DESC LIMIT 3',
          variables: [id],
        )
        .get();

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
          'ORDER BY revenue DESC LIMIT 3',
          variables: [
            id,
            Variable.withInt(seconds(weekStart)),
            Variable.withInt(seconds(dayEnd)),
          ],
        )
        .get();

    final lowRows = await _db
        .customSelect(
          'SELECT name, stock_quantity, unit FROM products '
          'WHERE business_id = ? AND deleted_at IS NULL '
          'AND stock_quantity IS NOT NULL AND stock_quantity <= ? '
          'ORDER BY stock_quantity ASC LIMIT 3',
          variables: [id, Variable.withReal(lowStockAt)],
        )
        .get();

    return DailyFacts(
      salesToday: stats.today,
      invoicesToday: todayRow.read<int>('n'),
      salesYesterday: stats.yesterday,
      paidToday: Money(paidRow.read<int>('paid')),
      owedNow: stats.owedNow,
      owedAtStartOfToday: stats.owedAtStartOfToday,
      topDebtors: [
        for (final r in debtorRows)
          Debtor(
            name: r.read<String>('name'),
            balance: Money(r.read<int>('balance')),
            days: switch (r.readNullable<int>('oldest')) {
              final at? => math.max(
                0,
                today
                    .difference(
                      _day(DateTime.fromMillisecondsSinceEpoch(at * 1000)),
                    )
                    .inDays,
              ),
              null => 0,
            },
          ),
      ],
      bestSellers: [
        for (final r in sellerRows)
          ProductFigure(
            name: r.read<String>('name'),
            quantity: r.read<double>('quantity'),
            unit: r.readNullable<String>('unit'),
            revenue: Money(r.read<double>('revenue').round()),
          ),
      ],
      lowStock: [
        for (final r in lowRows)
          ProductFigure(
            name: r.read<String>('name'),
            quantity: r.read<double>('stock_quantity'),
            unit: r.readNullable<String>('unit'),
          ),
      ],
    );
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
}

final summaryRepositoryProvider = Provider<SummaryRepository>(
  (ref) => SummaryRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(invoiceRepositoryProvider),
  ),
);

final dailyFactsProvider = StreamProvider<DailyFacts?>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(null);
  return ref.watch(summaryRepositoryProvider).watchFacts(business.id);
});
