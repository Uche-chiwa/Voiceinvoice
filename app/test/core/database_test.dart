import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('creates schema and stores a draft invoice with an item', () async {
    final business = await db
        .into(db.businesses)
        .insertReturning(
          BusinessesCompanion.insert(
            ownerId: 'user-1',
            name: 'Mama Nkechi Provisions',
            phone: '+2348000000000',
            invoicePrefix: 'MNP',
          ),
        );
    expect(business.id, hasLength(36));

    final invoice = await db
        .into(db.invoices)
        .insertReturning(InvoicesCompanion.insert(businessId: business.id));
    expect(invoice.status, InvoiceStatus.draft);
    expect(invoice.invoiceNumber, isNull);

    await db
        .into(db.invoiceItems)
        .insert(
          InvoiceItemsCompanion.insert(
            invoiceId: invoice.id,
            description: 'Rice',
            quantity: 3,
            unitPriceKobo: 2000000,
            position: 0,
            source: const Value(ItemSource.voice),
            confidence: const Value(0.93),
          ),
        );
    final items = await db.select(db.invoiceItems).get();
    expect(items.single.source, ItemSource.voice);
  });

  test('invoice numbers are unique per business', () async {
    final business = await db
        .into(db.businesses)
        .insertReturning(
          BusinessesCompanion.insert(
            ownerId: 'user-1',
            name: 'Bola',
            phone: '+2348000000001',
            invoicePrefix: 'BOL',
          ),
        );
    Future<void> insertNumbered() => db
        .into(db.invoices)
        .insert(
          InvoicesCompanion.insert(
            businessId: business.id,
            invoiceNumber: const Value('BOL-2026-0001'),
          ),
        );

    await insertNumbered();
    await expectLater(insertNumbered(), throwsA(isA<SqliteException>()));
  });

  test('sync engine enqueues outbox entries', () async {
    final sync = SyncEngine(db);
    await sync.enqueue(
      table: 'products',
      entityId: 'p1',
      operation: OutboxOperation.upsert,
      payload: {'name': 'Rice'},
    );
    expect(await sync.pendingCount(), 1);
  });
}
