import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/money/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../invoices/data/invoice_repository.dart';

/// An unfinished invoice shown as a slip of paper clipped above the
/// "Create an invoice" button. Only appears when a draft has items.
class UnfinishedSlip extends StatelessWidget {
  const UnfinishedSlip({super.key, required this.drafts});

  /// Newest first; the newest is shown, the rest counted.
  final List<InvoiceSummary> drafts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final latest = drafts.first;
    final customer = latest.customer;
    final name = customer == null || customer.isWalkIn
        ? l10n.walkInCustomer
        : customer.name;
    final more = drafts.length - 1;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The paper, very slightly askew.
          Transform.rotate(
            angle: -0.012,
            child: Material(
              color: AppColors.white,
              elevation: 3,
              shadowColor: const Color(0x40000000),
              borderRadius: BorderRadius.circular(3),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () =>
                    context.push(Routes.editInvoice(latest.invoice.id)),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.fieldBorder),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.lg,
                    AppSpace.md,
                    AppSpace.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              more > 0
                                  ? '${l10n.unfinishedInvoice} · ${l10n.moreUnfinished(more)}'
                                  : l10n.unfinishedInvoice,
                              style: text.bodySmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              name,
                              style: text.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              Money(latest.invoice.totalKobo).format(),
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        l10n.continueLabel,
                        style: text.labelMedium?.copyWith(
                          color: AppColors.brand,
                        ),
                      ),
                      const Icon(
                        Symbols.chevron_right,
                        size: 20,
                        color: AppColors.brand,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The paperclip over the top edge.
          Positioned(
            top: -18,
            left: AppSpace.xl,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: const Icon(
                Symbols.attach_file,
                size: 36,
                weight: 500,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
