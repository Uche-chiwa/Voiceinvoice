import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Soft tints of the brand green, one per weekday, so each day's report has
/// its own colour and the same weekday always looks the same.
const _dayColours = [
  Color(0xFFE2F2E6), // Mon: mint
  Color(0xFFE9F1D9), // Tue: sage
  Color(0xFFDBEFEA), // Wed: seafoam
  Color(0xFFEFF3DA), // Thu: pale olive
  Color(0xFFDFEDDD), // Fri: moss
  Color(0xFFD9EEE1), // Sat: spring green
  Color(0xFFE7F3EE), // Sun: frost
];

Color reportColour(DateTime day) => _dayColours[day.weekday - 1];

/// The fold in the note's corner: the day colour, a little darker.
Color _foldColour(DateTime day) => Color.alphaBlend(
  AppColors.brandDark.withValues(alpha: 0.12),
  reportColour(day),
);

/// "Today so far", "Yesterday" or "Mon 2 Nov".
String reportLabel(AppLocalizations l10n, DateTime day, DateTime today) {
  final d = DateTime(day.year, day.month, day.day);
  final t = DateTime(today.year, today.month, today.day);
  if (d == t) return l10n.reportToday;
  if (d == DateTime(t.year, t.month, t.day - 1)) return l10n.reportYesterday;
  return formatWeekdayDate(d);
}

/// One day's report, ready to show as a note or open in a sheet.
class DailyReport {
  const DailyReport({
    required this.day,
    required this.label,
    required this.body,
    this.tips = const [],
    required this.footer,
    this.isNew = false,
  });

  final DateTime day;
  final String label;
  final String body;
  final List<String> tips;

  /// Where the words came from ("From your records", "Written by AI").
  final String footer;
  final bool isNew;
}

/// A sticky note in the Daily reports grid: the day, the start of the
/// report, and a folded corner. Tap to read it all.
class ReportNote extends StatelessWidget {
  const ReportNote({super.key, required this.report, this.busy = false});

  final DailyReport report;

  /// The AI is rewording it.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = report;
    return Material(
      color: reportColour(r.day),
      elevation: 1,
      shadowColor: AppColors.brandDark.withValues(alpha: 0.25),
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showReportSheet(context, r),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: CustomPaint(
                size: const Size.square(22),
                painter: _FoldPainter(_foldColour(r.day)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (r.isNew) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpace.xs),
                      ],
                      Expanded(
                        child: Text(
                          r.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            color: AppColors.brandDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.lg),
                    ],
                  ),
                  const SizedBox(height: AppSpace.sm),
                  Expanded(
                    child: Text(
                      r.body,
                      overflow: TextOverflow.fade,
                      style: text.bodyMedium?.copyWith(height: 1.4),
                    ),
                  ),
                  if (busy)
                    const SizedBox.square(
                      dimension: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.brandDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoldPainter extends CustomPainter {
  const _FoldPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.white);
    final fold = Path()
      ..moveTo(0, 0)
      ..lineTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fold, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(_FoldPainter old) => old.colour != colour;
}

/// The whole report on a sheet the colour of its note, with × to close.
Future<void> showReportSheet(BuildContext context, DailyReport report) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: reportColour(report.day),
      builder: (context) => _ReportSheet(report: report),
    );

class _ReportSheet extends StatelessWidget {
  const _ReportSheet({required this.report});

  final DailyReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final r = report;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.md,
            AppSpace.md,
            AppSpace.xl,
          ),
          child: Column(
            key: const Key('reportSheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.dailyReport,
                          style: text.bodySmall?.copyWith(
                            color: AppColors.brandDark,
                          ),
                        ),
                        Text(
                          r.label,
                          style: text.headlineSmall?.copyWith(
                            color: AppColors.brandDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    icon: const Icon(Symbols.close, color: AppColors.brandDark),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(r.body, style: text.bodyLarge?.copyWith(height: 1.5)),
                    for (final tip in r.tips) ...[
                      const SizedBox(height: AppSpace.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Symbols.lightbulb,
                              size: 18,
                              fill: 1,
                              color: AppColors.brandDark,
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Expanded(child: Text(tip, style: text.bodyMedium)),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpace.xl),
                    Text(
                      r.footer,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.brandDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
