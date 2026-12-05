import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/invoice_totals.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../products/data/product_repository.dart';
import '../data/invoice_repository.dart';

/// Add an item to [invoiceId], or edit [item].
Future<void> showItemForm(
  BuildContext context, {
  required String invoiceId,
  InvoiceItem? item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ItemFormSheet(invoiceId: invoiceId, item: item),
  );
}

class ItemFormSheet extends ConsumerStatefulWidget {
  const ItemFormSheet({super.key, required this.invoiceId, this.item});

  final String invoiceId;
  final InvoiceItem? item;

  @override
  ConsumerState<ItemFormSheet> createState() => _ItemFormSheetState();
}

class _ItemFormSheetState extends ConsumerState<ItemFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.description);
  late final _quantity = TextEditingController(
    text: formatQuantity(widget.item?.quantity ?? 1),
  );
  late final _price = TextEditingController(
    text: switch (widget.item) {
      final i? => Money(i.unitPriceKobo).toInputString(),
      null => null,
    },
  );
  late final _unit = TextEditingController(text: widget.item?.unit);

  /// Set when the trader picks one of their products.
  late String? _productId = widget.item?.productId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _quantity, _price]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _quantity, _price, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _pickProduct(Product product) {
    setState(() {
      _productId = product.id;
      _name.text = product.name;
      _price.text = Money(product.defaultPriceKobo).toInputString();
      _unit.text = product.unit ?? '';
    });
  }

  void _step(double by) {
    final current = parseQuantity(_quantity.text) ?? 0;
    final next = (current + by).clamp(1, double.infinity).toDouble();
    _quantity.text = formatQuantity(next);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(invoiceRepositoryProvider);
    final quantity = parseQuantity(_quantity.text)!;
    final price = Money.tryParse(_price.text)!;
    setState(() => _saving = true);
    try {
      final item = widget.item;
      if (item == null) {
        await repo.addItem(
          widget.invoiceId,
          description: _name.text,
          quantity: quantity,
          unitPrice: price,
          unit: _unit.text,
          productId: _productId,
        );
      } else {
        await repo.updateItem(
          item.id,
          description: _name.text,
          quantity: quantity,
          unitPrice: price,
          unit: _unit.text,
        );
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final item = widget.item!;
    final confirmed = await showConfirmDialog(
      context,
      message: l10n.deleteConfirm(item.description),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(invoiceRepositoryProvider).removeItem(item.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final isEditing = widget.item != null;

    // Suggest the trader's products that match what's typed (new items only).
    final query = _name.text.trim().toLowerCase();
    final suggestions = isEditing || _productId != null
        ? const <Product>[]
        : (ref.watch(productsProvider).value ?? const <Product>[])
              .where(
                (p) => query.isEmpty || p.name.toLowerCase().contains(query),
              )
              .take(6)
              .toList();

    final quantity = parseQuantity(_quantity.text);
    final price = Money.tryParse(_price.text);
    final total = quantity != null && price != null
        ? lineTotal(quantity: quantity, unitPrice: price)
        : null;

    return Form(
      key: _formKey,
      child: FormSheet(
        title: isEditing ? l10n.editItem : l10n.addItem,
        children: [
          LabeledField(
            label: l10n.itemName,
            required: true,
            child: TextFormField(
              controller: _name,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Rice'),
              onChanged: (_) {
                if (_productId != null) setState(() => _productId = null);
              },
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null,
            ),
          ),
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: AppSpace.md),
            Text(l10n.fromYourProducts, style: text.bodySmall),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final p in suggestions)
                  ActionChip(
                    label: Text(
                      '${p.name} · ${Money(p.defaultPriceKobo).format()}',
                    ),
                    onPressed: () => _pickProduct(p),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.lg),
          LabeledField(
            label: l10n.quantity,
            required: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepButton(icon: Symbols.remove, onTap: () => _step(-1)),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: TextFormField(
                    controller: _quantity,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: text.titleMedium,
                    decoration: const InputDecoration(),
                    validator: (v) {
                      final q = parseQuantity(v ?? '');
                      return q == null || q <= 0
                          ? l10n.invalidQuantityPositive
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                _StepButton(icon: Symbols.add, onTap: () => _step(1)),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: LabeledField(
                  label: l10n.pricePerUnit,
                  required: true,
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(hintText: '20,000'),
                    validator: (v) => Money.tryParse(v ?? '') == null
                        ? l10n.invalidPrice
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                flex: 2,
                child: LabeledField(
                  label: l10n.unit,
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(hintText: 'bag'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Row(
            children: [
              Expanded(child: Text(l10n.lineTotal, style: text.bodyLarge)),
              Text(
                total?.format() ?? '—',
                style: text.titleLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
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

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.fill,
      borderRadius: BorderRadius.circular(AppRadius.control),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(dimension: 56, child: Icon(icon, weight: 500)),
      ),
    );
  }
}
