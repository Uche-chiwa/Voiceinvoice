import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../sync/sync_engine.dart';

/// Events recorded for the AI business layer (architecture doc).
enum ActivityType {
  businessCreated('business_created'),
  draftCreated('draft_created'),
  invoiceGenerated('invoice_generated'),
  invoiceEdited('invoice_edited'),
  invoiceShared('invoice_shared'),
  paymentUpdated('payment_updated'),
  customerCreated('customer_created'),
  productCreated('product_created'),
  reminderSent('reminder_sent');

  const ActivityType(this.code);
  final String code;
}

class ActivityLogger {
  ActivityLogger(this._db, this._sync);

  final AppDatabase _db;
  final SyncEngine _sync;

  Future<void> log({
    required String businessId,
    required ActivityType type,
    required String entityType,
    required String entityId,
    Map<String, Object?>? payload,
  }) async {
    final entry = await _db
        .into(_db.activityLogs)
        .insertReturning(
          ActivityLogsCompanion.insert(
            businessId: businessId,
            type: type.code,
            entityType: entityType,
            entityId: entityId,
            payload: Value.absentIfNull(
              payload == null ? null : jsonEncode(payload),
            ),
          ),
        );
    await _sync.enqueueRow('activity_logs', entry.id, entry.toJson());
  }
}

final activityLoggerProvider = Provider<ActivityLogger>(
  (ref) => ActivityLogger(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
  ),
);
