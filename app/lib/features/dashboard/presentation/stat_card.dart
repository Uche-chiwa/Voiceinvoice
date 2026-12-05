import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';

/// Whether a rise is good news (sales) or bad news (money owed).
enum TrendMeaning { upIsGood, upIsBad }

/// Hero number, label, and a trend line: arrow icon + words (never colour
/// alone). Optionally a tiny 7-day bar chart for sales.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.trendText,
    required this.delta,
    required this.meaning,
    this.history,
    this.historyLabel,
    this.onTap,
  });

  /// Opens the detail behind the number (e.g. who owes you).
  final VoidCallback? onTap;

  final String label;
  final Money value;
  final String trendText;

  /// Today minus yesterday; its sign picks the arrow.
  final Money delta;
  final TrendMeaning meaning;

  /// Oldest → today, drawn as small bars.
  final List<Money>? history;
  final String? historyLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final up = delta.kobo > 0;
    final down = delta.kobo < 0;
    final good = meaning == TrendMeaning.upIsGood ? up : down;
    final bad = meaning == TrendMeaning.upIsGood ? down : up;
    final (IconData icon, Color color) = up
        ? (Symbols.trending_up, good ? AppColors.brand : AppColors.danger)
        : down
        ? (Symbols.trending_down, bad ? AppColors.danger : AppColors.brand)
        : (Symbols.trending_flat, AppColors.inkSecondary);
    final bars = history;

    return Material(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(value.format(), style: text.headlineMedium),
                    ),
                  ),
                  if (bars != null) ...[
                    const SizedBox(width: AppSpace.sm),
                    Semantics(
                      label: historyLabel,
                      child: MiniBars(values: bars),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              Text(label, style: text.bodyMedium, maxLines: 2),
              const Spacer(),
              const SizedBox(height: AppSpace.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: color, weight: 600),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: Text(
                      trendText,
                      style: text.bodySmall?.copyWith(color: AppColors.ink),
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tiny bar chart: one hue, today's bar solid and earlier days lighter;
/// thin bars with rounded tops on a shared baseline, no axes.
class MiniBars extends StatelessWidget {
  const MiniBars({super.key, required this.values});

  final List<Money> values;

  static const barWidth = 5.0;
  static const gap = 3.0;
  static const height = 28.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: values.length * barWidth + (values.length - 1) * gap,
    height: height,
    child: CustomPaint(painter: _BarsPainter(values)),
  );
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.values);

  final List<Money> values;

  @override
  void paint(Canvas canvas, Size size) {
    final max = values.map((v) => v.kobo).fold<int>(0, math.max);
    for (var i = 0; i < values.length; i++) {
      final isToday = i == values.length - 1;
      final v = values[i].kobo;
      // Empty days keep a 2px stub so the baseline still reads.
      final h = max == 0 || v == 0 ? 2.0 : math.max(3.0, size.height * v / max);
      final x = i * (MiniBars.barWidth + MiniBars.gap);
      final paint = Paint()
        ..color = v == 0
            ? AppColors.fillStrong
            : isToday
            ? AppColors.brand
            : AppColors.brand.withValues(alpha: 0.35);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, size.height - h, MiniBars.barWidth, h),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.values != values;
}
