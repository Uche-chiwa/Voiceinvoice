import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/reminder_repository.dart';
import 'reminder_sheet.dart';

/// On the home screen: "Ada Obi has owed ₦30,000 for 9 days" with a
/// Remind button, for the biggest overdue debt nobody has reminded about in
/// the last few days. "Later" hides it until the app is opened again.
class DebtNudge extends ConsumerStatefulWidget {
  const DebtNudge({super.key});

  @override
  ConsumerState<DebtNudge> createState() => _DebtNudgeState();
}

class _DebtNudgeState extends ConsumerState<DebtNudge> {
  final _dismissed = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final debts = ref.watch(customerDebtsProvider).value ?? const [];
    final debt = debts
        .where((d) => d.needsNudge(now) && !_dismissed.contains(d.customer!.id))
        .firstOrNull;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: debt == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpace.lg),
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Symbols.notifications_active,
                          size: 22,
                          fill: 1,
                          color: AppColors.warningDark,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Text(
                            l10n.debtNudge(
                              debt.customer!.name,
                              debt.total.format(),
                              debt.daysOwed(now),
                            ),
                            style: text.bodyLarge?.copyWith(
                              color: AppColors.warningDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.warningDark,
                          ),
                          onPressed: () =>
                              setState(() => _dismissed.add(debt.customer!.id)),
                          child: Text(l10n.later),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.warningDark,
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () => showReminderSheet(context, debt),
                          child: Text(l10n.remind),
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
