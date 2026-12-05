import 'dart:convert';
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
import 'package:voice_invoice/features/reports/data/report_repository.dart';
import 'package:voice_invoice/features/reports/document/report_csv.dart';
import 'package:voice_invoice/features/reports/document/report_labels.dart';
import 'package:voice_invoice/features/reports/domain/report.dart';
import 'package:voice_invoice/l10n/gen/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('report periods', () {
    // Wednesday 11 November 2026.
    final wednesday = DateTime(2026, 11, 11, 15);

    test('this week runs from Monday to the end of today', () {
      final p = ReportPeriod.of(PeriodKind.thisWeek, wednesday);
      expect(p.start, DateTime(2026, 11, 9));
      expect(p.end, DateTime(2026, 11, 12));
      expect(p.days, 3);
      // Compared with the same three days last week.
      expect(p.previous.start, DateTime(2026, 11, 2));
      expect(p.previous.end, DateTime(2026, 11, 5));
    });

    test('last week is Monday to Sunday', () {
      final p = ReportPeriod.of(PeriodKind.lastWeek, wednesday);
      expect(p.start, DateTime(2026, 11, 2));
      expect(p.lastDay, DateTime(2026, 11, 8));
      expect(periodRange(p), 'Mon 2 Nov – Sun 8 Nov');
    });

    test('this month so far is compared with the same days last month', () {
      final p = ReportPeriod.of(PeriodKind.thisMonth, wednesday);
      expect(p.start, DateTime(2026, 11, 1));
      expect(p.days, 11);
      expect(p.previous.start, DateTime(2026, 10, 1));
      expect(p.previous.end, DateTime(2026, 10, 12));
    });

    test('a long month never compares past the shorter month before', () {
      final p = ReportPeriod.of(PeriodKind.thisMonth, DateTime(2027, 3, 31));
      expect(p.previous.start, DateTime(2027, 2, 1));
      expect(p.previous.end, DateTime(2027, 3, 1));
    });

    test('last month is the whole calendar month', () {
      final p = ReportPeriod.of(PeriodKind.lastMonth, wednesday);
      expect(p.start, DateTime(2026, 10, 1));
      expect(p.end, DateTime(2026, 11, 1));
      expect(p.previous.start, DateTime(2026, 9, 1));
      expect(p.previous.end, DateTime(2026, 10, 1));
    });

    test('picked dates include both days, in either order', () {
      final p = ReportPeriod.custom(
        DateTime(2026, 11, 20),
        DateTime(2026, 11, 10, 18),
      );
      expect(p.start, DateTime(2026, 11, 10));
      expect(p.lastDay, DateTime(2026, 11, 20));
      expect(p.days, 11);
      expect(p.previous.start, DateTime(2026, 10, 30));
      expect(p.previous.end, DateTime(2026, 11, 10));
      expect(p.byWeek, isFalse);
      expect(
        ReportPeriod.custom(DateTime(2026, 9, 1), DateTime(2026, 10, 2)).byWeek,
        isTrue,
      );
    });
  });

  group('report figures', () {
    late AppDatabase db;
    late InvoiceRepository invoices;
    late ReportRepository reports;
    late Business business;
    late Product rice;
    late Customer ada;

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
        stockQuantity: 2,
      );
      ada = await CustomerRepository(
        db,
        sync,
        log,
      ).create(businessId: business.id, name: 'Ada Obi');
      invoices = InvoiceRepository(db, sync, log);
      reports = ReportRepository(db);
    });
    tearDown(() => db.close());

    Future<String> issueAt(DateTime when, double bags, {Customer? to}) async {
      final draft = await invoices.startDraft(business.id);
      if (to != null) await invoices.setCustomer(draft.id, to.id);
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

    Future<void> pay(String invoiceId, int naira, DateTime when) => db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            invoiceId: invoiceId,
            amountKobo: Money.fromNaira(naira).kobo,
            method: PaymentMethod.cash,
            paidAt: when.toUtc(),
          ),
        );

    test('sales, comparison, collected, unpaid, chart and lists', () async {
      final now = DateTime(2026, 11, 11, 15);
      // This week: Ada (2 bags, ₦10,000 paid) on Monday, a walk-in (1 bag,
      // paid) today. Last week, same days: 1 bag.
      final adas = await issueAt(DateTime(2026, 11, 9, 10), 2, to: ada);
      final walkIn = await issueAt(DateTime(2026, 11, 11, 9), 1);
      await issueAt(DateTime(2026, 11, 3, 9), 1);
      await pay(adas, 10000, DateTime(2026, 11, 10, 12));
      await pay(walkIn, 20000, DateTime(2026, 11, 11, 9));
      // A draft never counts.
      await invoices.startDraft(business.id);

      final period = ReportPeriod.of(PeriodKind.thisWeek, now);
      final r = await reports.build(business.id, period);

      expect(r.sales, Money.fromNaira(60000));
      expect(r.invoiceCount, 2);
      expect(r.average, Money.fromNaira(30000));
      expect(r.previousSales, Money.fromNaira(20000));
      expect(r.changePercent, 200);
      expect(changeText(l10n, r), '200% up on the same days last week');
      expect(r.collected, Money.fromNaira(30000));
      expect(r.unpaid, Money.fromNaira(30000));

      // Mon, Tue, Wed: quiet Tuesday included.
      expect(
        [for (final b in r.buckets) b.sales],
        [Money.fromNaira(40000), Money.zero, Money.fromNaira(20000)],
      );
      expect(r.bestSellers.single.name, 'Rice');
      expect(r.bestSellers.single.quantity, 3);
      // Walk-ins aren't listed as customers.
      expect(r.topCustomers.single.name, 'Ada Obi');
      expect(r.topCustomers.single.unpaid, Money.fromNaira(30000));
      expect(r.lowStock.single.name, 'Milk');

      // The spreadsheet: every invoice, plain numbers, then a total.
      // Starts with the UTF-8 byte-order mark Excel needs (utf8.decode
      // drops it, so check the bytes).
      final bytes = buildReportCsv(r, l10n);
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final lines = utf8.decode(bytes).trim().split('\r\n');
      expect(
        lines.first,
        'Date,Invoice,Customer,Total (NGN),Paid (NGN),Balance (NGN)',
      );
      expect(lines[1], startsWith('2026-11-09,MNP-2026-'));
      expect(lines[1], endsWith(',Ada Obi,40000.00,10000.00,30000.00'));
      expect(lines[2], endsWith(',Walk-in Customer,20000.00,20000.00,0.00'));
      expect(lines.last, 'Total,,,60000.00,30000.00,30000.00');
      expect(
        reportFileName(period, 'csv'),
        'sales-report-2026-11-09-to-2026-11-11.csv',
      );
    });

    test('a quiet period has no change line and empty lists', () async {
      final r = await reports.build(
        business.id,
        ReportPeriod.of(PeriodKind.lastMonth, DateTime(2026, 11, 11)),
      );
      expect(r.sales, Money.zero);
      expect(r.changePercent, isNull);
      expect(changeText(l10n, r), isNull);
      expect(r.buckets, hasLength(31));
      expect(r.topCustomers, isEmpty);
    });
  });

  test('spreadsheet cells are quoted and never run as formulas', () {
    final period = ReportPeriod.custom(
      DateTime(2026, 11, 1),
      DateTime(2026, 11, 1),
    );
    final r = SalesReport(
      period: period,
      sales: Money.fromNaira(100),
      previousSales: Money.zero,
      collected: Money.zero,
      buckets: const [],
      bestSellers: const [],
      topCustomers: const [],
      lowStock: const [],
      invoices: [
        ReportInvoice(
          issuedAt: DateTime(2026, 11, 1),
          number: 'A-1',
          customer: '=HYPERLINK("x"), Ltd',
          total: Money.fromNaira(100),
          paid: Money.zero,
        ),
      ],
    );
    final row = utf8.decode(buildReportCsv(r, l10n)).split('\r\n')[1];
    expect(row, '2026-11-01,A-1,"\'=HYPERLINK(""x""), Ltd",100.00,0.00,100.00');
    expect(reportFileName(period, 'pdf'), 'sales-report-2026-11-01.pdf');
  });
}
