import 'dart:convert';

/// Converts rows between the device database (drift/SQLite) and Supabase
/// (Postgres via PostgREST).
///
/// Local rows are read raw (`SELECT *`), so keys are already snake_case.
/// What differs is value encoding:
/// - timestamps: SQLite stores unix **seconds**; Postgres wants ISO 8601.
/// - booleans: SQLite stores 0/1; Postgres wants true/false.
/// - JSON payloads: SQLite stores text; Postgres stores jsonb.

/// Tables the SyncEngine mirrors to Postgres, parents before children.
const syncedTables = [
  'businesses',
  'customers',
  'products',
  'invoices',
  'invoice_items',
  'payments',
  'activity_logs',
];

const _booleanColumns = {'is_walk_in'};
const _jsonColumns = {'payload'};

/// Local-only bookkeeping columns that don't exist in Postgres.
const _localOnlyColumns = {'remote_path', 'bytes', 'stock_applied'};

/// Columns added after launch (migration 20261030000000_payment_details).
/// Sent only once filled in, so a server that hasn't run the migration yet
/// still accepts every business that hasn't used them.
const _sentOnlyWhenSet = {'bank_name', 'account_number', 'account_name'};

bool _isTimestamp(String column) => column.endsWith('_at');

Map<String, Object?> toRemoteRow(Map<String, Object?> local) {
  final remote = <String, Object?>{};
  local.forEach((column, value) {
    if (_localOnlyColumns.contains(column)) return;
    if (value == null && _sentOnlyWhenSet.contains(column)) return;
    remote[column] = switch (value) {
      null => null,
      int seconds when _isTimestamp(column) =>
        DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000,
          isUtc: true,
        ).toIso8601String(),
      int flag when _booleanColumns.contains(column) => flag != 0,
      String text when _jsonColumns.contains(column) => jsonDecode(text),
      _ => value,
    };
  });
  return remote;
}

/// [localColumns] are the columns the device table has; anything else
/// Postgres returns is dropped.
Map<String, Object?> toLocalRow(
  Map<String, dynamic> remote,
  Iterable<String> localColumns,
) {
  final local = <String, Object?>{};
  for (final column in localColumns) {
    if (!remote.containsKey(column)) continue;
    final value = remote[column];
    local[column] = switch (value) {
      null => null,
      String iso when _isTimestamp(column) =>
        DateTime.parse(iso).millisecondsSinceEpoch ~/ 1000,
      bool flag => flag ? 1 : 0,
      Map<String, dynamic>() ||
      List<dynamic>() when _jsonColumns.contains(column) => jsonEncode(value),
      _ => value,
    };
  }
  return local;
}
