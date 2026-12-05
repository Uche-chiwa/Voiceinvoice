import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../data/customer_repository.dart';

/// Opens the add/edit customer sheet. Resolves to the saved customer, or
/// null if the sheet was dismissed or the customer deleted.
Future<Customer?> showCustomerForm(BuildContext context, {Customer? customer}) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CustomerFormSheet(customer: customer),
  );
}

class CustomerFormSheet extends ConsumerStatefulWidget {
  const CustomerFormSheet({super.key, this.customer});

  /// Null when adding a new customer.
  final Customer? customer;

  @override
  ConsumerState<CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends ConsumerState<CustomerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.customer?.name);
  late final _phone = TextEditingController(
    text: switch (widget.customer?.phone) {
      final phone? => formatPhoneNational(phone),
      null => null,
    },
  );
  String? _phoneError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _phoneError = null);
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final business = ref.read(currentBusinessProvider).requireValue!;
    final repo = ref.read(customerRepositoryProvider);
    final existing = widget.customer;
    final phone = _phone.text.trim().isEmpty
        ? null
        : normalizePhone(_phone.text);

    setState(() => _saving = true);
    try {
      // Phone is the primary duplicate key: block.
      if (phone != null) {
        final samePhone = await repo.findByPhone(
          business.id,
          phone,
          excludeId: existing?.id,
        );
        if (samePhone != null) {
          setState(() => _phoneError = l10n.phoneBelongsTo(samePhone.name));
          return;
        }
      }
      // Name is the secondary key: warn, but allow.
      final sameName = await repo.findByName(
        business.id,
        _name.text,
        excludeId: existing?.id,
      );
      if (sameName != null && mounted) {
        final proceed = await showConfirmDialog(
          context,
          message: l10n.similarCustomer(sameName.name),
          confirmLabel: l10n.saveAnyway,
        );
        if (!proceed) return;
      }

      final saved = existing == null
          ? await repo.create(
              businessId: business.id,
              name: _name.text,
              phone: phone,
            )
          : await repo.update(existing.id, name: _name.text, phone: phone);
      if (mounted) Navigator.pop(context, saved);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final customer = widget.customer!;
    final confirmed = await showConfirmDialog(
      context,
      message: l10n.deleteConfirm(customer.name),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(customerRepositoryProvider).delete(customer.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final customer = widget.customer;
    final reference = customer?.referenceNumber;
    return Form(
      key: _formKey,
      child: FormSheet(
        title: customer != null ? l10n.editCustomer : l10n.addCustomer,
        children: [
          LabeledField(
            label: l10n.customerName,
            required: true,
            child: TextFormField(
              controller: _name,
              autofocus: customer == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          LabeledField(
            label: l10n.phoneNumber,
            child: TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: const [PhoneInputFormatter()],
              decoration: InputDecoration(
                prefixIcon: const PhonePrefix(),
                hintText: '803 123 4567',
                errorText: _phoneError,
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? null
                  : normalizePhone(v) == null
                  ? l10n.invalidPhone
                  : null,
              onFieldSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            reference == null
                ? l10n.referenceAuto
                : l10n.referenceLabel(reference),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const ButtonSpinner() : Text(l10n.save),
          ),
          if (customer != null) ...[
            const SizedBox(height: AppSpace.sm),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: _saving ? null : _delete,
              child: Text(l10n.delete),
            ),
          ],
        ],
      ),
    );
  }
}
