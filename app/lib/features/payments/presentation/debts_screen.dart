import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/money/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../invoices/data/invoice_repository.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/domain/customer_debt.dart';
import '../../reminders/presentation/reminder_sheet.dart';

/// "Who owes you": one card per customer, biggest debt first, with how
/// long they've owed, when they were last reminded, their unpaid invoices
/// and a Remind button. Walk-in sales come last (nobody to remind).
class DebtsScreen extends ConsumerWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final debts = ref.watch(customerDebtsProvider).value ?? const [];
    final total = debts.fold(Money.zero, (sum, d) => sum + d.total);

    return Scaffold(
      appBar: AppBar(),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: ScreenHeader(
              title: l10n.whoOwesYou,
              subtitle: debts.isEmpty ? null : l10n.totalOwed(total.format()),
            ),
          ),
          if (debts.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Symbols.verified,
                message: l10n.nobodyOwesYou,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                0,
                AppSpace.page,
                AppSpace.xxl,
              ),
              sliver: SliverList.separated(
                itemCount: debts.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
                itemBuilder: (_, i) => _DebtCard(debts[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard(this.debt);

  final CustomerDebt debt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final days = debt.daysOwed(now);
    final reminded = debt.daysSinceReminded(now);
    final name = debt.canRemind ? debt.customer!.name : l10n.walkInCustomer;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.fill,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(name, style: text.titleMedium)),
              Text(
                debt.total.format(),
                style: text.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${l10n.invoicesCount(debt.invoices.length)} · '
                '${l10n.owedFor(days)}',
                style: text.bodyMedium?.copyWith(color: AppColors.inkSecondary),
              ),
              if (debt.isOverdue(now)) const _OverdueChip(),
            ],
          ),
          if (reminded != null) ...[
            const SizedBox(height: AppSpace.xs),
            Row(
              children: [
                const Icon(
                  Symbols.done_all,
                  size: 16,
                  color: AppColors.brandDark,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  l10n.remindedAgo(reminded),
                  style: text.bodySmall?.copyWith(color: AppColors.brandDark),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.sm),
          for (final s in debt.invoices) _InvoiceLine(s),
          if (debt.canRemind)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Symbols.chat, size: 20),
                label: Text(l10n.remind),
                onPressed: () => showReminderSheet(context, debt),
              ),
            )
          else
            const SizedBox(height: AppSpace.sm),
        ],
      ),
    );
  }
}

class _InvoiceLine extends StatelessWidget {
  const _InvoiceLine(this.summary);

  final InvoiceSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final invoice = summary.invoice;
    final issued = invoice.issuedAt;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.control),
      onTap: () => context.push(Routes.invoice(invoice.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                [
                  ?invoice.invoiceNumber,
                  if (issued != null) formatDate(issued.toLocal()),
                ].join(' · '),
                style: text.bodyMedium,
              ),
            ),
            Text(
              summary.balance.format(),
              style: text.bodyMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            const Icon(
              Symbols.chevron_right,
              size: 18,
              color: AppColors.inkSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _OverdueChip extends StatelessWidget {
  const _OverdueChip();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        l10n.overdue,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.dangerDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
