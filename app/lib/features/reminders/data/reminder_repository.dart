import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/database/app_database.dart';
import '../../business/data/business_repository.dart';
import '../../invoices/data/invoice_repository.dart';
import '../domain/customer_debt.dart';

/// Reminders are entries in the activity log (synced like everything
/// else), so "Reminded 2 days ago" survives a new phone.
class ReminderRepository {
  ReminderRepository(this._db, this._activity);

  final AppDatabase _db;
  final ActivityLogger _activity;

  Future<void> recordSent(String businessId, CustomerDebt debt) {
    final customer = debt.customer!;
    return _activity.log(
      businessId: businessId,
      type: ActivityType.reminderSent,
      entityType: 'customer',
      entityId: customer.id,
      payload: {
        'amount_kobo': debt.total.kobo,
        'invoice_ids': [for (final s in debt.invoices) s.invoice.id],
      },
    );
  }

  /// When each customer was last reminded.
  Stream<Map<String, DateTime>> watchLastReminded(String businessId) {
    final last = _db.activityLogs.createdAt.max();
    final query = _db.selectOnly(_db.activityLogs)
      ..addColumns([_db.activityLogs.entityId, last])
      ..where(
        _db.activityLogs.businessId.equals(businessId) &
            _db.activityLogs.type.equals(ActivityType.reminderSent.code) &
            _db.activityLogs.deletedAt.isNull(),
      )
      ..groupBy([_db.activityLogs.entityId]);
    return query.watch().map(
      (rows) => {
        for (final row in rows)
          row.read(_db.activityLogs.entityId)!: ?row.read(last),
      },
    );
  }
}

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(activityLoggerProvider),
  ),
);

final lastRemindedProvider = StreamProvider<Map<String, DateTime>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const {});
  return ref.watch(reminderRepositoryProvider).watchLastReminded(business.id);
});

/// Unpaid invoices grouped by customer, with when each was last reminded.
final customerDebtsProvider = Provider<AsyncValue<List<CustomerDebt>>>((ref) {
  final unpaid = ref.watch(unpaidInvoicesProvider);
  final reminded = ref.watch(lastRemindedProvider).value ?? const {};
  return unpaid.whenData((list) => groupByCustomer(list, reminded));
});
