import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:printing/printing.dart';

import '../../../core/files/file_saver.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../../notifications/data/daily_digest.dart';
import '../data/report_repository.dart';
import '../document/report_csv.dart';
import '../document/report_labels.dart';
import '../document/report_pdf.dart';
import '../domain/report.dart';

/// Sales for a week, a month or picked dates: key figures, a chart, best
/// sellers, top customers and stock running low, with a PDF or spreadsheet
/// to download. Built from the records on the phone, so it works offline.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final period = ref.watch(reportPeriodProvider);
    final report = ref.watch(salesReportProvider).value;
    final ready = report != null && report.period == period;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.xxl),
        children: [
          ScreenHeader(title: l10n.reports, subtitle: periodRange(period)),
          const _PeriodChips(),
          const SizedBox(height: AppSpace.xl),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: ready
                ? _ReportBody(report: report)
                : const Padding(
                    padding: EdgeInsets.all(AppSpace.xxl),
                    child: Center(child: CircularProgressIndicator()),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton.icon(
          key: const Key('downloadReport'),
          onPressed: ready ? () => _showDownloads(context, ref, report) : null,
          icon: const Icon(Symbols.download),
          label: Text(l10n.downloadReport),
        ),
      ),
    );
  }

  Future<void> _showDownloads(
    BuildContext context,
    WidgetRef ref,
    SalesReport report,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final businessName = ref.read(currentBusinessProvider).value?.name ?? '';
    final madeAt = ref.read(clockProvider)();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  0,
                  AppSpace.page,
                  AppSpace.md,
                ),
                child: Text(
                  l10n.downloadReport,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              ListTile(
                key: const Key('downloadPdf'),
                leading: const IconTile(icon: Symbols.picture_as_pdf),
                title: Text(l10n.reportPdfOption),
                subtitle: Text(l10n.downloadPdfHint),
                onTap: () => Navigator.pop(context, 'pdf'),
              ),
              const Divider(indent: 88),
              ListTile(
                key: const Key('downloadCsv'),
                leading: const IconTile(icon: Symbols.table_view),
                title: Text(l10n.reportCsvOption),
                subtitle: Text(l10n.downloadCsvHint),
                onTap: () => Navigator.pop(context, 'csv'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;
    try {
      if (choice == 'pdf') {
        final bytes = await buildReportPdf(
          report: report,
          businessName: businessName,
          madeAt: madeAt,
          l10n: l10n,
        );
        // Web: downloads it. Phones: the share sheet (WhatsApp, save…).
        await Printing.sharePdf(
          bytes: bytes,
          filename: reportFileName(report.period, 'pdf'),
        );
      } else {
        await saveFile(
          buildReportCsv(report, l10n),
          reportFileName(report.period, 'csv'),
          'text/csv',
        );
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.downloadFailed)));
    }
  }
}

class _PeriodChips extends ConsumerWidget {
  const _PeriodChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final period = ref.watch(reportPeriodProvider);
    final notifier = ref.read(reportPeriodProvider.notifier);

    Future<void> pickDates() async {
      final now = ref.read(clockProvider)();
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 5),
        lastDate: DateTime(now.year, now.month, now.day),
        initialDateRange: DateTimeRange(
          start: period.start,
          end: period.lastDay,
        ),
        helpText: l10n.periodPickDates,
      );
      if (range != null) notifier.pickDates(range.start, range.end);
    }

    Widget chip(String label, bool selected, VoidCallback onTap, {Key? key}) =>
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.sm),
          child: ChoiceChip(
            key: key,
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            selectedColor: AppColors.brandSoft,
            labelStyle: TextStyle(
              color: selected ? AppColors.brandDark : AppColors.ink,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
            side: BorderSide(
              color: selected ? AppColors.brand : AppColors.outline,
            ),
            onSelected: (_) => onTap(),
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
      child: Row(
        children: [
          for (final kind in PeriodKind.values.where(
            (k) => k != PeriodKind.custom,
          ))
            chip(
              kindName(l10n, kind),
              period.kind == kind,
              () => notifier.pick(kind),
            ),
          chip(
            l10n.periodPickDates,
            period.kind == PeriodKind.custom,
            pickDates,
            key: const Key('pickDates'),
          ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});

  final SalesReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = report;
    final change = r.changePercent;
    final changeLine = changeText(l10n, r);
    final (IconData trendIcon, Color trendColour) = switch (change) {
      null => (Symbols.trending_flat, AppColors.inkSecondary),
      > 0 => (Symbols.trending_up, AppColors.brand),
      < 0 => (Symbols.trending_down, AppColors.danger),
      _ => (Symbols.trending_flat, AppColors.inkSecondary),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sales: the headline number, with how it compares.
        Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: AppColors.brandSoft,
            borderRadius: BorderRadius.circular(AppRadius.tile),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statSales,
                style: text.bodyMedium?.copyWith(color: AppColors.brandDark),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                r.sales.format(),
                key: const Key('reportSales'),
                style: text.headlineMedium,
              ),
              if (changeLine != null) ...[
                const SizedBox(height: AppSpace.xs),
                Row(
                  children: [
                    Icon(trendIcon, size: 18, color: trendColour),
                    const SizedBox(width: AppSpace.xs),
                    Expanded(
                      child: Text(
                        changeLine,
                        style: text.bodySmall?.copyWith(color: trendColour),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            _Figure(label: l10n.statInvoices, value: '${r.invoiceCount}'),
            const SizedBox(width: AppSpace.md),
            _Figure(label: l10n.statAverage, value: r.average.format()),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Row(
          children: [
            _Figure(label: l10n.statCollected, value: r.collected.format()),
            const SizedBox(width: AppSpace.md),
            _Figure(
              label: l10n.statUnpaid,
              value: r.unpaid.format(),
              warn: r.unpaid.kobo > 0,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xxl),
        SectionTitle(r.period.byWeek ? l10n.salesByWeek : l10n.salesByDay),
        _SalesChart(buckets: r.buckets, byWeek: r.period.byWeek),
        if (r.invoices.isEmpty) ...[
          const SizedBox(height: AppSpace.xl),
          NoteText(l10n.noSalesInPeriod),
        ],
        if (r.bestSellers.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xxl),
          SectionTitle(l10n.bestSellersTitle),
          GroupCard(
            children: [
              for (final p in r.bestSellers)
                _Line(
                  title: p.name,
                  subtitle: l10n.soldQuantity(_quantity(p)),
                  value: p.revenue.format(),
                ),
            ],
          ),
        ],
        if (r.topCustomers.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xxl),
          SectionTitle(l10n.topCustomersTitle),
          GroupCard(
            children: [
              for (final c in r.topCustomers)
                _Line(
                  title: c.name,
                  subtitle: c.unpaid.kobo > 0
                      ? l10n.customerOwes(c.unpaid.format())
                      : l10n.customerAllPaid,
                  subtitleColour: c.unpaid.kobo > 0
                      ? AppColors.warningDark
                      : null,
                  value: c.bought.format(),
                ),
            ],
          ),
        ],
        if (r.lowStock.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xxl),
          SectionTitle(l10n.lowStockTitle),
          GroupCard(
            children: [
              for (final p in r.lowStock)
                _Line(title: p.name, value: l10n.stockLeft(_quantity(p))),
            ],
          ),
        ],
      ],
    );
  }

  static String _quantity(ProductFigure p) {
    final q = formatQuantity(p.quantity);
    final unit = p.unit;
    return unit == null || unit.isEmpty ? q : '$q $unit';
  }
}

/// A small grey tile: label above a number.
class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.warn = false});

  final String label;
  final String value;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: warn ? AppColors.warningSoft : AppColors.fill,
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: text.bodySmall?.copyWith(
                color: warn ? AppColors.warningDark : AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: text.titleLarge),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row in a list card: name (and a note) on the left, a figure right.
class _Line extends StatelessWidget {
  const _Line({
    required this.title,
    required this.value,
    this.subtitle,
    this.subtitleColour,
  });

  final String title;
  final String value;
  final String? subtitle;
  final Color? subtitleColour;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.bodyLarge),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: text.bodySmall?.copyWith(
                      color: subtitleColour ?? AppColors.inkSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Text(
            value,
            style: text.bodyLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bars for each day (or week), brand green, tallest labelled with its
/// amount. Quiet days show a thin grey stub so gaps read as "nothing sold".
/// Each bar says its date and amount to screen readers and on long-press.
class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.buckets, required this.byWeek});

  final List<SalesBucket> buckets;
  final bool byWeek;

  static const _height = 140.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final top = buckets.fold<int>(
      0,
      (m, b) => b.sales.kobo > m ? b.sales.kobo : m,
    );
    final topIndex = buckets.indexWhere((b) => b.sales.kobo == top && top > 0);
    // Weekday letters fit up to a week; beyond that, just the ends.
    final everyLabel = buckets.length <= 7;
    final gap = buckets.length > 20 ? 2.0 : AppSpace.xs;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.lg,
        AppSpace.md,
        AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.fill,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        children: [
          SizedBox(
            height: _height + 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, b) in buckets.indexed)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: gap / 2),
                      child: Tooltip(
                        message: l10n.chartBar(
                          byWeek
                              ? l10n.weekOf(formatWeekdayDate(b.start))
                              : formatWeekdayDate(b.start),
                          b.sales.format(),
                          b.invoices,
                        ),
                        triggerMode: TooltipTriggerMode.tap,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (i == topIndex)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  b.sales.compactLabel(),
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.brandDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 2),
                            Container(
                              height: top == 0 || b.sales.kobo == 0
                                  ? 3
                                  : (b.sales.kobo / top * _height).clamp(
                                      3,
                                      _height,
                                    ),
                              decoration: BoxDecoration(
                                color: b.sales.kobo == 0
                                    ? AppColors.fillStrong
                                    : AppColors.brand,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          if (everyLabel)
            Row(
              children: [
                for (final b in buckets)
                  Expanded(
                    child: Text(
                      formatWeekdayDate(b.start).split(' ').first,
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final b in [buckets.first, buckets.last])
                  Text(
                    formatWeekdayDate(b.start),
                    style: text.bodySmall?.copyWith(
                      color: AppColors.inkSecondary,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

extension on Money {
  /// `₦40k`, `₦1.2m`, `₦850`: short enough to sit above a bar.
  String compactLabel() {
    final naira = kobo / 100;
    String trim(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    if (naira >= 1000000) return '₦${trim(naira / 1000000)}m';
    if (naira >= 1000) return '₦${trim(naira / 1000)}k';
    return '₦${naira.round()}';
  }
}
