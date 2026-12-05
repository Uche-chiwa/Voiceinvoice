import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/payment_status.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/payment_repository.dart';
import 'payment_labels.dart';

/// Record money received against an invoice. The amount starts at the full
/// balance (the common case); the method is chosen with big tiles.
Future<void> showRecordPayment(
  BuildContext context, {
  required String invoiceId,
  required Money balance,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => RecordPaymentSheet(invoiceId: invoiceId, balance: balance),
  );
}

class RecordPaymentSheet extends ConsumerStatefulWidget {
  const RecordPaymentSheet({
    super.key,
    required this.invoiceId,
    required this.balance,
  });

  final String invoiceId;
  final Money balance;

  @override
  ConsumerState<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends ConsumerState<RecordPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.balance.toInputString(),
  );
  final _note = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;
  String? _amountError;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _amountError = null);
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(paymentRepositoryProvider)
          .record(
            widget.invoiceId,
            amount: Money.tryParse(_amount.text)!,
            method: _method,
            note: _note.text,
          );
      if (mounted) Navigator.pop(context);
    } on OverpaymentException catch (e) {
      setState(() => _amountError = l10n.moreThanBalance(e.balance.format()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: FormSheet(
        title: l10n.recordPayment,
        children: [
          Text(
            l10n.balanceDueAmount(widget.balance.format()),
            style: text.bodyLarge?.copyWith(color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpace.xl),
          LabeledField(
            label: l10n.amountReceived,
            required: true,
            child: TextFormField(
              key: const Key('paymentAmount'),
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: text.titleLarge,
              decoration: InputDecoration(
                prefixText: '₦ ',
                errorText: _amountError,
              ),
              validator: (v) {
                final amount = Money.tryParse(v ?? '');
                return amount == null || amount.kobo <= 0
                    ? l10n.invalidPrice
                    : null;
              },
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              label: Text(l10n.fullBalance(widget.balance.format())),
              onPressed: () => _amount.text = widget.balance.toInputString(),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          Text(l10n.paidWith, style: text.labelMedium),
          const SizedBox(height: AppSpace.sm),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpace.md,
            crossAxisSpacing: AppSpace.md,
            childAspectRatio: 2.6,
            children: [
              for (final method in PaymentMethod.values)
                _MethodTile(
                  method: method,
                  selected: method == _method,
                  onTap: () => setState(() => _method = method),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          LabeledField(
            label: '${l10n.note} ${l10n.optional}',
            child: TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const ButtonSpinner() : Text(l10n.recordPayment),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.brandSoft : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(
            color: selected ? AppColors.brand : AppColors.fieldBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Row(
              children: [
                Icon(
                  paymentMethodIcon(method),
                  size: 22,
                  fill: 1,
                  color: selected ? AppColors.brandDark : AppColors.ink,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    paymentMethodLabel(l10n, method),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? AppColors.brandDark : AppColors.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Confirm then remove a payment recorded by mistake.
Future<void> confirmRemovePayment(
  BuildContext context,
  WidgetRef ref, {
  required String paymentId,
  required Money amount,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    message: l10n.removePaymentConfirm(amount.format()),
    confirmLabel: l10n.remove,
    destructive: true,
  );
  if (confirmed) await ref.read(paymentRepositoryProvider).remove(paymentId);
}
