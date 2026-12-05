import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../customers/data/customer_repository.dart';
import '../../customers/presentation/customer_form_sheet.dart';

/// Pick who the invoice is for. Resolves to the chosen customer (possibly
/// one just added), or null if dismissed.
Future<Customer?> showCustomerPicker(
  BuildContext context, {
  String? selectedId,
}) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _CustomerPicker(selectedId: selectedId),
    ),
  );
}

class _CustomerPicker extends ConsumerStatefulWidget {
  const _CustomerPicker({this.selectedId});

  final String? selectedId;

  @override
  ConsumerState<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends ConsumerState<_CustomerPicker> {
  String _query = '';

  Future<void> _addNew() async {
    final created = await showCustomerForm(context);
    if (created != null && mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();
    final customers = (ref.watch(customersProvider).value ?? const <Customer>[])
        .where(
          (c) =>
              q.isEmpty ||
              c.name.toLowerCase().contains(q) ||
              (c.phone ?? '').contains(q.replaceAll(' ', '')) ||
              (c.referenceNumber ?? '').toLowerCase().contains(q),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
          child: Text(l10n.chooseCustomer, style: text.headlineSmall),
        ),
        const SizedBox(height: AppSpace.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
          child: TextField(
            decoration: InputDecoration(
              hintText: l10n.search,
              prefixIcon: const Icon(Symbols.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        ListTile(
          leading: const IconTile(
            icon: Symbols.person_add,
            background: AppColors.brandSoft,
            foreground: AppColors.brandDark,
          ),
          title: Text(
            l10n.addNewCustomer,
            style: const TextStyle(color: AppColors.brand),
          ),
          onTap: _addNew,
        ),
        const Divider(indent: 88),
        Expanded(
          child: ListView.separated(
            itemCount: customers.length,
            separatorBuilder: (_, _) => const Divider(indent: 88),
            itemBuilder: (context, i) {
              final c = customers[i];
              final selected = c.id == widget.selectedId;
              final phone = c.phone;
              return ListTile(
                leading: c.isWalkIn
                    ? const IconTile(icon: Symbols.directions_walk)
                    : IconTile(letter: c.name.characters.first),
                title: Text(c.isWalkIn ? l10n.walkInCustomer : c.name),
                subtitle: phone == null ? null : Text(formatPhone(phone)),
                trailing: selected
                    ? const Icon(
                        Symbols.check_circle,
                        fill: 1,
                        color: AppColors.brand,
                      )
                    : null,
                onTap: () => Navigator.pop(context, c),
              );
            },
          ),
        ),
      ],
    );
  }
}
