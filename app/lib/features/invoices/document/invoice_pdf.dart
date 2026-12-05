import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'invoice_content.dart';

/// Builds the invoice as a receipt-width PDF (80 mm roll, height fits the
/// content) — prints on thermal receipt printers and normal printers alike.
/// Same layout as invoice_paper.dart.
Future<Uint8List> buildInvoicePdf(InvoiceContent content) async {
  Future<pw.Font> font(String file) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));
  final regular = await font('DMSans-Regular.ttf');
  final bold = await font('DMSans-Bold.ttf');
  // DM Sans has no ₦; this subset supplies it.
  final naira = await font('NotoSansNaira-Regular.ttf');
  final nairaBold = await font('NotoSansNaira-Bold.ttf');

  const ink = PdfColor.fromInt(0xFF2A2A2A);
  const muted = PdfColor.fromInt(0xFF6B6B6B);
  const line = PdfColor.fromInt(0xFFBDBDBD);

  pw.TextStyle style(
    double size, {
    bool isBold = false,
    PdfColor color = ink,
  }) => pw.TextStyle(
    font: isBold ? bold : regular,
    fontFallback: [isBold ? nairaBold : naira],
    fontSize: size,
    color: color,
  );

  final l10n = content.l10n;
  final logo = content.data.logo;
  final address = content.businessAddress;
  final customerPhone = content.customerPhone;

  pw.Widget dashed() => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 6),
    child: pw.Divider(
      height: 1,
      thickness: 0.6,
      color: line,
      borderStyle: pw.BorderStyle.dashed,
    ),
  );

  pw.Widget row(String label, String value, {bool isBold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: style(
                  isBold ? 10 : 8.5,
                  isBold: isBold,
                  color: isBold ? ink : muted,
                ),
              ),
            ),
            pw.Text(value, style: style(isBold ? 10 : 8.5, isBold: isBold)),
          ],
        ),
      );

  final doc = pw.Document(
    title: '${l10n.invoiceHeading} ${content.number}',
    author: content.businessName,
    creator: l10n.madeWith,
  );
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80.copyWith(
        marginLeft: 4 * PdfPageFormat.mm,
        marginRight: 4 * PdfPageFormat.mm,
        marginTop: 4 * PdfPageFormat.mm,
        marginBottom: 6 * PdfPageFormat.mm,
      ),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          if (logo != null)
            pw.Center(
              child: pw.ClipOval(
                child: pw.Image(
                  pw.MemoryImage(logo),
                  width: 40,
                  height: 40,
                  fit: pw.BoxFit.cover,
                ),
              ),
            ),
          if (logo != null) pw.SizedBox(height: 4),
          pw.Text(
            content.businessName,
            style: style(12, isBold: true),
            textAlign: pw.TextAlign.center,
          ),
          pw.Text(
            content.businessPhone,
            style: style(8.5, color: muted),
            textAlign: pw.TextAlign.center,
          ),
          if (address != null)
            pw.Text(
              address,
              style: style(8, color: muted),
              textAlign: pw.TextAlign.center,
            ),
          dashed(),
          pw.Text(
            l10n.invoiceHeading,
            style: style(
              7.5,
              isBold: true,
              color: muted,
            ).copyWith(letterSpacing: 2),
            textAlign: pw.TextAlign.center,
          ),
          pw.Text(
            content.number,
            style: style(13, isBold: true),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 4),
          row(l10n.date, content.date),
          row(l10n.status, content.status),
          dashed(),
          pw.Text(l10n.billTo, style: style(7.5, color: muted)),
          pw.Text(content.customerName, style: style(10, isBold: true)),
          if (customerPhone != null)
            pw.Text(customerPhone, style: style(8.5, color: muted)),
          dashed(),
          for (final l in content.lines) ...[
            pw.Text(l.description, style: style(9.5, isBold: true)),
            row(l.detail, l.amount),
            pw.SizedBox(height: 3),
          ],
          dashed(),
          row(l10n.subtotal, content.subtotal),
          row(l10n.total, content.total, isBold: true),
          if (content.hasPayments) ...[
            row(l10n.amountPaid, content.amountPaid),
            row(l10n.balanceDue, content.balanceDue, isBold: true),
          ],
          dashed(),
          pw.SizedBox(height: 4),
          pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: content.qrText,
              width: 70,
              height: 70,
              color: ink,
            ),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            l10n.scanToCheck,
            style: style(7, color: muted),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            l10n.thankYou,
            style: style(9, isBold: true),
            textAlign: pw.TextAlign.center,
          ),
          pw.Text(
            l10n.madeWith,
            style: style(7, color: muted),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    ),
  );
  return doc.save();
}
