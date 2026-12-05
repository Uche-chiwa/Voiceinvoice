import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/products/data/product_repository.dart';

void main() {
  late AppDatabase db;
  late SyncEngine sync;
  late ActivityLogger activity;
  late BusinessRepository businesses;
  late Business business;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    sync = SyncEngine(db);
    activity = ActivityLogger(db, sync);
    businesses = BusinessRepository(db, sync, activity);
    business = await businesses.create(
      ownerId: 'user-1',
      name: 'Mama Nkechi Provisions',
      phone: '+2348031234567',
      invoicePrefix: 'MNP',
    );
  });
  tearDown(() => db.close());

  group('BusinessRepository', () {
    test(
      'creates a Walk-in Customer, outbox entries and an activity',
      () async {
        final customers = await db.select(db.customers).get();
        expect(customers.single.isWalkIn, isTrue);
        expect(customers.single.referenceNumber, isNull);

        final logs = await db.select(db.activityLogs).get();
        expect(logs.single.type, ActivityType.businessCreated.code);

        // business + walk-in customer + activity log
        expect(await sync.pendingCount(), 3);
      },
    );

    test('update changes fields and queues the row for sync', () async {
      final updated = await businesses.update(
        business.id,
        const BusinessesCompanion(address: Value('Balogun Market, Lagos')),
      );
      expect(updated.address, 'Balogun Market, Lagos');
      expect(updated.name, business.name);
      expect(await sync.pendingCount(), 4);
    });

    test('watches only the signed-in owner\'s business', () async {
      expect((await db.watchBusinessFor('user-1').first)?.id, business.id);
      expect(await db.watchBusinessFor('someone-else').first, isNull);
    });

    test('claims a business created before sign-in', () async {
      final local = await businesses.create(
        ownerId: localOwnerId,
        name: 'Old Shop',
        phone: '+2348000000000',
        invoicePrefix: 'OS',
      );
      await businesses.claimLocalData('user-2');
      expect((await db.watchBusinessFor('user-2').first)?.id, local.id);
    });

    test('does not claim when the user already has a business', () async {
      await businesses.create(
        ownerId: localOwnerId,
        name: 'Old Shop',
        phone: '+2348000000000',
        invoicePrefix: 'OS',
      );
      await businesses.claimLocalData('user-1');
      expect((await db.watchBusinessFor('user-1').first)?.id, business.id);
    });
  });

  group('ProductRepository', () {
    late ProductRepository repo;
    setUp(() => repo = ProductRepository(db, sync, activity));

    test('stores price per unit, unit and stock quantity', () async {
      final rice = await repo.create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
      expect(rice.stockQuantity, 30);
      final updated = await repo.update(
        rice.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(21000),
        unit: 'bag',
      );
      expect(updated.stockQuantity, isNull);
      expect(updated.defaultPriceKobo, Money.fromNaira(21000).kobo);
    });

    test('finds duplicates by name, case-insensitively', () async {
      final rice = await repo.create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
      );
      expect((await repo.findByName(business.id, '  rice '))?.id, rice.id);
      expect(
        await repo.findByName(business.id, 'RICE', excludeId: rice.id),
        isNull,
      );
    });

    test('soft delete hides the product from the list', () async {
      final beans = await repo.create(
        businessId: business.id,
        name: 'Beans',
        defaultPrice: Money.fromNaira(1500),
      );
      await repo.delete(beans.id);
      expect(await repo.watchAll(business.id).first, isEmpty);
      expect(await repo.findByName(business.id, 'Beans'), isNull);
    });

    test('lists products sorted by name', () async {
      for (final name in ['yam', 'Beans', 'garri']) {
        await repo.create(
          businessId: business.id,
          name: name,
          defaultPrice: Money.fromNaira(100),
        );
      }
      final names = (await repo.watchAll(business.id).first).map((p) => p.name);
      expect(names, ['Beans', 'garri', 'yam']);
    });
  });

  group('CustomerRepository', () {
    late CustomerRepository repo;
    setUp(() => repo = CustomerRepository(db, sync, activity));

    test('generates sequential reference numbers', () async {
      final a = await repo.create(businessId: business.id, name: 'Ada');
      final b = await repo.create(businessId: business.id, name: 'Bayo');
      expect(a.referenceNumber, 'CUS-0001');
      expect(b.referenceNumber, 'CUS-0002');

      // Deleting doesn't free a number for reuse.
      await repo.delete(b.id);
      final c = await repo.create(businessId: business.id, name: 'Chidi');
      expect(c.referenceNumber, 'CUS-0003');

      // Editing keeps the reference.
      final renamed = await repo.update(a.id, name: 'Ada Obi');
      expect(renamed.referenceNumber, 'CUS-0001');
    });

    test('detects duplicate phone and similar name', () async {
      final ada = await repo.create(
        businessId: business.id,
        name: 'Ada Obi',
        phone: '+2348090000000',
      );
      expect(
        (await repo.findByPhone(business.id, '+2348090000000'))?.id,
        ada.id,
      );
      expect((await repo.findByName(business.id, 'ada obi'))?.id, ada.id);
      expect(
        await repo.findByPhone(
          business.id,
          '+2348090000000',
          excludeId: ada.id,
        ),
        isNull,
      );
    });

    test('Walk-in Customer is listed first and cannot be edited', () async {
      await repo.create(businessId: business.id, name: 'Aaron');
      final list = await repo.watchAll(business.id).first;
      expect(list.first.isWalkIn, isTrue);
      expect(list.last.name, 'Aaron');

      await expectLater(
        repo.update(list.first.id, name: 'Renamed'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
