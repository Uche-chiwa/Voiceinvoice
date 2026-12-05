import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/payment_status.dart';
import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Businesses,
    Customers,
    Products,
    Invoices,
    InvoiceItems,
    Payments,
    ActivityLogs,
    StoredFiles,
    SyncOutbox,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'voice_invoice',
              // Web: SQLite compiled to wasm, persisted in the browser
              // (OPFS or IndexedDB). Both files live in app/web/.
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  /// v2 made customer references automatic (`CUS-0001`…); number the
  /// customers created before that, oldest first, per business.
  Future<void> _backfillCustomerReferences() async {
    await customStatement('''
      UPDATE customers SET reference_number = (
        SELECT 'CUS-' || substr('0000' || n, -4) FROM (
          SELECT id, ROW_NUMBER() OVER (
            PARTITION BY business_id ORDER BY created_at
          ) AS n
          FROM customers WHERE is_walk_in = 0
        ) numbered WHERE numbered.id = customers.id
      )
      WHERE is_walk_in = 0
    ''');
  }

  /// The owner's active (not soft-deleted) business. One per account (MVP).
  Stream<Business?> watchBusinessFor(String ownerId) =>
      (select(businesses)
            ..where((b) => b.ownerId.equals(ownerId) & b.deletedAt.isNull())
            ..limit(1))
          .watchSingleOrNull();

  /// Removes everything saved on this device for [ownerId] (after the
  /// account is deleted), including changes still waiting to upload. Other
  /// accounts used on this device are left alone.
  Future<void> forgetOwner(String ownerId) => transaction(() async {
    const biz = 'SELECT id FROM businesses WHERE owner_id = ?1';
    const inv = 'SELECT id FROM invoices WHERE business_id IN ($biz)';
    final args = [Variable.withString(ownerId)];
    await customUpdate('''
      DELETE FROM sync_outbox WHERE entity_id IN (
        $biz
        UNION SELECT id FROM customers WHERE business_id IN ($biz)
        UNION SELECT id FROM products WHERE business_id IN ($biz)
        UNION $inv
        UNION SELECT id FROM invoice_items WHERE invoice_id IN ($inv)
        UNION SELECT id FROM payments WHERE invoice_id IN ($inv)
        UNION SELECT id FROM activity_logs WHERE business_id IN ($biz)
        UNION SELECT id FROM stored_files WHERE business_id IN ($biz)
      )''', variables: args);
    for (final sql in [
      'DELETE FROM payments WHERE invoice_id IN ($inv)',
      'DELETE FROM invoice_items WHERE invoice_id IN ($inv)',
      'DELETE FROM invoices WHERE business_id IN ($biz)',
      'DELETE FROM customers WHERE business_id IN ($biz)',
      'DELETE FROM products WHERE business_id IN ($biz)',
      'DELETE FROM activity_logs WHERE business_id IN ($biz)',
      'DELETE FROM stored_files WHERE business_id IN ($biz)',
      'DELETE FROM businesses WHERE owner_id = ?1',
    ]) {
      // Tell open lists (and the router's business) the rows are gone.
      await customUpdate(sql, variables: args, updates: allTables.toSet());
    }
  });

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(products, products.stockQuantity);
        await m.addColumn(businesses, businesses.certificateImagePath);
        await m.createTable(storedFiles);
        await _backfillCustomerReferences();
      }
      if (from < 3) {
        await m.addColumn(invoiceItems, invoiceItems.stockApplied);
      }
      if (from < 4) {
        await m.addColumn(businesses, businesses.bankName);
        await m.addColumn(businesses, businesses.accountNumber);
        await m.addColumn(businesses, businesses.accountName);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
