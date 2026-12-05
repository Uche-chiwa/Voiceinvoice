import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../utils/payment_status.dart';

/// New client-side UUID. Public because drift copies `clientDefault`
/// expressions into the generated file.
String newId() => const Uuid().v4();

/// Lifecycle of an invoice. A draft is an invoice row with status `draft`
/// (the spec's separate InvoiceDraft entity is merged into Invoice).
enum InvoiceStatus { draft, generated, shared, archived }

enum ItemSource { manual, voice }

enum OutboxOperation { upsert, delete }

/// Columns shared by every synced entity: UUID key, timestamps, soft delete.
mixin SyncedColumns on Table {
  TextColumn get id => text().clientDefault(newId)();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('Business')
class Businesses extends Table with SyncedColumns {
  TextColumn get ownerId => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get invoicePrefix => text()();
  TextColumn get logoPath => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get registrationNumber => text().nullable()();

  /// [StoredFiles] id; doubles as the business profile picture.
  TextColumn get storefrontImagePath => text().nullable()();

  /// [StoredFiles] id of the certificate of ownership, for verification.
  TextColumn get certificateImagePath => text().nullable()();

  /// How customers pay by transfer; printed on debt reminders.
  TextColumn get bankName => text().nullable()();
  TextColumn get accountNumber => text().nullable()();
  TextColumn get accountName => text().nullable()();
}

@TableIndex(name: 'customers_business_idx', columns: {#businessId})
@TableIndex(name: 'customers_phone_idx', columns: {#businessId, #phone})
class Customers extends Table with SyncedColumns {
  TextColumn get businessId => text().references(Businesses, #id)();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get referenceNumber => text().nullable()();
  BoolColumn get isWalkIn => boolean().withDefault(const Constant(false))();
}

@TableIndex(name: 'products_business_idx', columns: {#businessId})
@TableIndex(name: 'products_name_idx', columns: {#businessId, #name})
class Products extends Table with SyncedColumns {
  TextColumn get businessId => text().references(Businesses, #id)();
  TextColumn get name => text()();
  IntColumn get defaultPriceKobo => integer()();
  TextColumn get unit => text().nullable()();

  /// How many units are in stock; null when the trader doesn't track it.
  RealColumn get stockQuantity => real().nullable()();
}

@TableIndex(name: 'invoices_business_idx', columns: {#businessId})
@TableIndex(name: 'invoices_customer_idx', columns: {#customerId})
@TableIndex(
  name: 'invoices_number_idx',
  columns: {#businessId, #invoiceNumber},
  unique: true,
)
class Invoices extends Table with SyncedColumns {
  TextColumn get businessId => text().references(Businesses, #id)();
  TextColumn get customerId => text().nullable().references(Customers, #id)();

  /// Null while draft; assigned when the invoice is first generated and
  /// preserved on regeneration.
  TextColumn get invoiceNumber => text().nullable()();
  TextColumn get status => textEnum<InvoiceStatus>().withDefault(
    Constant(InvoiceStatus.draft.name),
  )();

  /// Cached sum of items, kept in sync on write for fast dashboard queries.
  IntColumn get totalKobo => integer().withDefault(const Constant(0))();
  DateTimeColumn get issuedAt => dateTime().nullable()();
  TextColumn get pdfPath => text().nullable()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
}

@TableIndex(name: 'invoice_items_invoice_idx', columns: {#invoiceId})
@TableIndex(name: 'invoice_items_product_idx', columns: {#productId})
class InvoiceItems extends Table with SyncedColumns {
  TextColumn get invoiceId => text().references(Invoices, #id)();
  TextColumn get productId => text().nullable().references(Products, #id)();
  TextColumn get description => text()();
  RealColumn get quantity => real()();
  TextColumn get unit => text().nullable()();
  IntColumn get unitPriceKobo => integer()();
  IntColumn get position => integer()();
  TextColumn get source =>
      textEnum<ItemSource>().withDefault(Constant(ItemSource.manual.name))();

  /// Parser confidence (0–1) for voice items; null for manual items.
  RealColumn get confidence => real().nullable()();

  /// Quantity already taken off the product's stock at the last
  /// generation, so regenerating after an edit only applies the difference.
  /// Device-only bookkeeping (not synced).
  RealColumn get stockApplied => real().nullable()();
}

@TableIndex(name: 'payments_invoice_idx', columns: {#invoiceId})
class Payments extends Table with SyncedColumns {
  TextColumn get invoiceId => text().references(Invoices, #id)();
  IntColumn get amountKobo => integer()();
  TextColumn get method => textEnum<PaymentMethod>()();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get note => text().nullable()();
}

@TableIndex(name: 'activity_logs_business_idx', columns: {#businessId})
class ActivityLogs extends Table with SyncedColumns {
  TextColumn get businessId => text().references(Businesses, #id)();

  /// e.g. invoice_generated, payment_updated (see ActivityType).
  TextColumn get type => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();

  /// Optional JSON payload for future AI analysis.
  TextColumn get payload => text().nullable()();
}

/// Images kept on the device (storefront, certificate). Uploaded to Supabase
/// Storage by the SyncEngine; bytes stay here for offline display.
class StoredFiles extends Table with SyncedColumns {
  TextColumn get businessId => text().references(Businesses, #id)();
  TextColumn get mimeType => text()();
  BlobColumn get bytes => blob()();

  /// Supabase Storage object path once uploaded.
  TextColumn get remotePath => text().nullable()();
}

/// Local queue of pending changes, drained by the SyncEngine when online.
@DataClassName('OutboxEntry')
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityTable => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => textEnum<OutboxOperation>()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}
