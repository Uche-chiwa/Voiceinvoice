import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/core/utils/payment_status.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/invoices/data/invoice_repository.dart';
import 'package:voice_invoice/features/payments/data/payment_repository.dart';

void main() {
  late AppDatabase db;
  late InvoiceRepository invoices;
  late PaymentRepository payments;
  late Business business;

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
    invoices = InvoiceRepository(db, sync, log);
    payments = PaymentRepository(db, sync, log);
  });
  tearDown(() => db.close());

  /// An issued ₦60,000 invoice.
  Future<String> issue() async {
    final draft = await invoices.startDraft(business.id);
    await invoices.addItem(
      draft.id,
      description: 'Rice',
      quantity: 3,
      unitPrice: Money.fromNaira(20000),
    );
    await invoices.generate(draft.id);
    return draft.id;
  }

  Future<PaymentSummary> summaryOf(String invoiceId) async {
    final invoice = (await invoices.watchInvoice(invoiceId).first)!;
    return summarizePayments(
      Money(invoice.totalKobo),
      await payments.watchPayments(invoiceId).first,
    );
  }

  test('part-payment, then the rest: unpaid → partly paid → paid', () async {
    final id = await issue();
    expect((await summaryOf(id)).status, PaymentStatus.unpaid);

    await payments.record(
      id,
      amount: Money.fromNaira(20000),
      method: PaymentMethod.cash,
    );
    var s = await summaryOf(id);
    expect(s.status, PaymentStatus.partiallyPaid);
    expect(s.paid, Money.fromNaira(20000));
    expect(s.balance, Money.fromNaira(40000));

    await payments.record(
      id,
      amount: Money.fromNaira(40000),
      method: PaymentMethod.bankTransfer,
      note: 'GTB',
    );
    s = await summaryOf(id);
    expect(s.status, PaymentStatus.paid);
    expect(s.balance, Money.zero);

    final list = await payments.watchPayments(id).first;
    expect(list.map((p) => p.method), [
      PaymentMethod.cash,
      PaymentMethod.bankTransfer,
    ]);
    expect(list.last.note, 'GTB');
  });

  test('paying more than the balance is refused', () async {
    final id = await issue();
    await payments.record(
      id,
      amount: Money.fromNaira(50000),
      method: PaymentMethod.pos,
    );
    await expectLater(
      payments.record(
        id,
        amount: Money.fromNaira(20000),
        method: PaymentMethod.pos,
      ),
      throwsA(
        isA<OverpaymentException>().having(
          (e) => e.balance,
          'balance',
          Money.fromNaira(10000),
        ),
      ),
    );
    expect((await summaryOf(id)).paid, Money.fromNaira(50000));
  });

  test('zero or negative amounts are refused', () async {
    final id = await issue();
    await expectLater(
      payments.record(id, amount: Money.zero, method: PaymentMethod.cash),
      throwsArgumentError,
    );
  });

  test('removing a mistaken payment restores the balance', () async {
    final id = await issue();
    final p = await payments.record(
      id,
      amount: Money.fromNaira(60000),
      method: PaymentMethod.mobileMoney,
    );
    expect((await summaryOf(id)).status, PaymentStatus.paid);
    await payments.remove(p.id);
    final s = await summaryOf(id);
    expect(s.status, PaymentStatus.unpaid);
    expect(s.balance, Money.fromNaira(60000));
  });

  test('"who owes you" lists unpaid and part-paid, oldest first', () async {
    final first = await issue();
    final second = await issue();
    final third = await issue();
    await payments.record(
      second,
      amount: Money.fromNaira(10000),
      method: PaymentMethod.cash,
    );
    await payments.record(
      third,
      amount: Money.fromNaira(60000),
      method: PaymentMethod.cash,
    );

    final owed = await invoices.watchUnpaid(business.id).first;
    expect(owed.map((s) => s.invoice.id), [first, second]);
    expect(owed.last.balance, Money.fromNaira(50000));
    expect(owed.last.paymentStatus, PaymentStatus.partiallyPaid);
  });

  test('recent invoices refresh when a payment is recorded', () async {
    final id = await issue();
    final updates = invoices
        .watchRecent(business.id)
        .map((list) => list.single.paymentStatus);
    final seen = <PaymentStatus>[];
    final sub = updates.listen(seen.add);
    await pumpEventQueue();
    await payments.record(
      id,
      amount: Money.fromNaira(60000),
      method: PaymentMethod.cash,
    );
    await pumpEventQueue();
    // Closing the screen must stop the stream promptly (this used to hang).
    await sub.cancel().timeout(const Duration(seconds: 2));
    expect(seen.first, PaymentStatus.unpaid);
    expect(seen.last, PaymentStatus.paid);
  });

  test('dashboard figures refresh on payment and stop cleanly', () async {
    final id = await issue();
    final owed = <Money>[];
    final sub = invoices
        .watchDashboardStats(business.id)
        .listen((s) => owed.add(s.owedNow));
    await pumpEventQueue();
    await payments.record(
      id,
      amount: Money.fromNaira(15000),
      method: PaymentMethod.cash,
    );
    await pumpEventQueue();
    await sub.cancel().timeout(const Duration(seconds: 2));
    expect(owed.first, Money.fromNaira(60000));
    expect(owed.last, Money.fromNaira(45000));
  });
}
