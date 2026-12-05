import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/invoices/data/invoice_repository.dart';
import 'package:voice_invoice/features/invoices/document/invoice_content.dart';
import 'package:voice_invoice/features/invoices/document/invoice_pdf.dart';
import 'package:voice_invoice/l10n/gen/app_localizations_en.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late InvoiceDocumentData data;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final sync = SyncEngine(db);
    final log = ActivityLogger(db, sync);
    final business = await BusinessRepository(db, sync, log).create(
      ownerId: 'u1',
      name: 'Mama Nkechi Provisions',
      phone: '+2348031234567',
      invoicePrefix: 'MNP',
    );
    final ada = await CustomerRepository(
      db,
      sync,
      log,
    ).create(businessId: business.id, name: 'Ada Obi', phone: '+2348090000000');
    final invoices = InvoiceRepository(db, sync, log);
    final draft = await invoices.startDraft(business.id);
    await invoices.setCustomer(draft.id, ada.id);
    await invoices.addItem(
      draft.id,
      description: 'Rice',
      quantity: 3,
      unitPrice: Money.fromNaira(20000),
      unit: 'bag',
    );
    final invoice = await invoices.generate(draft.id);
    data = InvoiceDocumentData(
      business: business,
      invoice: invoice,
      items: await invoices.watchItems(draft.id).first,
      customer: ada,
      logo: null,
    );
  });
  tearDown(() => db.close());

  test('content reads like an invoice', () {
    final content = InvoiceContent(data, AppLocalizationsEn());
    final year = DateTime.now().year;
    expect(content.number, 'MNP-$year-0001');
    expect(content.customerName, 'Ada Obi');
    expect(content.lines.single.detail, '3 bag × ₦20,000');
    expect(content.lines.single.amount, '₦60,000');
    expect(content.total, '₦60,000');
    expect(content.qrText, contains('Total: ₦60,000'));
    expect(content.customerWhatsApp, '2348090000000');
    expect(content.whatsAppMessage, contains('MNP-$year-0001'));
    expect(content.fileName, 'MNP-$year-0001.pdf');
  });

  test('walk-in invoices say "Walk-in customer" and have no WhatsApp', () {
    final walkIn = InvoiceDocumentData(
      business: data.business,
      invoice: data.invoice,
      items: data.items,
      customer: null,
      logo: null,
    );
    final content = InvoiceContent(walkIn, AppLocalizationsEn());
    expect(content.customerName, 'Walk-in customer');
    expect(content.customerWhatsApp, isNull);
  });

  test('builds a receipt PDF', () async {
    final bytes = await buildInvoicePdf(
      InvoiceContent(data, AppLocalizationsEn()),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
