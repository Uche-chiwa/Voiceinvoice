import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../business/data/business_repository.dart';
import '../data/reminder_repository.dart';
import '../domain/customer_debt.dart';

/// Shows a ready-made reminder for [debt] to send on WhatsApp or copy.
Future<void> showReminderSheet(BuildContext context, CustomerDebt debt) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ReminderSheet(debt: debt),
  );
}

/// The reminder (in English), with the amount, the invoice numbers and how
/// to pay. The text can be edited before sending; sending or copying
/// records that the customer was reminded.
class ReminderSheet extends ConsumerStatefulWidget {
  const ReminderSheet({super.key, required this.debt});

  final CustomerDebt debt;

  @override
  ConsumerState<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<ReminderSheet> {
  final _message = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The message is written in English (what the app writes in).
    final business = ref.read(currentBusinessProvider).value;
    if (business != null) {
      _message.text = reminderMessage(
        l10n: lookupAppLocalizations(const Locale('en')),
        debt: widget.debt,
        business: business,
      );
    }
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _record() async {
    final business = ref.read(currentBusinessProvider).value;
    if (business == null) return;
    await ref
        .read(reminderRepositoryProvider)
        .recordSent(business.id, widget.debt);
  }

  Future<void> _sendOnWhatsApp() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      final to = widget.debt.customer?.phone?.replaceAll(RegExp(r'\D'), '');
      final uri = Uri.https('wa.me', to == null ? '/' : '/$to', {
        'text': _message.text,
      });
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.couldNotOpenWhatsApp)),
        );
        return;
      }
      await _record();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.reminderOpened)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await Clipboard.setData(ClipboardData(text: _message.text));
    await _record();
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.messageCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final debt = widget.debt;
    final name = debt.customer?.name ?? '';
    final business = ref.watch(currentBusinessProvider).value;
    final hasBank =
        (business?.bankName?.trim().isNotEmpty ?? false) &&
        (business?.accountNumber?.trim().isNotEmpty ?? false);
    final hasPhone = debt.customer?.phone?.isNotEmpty ?? false;
    final days = debt.daysOwed(DateTime.now());

    return FormSheet(
      title: l10n.remindTitle(name),
      children: [
        Text(
          '${debt.total.format()} · ${l10n.invoicesCount(debt.invoices.length)}'
          ' · ${l10n.owedFor(days)}',
          style: text.bodyLarge?.copyWith(color: AppColors.inkSecondary),
        ),
        const SizedBox(height: AppSpace.xl),
        LabeledField(
          label: l10n.reminderMessageLabel,
          child: TextField(
            key: const Key('reminderMessage'),
            controller: _message,
            minLines: 5,
            maxLines: 10,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(),
          ),
        ),
        if (!hasBank) ...[
          const SizedBox(height: AppSpace.md),
          NoteText(l10n.addPaymentDetailsHint),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.push(Routes.businessProfile);
              },
              child: Text(l10n.addBankDetails),
            ),
          ),
        ],
        if (!hasPhone) ...[
          const SizedBox(height: AppSpace.md),
          NoteText(l10n.reminderNoPhone(name)),
        ],
        const SizedBox(height: AppSpace.xl),
        FilledButton(
          onPressed: _busy ? null : _sendOnWhatsApp,
          child: _busy ? const ButtonSpinner() : Text(l10n.sendOnWhatsApp),
        ),
        const SizedBox(height: AppSpace.sm),
        OutlinedButton(
          onPressed: _busy ? null : _copy,
          child: Text(l10n.copyMessage),
        ),
      ],
    );
  }
}
