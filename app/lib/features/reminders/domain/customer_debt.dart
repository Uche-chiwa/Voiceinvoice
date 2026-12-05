import 'dart:math' as math;

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../invoices/data/invoice_repository.dart';

/// After this many days unpaid, a debt is "overdue" (badge, home nudge).
const overdueAfterDays = 7;

/// Don't nudge about the same person again within this many days.
const remindAgainAfterDays = 3;

/// Everything one customer owes: their unpaid invoices, oldest first.
class CustomerDebt {
  const CustomerDebt({
    required this.customer,
    required this.invoices,
    this.lastReminded,
  });

  /// Null or a walk-in: there's nobody to remind.
  final Customer? customer;
  final List<InvoiceSummary> invoices;
  final DateTime? lastReminded;

  bool get canRemind => customer != null && !customer!.isWalkIn;

  Money get total => invoices.fold(Money.zero, (sum, s) => sum + s.balance);

  DateTime? get oldestIssued => invoices
      .map((s) => s.invoice.issuedAt)
      .whereType<DateTime>()
      .fold<DateTime?>(
        null,
        (oldest, at) => oldest == null || at.isBefore(oldest) ? at : oldest,
      );

  /// Whole days since the oldest unpaid invoice (0 = today).
  int daysOwed(DateTime now) {
    final oldest = oldestIssued;
    if (oldest == null) return 0;
    final local = oldest.toLocal();
    return math.max(0, _day(now).difference(_day(local)).inDays);
  }

  bool isOverdue(DateTime now) => daysOwed(now) >= overdueAfterDays;

  /// Days since the last reminder, or null if never reminded.
  int? daysSinceReminded(DateTime now) {
    final at = lastReminded;
    return at == null ? null : _day(now).difference(_day(at.toLocal())).inDays;
  }

  /// Overdue, can be reminded, and not reminded in the last few days.
  bool needsNudge(DateTime now) {
    final since = daysSinceReminded(now);
    return canRemind &&
        isOverdue(now) &&
        (since == null || since >= remindAgainAfterDays);
  }

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// Groups unpaid invoices by customer, biggest debt first; walk-ins (who
/// can't be reminded) are grouped together and listed last.
List<CustomerDebt> groupByCustomer(
  List<InvoiceSummary> unpaid,
  Map<String, DateTime> lastReminded,
) {
  final named = <String, List<InvoiceSummary>>{};
  final customers = <String, Customer>{};
  final walkIn = <InvoiceSummary>[];
  for (final s in unpaid) {
    final c = s.customer;
    if (c == null || c.isWalkIn) {
      walkIn.add(s);
    } else {
      (named[c.id] ??= []).add(s);
      customers[c.id] = c;
    }
  }
  int byIssued(InvoiceSummary a, InvoiceSummary b) =>
      (a.invoice.issuedAt ?? DateTime(0)).compareTo(
        b.invoice.issuedAt ?? DateTime(0),
      );
  final debts = [
    for (final MapEntry(:key, :value) in named.entries)
      CustomerDebt(
        customer: customers[key],
        invoices: [...value]..sort(byIssued),
        lastReminded: lastReminded[key],
      ),
  ]..sort((a, b) => b.total.kobo.compareTo(a.total.kobo));
  if (walkIn.isNotEmpty) {
    debts.add(
      CustomerDebt(customer: null, invoices: [...walkIn]..sort(byIssued)),
    );
  }
  return debts;
}

/// The reminder text, in [l10n]'s language (the trader picks English or
/// Pidgin for each customer): who's writing, what's owed for which
/// invoices, and how to pay if the business has bank details.
String reminderMessage({
  required AppLocalizations l10n,
  required CustomerDebt debt,
  required Business business,
}) {
  final name = debt.customer?.name ?? '';
  final firstName = name.split(' ').first;
  final invoices = debt.invoices;
  final which = invoices.length == 1
      ? l10n.reminderOneInvoice(
          invoices.single.invoice.invoiceNumber ?? '',
          switch (invoices.single.invoice.issuedAt) {
            final at? => formatDate(at.toLocal()),
            null => '',
          },
        )
      : l10n.reminderManyInvoices(
          invoices.length,
          invoices.map((s) => s.invoice.invoiceNumber ?? '').join(', '),
        );
  final bank = business.bankName?.trim() ?? '';
  final account = business.accountNumber?.trim() ?? '';
  final accountName = business.accountName?.trim();
  return [
    l10n.reminderGreeting(firstName, business.name),
    l10n.reminderOwe(debt.total.format(), which),
    if (bank.isNotEmpty && account.isNotEmpty)
      l10n.reminderPayBy(
        bank,
        account,
        accountName == null || accountName.isEmpty
            ? business.name
            : accountName,
      ),
    l10n.reminderThanks,
  ].join(' ');
}
