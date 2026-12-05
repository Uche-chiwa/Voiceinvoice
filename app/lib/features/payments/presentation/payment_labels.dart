import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/payment_status.dart';
import '../../../l10n/gen/app_localizations.dart';

String paymentMethodLabel(AppLocalizations l10n, PaymentMethod method) =>
    switch (method) {
      PaymentMethod.cash => l10n.methodCash,
      PaymentMethod.bankTransfer => l10n.methodTransfer,
      PaymentMethod.pos => l10n.methodPos,
      PaymentMethod.mobileMoney => l10n.methodMobileMoney,
    };

IconData paymentMethodIcon(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => Symbols.payments,
  PaymentMethod.bankTransfer => Symbols.account_balance,
  PaymentMethod.pos => Symbols.point_of_sale,
  PaymentMethod.mobileMoney => Symbols.smartphone,
};

String paymentStatusLabel(AppLocalizations l10n, PaymentStatus status) =>
    switch (status) {
      PaymentStatus.unpaid => l10n.paymentUnpaid,
      PaymentStatus.partiallyPaid => l10n.paymentPartlyPaid,
      PaymentStatus.paid => l10n.paymentPaid,
    };

/// Green Paid, amber Partly paid, red Unpaid: always with the word.
class PaymentStatusChip extends StatelessWidget {
  const PaymentStatusChip(this.status, {super.key});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (status) {
      PaymentStatus.paid => (AppColors.brandSoft, AppColors.brandDark),
      PaymentStatus.partiallyPaid => (
        AppColors.warningSoft,
        AppColors.warningDark,
      ),
      PaymentStatus.unpaid => (AppColors.dangerSoft, AppColors.dangerDark),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs / 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        paymentStatusLabel(AppLocalizations.of(context), status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}
