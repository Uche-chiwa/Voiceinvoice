import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/utils/text.dart';

/// Thrown when a payment would take the invoice past its total.
class OverpaymentException implements Exception {
  const OverpaymentException(this.balance);

  /// What is actually still owed.
  final Money balance;
}

/// Payments are a ledger: each one is a row; how much is paid, what's still
/// owed, and the Paid / Partly paid / Unpaid status are always derived from
/// the rows, never stored.
class PaymentRepository {
  PaymentRepository(this._db, this._sync, this._activity);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLogger _activity;

  Stream<List<Payment>> watchPayments(String invoiceId) =>
      (_db.select(_db.payments)
            ..where((p) => p.invoiceId.equals(invoiceId) & p.deletedAt.isNull())
            ..orderBy([(p) => OrderingTerm.asc(p.paidAt)]))
          .watch();

  /// Records [amount] against the invoice. Paying more than the balance is
  /// refused so a slip of the thumb can't hide a debt.
  Future<Payment> record(
    String invoiceId, {
    required Money amount,
    required PaymentMethod method,
    DateTime? paidAt,
    String? note,
  }) {
    if (amount.kobo <= 0) {
      return Future.error(
        ArgumentError.value(amount.kobo, 'amount', 'must be positive'),
      );
    }
    return _db.transaction(() async {
      final invoice = await (_db.select(
        _db.invoices,
      )..where((i) => i.id.equals(invoiceId))).getSingle();
      final balance = outstandingAmount(
        total: Money(invoice.totalKobo),
        paid: await _paid(invoiceId),
      );
      if (amount > balance) throw OverpaymentException(balance);

      final payment = await _db
          .into(_db.payments)
          .insertReturning(
            PaymentsCompanion.insert(
              invoiceId: invoiceId,
              amountKobo: amount.kobo,
              method: method,
              paidAt: (paidAt ?? DateTime.now()).toUtc(),
              note: Value(blankToNull(note)),
            ),
          );
      await _sync.enqueueRow('payments', payment.id, payment.toJson());
      await _activity.log(
        businessId: invoice.businessId,
        type: ActivityType.paymentUpdated,
        entityType: 'payment',
        entityId: payment.id,
        payload: {
          'invoice_id': invoiceId,
          'amount_kobo': amount.kobo,
          'method': method.name,
        },
      );
      return payment;
    });
  }

  /// Removes a payment recorded by mistake (soft delete).
  Future<void> remove(String paymentId) {
    return _db.transaction(() async {
      final rows =
          await (_db.update(
            _db.payments,
          )..where((p) => p.id.equals(paymentId))).writeReturning(
            PaymentsCompanion(
              deletedAt: Value(DateTime.now().toUtc()),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
      final payment = rows.single;
      await _sync.enqueueRow('payments', payment.id, payment.toJson());
      final invoice = await (_db.select(
        _db.invoices,
      )..where((i) => i.id.equals(payment.invoiceId))).getSingle();
      await _activity.log(
        businessId: invoice.businessId,
        type: ActivityType.paymentUpdated,
        entityType: 'payment',
        entityId: payment.id,
        payload: {'removed': true, 'amount_kobo': payment.amountKobo},
      );
    });
  }

  Future<Money> _paid(String invoiceId) async {
    final sum = _db.payments.amountKobo.sum();
    final row =
        await (_db.selectOnly(_db.payments)
              ..addColumns([sum])
              ..where(
                _db.payments.invoiceId.equals(invoiceId) &
                    _db.payments.deletedAt.isNull(),
              ))
            .getSingle();
    return Money(row.read(sum) ?? 0);
  }
}

/// Totals for one invoice, derived from its payments.
class PaymentSummary {
  const PaymentSummary({required this.total, required this.paid});

  final Money total;
  final Money paid;

  Money get balance => outstandingAmount(total: total, paid: paid);
  PaymentStatus get status => derivePaymentStatus(total: total, paid: paid);
}

PaymentSummary summarizePayments(Money total, Iterable<Payment> payments) =>
    PaymentSummary(
      total: total,
      paid: Money(payments.fold(0, (sum, p) => sum + p.amountKobo)),
    );

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
    ref.watch(activityLoggerProvider),
  ),
);

final invoicePaymentsProvider = StreamProvider.family<List<Payment>, String>(
  (ref, invoiceId) =>
      ref.watch(paymentRepositoryProvider).watchPayments(invoiceId),
);
