import '../../../l10n/gen/app_localizations.dart';
import '../data/business_repository.dart';

String businessTypeLabel(AppLocalizations l10n, BusinessType type) =>
    switch (type) {
      BusinessType.provisions => l10n.businessTypeProvisions,
      BusinessType.fashion => l10n.businessTypeFashion,
      BusinessType.electronics => l10n.businessTypeElectronics,
      BusinessType.beauty => l10n.businessTypeBeauty,
      BusinessType.building => l10n.businessTypeBuilding,
      BusinessType.food => l10n.businessTypeFood,
      BusinessType.pharmacy => l10n.businessTypePharmacy,
      BusinessType.other => l10n.businessTypeOther,
    };
