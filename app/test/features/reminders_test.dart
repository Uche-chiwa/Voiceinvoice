import 'dart:ui';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/row_mapping.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/invoices/data/invoice_repository.dart';
import 'package:voice_invoice/features/reminders/data/reminder_repository.dart';
import 'package:voice_invoice/features/reminders/domain/customer_debt.dart';
import 'package:voice_invoice/l10n/gen/app_localizations.dart';

void main() {
  late AppDatabase db;
  late InvoiceRepository invoices;
  late BusinessRepository businesses;
  late ReminderRepository reminders;
  late Business business;
  late Customer ada;
  late Customer bola;
  final now = DateTime(2026, 10, 30, 15);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final sync = SyncEngine(db);
    final log = ActivityLogger(db, sync);
    businesses = BusinessRepository(db, sync, log);
    business = await businesses.create(
      ownerId: 'u1',
      name: 'Mama Nkechi Provisions',
      phone: '+2348031234567',
      invoicePrefix: 'MNP',
    );
    final customers = CustomerRepository(db, sync, log);
    ada = await customers.create(
      businessId: business.id,
      name: 'Ada Obi',
      phone: '+2348090000000',
    );
    bola = await customers.create(businessId: business.id, name: 'Bola Ade');
    invoices = InvoiceRepository(db, sync, log);
    reminders = ReminderRepository(db, log);
  });
  tearDown(() => db.close());

  /// An unpaid invoice of [naira] for [customer] (or a walk-in), dated [when].
  Future<void> owe(DateTime when, int naira, {Customer? customer}) async {
    final draft = await invoices.startDraft(business.id);
    if (customer != null) await invoices.setCustomer(draft.id, customer.id);
    await invoices.addItem(
      draft.id,
      description: 'Rice',
      quantity: 1,
      unitPrice: Money.fromNaira(naira),
    );
    await invoices.generate(draft.id);
    await (db.update(db.invoices)..where((i) => i.id.equals(draft.id))).write(
      InvoicesCompanion(issuedAt: Value(when.toUtc())),
    );
  }

  Future<List<CustomerDebt>> debts() async => groupByCustomer(
    await invoices.watchUnpaid(business.id).first,
    await reminders.watchLastReminded(business.id).first,
  );

  test(
    'groups unpaid invoices by customer, biggest first; walk-ins last',
    () async {
      await owe(DateTime(2026, 10, 21), 20000, customer: ada); // 9 days
      await owe(DateTime(2026, 10, 28), 10000, customer: ada);
      await owe(DateTime(2026, 10, 29), 50000, customer: bola);
      await owe(DateTime(2026, 10, 30), 5000); // walk-in

      final list = await debts();
      expect(list.map((d) => d.customer?.name), ['Bola Ade', 'Ada Obi', null]);
      final adas = list[1];
      expect(adas.total, Money.fromNaira(30000));
      expect(adas.invoices, hasLength(2));
      expect(adas.daysOwed(now), 9);
      expect(adas.isOverdue(now), isTrue);
      expect(adas.needsNudge(now), isTrue);
      expect(list[0].isOverdue(now), isFalse); // Bola: 1 day
      expect(list[2].canRemind, isFalse); // walk-ins can't be reminded
    },
  );

  test('a reminder is recorded, and quiets the nudge for a few days', () async {
    await owe(DateTime(2026, 10, 21), 20000, customer: ada);
    await reminders.recordSent(business.id, (await debts()).single);

    final adas = (await debts()).single;
    expect(adas.lastReminded, isNotNull);
    // Reminded "today" (the real clock) → no nudge until 3 days later.
    final today = DateTime.now();
    expect(adas.daysSinceReminded(today), 0);
    expect(adas.needsNudge(today), isFalse);
    expect(adas.needsNudge(today.add(const Duration(days: 3))), isTrue);
  });

  test('the message says what, which invoices, and how to pay', () async {
    await owe(DateTime(2026, 10, 21), 20000, customer: ada);
    final withBank = await businesses.update(
      business.id,
      const BusinessesCompanion(
        bankName: Value('GTBank'),
        accountNumber: Value('0123456789'),
      ),
    );
    final adas = (await debts()).single;
    final number = adas.invoices.single.invoice.invoiceNumber;

    expect(
      reminderMessage(
        l10n: lookupAppLocalizations(const Locale('en')),
        debt: adas,
        business: withBank,
      ),
      'Hello Ada, this is Mama Nkechi Provisions. A friendly reminder that '
      'you still owe ₦20,000 for invoice $number (21 Oct 2026). You can pay '
      'by transfer to GTBank 0123456789 (Mama Nkechi Provisions). Thank you!',
    );
    expect(
      reminderMessage(
        l10n: lookupAppLocalizations(const Locale('pcm')),
        debt: adas,
        business: business, // no bank details: no payment line
      ),
      'Good day Ada, na Mama Nkechi Provisions dey talk. Abeg remember say '
      'you still dey owe ₦20,000 for invoice $number (21 Oct 2026). '
      'Thank you o!',
    );
  });

  test('several invoices are listed by number', () async {
    await owe(DateTime(2026, 10, 21), 20000, customer: ada);
    await owe(DateTime(2026, 10, 25), 10000, customer: ada);
    final adas = (await debts()).single;
    final message = reminderMessage(
      l10n: lookupAppLocalizations(const Locale('en')),
      debt: adas,
      business: business,
    );
    expect(message, contains('₦30,000 for 2 invoices (MNP-'));
  });

  test('bank details are only sent to the server once filled in', () {
    final remote = toRemoteRow({
      'id': 'b1',
      'name': 'Shop',
      'bank_name': null,
      'account_number': null,
      'account_name': null,
      'address': null,
    });
    // A server without the new columns still accepts this row.
    expect(remote.containsKey('bank_name'), isFalse);
    expect(remote.containsKey('account_number'), isFalse);
    // Other empty fields are still sent (to clear them).
    expect(remote.containsKey('address'), isTrue);
    expect(
      toRemoteRow({'id': 'b1', 'bank_name': 'GTBank'})['bank_name'],
      'GTBank',
    );
  });
}
