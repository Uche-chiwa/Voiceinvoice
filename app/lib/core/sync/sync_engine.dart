import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import 'remote_store.dart';
import 'row_mapping.dart';

/// Offline-first sync with Supabase.
///
/// Every local write also enqueues an outbox entry. [pushPending] drains the
/// queue in order (parents before children), uploading each row's *current*
/// state — so stale payloads (e.g. a business created before sign-in, with
/// owner `local`) can't block the queue, and repeated edits are harmless.
/// On failure it stops and leaves the rest for the next attempt, keeping the
/// order intact.
///
/// One account per device (MVP) means last-write-wins, no conflict
/// resolution.
class SyncEngine {
  SyncEngine(this._db, {RemoteStore? remote})
    : _remote = remote; // ignore: prefer_initializing_formals

  final AppDatabase _db;
  final RemoteStore? _remote;

  static const _batchSize = 50;

  bool get canSync => _remote != null;

  Future<void> enqueue({
    required String table,
    required String entityId,
    required OutboxOperation operation,
    required Map<String, Object?> payload,
  }) {
    return _db
        .into(_db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            entityTable: table,
            entityId: entityId,
            operation: operation,
            payload: jsonEncode(payload),
          ),
        );
  }

  /// Queues the current state of a row for upload.
  Future<void> enqueueRow(
    String table,
    String entityId,
    Map<String, Object?> row,
  ) => enqueue(
    table: table,
    entityId: entityId,
    operation: OutboxOperation.upsert,
    payload: row,
  );

  Future<int> pendingCount() async {
    final count = _db.syncOutbox.id.count();
    final query = _db.selectOnly(_db.syncOutbox)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  Stream<int> watchPendingCount() {
    final count = _db.syncOutbox.id.count();
    final query = _db.selectOnly(_db.syncOutbox)..addColumns([count]);
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  /// Uploads queued changes until the queue is empty or something fails.
  /// Returns how many entries were uploaded; rethrows the first failure.
  ///
  /// With [ownerId], only that account's changes are sent: several people
  /// can share one browser, and the server refuses rows that don't belong
  /// to whoever is signed in. Other accounts' entries stay queued (in
  /// order) until their owner signs back in.
  Future<int> pushPending({String? ownerId}) async {
    final remote = _remote;
    if (remote == null) return 0;
    var pushed = 0;
    var after = 0;
    while (true) {
      final batch =
          await (_db.select(_db.syncOutbox)
                ..where((e) => e.id.isBiggerThanValue(after))
                ..orderBy([(e) => OrderingTerm.asc(e.id)])
                ..limit(_batchSize))
              .get();
      if (batch.isEmpty) return pushed;

      for (final entry in batch) {
        after = entry.id;
        if (ownerId != null && !await _belongsTo(entry, ownerId)) continue;
        try {
          await _push(remote, entry);
        } catch (error) {
          await (_db.update(
            _db.syncOutbox,
          )..where((e) => e.id.equals(entry.id))).write(
            SyncOutboxCompanion(
              attempts: Value(entry.attempts + 1),
              lastError: Value(error.toString()),
            ),
          );
          rethrow;
        }
        await (_db.delete(
          _db.syncOutbox,
        )..where((e) => e.id.equals(entry.id))).go();
        pushed++;
      }
    }
  }

  /// Entries [ownerId] can upload now (what the status line counts).
  Future<int> pendingCountFor(String ownerId) async {
    var count = 0;
    for (final entry in await _db.select(_db.syncOutbox).get()) {
      if (await _belongsTo(entry, ownerId)) count++;
    }
    return count;
  }

  /// Whose data an outbox entry is, via its business. Entries whose row is
  /// gone count as anyone's (pushing them just drops them).
  Future<bool> _belongsTo(OutboxEntry entry, String ownerId) async {
    final owner = await _ownerOf(entry.entityTable, entry.entityId);
    return owner == null || owner == ownerId;
  }

  Future<String?> _ownerOf(String table, String id) async {
    final sql = switch (table) {
      'businesses' => 'SELECT owner_id FROM businesses WHERE id = ?',
      'customers' ||
      'products' ||
      'invoices' ||
      'activity_logs' ||
      'stored_files' =>
        'SELECT b.owner_id FROM "$table" t '
            'JOIN businesses b ON b.id = t.business_id WHERE t.id = ?',
      'invoice_items' || 'payments' =>
        'SELECT b.owner_id FROM "$table" t '
            'JOIN invoices i ON i.id = t.invoice_id '
            'JOIN businesses b ON b.id = i.business_id WHERE t.id = ?',
      _ => null,
    };
    if (sql == null) return null;
    final rows = await _db
        .customSelect(sql, variables: [Variable.withString(id)])
        .get();
    return rows.isEmpty ? null : rows.single.read<String>('owner_id');
  }

  Future<void> _push(RemoteStore remote, OutboxEntry entry) async {
    final table = entry.entityTable;
    if (table == 'stored_files') return _pushFile(remote, entry.entityId);
    if (!syncedTables.contains(table)) return; // Unknown: drop it.

    final row = await _currentRow(table, entry.entityId);
    if (row == null) return; // Row is gone; nothing to upload.
    await remote.upsert(table, toRemoteRow(row));
  }

  Future<void> _pushFile(RemoteStore remote, String fileId) async {
    final file = await (_db.select(
      _db.storedFiles,
    )..where((f) => f.id.equals(fileId))).getSingleOrNull();
    if (file == null || file.remotePath != null) return;
    final path = storagePathFor(file.businessId, file.id);
    await remote.uploadFile(path, file.bytes, file.mimeType);
    // Bookkeeping only: don't enqueue this write.
    await (_db.update(_db.storedFiles)..where((f) => f.id.equals(fileId)))
        .write(StoredFilesCompanion(remotePath: Value(path)));
  }

  Future<Map<String, Object?>?> _currentRow(String table, String id) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM "$table" WHERE id = ?',
          variables: [Variable.withString(id)],
        )
        .get();
    return rows.isEmpty ? null : rows.single.data;
  }

  /// New device / cleared browser: download everything the user owns.
  /// Returns true if a business was found and restored.
  Future<bool> restore(String ownerId) async {
    final remote = _remote;
    if (remote == null) return false;

    final businesses = await remote.selectWhere('businesses', 'owner_id', [
      ownerId,
    ]);
    if (businesses.isEmpty) return false;
    final businessIds = [for (final b in businesses) b['id'] as Object];

    final byTable = <String, List<Map<String, dynamic>>>{
      'businesses': businesses,
    };
    for (final table in [
      'customers',
      'products',
      'invoices',
      'activity_logs',
    ]) {
      byTable[table] = await remote.selectWhere(
        table,
        'business_id',
        businessIds,
      );
    }
    final invoiceIds = [
      for (final i in byTable['invoices']!) i['id'] as Object,
    ];
    for (final table in ['invoice_items', 'payments']) {
      byTable[table] = await remote.selectWhere(
        table,
        'invoice_id',
        invoiceIds,
      );
    }

    final photos = <({String businessId, String fileId})>[
      for (final b in businesses)
        for (final column in [
          'storefront_image_path',
          'certificate_image_path',
        ])
          if (b[column] case final String fileId)
            (businessId: b['id'] as String, fileId: fileId),
    ];
    final downloaded = <(String, String, Uint8List)>[];
    for (final photo in photos) {
      try {
        final path = storagePathFor(photo.businessId, photo.fileId);
        downloaded.add((
          photo.fileId,
          photo.businessId,
          await remote.downloadFile(path),
        ));
      } catch (_) {
        // A missing photo shouldn't stop the rest of the restore.
      }
    }

    await _db.transaction(() async {
      for (final table in syncedTables) {
        for (final row in byTable[table] ?? const []) {
          await _upsertLocal(table, row);
        }
      }
      for (final (fileId, businessId, bytes) in downloaded) {
        await _db
            .into(_db.storedFiles)
            .insertOnConflictUpdate(
              StoredFilesCompanion.insert(
                id: Value(fileId),
                businessId: businessId,
                mimeType: _sniffMime(bytes),
                bytes: bytes,
                remotePath: Value(storagePathFor(businessId, fileId)),
              ),
            );
      }
    });
    return true;
  }

  Future<void> _upsertLocal(
    String table,
    Map<String, dynamic> remoteRow,
  ) async {
    final info = _db.allTables.firstWhere((t) => t.actualTableName == table);
    final row = toLocalRow(remoteRow, info.$columns.map((c) => c.name));
    final columns = row.keys.toList();
    final quoted = columns.map((c) => '"$c"').join(', ');
    final updates = columns
        .where((c) => c != 'id')
        .map((c) => '"$c" = excluded."$c"')
        .join(', ');
    await _db.customStatement(
      'INSERT INTO "$table" ($quoted) '
      'VALUES (${List.filled(columns.length, '?').join(', ')}) '
      'ON CONFLICT(id) DO UPDATE SET $updates',
      row.values.toList(),
    );
  }

  static String _sniffMime(Uint8List bytes) {
    if (bytes.length > 3 && bytes[0] == 0x89 && bytes[1] == 0x50) {
      return 'image/png';
    }
    if (bytes.length > 11 && bytes[8] == 0x57 && bytes[9] == 0x45) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}

final syncEngineProvider = Provider<SyncEngine>(
  (ref) => SyncEngine(
    ref.watch(appDatabaseProvider),
    remote: ref.watch(remoteStoreProvider),
  ),
);
