import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_engine.dart';

/// Owner id of data created before sign-in existed (milestone 1 builds).
/// Claimed by the first account that signs in on this device.
const localOwnerId = 'local';

/// Stored name of the default customer; shown localized in the UI.
const walkInCustomerName = 'Walk-in Customer';

/// Values for [Business.category]; labels are localized in the UI.
enum BusinessType {
  provisions,
  fashion,
  electronics,
  beauty,
  building,
  food,
  pharmacy,
  other,
}

class BusinessRepository {
  BusinessRepository(this._db, this._sync, this._activity);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLogger _activity;

  /// Creates the business and its default Walk-in Customer.
  Future<Business> create({
    required String ownerId,
    required String name,
    required String phone,
    required String invoicePrefix,
  }) {
    return _db.transaction(() async {
      final business = await _db
          .into(_db.businesses)
          .insertReturning(
            BusinessesCompanion.insert(
              ownerId: ownerId,
              name: name.trim(),
              phone: phone,
              invoicePrefix: invoicePrefix,
            ),
          );
      final walkIn = await _db
          .into(_db.customers)
          .insertReturning(
            CustomersCompanion.insert(
              businessId: business.id,
              name: walkInCustomerName,
              isWalkIn: const Value(true),
            ),
          );
      await _sync.enqueueRow('businesses', business.id, business.toJson());
      await _sync.enqueueRow('customers', walkIn.id, walkIn.toJson());
      await _activity.log(
        businessId: business.id,
        type: ActivityType.businessCreated,
        entityType: 'business',
        entityId: business.id,
      );
      return business;
    });
  }

  Future<Business> update(String id, BusinessesCompanion changes) {
    return _db.transaction(() async {
      final rows =
          await (_db.update(
            _db.businesses,
          )..where((b) => b.id.equals(id))).writeReturning(
            changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
          );
      final business = rows.single;
      await _sync.enqueueRow('businesses', business.id, business.toJson());
      return business;
    });
  }

  /// One account per device: a business created before sign-in becomes
  /// the signed-in user's, unless they already have one.
  Future<void> claimLocalData(String ownerId) {
    return _db.transaction(() async {
      final owned =
          await (_db.select(_db.businesses)
                ..where((b) => b.ownerId.equals(ownerId))
                ..limit(1))
              .getSingleOrNull();
      if (owned != null) return;
      final claimed =
          await (_db.update(
            _db.businesses,
          )..where((b) => b.ownerId.equals(localOwnerId))).writeReturning(
            BusinessesCompanion(
              ownerId: Value(ownerId),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
      for (final business in claimed) {
        await _sync.enqueueRow('businesses', business.id, business.toJson());
      }
    });
  }
}

final businessRepositoryProvider = Provider<BusinessRepository>(
  (ref) => BusinessRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
    ref.watch(activityLoggerProvider),
  ),
);

/// The signed-in user's business; null when signed out or not set up yet.
///
/// On a new device (or a cleared browser) the business is first restored
/// from Supabase, so the trader doesn't land on the setup screen again.
final currentBusinessProvider = StreamProvider<Business?>((ref) async* {
  // Only a different person reloads the business (not a token refresh).
  final userId = ref.watch(authUserProvider.select((u) => u.value?.id));
  if (userId == null) {
    yield null;
    return;
  }
  final db = ref.watch(appDatabaseProvider);
  await ref.read(businessRepositoryProvider).claimLocalData(userId);

  final hasLocal = await db.watchBusinessFor(userId).first != null;
  final sync = ref.read(syncEngineProvider);
  if (!hasLocal && sync.canSync) {
    try {
      await sync.restore(userId).timeout(restoreTimeout);
    } catch (e) {
      // Offline or slow: continue with what's on the device. Setup will
      // show; the business can still be restored on the next start.
      debugPrint('Restore skipped: $e');
    }
  }
  yield* db.watchBusinessFor(userId);
});

const restoreTimeout = Duration(seconds: 8);
