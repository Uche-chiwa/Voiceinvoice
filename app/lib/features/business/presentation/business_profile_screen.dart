import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/files/stored_file_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/invoice_number.dart';
import '../../../core/utils/phone.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/business_repository.dart';
import 'business_type_labels.dart';

/// The business profile, read-only: what was filled in at setup and since.
/// The pencil at the top opens the editor, so nothing changes by accident.
///
/// Rows look like Settings: a grey icon tile, then the text, with thin
/// dividers between.
class BusinessProfileScreen extends ConsumerWidget {
  const BusinessProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final b = ref.watch(currentBusinessProvider).value;
    void edit() => context.push(Routes.editBusiness);

    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.xl,
        AppSpace.page,
        0,
      ),
      child: SectionTitle(title),
    );
    const divider = Divider(indent: 88);

    final List<Widget> rows;
    if (b == null) {
      rows = const [];
    } else {
      final type = BusinessType.values
          .where((t) => t.name == b.category)
          .firstOrNull;
      final example = InvoiceNumber(
        prefix: b.invoicePrefix,
        year: DateTime.now().year,
        sequence: 1,
      ).toString();
      rows = [
        _Field(icon: Symbols.badge, label: l10n.businessName, value: b.name),
        divider,
        _Field(
          icon: Symbols.call,
          label: l10n.businessPhone,
          value: formatPhone(b.phone),
        ),
        // Comes first: it's what gets customers paying.
        section(l10n.howCustomersPay),
        _Field(
          icon: Symbols.account_balance,
          label: l10n.bankName,
          value: b.bankName,
          onAdd: edit,
        ),
        divider,
        _Field(
          icon: Symbols.pin,
          label: l10n.accountNumber,
          value: b.accountNumber,
          onAdd: edit,
        ),
        divider,
        _Field(
          icon: Symbols.person,
          label: l10n.accountName,
          value: b.accountName,
          onAdd: edit,
        ),
        section(l10n.moreDetails),
        _Field(
          icon: Symbols.location_on,
          label: l10n.shopAddress,
          value: b.address,
          onAdd: edit,
        ),
        divider,
        _Field(
          icon: Symbols.category,
          label: l10n.businessType,
          value: type == null ? null : businessTypeLabel(l10n, type),
          onAdd: edit,
        ),
        divider,
        _PhotoField(
          icon: Symbols.storefront,
          label: l10n.storefrontPhoto,
          fileId: b.storefrontImagePath,
          onAdd: edit,
        ),
        divider,
        _PhotoField(
          icon: Symbols.workspace_premium,
          label: l10n.certificatePhoto,
          fileId: b.certificateImagePath,
          onAdd: edit,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.page,
            AppSpace.xl,
            AppSpace.page,
            0,
          ),
          child: NoteText(l10n.invoiceCodeNote(example)),
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            key: const Key('editBusiness'),
            tooltip: l10n.editBusiness,
            icon: const Icon(Symbols.edit),
            onPressed: b == null ? null : edit,
          ),
          const SizedBox(width: AppSpace.sm),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.xxl),
        children: [
          ScreenHeader(
            title: l10n.businessProfile,
            subtitle: l10n.businessSetupSubtitle,
          ),
          ...rows,
        ],
      ),
    );
  }
}

/// Small grey label above the value. Empty, the label is the main text with
/// a small "Tap to add" under it, and the row opens the editor.
class _Field extends StatelessWidget {
  const _Field({
    required this.icon,
    required this.label,
    required this.value,
    this.onAdd,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onAdd;

  /// E.g. the photo, when there is one.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final value = this.value;
    final empty = value == null || value.trim().isEmpty;
    return ListTile(
      leading: IconTile(icon: icon),
      onTap: empty ? onAdd : null,
      trailing: trailing,
      title: empty
          ? Text(label)
          : Text(
              label,
              style: text.bodySmall?.copyWith(color: AppColors.inkSecondary),
            ),
      subtitle: empty
          ? Row(
              children: [
                const Icon(
                  Symbols.add,
                  size: 14,
                  weight: 600,
                  color: AppColors.brand,
                ),
                const SizedBox(width: 2),
                Text(
                  l10n.tapToAdd,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            )
          : Text(value, style: text.bodyLarge),
    );
  }
}

class _PhotoField extends ConsumerWidget {
  const _PhotoField({
    required this.icon,
    required this.label,
    required this.fileId,
    this.onAdd,
  });

  final IconData icon;
  final String label;
  final String? fileId;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = fileId;
    final bytes = id == null
        ? null
        : ref.watch(storedFileBytesProvider(id)).value;
    if (bytes == null) {
      return _Field(icon: icon, label: label, value: null, onAdd: onAdd);
    }
    return ListTile(
      leading: IconTile(icon: icon),
      title: Text(label),
      trailing: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: Image.memory(bytes, width: 48, height: 48, fit: BoxFit.cover),
      ),
    );
  }
}
