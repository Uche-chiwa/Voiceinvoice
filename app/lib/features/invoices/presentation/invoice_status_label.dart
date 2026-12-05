import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';

String invoiceStatusLabel(AppLocalizations l10n, InvoiceStatus status) =>
    switch (status) {
      InvoiceStatus.draft => l10n.statusDraft,
      InvoiceStatus.generated => l10n.statusGenerated,
      InvoiceStatus.shared => l10n.statusShared,
      InvoiceStatus.archived => l10n.statusArchived,
    };

/// Small pill: grey for drafts, soft green once issued.
class InvoiceStatusChip extends StatelessWidget {
  const InvoiceStatusChip(this.status, {super.key});

  final InvoiceStatus status;

  @override
  Widget build(BuildContext context) {
    final issued = status != InvoiceStatus.draft;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs / 2,
      ),
      decoration: BoxDecoration(
        color: issued ? AppColors.brandSoft : AppColors.fillStrong,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        invoiceStatusLabel(AppLocalizations.of(context), status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: issued ? AppColors.brandDark : AppColors.inkSecondary,
        ),
      ),
    );
  }
}
