import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/invoice_repository.dart';
import '../document/invoice_content.dart';
import '../document/invoice_paper.dart';
import '../document/invoice_pdf.dart';
import '../../payments/presentation/payment_labels.dart';
import '../../payments/presentation/record_payment_sheet.dart';

/// The invoice as a receipt, as the customer will see it (what history
/// opens): download it, or use the ⋮ menu to print, share or send on
/// WhatsApp; Edit opens the editor.
class InvoicePreviewScreen extends ConsumerStatefulWidget {
  const InvoicePreviewScreen({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  ConsumerState<InvoicePreviewScreen> createState() =>
      _InvoicePreviewScreenState();
}

class _InvoicePreviewScreenState extends ConsumerState<InvoicePreviewScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _markShared() =>
      ref.read(invoiceRepositoryProvider).markShared(widget.invoiceId);

  Future<void> _whatsApp(InvoiceContent content) => _run(() async {
    final to = content.customerWhatsApp;
    final uri = Uri.https('wa.me', to == null ? '/' : '/$to', {
      'text': content.whatsAppMessage,
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).couldNotOpenWhatsApp),
        ),
      );
      return;
    }
    await _markShared();
  });

  Future<void> _print(InvoiceContent content) => _run(() async {
    final bytes = await buildInvoicePdf(content);
    await Printing.layoutPdf(
      name: content.fileName,
      format: PdfPageFormat.roll80,
      onLayout: (_) async => bytes,
    );
  });

  Future<void> _download(InvoiceContent content) => _run(() async {
    final bytes = await buildInvoicePdf(content);
    // On the web this downloads the file; on phones it opens the share
    // sheet with the PDF.
    await Printing.sharePdf(bytes: bytes, filename: content.fileName);
    await _markShared();
  });

  Future<void> _share(InvoiceContent content) => _run(() async {
    final bytes = await buildInvoicePdf(content);
    await SharePlus.instance.share(
      ShareParams(
        text: content.whatsAppMessage,
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'application/pdf',
            name: content.fileName,
          ),
        ],
        fileNameOverrides: [content.fileName],
      ),
    );
    await _markShared();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(invoiceDocumentProvider(widget.invoiceId)).value;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final content = InvoiceContent(data, l10n);

    return Scaffold(
      backgroundColor: AppColors.fill,
      appBar: AppBar(
        backgroundColor: AppColors.fill,
        title: Text(content.number),
        actions: [
          TextButton.icon(
            icon: const Icon(Symbols.edit, size: 20),
            label: Text(l10n.edit),
            onPressed: () => context.push(Routes.editInvoice(widget.invoiceId)),
          ),
          // The other ways to send it.
          PopupMenuButton<_MoreAction>(
            tooltip: l10n.moreOptions,
            icon: const Icon(Symbols.more_vert),
            enabled: !_busy,
            color: AppColors.white,
            onSelected: (action) => switch (action) {
              _MoreAction.print => _print(content),
              _MoreAction.share => _share(content),
              _MoreAction.whatsApp => _whatsApp(content),
            },
            itemBuilder: (_) => [
              _menuItem(_MoreAction.print, Symbols.print, l10n.print),
              _menuItem(_MoreAction.share, Symbols.share, l10n.share),
              _menuItem(
                _MoreAction.whatsApp,
                Symbols.chat,
                l10n.sendOnWhatsApp,
              ),
            ],
          ),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.lg,
          AppSpace.lg,
          AppSpace.xxl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: InvoicePaper.width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (data.invoice.status != InvoiceStatus.draft) ...[
                  _PaymentCard(data: data),
                  const SizedBox(height: AppSpace.xl),
                ],
                InvoicePaper(content: content),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: AppColors.white,
        child: BottomAction(
          child: FilledButton(
            onPressed: _busy ? null : () => _download(content),
            child: _busy ? const ButtonSpinner() : Text(l10n.downloadPdf),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<_MoreAction> _menuItem(
    _MoreAction value,
    IconData icon,
    String label,
  ) => PopupMenuItem(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: AppSpace.md),
        Text(label),
      ],
    ),
  );
}

enum _MoreAction { print, share, whatsApp }

/// Paid / balance at a glance, each payment received (tap to remove a
/// mistake), and "Record payment" while money is still owed.
class _PaymentCard extends ConsumerWidget {
  const _PaymentCard({required this.data});

  final InvoiceDocumentData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = data.paymentSummary;
    final owed = summary.balance.kobo > 0;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: Row(
              children: [
                Expanded(child: Text(l10n.payment, style: text.titleMedium)),
                PaymentStatusChip(summary.status),
              ],
            ),
          ),
          AmountRow(label: l10n.total, value: summary.total.format()),
          AmountRow(label: l10n.amountPaid, value: summary.paid.format()),
          AmountRow(
            label: l10n.balanceDue,
            value: summary.balance.format(),
            emphasis: true,
          ),
          for (final p in data.payments) ...[
            const Divider(indent: AppSpace.lg, endIndent: AppSpace.lg),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
              ),
              leading: Icon(paymentMethodIcon(p.method), fill: 1),
              title: Text(Money(p.amountKobo).format()),
              subtitle: Text(
                '${paymentMethodLabel(l10n, p.method)} · '
                '${formatDate(p.paidAt.toLocal())}',
              ),
              trailing: const Icon(Symbols.close, size: 18),
              onTap: () => confirmRemovePayment(
                context,
                ref,
                paymentId: p.id,
                amount: Money(p.amountKobo),
              ),
            ),
          ],
          if (owed)
            Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: OutlinedButton.icon(
                icon: const Icon(Symbols.add),
                label: Text(l10n.recordPayment),
                onPressed: () => showRecordPayment(
                  context,
                  invoiceId: data.invoice.id,
                  balance: summary.balance,
                ),
              ),
            )
          else
            const SizedBox(height: AppSpace.md),
        ],
      ),
    );
  }
}
