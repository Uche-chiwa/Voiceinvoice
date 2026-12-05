import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../sync/sync_engine.dart';

/// Images kept in the local database so they display offline. The outbox
/// entry carries metadata only; the SyncEngine uploads the bytes to
/// Supabase Storage.
class StoredFileRepository {
  StoredFileRepository(this._db, this._sync);

  final AppDatabase _db;
  final SyncEngine _sync;

  Future<StoredFile> save({
    required String businessId,
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _db.transaction(() async {
      final file = await _db
          .into(_db.storedFiles)
          .insertReturning(
            StoredFilesCompanion.insert(
              businessId: businessId,
              mimeType: mimeType,
              bytes: bytes,
            ),
          );
      await _sync.enqueueRow('stored_files', file.id, {
        'id': file.id,
        'businessId': file.businessId,
        'mimeType': file.mimeType,
      });
      return file;
    });
  }

  Future<Uint8List?> bytesOf(String id) async {
    final file = await (_db.select(
      _db.storedFiles,
    )..where((f) => f.id.equals(id))).getSingleOrNull();
    return file?.bytes;
  }
}

final storedFileRepositoryProvider = Provider<StoredFileRepository>(
  (ref) => StoredFileRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(syncEngineProvider),
  ),
);

final storedFileBytesProvider = FutureProvider.family<Uint8List?, String>(
  (ref, id) => ref.watch(storedFileRepositoryProvider).bytesOf(id),
);
