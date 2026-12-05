import 'dart:convert';
import 'dart:typed_data';

import '../../../core/money/money.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/report.dart';

/// `sales-report-2026-11-03-to-2026-11-09.csv`
String reportFileName(ReportPeriod period, String extension) {
  final first = isoDate(period.start);
  final last = isoDate(period.lastDay);
  final range = first == last ? first : '$first-to-$last';
  return 'sales-report-$range.$extension';
}

/// `2026-11-03`: sorts correctly in a spreadsheet.
String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// Every invoice in the period, one per row, then a total row. Amounts are
/// plain numbers in naira (no ₦ or commas) so spreadsheets can add them up.
/// Starts with a byte-order mark so Excel reads it as UTF-8.
Uint8List buildReportCsv(SalesReport report, AppLocalizations l10n) {
  String amount(Money m) => (m.kobo / 100).toStringAsFixed(2);
  final rows = <List<String>>[
    [
      l10n.colDate,
      l10n.colInvoice,
      l10n.colCustomer,
      l10n.colTotalNaira,
      l10n.colPaidNaira,
      l10n.colBalanceNaira,
    ],
    for (final i in report.invoices)
      [
        isoDate(i.issuedAt),
        i.number,
        i.customer ?? l10n.walkInCustomer,
        amount(i.total),
        amount(i.paid),
        amount(i.balance),
      ],
    [
      l10n.colTotalRow,
      '',
      '',
      amount(report.sales),
      amount(report.sales - report.unpaid),
      amount(report.unpaid),
    ],
  ];
  final csv = rows.map((r) => r.map(_cell).join(',')).join('\r\n');
  return Uint8List.fromList(utf8.encode('﻿$csv\r\n'));
}

/// Quotes a cell when it holds a comma, quote or line break. A leading
/// `=`, `+`, `-` or `@` is prefixed with `'` so a customer name can't run
/// as a spreadsheet formula.
String _cell(String value) {
  var v = value;
  if (v.isNotEmpty && '=+-@'.contains(v[0]) && double.tryParse(v) == null) {
    v = "'$v";
  }
  if (v.contains(RegExp(r'[",\r\n]'))) {
    v = '"${v.replaceAll('"', '""')}"';
  }
  return v;
}
