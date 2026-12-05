import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/utils/invoice_number.dart';
import '../../../core/utils/invoice_totals.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/utils/text.dart';
import '../../business/data/business_repository.dart';
import '../../payments/data/payment_repository.dart';

/// Thrown when generating an invoice with no items.
class EmptyInvoiceException implements Exception {
  const EmptyInvoiceException();
}

/// An invoice with its customer, for lists.
class InvoiceSummary {
  const InvoiceSummary(this.invoice, this.customer, {this.paid = Money.zero});

  final Invoice invoice;
  final Customer? customer;

  /// Sum of recorded payments.
  final Money paid;

  Money get balance =>
      outstandingAmount(total: Money(invoice.totalKobo), paid: paid);
  PaymentStatus get paymentStatus =>
      derivePaymentStatus(total: Money(invoice.totalKobo), paid: paid);
}

/// Home screen figures with yesterday's values for trend arrows.
class DashboardStats {
  const DashboardStats({
    required this.salesByDay,
    required this.owedNow,
    required this.owedAtStartOfToday,
  });

  /// Last 7 days, oldest first; the last entry is today.
  final List<Money> salesByDay;
  final Money owedNow;

  /// What was owed before today's invoices and payments.
  final Money owedAtStartOfToday;

  Money get today => salesByDay.last;
  Money get yesterday => salesByDay[salesByDay.length - 2];

  static final empty = DashboardStats(
    salesByDay: List.filled(7, Money.zero),
    owedNow: Money.zero,
    owedAtStartOfToday: Money.zero,
  );
}

/// Invoices and their items. Every change is written immediately (drafts
/// save as you go) and queued for backup.
class InvoiceRepository {
  InvoiceRepository(this._db, this._sync, this._activity);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLogger _activity;

  // ---- Reads ---------------------------------------------------------------

  Stream<Invoice?> watchInvoice(String id) => (_db.select(
    _db.invoices,
  )..where((i) => i.id.equals(id))).watchSingleOrNull();

  Stream<List<InvoiceItem>> watchItems(String invoiceId) =>
      (_db.select(_db.invoiceItems)
            ..where((i) => i.invoiceId.equals(invoiceId) & i.deletedAt.isNull())
            ..orderBy([(i) => OrderingTerm.asc(i.position)]))
          .watch();

  /// Issued invoices, newest first (unfinished drafts are shown separately,
  /// see [watchUnfinished]).
  Stream<List<InvoiceSummary>> watchRecent(
    String businessId, {
    int limit = 5,
  }) => _watchSummaries(
    businessId,
    where: (paid) => _db.invoices.status.equalsValue(InvoiceStatus.draft).not(),
    orderBy: OrderingTerm.desc(_db.invoices.issuedAt),
    limit: limit,
  );

  /// Drafts that have items: unfinished invoices to come back to.
  Stream<List<InvoiceSummary>> watchUnfinished(String businessId) =>
      _watchSummaries(
        businessId,
        where: (paid) =>
            _db.invoices.status.equalsValue(InvoiceStatus.draft) &
            existsQuery(
              _db.select(_db.invoiceItems)..where(
                (it) =>
                    it.invoiceId.equalsExp(_db.invoices.id) &
                    it.deletedAt.isNull(),
              ),
            ),
        orderBy: OrderingTerm.desc(_db.invoices.updatedAt),
      );

  /// Issued invoices with money still owed, oldest first ("who owes you").
  Stream<List<InvoiceSummary>> watchUnpaid(String businessId) =>
      _watchSummaries(
        businessId,
        where: (paid) =>
            _db.invoices.status.equalsValue(InvoiceStatus.draft).not() &
            _db.invoices.totalKobo.isBiggerThan(paid),
        orderBy: OrderingTerm.asc(_db.invoices.issuedAt),
      );

  /// Invoices joined with their customer and the sum of their payments.
  Stream<List<InvoiceSummary>> _watchSummaries(
    String businessId, {
    required Expression<bool> Function(Expression<int> paid) where,
    required OrderingTerm orderBy,
    int? limit,
  }) {
    final paidSum = _db.payments.amountKobo.sum();
    final paid = coalesce([
      subqueryExpression<int>(
        _db.selectOnly(_db.payments)
          ..addColumns([paidSum])
          ..where(
            _db.payments.invoiceId.equalsExp(_db.invoices.id) &
                _db.payments.deletedAt.isNull(),
          ),
      ),
      const Constant(0),
    ]);
    final query =
        _db.select(_db.invoices).join([
            leftOuterJoin(
              _db.customers,
              _db.customers.id.equalsExp(_db.invoices.customerId),
            ),
          ])
          ..addColumns([paid])
          ..where(
            _db.invoices.businessId.equals(businessId) &
                _db.invoices.deletedAt.isNull() &
                where(paid),
          )
          ..orderBy([orderBy]);
    if (limit != null) query.limit(limit);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          InvoiceSummary(
            row.readTable(_db.invoices),
            row.readTableOrNull(_db.customers),
            paid: Money(row.read(paid) ?? 0),
          ),
      ],
    );
  }

  /// Total of invoices issued (generated) on [day], local time.
  Stream<Money> watchSalesOn(String businessId, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return _db
        .customSelect(
          'SELECT COALESCE(SUM(total_kobo), 0) AS total FROM invoices '
          'WHERE business_id = ? AND deleted_at IS NULL '
          "AND status != 'draft' AND issued_at >= ? AND issued_at < ?",
          variables: [
            Variable.withString(businessId),
            Variable.withInt(start.millisecondsSinceEpoch ~/ 1000),
            Variable.withInt(end.millisecondsSinceEpoch ~/ 1000),
          ],
          readsFrom: {_db.invoices},
        )
        .watchSingle()
        .map((row) => Money(row.read<int>('total')));
  }

  /// Issued invoice totals minus payments received.
  Stream<Money> watchOutstanding(String businessId) {
    return _db
        .customSelect(
          'SELECT COALESCE(SUM(i.total_kobo - COALESCE(('
          '  SELECT SUM(p.amount_kobo) FROM payments p '
          '  WHERE p.invoice_id = i.id AND p.deleted_at IS NULL'
          '), 0)), 0) AS owed '
          'FROM invoices i WHERE i.business_id = ? AND i.deleted_at IS NULL '
          "AND i.status != 'draft'",
          variables: [Variable.withString(businessId)],
          readsFrom: {_db.invoices, _db.payments},
        )
        .watchSingle()
        .map((row) => Money(math.max(0, row.read<int>('owed'))));
  }

  /// Recomputes [DashboardStats] whenever invoices or payments change.
  ///
  /// Built on [Stream.multi] rather than an `async*` generator: cancelling a
  /// generator parked in `await for` over drift's table updates never
  /// completes, which leaked the listener when the screen closed.
  Stream<DashboardStats> watchDashboardStats(
    String businessId, {
    DateTime Function() now = DateTime.now,
  }) {
    return Stream.multi((controller) {
      var active = true;
      Future<void> emit() async {
        final stats = await dashboardStats(businessId, now());
        if (active) controller.add(stats);
      }

      emit();
      final updates = _db
          .tableUpdates(
            TableUpdateQuery.onAllTables([_db.invoices, _db.payments]),
          )
          .listen((_) => emit());
      controller.onCancel = () {
        active = false;
        return updates.cancel();
      };
    });
  }

  Future<DashboardStats> dashboardStats(String businessId, DateTime now) async {
    final today = DateTime(now.year, now.month, now.day);
    final firstDay = today.subtract(const Duration(days: 6));
    int seconds(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

    final issued = await _db
        .customSelect(
          'SELECT issued_at, total_kobo FROM invoices '
          'WHERE business_id = ? AND deleted_at IS NULL '
          "AND status != 'draft' AND issued_at >= ?",
          variables: [
            Variable.withString(businessId),
            Variable.withInt(seconds(firstDay)),
          ],
        )
        .get();
    final byDay = List<int>.filled(7, 0);
    for (final row in issued) {
      final at = DateTime.fromMillisecondsSinceEpoch(
        row.read<int>('issued_at') * 1000,
      );
      final index = DateTime(
        at.year,
        at.month,
        at.day,
      ).difference(firstDay).inDays;
      if (index >= 0 && index < 7) byDay[index] += row.read<int>('total_kobo');
    }

    return DashboardStats(
      salesByDay: [for (final k in byDay) Money(k)],
      owedNow: await _owedAsOf(businessId, null),
      owedAtStartOfToday: await _owedAsOf(businessId, seconds(today)),
    );
  }

  /// Issued totals minus payments, counting only what happened before
  /// [beforeSeconds] (null = everything).
  Future<Money> _owedAsOf(String businessId, int? beforeSeconds) async {
    final cutoff = beforeSeconds ?? 1 << 52;
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(i.total_kobo - COALESCE(('
          '  SELECT SUM(p.amount_kobo) FROM payments p '
          '  WHERE p.invoice_id = i.id AND p.deleted_at IS NULL '
          '  AND p.paid_at < ?'
          '), 0)), 0) AS owed '
          'FROM invoices i WHERE i.business_id = ? AND i.deleted_at IS NULL '
          "AND i.status != 'draft' AND i.issued_at < ?",
          variables: [
            Variable.withInt(cutoff),
            Variable.withString(businessId),
            Variable.withInt(cutoff),
          ],
        )
        .getSingle();
    return Money(math.max(0, row.read<int>('owed')));
  }

  // ---- Drafts --------------------------------------------------------------

  /// Reopens the latest empty draft, or starts a new one for the
  /// Walk-in Customer, so repeated taps don't pile up blank drafts.
  Future<Invoice> startDraft(String businessId) {
    return _db.transaction(() async {
      final emptyDraft =
          await (_db.select(_db.invoices)
                ..where(
                  (i) =>
                      i.businessId.equals(businessId) &
                      i.deletedAt.isNull() &
                      i.status.equalsValue(InvoiceStatus.draft) &
                      i.totalKobo.equals(0) &
                      notExistsQuery(
                        _db.select(_db.invoiceItems)..where(
                          (it) =>
                              it.invoiceId.equalsExp(i.id) &
                              it.deletedAt.isNull(),
                        ),
                      ),
                )
                ..orderBy([(i) => OrderingTerm.desc(i.createdAt)])
                ..limit(1))
              .getSingleOrNull();
      if (emptyDraft != null) return emptyDraft;

      final walkIn =
          await (_db.select(_db.customers)
                ..where(
                  (c) =>
                      c.businessId.equals(businessId) & c.isWalkIn.equals(true),
                )
                ..limit(1))
              .getSingleOrNull();
      final draft = await _db
          .into(_db.invoices)
          .insertReturning(
            InvoicesCompanion.insert(
              businessId: businessId,
              customerId: Value(walkIn?.id),
            ),
          );
      await _sync.enqueueRow('invoices', draft.id, draft.toJson());
      await _activity.log(
        businessId: businessId,
        type: ActivityType.draftCreated,
        entityType: 'invoice',
        entityId: draft.id,
      );
      return draft;
    });
  }

  Future<void> setCustomer(String invoiceId, String customerId) =>
      _writeInvoice(
        invoiceId,
        InvoicesCompanion(customerId: Value(customerId)),
      );

  // ---- Items ---------------------------------------------------------------

  /// Adds an item. Adding a catalog product that's already on the invoice at
  /// the same price increases its quantity instead (quick-add taps).
  Future<void> addItem(
    String invoiceId, {
    required String description,
    required double quantity,
    required Money unitPrice,
    String? unit,
    String? productId,
    ItemSource source = ItemSource.manual,
    double? confidence,
  }) {
    return _db.transaction(() async {
      final items = await _activeItems(invoiceId);
      final same = productId == null
          ? null
          : items
                .where(
                  (i) =>
                      i.productId == productId &&
                      i.unitPriceKobo == unitPrice.kobo,
                )
                .firstOrNull;
      if (same != null) {
        await _writeItem(
          same.id,
          InvoiceItemsCompanion(quantity: Value(same.quantity + quantity)),
        );
      } else {
        final item = await _db
            .into(_db.invoiceItems)
            .insertReturning(
              InvoiceItemsCompanion.insert(
                invoiceId: invoiceId,
                productId: Value(productId),
                description: description.trim(),
                quantity: quantity,
                unit: Value(blankToNull(unit)),
                unitPriceKobo: unitPrice.kobo,
                position: items.isEmpty
                    ? 0
                    : items.map((i) => i.position).reduce(math.max) + 1,
                source: Value(source),
                confidence: Value(confidence),
              ),
            );
        await _sync.enqueueRow('invoice_items', item.id, item.toJson());
      }
      await _recalculate(invoiceId);
    });
  }

  Future<void> updateItem(
    String itemId, {
    required String description,
    required double quantity,
    required Money unitPrice,
    String? unit,
  }) {
    return _db.transaction(() async {
      final item = await _writeItem(
        itemId,
        InvoiceItemsCompanion(
          description: Value(description.trim()),
          quantity: Value(quantity),
          unitPriceKobo: Value(unitPrice.kobo),
          unit: Value(blankToNull(unit)),
        ),
      );
      await _recalculate(item.invoiceId);
    });
  }

  Future<void> removeItem(String itemId) {
    return _db.transaction(() async {
      final item = await _writeItem(
        itemId,
        InvoiceItemsCompanion(deletedAt: Value(DateTime.now().toUtc())),
      );
      await _recalculate(item.invoiceId);
    });
  }

  // ---- Generate ------------------------------------------------------------

  /// Issues the invoice: assigns the next number (kept on later edits),
  /// marks it generated, and moves stock by what changed since the last
  /// generation. Calling it again after edits "saves changes".
  Future<Invoice> generate(String invoiceId) {
    return _db.transaction(() async {
      final invoice = await (_db.select(
        _db.invoices,
      )..where((i) => i.id.equals(invoiceId))).getSingle();
      final active = await _activeItems(invoiceId);
      if (active.isEmpty) throw const EmptyInvoiceException();

      await _applyStock(invoiceId);

      final now = DateTime.now();
      final number =
          invoice.invoiceNumber ??
          await _nextNumber(invoice.businessId, now.year);
      final wasDraft = invoice.status == InvoiceStatus.draft;
      final updated = await _writeInvoice(
        invoiceId,
        InvoicesCompanion(
          invoiceNumber: Value(number),
          status: Value(wasDraft ? InvoiceStatus.generated : invoice.status),
          issuedAt: Value(invoice.issuedAt ?? now.toUtc()),
          totalKobo: Value(_total(active).kobo),
        ),
      );
      await _activity.log(
        businessId: invoice.businessId,
        type: wasDraft
            ? ActivityType.invoiceGenerated
            : ActivityType.invoiceEdited,
        entityType: 'invoice',
        entityId: invoiceId,
        payload: {'number': number, 'total_kobo': updated.totalKobo},
      );
      return updated;
    });
  }

  /// Records that the invoice was sent (WhatsApp, share, PDF).
  Future<void> markShared(String invoiceId) {
    return _db.transaction(() async {
      final invoice = await (_db.select(
        _db.invoices,
      )..where((i) => i.id.equals(invoiceId))).getSingle();
      if (invoice.status == InvoiceStatus.generated) {
        await _writeInvoice(
          invoiceId,
          const InvoicesCompanion(status: Value(InvoiceStatus.shared)),
        );
      }
      await _activity.log(
        businessId: invoice.businessId,
        type: ActivityType.invoiceShared,
        entityType: 'invoice',
        entityId: invoiceId,
      );
    });
  }

  Future<String> _nextNumber(String businessId, int year) async {
    final business = await (_db.select(
      _db.businesses,
    )..where((b) => b.id.equals(businessId))).getSingle();
    final existing =
        await (_db.selectOnly(_db.invoices)
              ..addColumns([_db.invoices.invoiceNumber])
              ..where(
                _db.invoices.businessId.equals(businessId) &
                    _db.invoices.invoiceNumber.isNotNull(),
              ))
            .map((row) => row.read(_db.invoices.invoiceNumber)!)
            .get();
    return InvoiceNumber.next(
      prefix: business.invoicePrefix,
      year: year,
      existing: existing,
    ).toString();
  }

  /// Moves product stock by the difference between each item's quantity now
  /// and what was applied last time (removed items give their stock back).
  Future<void> _applyStock(String invoiceId) async {
    final all =
        await (_db.select(_db.invoiceItems)..where(
              (i) => i.invoiceId.equals(invoiceId) & i.productId.isNotNull(),
            ))
            .get();
    for (final item in all) {
      final target = item.deletedAt == null ? item.quantity : 0.0;
      final delta = target - (item.stockApplied ?? 0);
      if (delta == 0) continue;

      final product = await (_db.select(
        _db.products,
      )..where((p) => p.id.equals(item.productId!))).getSingleOrNull();
      final stock = product?.stockQuantity;
      if (product != null && stock != null) {
        final rows =
            await (_db.update(
              _db.products,
            )..where((p) => p.id.equals(product.id))).writeReturning(
              ProductsCompanion(
                // Stock can't go below zero (also enforced in Postgres).
                stockQuantity: Value(math.max(0, stock - delta)),
                updatedAt: Value(DateTime.now().toUtc()),
              ),
            );
        await _sync.enqueueRow('products', product.id, rows.single.toJson());
      }
      // Device-only bookkeeping: not queued for backup.
      await (_db.update(_db.invoiceItems)..where((i) => i.id.equals(item.id)))
          .write(InvoiceItemsCompanion(stockApplied: Value(target)));
    }
  }

  // ---- Helpers -------------------------------------------------------------

  Future<List<InvoiceItem>> _activeItems(String invoiceId) =>
      (_db.select(_db.invoiceItems)
            ..where((i) => i.invoiceId.equals(invoiceId) & i.deletedAt.isNull())
            ..orderBy([(i) => OrderingTerm.asc(i.position)]))
          .get();

  static Money _total(List<InvoiceItem> items) => invoiceSubtotal([
    for (final i in items)
      (quantity: i.quantity, unitPrice: Money(i.unitPriceKobo)),
  ]);

  Future<void> _recalculate(String invoiceId) async {
    final items = await _activeItems(invoiceId);
    await _writeInvoice(
      invoiceId,
      InvoicesCompanion(totalKobo: Value(_total(items).kobo)),
    );
  }

  Future<Invoice> _writeInvoice(String id, InvoicesCompanion changes) async {
    final rows = await (_db.update(_db.invoices)..where((i) => i.id.equals(id)))
        .writeReturning(
          changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
        );
    final invoice = rows.single;
    await _sync.enqueueRow('invoices', invoice.id, invoice.toJson());
    return invoice;
  }

  Future<InvoiceItem> _writeItem(
    String id,
    InvoiceItemsCompanion changes,
  ) async {
    final rows =
        await (_db.update(
          _db.invoiceItems,
        )..where((i) => i.id.equals(id))).writeReturning(
          changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
        );
    final item = rows.single;
    await _sync.enqueueRow('invoice_items', item.id, item.toJson());
    return item;
  }
}

final invoiceRepositoryProvider = Provider<InvoiceRepository>(
  (ref) => InvoiceRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
    ref.watch(activityLoggerProvider),
  ),
);

final invoiceProvider = StreamProvider.family<Invoice?, String>(
  (ref, id) => ref.watch(invoiceRepositoryProvider).watchInvoice(id),
);

final invoiceItemsProvider = StreamProvider.family<List<InvoiceItem>, String>(
  (ref, id) => ref.watch(invoiceRepositoryProvider).watchItems(id),
);

final recentInvoicesProvider = StreamProvider<List<InvoiceSummary>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const []);
  return ref.watch(invoiceRepositoryProvider).watchRecent(business.id);
});

final dashboardStatsProvider = StreamProvider<DashboardStats>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(DashboardStats.empty);
  return ref.watch(invoiceRepositoryProvider).watchDashboardStats(business.id);
});

final unfinishedInvoicesProvider = StreamProvider<List<InvoiceSummary>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const []);
  return ref.watch(invoiceRepositoryProvider).watchUnfinished(business.id);
});

final unpaidInvoicesProvider = StreamProvider<List<InvoiceSummary>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const []);
  return ref.watch(invoiceRepositoryProvider).watchUnpaid(business.id);
});

/// Everything the printed invoice needs, loaded once.
final invoiceDocumentProvider =
    FutureProvider.family<InvoiceDocumentData?, String>((ref, id) async {
      // Rebuild when the invoice or its items change.
      final invoice = ref.watch(invoiceProvider(id)).value;
      final items = ref.watch(invoiceItemsProvider(id)).value;
      final payments = ref.watch(invoicePaymentsProvider(id)).value;
      final business = ref.watch(currentBusinessProvider).value;
      if (invoice == null ||
          items == null ||
          payments == null ||
          business == null) {
        return null;
      }
      final db = ref.watch(appDatabaseProvider);
      final customer = invoice.customerId == null
          ? null
          : await (db.select(db.customers)
                  ..where((c) => c.id.equals(invoice.customerId!)))
                .getSingleOrNull();
      final logoId = business.storefrontImagePath;
      final logo = logoId == null
          ? null
          : (await (db.select(
              db.storedFiles,
            )..where((f) => f.id.equals(logoId))).getSingleOrNull())?.bytes;
      return InvoiceDocumentData(
        business: business,
        invoice: invoice,
        items: items,
        payments: payments,
        customer: customer,
        logo: logo,
      );
    });

class InvoiceDocumentData {
  const InvoiceDocumentData({
    required this.business,
    required this.invoice,
    required this.items,
    required this.customer,
    required this.logo,
    this.payments = const [],
  });

  final Business business;
  final Invoice invoice;
  final List<InvoiceItem> items;
  final List<Payment> payments;
  final Customer? customer;
  final Uint8List? logo;

  PaymentSummary get paymentSummary =>
      summarizePayments(Money(invoice.totalKobo), payments);
}
