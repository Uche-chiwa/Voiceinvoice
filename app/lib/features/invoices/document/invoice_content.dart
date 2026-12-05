import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/invoice_totals.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/quantity.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/invoice_repository.dart';
import '../../payments/presentation/payment_labels.dart';
import '../presentation/invoice_status_label.dart';

/// The words and numbers printed on an invoice, computed once and shared by
/// the on-screen paper and the PDF so they always match.
class InvoiceContent {
  InvoiceContent(this.data, this.l10n);

  final InvoiceDocumentData data;
  final AppLocalizations l10n;

  Business get business => data.business;
  Invoice get invoice => data.invoice;

  String get businessName => business.name;
  String get businessPhone => formatPhone(business.phone);
  String? get businessAddress => business.address;

  String get number => invoice.invoiceNumber ?? l10n.statusDraft;

  String get date =>
      formatDate((invoice.issuedAt ?? invoice.createdAt).toLocal());

  /// Drafts say Draft; issued invoices show their payment status
  /// (Unpaid / Partly paid / Paid), which is what a customer cares about.
  String get status => invoice.status == InvoiceStatus.draft
      ? invoiceStatusLabel(l10n, invoice.status)
      : paymentStatusLabel(l10n, data.paymentSummary.status);

  bool get hasPayments => data.payments.isNotEmpty;
  String get amountPaid => data.paymentSummary.paid.format();
  String get balanceDue => data.paymentSummary.balance.format();

  String get customerName {
    final c = data.customer;
    return c == null || c.isWalkIn ? l10n.walkInCustomerOnInvoice : c.name;
  }

  String? get customerPhone => switch (data.customer?.phone) {
    final p? => formatPhone(p),
    null => null,
  };

  /// E.164 digits for wa.me links, or null for walk-in / no phone.
  String? get customerWhatsApp =>
      data.customer?.phone?.replaceAll(RegExp(r'\D'), '');

  List<InvoiceLine> get lines => [
    for (final item in data.items)
      InvoiceLine(
        description: item.description,
        detail: l10n.quantityTimesPrice(
          item.unit == null
              ? formatQuantity(item.quantity)
              : '${formatQuantity(item.quantity)} ${item.unit}',
          Money(item.unitPriceKobo).format(),
        ),
        amount: lineTotal(
          quantity: item.quantity,
          unitPrice: Money(item.unitPriceKobo),
        ).format(),
      ),
  ];

  String get subtotal => Money(invoice.totalKobo).format();
  String get total => Money(invoice.totalKobo).format();

  /// Encoded in the QR code: readable by any phone camera, no app needed.
  String get qrText => [
    businessName,
    '${l10n.invoiceHeading} $number',
    '${l10n.date}: $date',
    '${l10n.billTo}: $customerName',
    '${l10n.total}: $total',
    '${l10n.balanceDue}: $balanceDue',
    '${l10n.status}: $status',
  ].join('\n');

  String get whatsAppMessage =>
      l10n.whatsAppMessage(customerName, number, businessName, total);

  String get fileName => '${invoice.invoiceNumber ?? 'invoice'}.pdf';
}

class InvoiceLine {
  const InvoiceLine({
    required this.description,
    required this.detail,
    required this.amount,
  });

  final String description;
  final String detail;
  final String amount;
}
