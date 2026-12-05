import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/activity/activity_logger.dart';
import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/utils/text.dart';
import '../../business/data/business_repository.dart';

class ProductRepository {
  ProductRepository(this._db, this._sync, this._activity);

  final AppDatabase _db;
  final SyncEngine _sync;
  final ActivityLogger _activity;

  Stream<List<Product>> watchAll(String businessId) {
    return (_db.select(_db.products)
          ..where((p) => p.businessId.equals(businessId) & p.deletedAt.isNull())
          ..orderBy([(p) => OrderingTerm.asc(p.name.lower())]))
        .watch();
  }

  /// Case-insensitive name match among active products, for duplicate checks.
  Future<Product?> findByName(
    String businessId,
    String name, {
    String? excludeId,
  }) {
    final query = _db.select(_db.products)
      ..where(
        (p) =>
            p.businessId.equals(businessId) &
            p.deletedAt.isNull() &
            p.name.lower().equals(name.trim().toLowerCase()),
      );
    if (excludeId != null) query.where((p) => p.id.equals(excludeId).not());
    return (query..limit(1)).getSingleOrNull();
  }

  Future<Product> create({
    required String businessId,
    required String name,
    required Money defaultPrice,
    String? unit,
    double? stockQuantity,
  }) {
    return _db.transaction(() async {
      final product = await _db
          .into(_db.products)
          .insertReturning(
            ProductsCompanion.insert(
              businessId: businessId,
              name: name.trim(),
              defaultPriceKobo: defaultPrice.kobo,
              unit: Value(blankToNull(unit)),
              stockQuantity: Value(stockQuantity),
            ),
          );
      await _sync.enqueueRow('products', product.id, product.toJson());
      await _activity.log(
        businessId: businessId,
        type: ActivityType.productCreated,
        entityType: 'product',
        entityId: product.id,
      );
      return product;
    });
  }

  Future<Product> update(
    String id, {
    required String name,
    required Money defaultPrice,
    String? unit,
    double? stockQuantity,
  }) {
    return _write(
      id,
      ProductsCompanion(
        name: Value(name.trim()),
        defaultPriceKobo: Value(defaultPrice.kobo),
        unit: Value(blankToNull(unit)),
        stockQuantity: Value(stockQuantity),
      ),
    );
  }

  Future<Product> delete(String id) =>
      _write(id, ProductsCompanion(deletedAt: Value(DateTime.now().toUtc())));

  Future<Product> _write(String id, ProductsCompanion changes) {
    return _db.transaction(() async {
      final rows =
          await (_db.update(
            _db.products,
          )..where((p) => p.id.equals(id))).writeReturning(
            changes.copyWith(updatedAt: Value(DateTime.now().toUtc())),
          );
      final product = rows.single;
      await _sync.enqueueRow('products', product.id, product.toJson());
      return product;
    });
  }
}

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
    ref.watch(activityLoggerProvider),
  ),
);

final productsProvider = StreamProvider<List<Product>>((ref) {
  final business = ref.watch(currentBusinessProvider).value;
  if (business == null) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchAll(business.id);
});
