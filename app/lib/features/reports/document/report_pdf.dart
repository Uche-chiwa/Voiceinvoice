import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/dates.dart';
import '../../../core/utils/quantity.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/report.dart';
import 'report_labels.dart';

/// The report on A4: key figures, sales by day (or week), best sellers, top
/// customers, then every invoice. To print, share on WhatsApp or keep.
Future<Uint8List> buildReportPdf({
  required SalesReport report,
  required String businessName,
  required DateTime madeAt,
  required AppLocalizations l10n,
}) async {
  Future<pw.Font> font(String file) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));
  final regular = await font('DMSans-Regular.ttf');
  final bold = await font('DMSans-Bold.ttf');
  // DM Sans has no ₦; this subset supplies it.
  final naira = await font('NotoSansNaira-Regular.ttf');
  final nairaBold = await font('NotoSansNaira-Bold.ttf');

  const ink = PdfColor.fromInt(0xFF2A2A2A);
  const muted = PdfColor.fromInt(0xFF6B6B6B);
  const brand = PdfColor.fromInt(0xFF1B7F3B);
  const brandSoft = PdfColor.fromInt(0xFFE6F2EA);
  const line = PdfColor.fromInt(0xFFDDDDDD);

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

  final r = report;
  final period = r.period;

  pw.Widget heading(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
    child: pw.Text(text, style: style(13, isBold: true)),
  );

  /// Header row in brand-soft, then rows with thin lines. Columns after the
  /// first are right-aligned (numbers).
  pw.Widget table(List<String> header, List<List<String>> rows) {
    pw.Widget cell(String text, int col, {bool head = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(
        text,
        textAlign: col == 0 ? pw.TextAlign.left : pw.TextAlign.right,
        style: style(9.5, isBold: head),
      ),
    );
    return pw.Table(
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: line, width: 0.5),
        bottom: pw.BorderSide(color: line, width: 0.5),
      ),
      columnWidths: {
        0: const pw.FlexColumnWidth(2.2),
        for (var i = 1; i < header.length; i++) i: const pw.FlexColumnWidth(),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: brandSoft),
          children: [
            for (final (i, h) in header.indexed) cell(h, i, head: true),
          ],
        ),
        for (final row in rows)
          pw.TableRow(children: [for (final (i, c) in row.indexed) cell(c, i)]),
      ],
    );
  }

  pw.Widget figure(String label, String value, {String? note}) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.only(right: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: const pw.BoxDecoration(
        color: brandSoft,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: style(9, color: muted)),
          pw.SizedBox(height: 3),
          pw.Text(value, style: style(14, isBold: true)),
          if (note != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(note, style: style(8, color: brand)),
          ],
        ],
      ),
    ),
  );

  String product(ProductFigure p) {
    final unit = p.unit;
    final q = formatQuantity(p.quantity);
    return unit == null || unit.isEmpty ? q : '$q $unit';
  }

  final doc = pw.Document(
    title: '${l10n.reportPdfTitle} · $businessName',
    author: businessName,
    creator: 'VoiceInvoice',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            l10n.reportMadeOn(formatDate(madeAt)),
            style: style(8, color: muted),
          ),
          pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: style(8, color: muted),
          ),
        ],
      ),
      build: (context) => [
        pw.Text(businessName, style: style(10, color: muted)),
        pw.SizedBox(height: 2),
        pw.Text(l10n.reportPdfTitle, style: style(22, isBold: true)),
        pw.SizedBox(height: 2),
        pw.Text(
          '${periodName(l10n, period)} · ${periodRange(period)}',
          style: style(11, color: muted),
        ),
        pw.SizedBox(height: 16),
        pw.Row(
          children: [
            figure(l10n.statSales, r.sales.format(), note: changeText(l10n, r)),
            figure(l10n.statInvoices, '${r.invoiceCount}'),
            figure(l10n.statAverage, r.average.format()),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          children: [
            figure(l10n.statCollected, r.collected.format()),
            figure(l10n.statUnpaid, r.unpaid.format()),
            pw.Expanded(child: pw.SizedBox()),
          ],
        ),
        heading(period.byWeek ? l10n.salesByWeek : l10n.salesByDay),
        table(
          [
            period.byWeek ? l10n.colWeekOf : l10n.colDate,
            l10n.statInvoices,
            l10n.statSales,
          ],
          [
            for (final b in r.buckets)
              [formatWeekdayDate(b.start), '${b.invoices}', b.sales.format()],
          ],
        ),
        if (r.bestSellers.isNotEmpty) ...[
          heading(l10n.bestSellersTitle),
          table(
            [l10n.colItem, l10n.colQuantity, l10n.statSales],
            [
              for (final p in r.bestSellers)
                [p.name, product(p), p.revenue.format()],
            ],
          ),
        ],
        if (r.topCustomers.isNotEmpty) ...[
          heading(l10n.topCustomersTitle),
          table(
            [l10n.colCustomer, l10n.colBought, l10n.statUnpaid],
            [
              for (final c in r.topCustomers)
                [c.name, c.bought.format(), c.unpaid.format()],
            ],
          ),
        ],
        if (r.invoices.isNotEmpty) ...[
          heading(l10n.invoicesTitle),
          table(
            [
              l10n.colCustomer,
              l10n.colInvoice,
              l10n.colDate,
              l10n.colTotal,
              l10n.colBalance,
            ],
            [
              for (final i in r.invoices)
                [
                  i.customer ?? l10n.walkInCustomer,
                  i.number,
                  formatDate(i.issuedAt),
                  i.total.format(),
                  i.balance.kobo == 0 ? '-' : i.balance.format(),
                ],
            ],
          ),
        ] else
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 18),
            child: pw.Text(
              l10n.noSalesInPeriod,
              style: style(11, color: muted),
            ),
          ),
      ],
    ),
  );
  return doc.save();
}
