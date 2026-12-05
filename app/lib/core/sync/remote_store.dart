import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// The server side of sync. An interface so tests can use an in-memory
/// fake instead of Supabase.
abstract interface class RemoteStore {
  Future<void> upsert(String table, Map<String, Object?> row);
  Future<List<Map<String, dynamic>>> selectWhere(
    String table,
    String column,
    List<Object> values,
  );
  Future<void> uploadFile(String path, Uint8List bytes, String mimeType);
  Future<Uint8List> downloadFile(String path);
}

/// Private bucket created by supabase/migrations/20261016000000_*.sql.
const businessFilesBucket = 'business-files';

/// `<business_id>/<file_id>` — the storage policy keys off the folder.
String storagePathFor(String businessId, String fileId) =>
    '$businessId/$fileId';

class SupabaseRemoteStore implements RemoteStore {
  SupabaseRemoteStore(this._client);

  final SupabaseClient _client;

  @override
  Future<void> upsert(String table, Map<String, Object?> row) =>
      _client.from(table).upsert(row);

  @override
  Future<List<Map<String, dynamic>>> selectWhere(
    String table,
    String column,
    List<Object> values,
  ) async {
    if (values.isEmpty) return const [];
    return _client.from(table).select().inFilter(column, values);
  }

  @override
  Future<void> uploadFile(String path, Uint8List bytes, String mimeType) =>
      _client.storage
          .from(businessFilesBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: true),
          );

  @override
  Future<Uint8List> downloadFile(String path) =>
      _client.storage.from(businessFilesBucket).download(path);
}

/// Null until Supabase is configured (no env.json).
final remoteStoreProvider = Provider<RemoteStore?>(
  (ref) =>
      Env.hasSupabase ? SupabaseRemoteStore(Supabase.instance.client) : null,
);
