import 'dart:convert';

import '../../../core/money/money.dart';
import '../../../core/utils/quantity.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Someone who owes money: their total balance and how long the oldest
/// unpaid invoice has been open.
class Debtor {
  const Debtor({required this.name, required this.balance, required this.days});

  final String name;
  final Money balance;
  final int days;
}

/// A product line summed over the week (or what's left in stock).
class ProductFigure {
  const ProductFigure({
    required this.name,
    required this.quantity,
    this.unit,
    this.revenue = Money.zero,
  });

  final String name;
  final double quantity;
  final String? unit;
  final Money revenue;

  String get quantityLabel => unit == null || unit!.isEmpty
      ? formatQuantity(quantity)
      : '${formatQuantity(quantity)} $unit';
}

/// The day's numbers, worked out on the device from the trader's own
/// records. The summary card writes its sentences from these (offline);
/// the AI only rewords them, so it can't make figures up.
class DailyFacts {
  const DailyFacts({
    required this.salesToday,
    required this.invoicesToday,
    required this.salesYesterday,
    required this.paidToday,
    required this.owedNow,
    required this.owedAtStartOfToday,
    required this.topDebtors,
    required this.bestSellers,
    required this.lowStock,
  });

  final Money salesToday;
  final int invoicesToday;
  final Money salesYesterday;
  final Money paidToday;
  final Money owedNow;
  final Money owedAtStartOfToday;

  /// Biggest balances first (at most three).
  final List<Debtor> topDebtors;

  /// The last 7 days, by money taken (at most three).
  final List<ProductFigure> bestSellers;

  /// Saved products with 5 or fewer left (at most three).
  final List<ProductFigure> lowStock;

  /// Nothing to talk about yet: no sales, no debts.
  bool get isQuiet =>
      salesToday == Money.zero &&
      salesYesterday == Money.zero &&
      owedNow == Money.zero &&
      bestSellers.isEmpty;

  /// Sent to the AI (naira, not kobo, since that's how traders talk).
  Map<String, Object?> toJson() {
    double naira(Money m) => m.kobo / 100;
    return {
      'sales_today_naira': naira(salesToday),
      'invoices_today': invoicesToday,
      'sales_yesterday_naira': naira(salesYesterday),
      'payments_received_today_naira': naira(paidToday),
      'owed_now_naira': naira(owedNow),
      'owed_at_start_of_today_naira': naira(owedAtStartOfToday),
      'top_debtors': [
        for (final d in topDebtors)
          {
            'name': d.name,
            'balance_naira': naira(d.balance),
            'days_unpaid': d.days,
          },
      ],
      'best_sellers_this_week': [
        for (final p in bestSellers)
          {
            'name': p.name,
            'quantity': p.quantity,
            'unit': p.unit,
            'revenue_naira': naira(p.revenue),
          },
      ],
      'low_stock': [
        for (final p in lowStock)
          {'name': p.name, 'left': p.quantity, 'unit': p.unit},
      ],
    };
  }

  /// Changes whenever any figure changes: the AI wording is kept until then.
  String get fingerprint => jsonEncode(toJson());
}

/// The summary in plain sentences, written on the device (works offline,
/// and shows at once while the AI version is on its way).
///
/// [forDay] is for the evening notification: no "today" (it may be read the
/// next morning), "the day before" instead of "yesterday", and no "Tap
/// Speak…" nudge at the end.
List<String> localSummary(
  DailyFacts f,
  AppLocalizations l10n, {
  bool forDay = false,
}) {
  final lines = <String>[];
  if (f.salesToday == Money.zero) {
    lines.add(forDay ? l10n.summaryDayNoSales : l10n.summaryNoSales);
  } else {
    lines.add(
      forDay
          ? l10n.summaryDaySold(f.salesToday.format(), f.invoicesToday)
          : l10n.summarySold(f.salesToday.format(), f.invoicesToday),
    );
  }
  if (f.salesToday != Money.zero || f.salesYesterday != Money.zero) {
    final diff = f.salesToday - f.salesYesterday;
    lines.add(
      diff == Money.zero
          ? (forDay ? l10n.summaryDaySame : l10n.summarySameAsYesterday)
          : diff.kobo > 0
          ? (forDay
                ? l10n.summaryDayMore(diff.format())
                : l10n.summaryMoreThanYesterday(diff.format()))
          : (forDay
                ? l10n.summaryDayLess(Money(-diff.kobo).format())
                : l10n.summaryLessThanYesterday(Money(-diff.kobo).format())),
    );
  }
  if (f.paidToday != Money.zero) {
    lines.add(
      forDay
          ? l10n.summaryDayCameIn(f.paidToday.format())
          : l10n.summaryCameIn(f.paidToday.format()),
    );
  }
  if (f.owedNow != Money.zero) {
    lines.add(l10n.summaryOwedTotal(f.owedNow.format()));
    final top = f.topDebtors.firstOrNull;
    if (top != null) {
      lines.add(
        l10n.summaryTopDebtor(top.name, top.balance.format(), top.days),
      );
    }
  }
  final best = f.bestSellers.firstOrNull;
  if (best != null) {
    lines.add(l10n.summaryBestSeller(best.name, best.quantityLabel));
  }
  final low = f.lowStock.firstOrNull;
  if (low != null) {
    lines.add(l10n.summaryLowStock(low.name, low.quantityLabel));
  }
  if (!forDay && f.salesToday == Money.zero) {
    lines.add(l10n.summaryStartHint);
  }
  return lines;
}
