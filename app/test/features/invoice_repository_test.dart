import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/core/utils/payment_status.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/invoices/data/invoice_repository.dart';
import 'package:voice_invoice/features/products/data/product_repository.dart';

void main() {
  late AppDatabase db;
  late InvoiceRepository invoices;
  late ProductRepository products;
  late Business business;
  late Product rice;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final sync = SyncEngine(db);
    final log = ActivityLogger(db, sync);
    business = await BusinessRepository(db, sync, log).create(
      ownerId: 'u1',
      name: 'Mama Nkechi Provisions',
      phone: '+2348031234567',
      invoicePrefix: 'MNP',
    );
    products = ProductRepository(db, sync, log);
    rice = await products.create(
      businessId: business.id,
      name: 'Rice',
      defaultPrice: Money.fromNaira(20000),
      unit: 'bag',
      stockQuantity: 30,
    );
    invoices = InvoiceRepository(db, sync, log);
  });
  tearDown(() => db.close());

  Future<double?> riceStock() async => (await (db.select(
    db.products,
  )..where((p) => p.id.equals(rice.id))).getSingle()).stockQuantity;

  Future<void> addRice(String invoiceId, double qty) => invoices.addItem(
    invoiceId,
    description: 'Rice',
    quantity: qty,
    unitPrice: Money.fromNaira(20000),
    unit: 'bag',
    productId: rice.id,
  );

  test('a new draft is for the Walk-in Customer', () async {
    final draft = await invoices.startDraft(business.id);
    final customer = await (db.select(
      db.customers,
    )..where((c) => c.id.equals(draft.customerId!))).getSingle();
    expect(customer.isWalkIn, isTrue);
    expect(draft.status, InvoiceStatus.draft);
    expect(draft.invoiceNumber, isNull);
  });

  test('an empty draft is reused instead of piling up', () async {
    final first = await invoices.startDraft(business.id);
    expect((await invoices.startDraft(business.id)).id, first.id);

    await addRice(first.id, 1);
    expect((await invoices.startDraft(business.id)).id, isNot(first.id));
  });

  test('quick-adding the same product increases its quantity', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 1);
    await addRice(draft.id, 2);
    final items = await invoices.watchItems(draft.id).first;
    expect(items.single.quantity, 3);
  });

  test('totals update as items are added, edited and removed', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 3);
    await invoices.addItem(
      draft.id,
      description: 'Pure water',
      quantity: 2,
      unitPrice: Money.fromNaira(500),
      unit: 'bag',
    );
    var invoice = (await invoices.watchInvoice(draft.id).first)!;
    expect(invoice.totalKobo, Money.fromNaira(61000).kobo);

    final water = (await invoices.watchItems(draft.id).first).last;
    await invoices.updateItem(
      water.id,
      description: 'Pure water',
      quantity: 4,
      unitPrice: Money.fromNaira(500),
    );
    invoice = (await invoices.watchInvoice(draft.id).first)!;
    expect(invoice.totalKobo, Money.fromNaira(62000).kobo);

    await invoices.removeItem(water.id);
    invoice = (await invoices.watchInvoice(draft.id).first)!;
    expect(invoice.totalKobo, Money.fromNaira(60000).kobo);
  });

  test('generating needs at least one item', () async {
    final draft = await invoices.startDraft(business.id);
    expect(
      () => invoices.generate(draft.id),
      throwsA(isA<EmptyInvoiceException>()),
    );
  });

  test('generate numbers invoices in order and keeps the number', () async {
    final year = DateTime.now().year;
    final a = await invoices.startDraft(business.id);
    await addRice(a.id, 1);
    final first = await invoices.generate(a.id);
    expect(first.invoiceNumber, 'MNP-$year-0001');
    expect(first.status, InvoiceStatus.generated);
    expect(first.issuedAt, isNotNull);

    final b = await invoices.startDraft(business.id);
    await addRice(b.id, 1);
    expect((await invoices.generate(b.id)).invoiceNumber, 'MNP-$year-0002');

    // Editing and saving again keeps the number.
    await addRice(a.id, 1);
    final again = await invoices.generate(a.id);
    expect(again.invoiceNumber, 'MNP-$year-0001');
    expect(again.totalKobo, Money.fromNaira(40000).kobo);
  });

  test('stock moves only by what changed', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 3);
    expect(await riceStock(), 30); // Drafts don't touch stock.

    await invoices.generate(draft.id);
    expect(await riceStock(), 27);

    await invoices.generate(draft.id); // No changes: no double count.
    expect(await riceStock(), 27);

    final item = (await invoices.watchItems(draft.id).first).single;
    await invoices.updateItem(
      item.id,
      description: 'Rice',
      quantity: 5,
      unitPrice: Money.fromNaira(20000),
    );
    await invoices.generate(draft.id);
    expect(await riceStock(), 25);

    // Removing the item gives its stock back (another item keeps the
    // invoice non-empty).
    await invoices.addItem(
      draft.id,
      description: 'Bag',
      quantity: 1,
      unitPrice: Money.fromNaira(100),
    );
    await invoices.removeItem(item.id);
    await invoices.generate(draft.id);
    expect(await riceStock(), 30);
  });

  test('stock never goes below zero', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 40);
    await invoices.generate(draft.id);
    expect(await riceStock(), 0);
  });

  test('today’s sales and money owed come from issued invoices', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 2);
    expect(
      await invoices.watchSalesOn(business.id, DateTime.now()).first,
      Money.zero,
    );

    await invoices.generate(draft.id);
    expect(
      await invoices.watchSalesOn(business.id, DateTime.now()).first,
      Money.fromNaira(40000),
    );
    expect(
      await invoices.watchOutstanding(business.id).first,
      Money.fromNaira(40000),
    );
    expect(
      await invoices
          .watchSalesOn(
            business.id,
            DateTime.now().subtract(const Duration(days: 1)),
          )
          .first,
      Money.zero,
    );

    await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            invoiceId: draft.id,
            amountKobo: Money.fromNaira(15000).kobo,
            method: PaymentMethod.cash,
            paidAt: DateTime.now().toUtc(),
          ),
        );
    expect(
      await invoices.watchOutstanding(business.id).first,
      Money.fromNaira(25000),
    );
  });

  test(
    'drafts with items are "unfinished"; recent lists issued only',
    () async {
      final draft = await invoices.startDraft(business.id);
      expect(await invoices.watchUnfinished(business.id).first, isEmpty);

      final ada = await CustomerRepository(
        db,
        SyncEngine(db),
        ActivityLogger(db, SyncEngine(db)),
      ).create(businessId: business.id, name: 'Ada Obi');
      await invoices.setCustomer(draft.id, ada.id);
      await addRice(draft.id, 1);

      final unfinished = await invoices.watchUnfinished(business.id).first;
      expect(unfinished.single.customer?.name, 'Ada Obi');
      expect(await invoices.watchRecent(business.id).first, isEmpty);

      await invoices.generate(draft.id);
      expect(await invoices.watchUnfinished(business.id).first, isEmpty);
      final recent = await invoices.watchRecent(business.id).first;
      expect(recent.single.invoice.status, InvoiceStatus.generated);
    },
  );

  test('marking shared moves a generated invoice to "shared"', () async {
    final draft = await invoices.startDraft(business.id);
    await addRice(draft.id, 1);
    await invoices.generate(draft.id);
    await invoices.markShared(draft.id);
    final invoice = (await invoices.watchInvoice(draft.id).first)!;
    expect(invoice.status, InvoiceStatus.shared);
  });

  group('dashboard stats', () {
    // Issue an invoice and pretend it happened at [when].
    Future<String> issueAt(DateTime when, double bags) async {
      final draft = await invoices.startDraft(business.id);
      await addRice(draft.id, bags);
      await invoices.generate(draft.id);
      await (db.update(db.invoices)..where((i) => i.id.equals(draft.id))).write(
        InvoicesCompanion(issuedAt: Value(when.toUtc())),
      );
      return draft.id;
    }

    final now = DateTime(2026, 10, 19, 15);

    test('compares today with yesterday and keeps 7 days', () async {
      await issueAt(DateTime(2026, 10, 18, 10), 1); // yesterday: 20k
      await issueAt(DateTime(2026, 10, 19, 9), 3); // today: 60k
      await issueAt(DateTime(2026, 10, 10, 9), 5); // too old for the chart

      final stats = await invoices.dashboardStats(business.id, now);
      expect(stats.salesByDay, hasLength(7));
      expect(stats.today, Money.fromNaira(60000));
      expect(stats.yesterday, Money.fromNaira(20000));
      expect(stats.salesByDay.first, Money.zero);
    });

    test('money owed now vs at the start of today', () async {
      final old = await issueAt(DateTime(2026, 10, 18, 10), 2); // 40k owed
      await issueAt(DateTime(2026, 10, 19, 9), 1); // +20k today
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              invoiceId: old,
              amountKobo: Money.fromNaira(30000).kobo,
              method: PaymentMethod.cash,
              paidAt: DateTime(2026, 10, 19, 11).toUtc(), // paid today
            ),
          );
      final stats = await invoices.dashboardStats(business.id, now);
      expect(stats.owedAtStartOfToday, Money.fromNaira(40000));
      expect(stats.owedNow, Money.fromNaira(30000)); // 40 + 20 - 30
    });
  });
}
