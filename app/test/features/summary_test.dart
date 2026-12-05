import 'dart:ui';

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
import 'package:voice_invoice/features/summary/data/summary_repository.dart';
import 'package:voice_invoice/features/summary/domain/daily_facts.dart';
import 'package:voice_invoice/l10n/gen/app_localizations.dart';

void main() {
  late AppDatabase db;
  late InvoiceRepository invoices;
  late SummaryRepository summaries;
  late Business business;
  late Product rice;
  late Customer ada;
  final now = DateTime(2026, 10, 19, 15);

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
    final products = ProductRepository(db, sync, log);
    rice = await products.create(
      businessId: business.id,
      name: 'Rice',
      defaultPrice: Money.fromNaira(20000),
      unit: 'bag',
      stockQuantity: 30,
    );
    await products.create(
      businessId: business.id,
      name: 'Milk',
      defaultPrice: Money.fromNaira(500),
      unit: 'tin',
      stockQuantity: 3,
    );
    ada = await CustomerRepository(
      db,
      sync,
      log,
    ).create(businessId: business.id, name: 'Ada Obi');
    invoices = InvoiceRepository(db, sync, log);
    summaries = SummaryRepository(db, invoices);
  });
  tearDown(() => db.close());

  /// Issues [bags] of rice (for [customer], or a walk-in) dated [when].
  Future<String> issueAt(
    DateTime when,
    double bags, {
    Customer? customer,
  }) async {
    final draft = await invoices.startDraft(business.id);
    if (customer != null) await invoices.setCustomer(draft.id, customer.id);
    await invoices.addItem(
      draft.id,
      description: 'Rice',
      quantity: bags,
      unitPrice: Money.fromNaira(20000),
      unit: 'bag',
      productId: rice.id,
    );
    await invoices.generate(draft.id);
    await (db.update(db.invoices)..where((i) => i.id.equals(draft.id))).write(
      InvoicesCompanion(issuedAt: Value(when.toUtc())),
    );
    return draft.id;
  }

  Future<void> seed() async {
    final adas = await issueAt(DateTime(2026, 10, 16, 10), 2, customer: ada);
    await issueAt(DateTime(2026, 10, 18, 10), 1); // yesterday, walk-in
    await issueAt(DateTime(2026, 10, 19, 9), 3); // today, walk-in
    await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            invoiceId: adas,
            amountKobo: Money.fromNaira(10000).kobo,
            method: PaymentMethod.cash,
            paidAt: DateTime(2026, 10, 19, 11).toUtc(),
          ),
        );
  }

  test("works out the day's figures from the records", () async {
    await seed();
    final f = await summaries.dailyFacts(business.id, now);

    expect(f.salesToday, Money.fromNaira(60000));
    expect(f.invoicesToday, 1);
    expect(f.salesYesterday, Money.fromNaira(20000));
    expect(f.paidToday, Money.fromNaira(10000));
    expect(f.owedNow, Money.fromNaira(110000)); // 40 + 20 + 60 - 10

    // Walk-ins can't be chased, so only Ada is listed.
    expect(f.topDebtors.single.name, 'Ada Obi');
    expect(f.topDebtors.single.balance, Money.fromNaira(30000));
    expect(f.topDebtors.single.days, 3);

    expect(f.bestSellers.single.name, 'Rice');
    expect(f.bestSellers.single.quantity, 6);
    expect(f.bestSellers.single.revenue, Money.fromNaira(120000));

    expect(f.lowStock.single.name, 'Milk');
    expect(f.lowStock.single.quantityLabel, '3 tin');
    expect(f.isQuiet, isFalse);
  });

  test(
    'the on-device summary reads like a person, in English and Pidgin',
    () async {
      await seed();
      final f = await summaries.dailyFacts(business.id, now);

      expect(localSummary(f, lookupAppLocalizations(const Locale('en'))), [
        'You sold ₦60,000 today from 1 invoice.',
        "That's ₦40,000 more than yesterday.",
        '₦10,000 came in from customers today.',
        'Customers owe you ₦110,000 in total.',
        'Ada Obi owes the most: ₦30,000, for 3 days.',
        'Your best seller this week is Rice (6 bag).',
        'Milk is running low: 3 tin left.',
      ]);
      expect(
        localSummary(f, lookupAppLocalizations(const Locale('pcm'))).first,
        'You don sell ₦60,000 today for 1 invoice.',
      );
    },
  );

  test('a new shop: quiet, with a nudge to start', () async {
    final f = await summaries.dailyFacts(business.id, now);
    expect(f.isQuiet, isTrue);
    expect(localSummary(f, lookupAppLocalizations(const Locale('en'))), [
      'No sales yet today.',
      'Milk is running low: 3 tin left.',
      'Tap Speak to make your first invoice of the day.',
    ]);
  });

  test('the fingerprint changes when a figure does', () async {
    await seed();
    final before = (await summaries.dailyFacts(business.id, now)).fingerprint;
    expect((await summaries.dailyFacts(business.id, now)).fingerprint, before);
    await issueAt(DateTime(2026, 10, 19, 12), 1);
    expect(
      (await summaries.dailyFacts(business.id, now)).fingerprint,
      isNot(before),
    );
  });
}
