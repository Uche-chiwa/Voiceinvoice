import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:voice_invoice/core/database/app_database.dart';

/// Schema v1 (milestone 1) for the tables later versions touch, as drift
/// created it.
const _v1Schema = [
  '''CREATE TABLE businesses (id TEXT NOT NULL, created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL, deleted_at INTEGER NULL,
     owner_id TEXT NOT NULL, name TEXT NOT NULL, phone TEXT NOT NULL,
     invoice_prefix TEXT NOT NULL, logo_path TEXT NULL, address TEXT NULL,
     category TEXT NULL, registration_number TEXT NULL,
     storefront_image_path TEXT NULL, PRIMARY KEY (id))''',
  '''CREATE TABLE customers (id TEXT NOT NULL, created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL, deleted_at INTEGER NULL,
     business_id TEXT NOT NULL, name TEXT NOT NULL, phone TEXT NULL,
     reference_number TEXT NULL, is_walk_in INTEGER NOT NULL DEFAULT 0,
     PRIMARY KEY (id))''',
  '''CREATE TABLE products (id TEXT NOT NULL, created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL, deleted_at INTEGER NULL,
     business_id TEXT NOT NULL, name TEXT NOT NULL,
     default_price_kobo INTEGER NOT NULL, unit TEXT NULL, PRIMARY KEY (id))''',
  '''CREATE TABLE invoice_items (id TEXT NOT NULL, created_at INTEGER NOT NULL,
     updated_at INTEGER NOT NULL, deleted_at INTEGER NULL,
     invoice_id TEXT NOT NULL, product_id TEXT NULL, description TEXT NOT NULL,
     quantity REAL NOT NULL, unit TEXT NULL, unit_price_kobo INTEGER NOT NULL,
     position INTEGER NOT NULL, source TEXT NOT NULL DEFAULT 'manual',
     confidence REAL NULL, PRIMARY KEY (id))''',
];

void main() {
  test('v1 → latest adds columns and numbers existing customers', () async {
    final raw = sqlite3.openInMemory();
    for (final ddl in _v1Schema) {
      raw.execute(ddl);
    }
    raw.execute(
      "INSERT INTO businesses VALUES ('b1', 1, 1, NULL, 'local', "
      "'Shop', '+2348031234567', 'SHP', NULL, NULL, NULL, NULL, NULL)",
    );
    raw.execute(
      "INSERT INTO products VALUES ('p1', 1, 1, NULL, 'b1', 'Rice', "
      "2000000, 'bag')",
    );
    // Walk-in, then two customers created out of id order.
    raw.execute(
      "INSERT INTO customers VALUES ('w', 1, 1, NULL, 'b1', "
      "'Walk-in Customer', NULL, NULL, 1)",
    );
    raw.execute(
      "INSERT INTO customers VALUES ('z', 2, 2, NULL, 'b1', 'Ada', "
      "NULL, NULL, 0)",
    );
    raw.execute(
      "INSERT INTO customers VALUES ('a', 3, 3, NULL, 'b1', 'Bayo', "
      "NULL, 'old-ref', 0)",
    );
    raw.userVersion = 1;

    final db = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(db.close);

    final product = await db.select(db.products).getSingle();
    expect(product.stockQuantity, isNull);
    final business = await db.select(db.businesses).getSingle();
    expect(business.certificateImagePath, isNull);
    expect(await db.select(db.storedFiles).get(), isEmpty);
    // v3: selecting every column fails if stock_applied wasn't added.
    expect(await db.select(db.invoiceItems).get(), isEmpty);

    final refs = {
      for (final c in await db.select(db.customers).get())
        c.name: c.referenceNumber,
    };
    expect(refs, {
      'Walk-in Customer': null,
      'Ada': 'CUS-0001',
      'Bayo': 'CUS-0002',
    });
  });
}
