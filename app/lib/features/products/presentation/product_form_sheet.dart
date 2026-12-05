import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../data/product_repository.dart';

Future<void> showProductForm(BuildContext context, {Product? product}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ProductFormSheet(product: product),
  );
}

class ProductFormSheet extends ConsumerStatefulWidget {
  const ProductFormSheet({super.key, this.product});

  /// Null when adding a new product.
  final Product? product;

  @override
  ConsumerState<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
    text: widget.product == null
        ? null
        : Money(widget.product!.defaultPriceKobo).toInputString(),
  );
  late final _unit = TextEditingController(text: widget.product?.unit);
  late final _stock = TextEditingController(
    text: switch (widget.product?.stockQuantity) {
      final q? => formatQuantity(q),
      null => null,
    },
  );
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _unit.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _nameError = null);
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final business = ref.read(currentBusinessProvider).requireValue!;
    final repo = ref.read(productRepositoryProvider);
    final existing = widget.product;

    setState(() => _saving = true);
    try {
      final duplicate = await repo.findByName(
        business.id,
        _name.text,
        excludeId: existing?.id,
      );
      if (duplicate != null) {
        setState(() => _nameError = l10n.productExists(duplicate.name));
        return;
      }
      final price = Money.tryParse(_price.text)!;
      final stock = parseQuantity(_stock.text);
      if (existing == null) {
        await repo.create(
          businessId: business.id,
          name: _name.text,
          defaultPrice: price,
          unit: _unit.text,
          stockQuantity: stock,
        );
      } else {
        await repo.update(
          existing.id,
          name: _name.text,
          defaultPrice: price,
          unit: _unit.text,
          stockQuantity: stock,
        );
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final product = widget.product!;
    final confirmed = await showConfirmDialog(
      context,
      message: l10n.deleteConfirm(product.name),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(productRepositoryProvider).delete(product.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEditing = widget.product != null;
    return Form(
      key: _formKey,
      child: FormSheet(
        title: isEditing ? l10n.editProduct : l10n.addProduct,
        children: [
          LabeledField(
            label: l10n.productName,
            required: true,
            child: TextFormField(
              controller: _name,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Rice',
                errorText: _nameError,
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          LabeledField(
            label: l10n.pricePerUnit,
            required: true,
            child: TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(hintText: '20,000'),
              validator: (v) =>
                  Money.tryParse(v ?? '') == null ? l10n.invalidPrice : null,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: l10n.unit,
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(hintText: 'bag'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: LabeledField(
                  label: l10n.quantityInStock,
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(hintText: '0'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? null
                        : parseQuantity(v) == null
                        ? l10n.invalidQuantity
                        : null,
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const ButtonSpinner() : Text(l10n.save),
          ),
          if (isEditing) ...[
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
