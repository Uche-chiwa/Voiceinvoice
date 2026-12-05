import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_engine.dart';
import '../../business/data/business_repository.dart';

const referencePrefix = 'CUS';

class CustomerRepository {
  CustomerRepository(this._db, this._sync, this._activity);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLogger _activity;

  /// Walk-in Customer first, then everyone else by name.
  Stream<List<Customer>> watchAll(String businessId) {
    return (_db.select(_db.customers)
          ..where((c) => c.businessId.equals(businessId) & c.deletedAt.isNull())
          ..orderBy([
            (c) => OrderingTerm.desc(c.isWalkIn),
            (c) => OrderingTerm.asc(c.name.lower()),
          ]))
        .watch();
  }

  /// Duplicate detection, primary key: phone number (already normalized).
  Future<Customer?> findByPhone(
    String businessId,
    String phone, {
    String? excludeId,
  }) {
    final query = _db.select(_db.customers)
      ..where(
        (c) =>
            c.businessId.equals(businessId) &
            c.deletedAt.isNull() &
            c.phone.equals(phone),
      );
    if (excludeId != null) query.where((c) => c.id.equals(excludeId).not());
    return (query..limit(1)).getSingleOrNull();
  }

  /// Duplicate detection, secondary: same name (warning only).
  Future<Customer?> findByName(
    String businessId,
    String name, {
    String? excludeId,
  }) {
    final query = _db.select(_db.customers)
      ..where(
        (c) =>
            c.businessId.equals(businessId) &
            c.deletedAt.isNull() &
            c.isWalkIn.equals(false) &
            c.name.lower().equals(name.trim().toLowerCase()),
      );
    if (excludeId != null) query.where((c) => c.id.equals(excludeId).not());
    return (query..limit(1)).getSingleOrNull();
  }

  /// Next auto reference for [businessId]: `CUS-0001`, `CUS-0002`, …
  Future<String> nextReference(String businessId) async {
    final refs =
        await (_db.selectOnly(_db.customers)
              ..addColumns([_db.customers.referenceNumber])
              ..where(
                _db.customers.businessId.equals(businessId) &
                    _db.customers.referenceNumber.like('$referencePrefix-%'),
              ))
            .map((row) => row.read(_db.customers.referenceNumber))
            .get();
    var max = 0;
    for (final ref in refs) {
      final n = int.tryParse(ref!.substring(referencePrefix.length + 1));
      if (n != null && n > max) max = n;
    }
    return '$referencePrefix-${(max + 1).toString().padLeft(4, '0')}';
  }

  /// The reference number is generated automatically.
  Future<Customer> create({
    required String businessId,
    required String name,
    String? phone,
  }) {
    return _db.transaction(() async {
      final customer = await _db
          .into(_db.customers)
          .insertReturning(
            CustomersCompanion.insert(
              businessId: businessId,
              name: name.trim(),
              phone: Value(phone),
              referenceNumber: Value(await nextReference(businessId)),
            ),
          );
      await _sync.enqueueRow('customers', customer.id, customer.toJson());
      await _activity.log(
        businessId: businessId,
        type: ActivityType.customerCreated,
        entityType: 'customer',
        entityId: customer.id,
      );
      return customer;
    });
  }

  /// The reference number never changes once assigned.
  Future<Customer> update(String id, {required String name, String? phone}) {
    return _write(
      id,
      CustomersCompanion(name: Value(name.trim()), phone: Value(phone)),
    );
  }

  Future<Customer> delete(String id) =>
      _write(id, CustomersCompanion(deletedAt: Value(DateTime.now().toUtc())));

  Future<Customer> _write(String id, CustomersCompanion changes) {
    return _db.transaction(() async {
      final rows =
          await (_db.update(_db.customers)
                ..where((c) => c.id.equals(id) & c.isWalkIn.equals(false)))
              .writeReturning(
                changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
              );
      final customer = rows.single;
      await _sync.enqueueRow('customers', customer.id, customer.toJson());
      return customer;
    });
  }
}

final customerRepositoryProvider = Provider<CustomerRepository>(
  (ref) => CustomerRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
    ref.watch(activityLoggerProvider),
  ),
);

final customersProvider = StreamProvider<List<Customer>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const []);
  return ref.watch(customerRepositoryProvider).watchAll(business.id);
});
