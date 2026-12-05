import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/files/stored_file_repository.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/remote_store.dart';
import 'package:voice_invoice/core/sync/row_mapping.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/products/data/product_repository.dart';

/// In-memory Supabase: tables keyed by row id, plus a storage bucket.
class FakeRemoteStore implements RemoteStore {
  final tables = <String, Map<String, Map<String, Object?>>>{};
  final files = <String, Uint8List>{};
  final uploadOrder = <String>[];

  /// Tables whose upserts should fail (simulates RLS / network errors).
  final failOn = <String>{};

  @override
  Future<void> upsert(String table, Map<String, Object?> row) async {
    if (failOn.contains(table)) throw Exception('upsert into $table failed');
    uploadOrder.add(table);
    (tables[table] ??= {})[row['id']! as String] = row;
  }

  @override
  Future<List<Map<String, dynamic>>> selectWhere(
    String table,
    String column,
    List<Object> values,
  ) async => [
    for (final row in (tables[table] ?? {}).values)
      if (values.contains(row[column])) Map<String, dynamic>.from(row),
  ];

  @override
  Future<void> uploadFile(String path, Uint8List bytes, String mimeType) async {
    uploadOrder.add('file');
    files[path] = bytes;
  }

  @override
  Future<Uint8List> downloadFile(String path) async =>
      files[path] ?? (throw Exception('no file at $path'));
}

void main() {
  late AppDatabase db;
  late FakeRemoteStore remote;
  late SyncEngine sync;
  late BusinessRepository businesses;

  // The restore test simulates two devices: two databases, each with its
  // own in-memory executor, so drift's multiple-instance warning is moot.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    remote = FakeRemoteStore();
    sync = SyncEngine(db, remote: remote);
    businesses = BusinessRepository(db, sync, ActivityLogger(db, sync));
  });
  tearDown(() => db.close());

  Future<Business> createBusiness({String owner = 'user-1'}) =>
      businesses.create(
        ownerId: owner,
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );

  test('uploads queued rows in order, in Postgres format', () async {
    final business = await createBusiness();
    expect(await sync.pushPending(), 3);
    expect(await sync.pendingCount(), 0);
    expect(remote.uploadOrder, ['businesses', 'customers', 'activity_logs']);

    final row = remote.tables['businesses']![business.id]!;
    expect(row['owner_id'], 'user-1');
    expect(row['invoice_prefix'], 'MNP');
    // Seconds-since-epoch become ISO 8601 timestamps.
    expect(DateTime.parse(row['created_at']! as String).isUtc, isTrue);

    final walkIn = remote.tables['customers']!.values.single;
    expect(walkIn['is_walk_in'], isTrue);
    expect(walkIn['business_id'], business.id);
  });

  test('uploads the current row, not the payload queued earlier', () async {
    // Created before sign-in (owner "local"), then claimed by the user.
    final business = await createBusiness(owner: localOwnerId);
    await businesses.claimLocalData('user-9');
    await sync.pushPending();
    expect(remote.tables['businesses']![business.id]!['owner_id'], 'user-9');
  });

  test('a failure stops the queue and keeps the rest in order', () async {
    final business = await createBusiness();
    remote.failOn.add('customers');

    await expectLater(sync.pushPending(), throwsException);
    expect(remote.tables['businesses'], contains(business.id));
    expect(remote.tables['customers'], isNull);

    final stuck = await (db.select(db.syncOutbox)).get();
    expect(stuck.first.entityTable, 'customers');
    expect(stuck.first.attempts, 1);
    expect(stuck.first.lastError, contains('customers failed'));

    remote.failOn.clear();
    await sync.pushPending();
    expect(await sync.pendingCount(), 0);
    expect(remote.tables['customers'], hasLength(1));
  });

  test('uploads photos to <business>/<file> and records the path', () async {
    final business = await createBusiness();
    final file = await StoredFileRepository(db, sync).save(
      businessId: business.id,
      bytes: Uint8List.fromList([1, 2, 3]),
      mimeType: 'image/jpeg',
    );
    await sync.pushPending();

    final path = storagePathFor(business.id, file.id);
    expect(remote.files[path], [1, 2, 3]);
    final stored = await (db.select(db.storedFiles)).getSingle();
    expect(stored.remotePath, path);
    expect(await sync.pendingCount(), 0); // Bookkeeping isn't re-queued.
  });

  test('restores a business and its records onto an empty device', () async {
    // Device A: create data and back it up.
    final business = await createBusiness();
    final log = ActivityLogger(db, sync);
    await ProductRepository(db, sync, log).create(
      businessId: business.id,
      name: 'Rice',
      defaultPrice: Money.fromNaira(20000),
      unit: 'bag',
      stockQuantity: 30,
    );
    await CustomerRepository(
      db,
      sync,
      log,
    ).create(businessId: business.id, name: 'Ada Obi', phone: '+2348090000000');
    final photo = await StoredFileRepository(db, sync).save(
      businessId: business.id,
      bytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
      mimeType: 'image/png',
    );
    await businesses.update(
      business.id,
      BusinessesCompanion(storefrontImagePath: Value(photo.id)),
    );
    await sync.pushPending();

    // Device B: same account, nothing local.
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final restored = await SyncEngine(fresh, remote: remote).restore('user-1');
    expect(restored, isTrue);

    final b = (await fresh.watchBusinessFor('user-1').first)!;
    expect(b.name, 'Mama Nkechi Provisions');
    expect(b.createdAt.toUtc().second, business.createdAt.toUtc().second);
    expect(b.storefrontImagePath, photo.id);

    final product = await fresh.select(fresh.products).getSingle();
    expect(product.stockQuantity, 30);
    final customers = await fresh.select(fresh.customers).get();
    expect(
      customers.map((c) => c.name),
      containsAll(['Walk-in Customer', 'Ada Obi']),
    );
    expect(customers.firstWhere((c) => c.isWalkIn).isWalkIn, isTrue);

    final file = await fresh.select(fresh.storedFiles).getSingle();
    expect(file.bytes, [0x89, 0x50, 0x4E, 0x47]);
    expect(file.mimeType, 'image/png');

    // Restored rows came from the server; nothing to upload.
    expect(await SyncEngine(fresh, remote: remote).pendingCount(), 0);
  });

  test('restore returns false when the user has nothing backed up', () async {
    expect(await sync.restore('nobody'), isFalse);
  });

  test('row mapping round-trips', () {
    final local = {
      'id': 'x',
      'created_at': 1767225600,
      'deleted_at': null,
      'is_walk_in': 1,
      'payload': '{"a":1}',
      'remote_path': 'b/x',
    };
    final remoteRow = toRemoteRow(local);
    expect(remoteRow['created_at'], '2026-01-01T00:00:00.000Z');
    expect(remoteRow['is_walk_in'], true);
    expect(remoteRow['payload'], {'a': 1});
    expect(remoteRow.containsKey('remote_path'), isFalse);

    final back = toLocalRow(remoteRow, local.keys);
    expect(back['created_at'], 1767225600);
    expect(back['is_walk_in'], 1);
    expect(back['payload'], '{"a":1}');
  });

  test('two accounts in one browser: only the signed-in one uploads', () async {
    final ada = await createBusiness(owner: 'ada');
    final bola = await businesses.create(
      ownerId: 'bola',
      name: 'Bola Stores',
      phone: '+2348090000000',
      invoicePrefix: 'BS',
    );

    // Bola is signed in: Ada's queued changes are left alone, in order.
    await sync.pushPending(ownerId: 'bola');
    expect(remote.tables['businesses']!.keys, [bola.id]);
    expect(await sync.pendingCountFor('bola'), 0);
    expect(await sync.pendingCountFor('ada'), 3);

    // Ada signs back in later: hers go up.
    await sync.pushPending(ownerId: 'ada');
    expect(remote.tables['businesses']!.keys, containsAll([ada.id, bola.id]));
    expect(await sync.pendingCount(), 0);
  });
}
