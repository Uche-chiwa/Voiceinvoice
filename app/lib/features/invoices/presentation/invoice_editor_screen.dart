import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/dates.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/invoice_totals.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../customers/data/customer_repository.dart';
import '../../customers/presentation/customer_form_sheet.dart';
import '../../products/data/product_repository.dart';
import '../../voice/presentation/voice_sheet.dart';
import '../data/invoice_repository.dart';
import 'customer_picker_sheet.dart';
import 'invoice_status_label.dart';
import 'item_form_sheet.dart';

/// The invoice builder. Every change is written immediately, so a draft is
/// never lost to a call or a dead battery.
///
/// - Draft: "Generate invoice" issues it and opens the receipt.
/// - Generated (opened via Edit on the receipt): "Save" appears once
///   something changes and returns to the updated receipt. Leaving without
///   tapping Save still saves, so the receipt and stock never fall behind
///   what's on screen.
class InvoiceEditorScreen extends ConsumerStatefulWidget {
  const InvoiceEditorScreen({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  ConsumerState<InvoiceEditorScreen> createState() =>
      _InvoiceEditorScreenState();
}

class _InvoiceEditorScreenState extends ConsumerState<InvoiceEditorScreen> {
  bool _generating = false;

  Future<void> _speak() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final added = (await showVoiceSheet(
      context,
      invoiceId: widget.invoiceId,
    ))?.added;
    if (added != null && added > 0) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.voiceItemsAdded(added))),
      );
    }
  }

  /// What the invoice said when this screen opened (or was last saved): its
  /// customer and every line. Comparing content, not the updated-at time,
  /// because times are stored in whole seconds and a quick edit would be
  /// missed.
  String? _savedVersion;

  static String _signature(Invoice invoice, List<InvoiceItem> items) => [
    invoice.customerId,
    invoice.totalKobo,
    for (final i in items)
      '${i.id}|${i.description}|${i.quantity}|${i.unit}|${i.unitPriceKobo}',
  ].join(';');

  bool _hasEdits(Invoice invoice, List<InvoiceItem> items) {
    final now = _signature(invoice, items);
    _savedVersion ??= now;
    return now != _savedVersion;
  }

  Future<void> _generate({required bool wasDraft}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _generating = true);
    try {
      final invoice = await ref
          .read(invoiceRepositoryProvider)
          .generate(widget.invoiceId);
      _savedVersion = _signature(
        invoice,
        await ref.read(invoiceItemsProvider(widget.invoiceId).future),
      );
      if (!mounted) return;
      if (wasDraft) {
        // A new invoice goes straight to its receipt.
        context.pushReplacement(Routes.invoice(invoice.id));
      } else {
        // Back to the receipt it was opened from, now updated.
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.invoice(invoice.id));
        }
        messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceUpdated)));
      }
    } on EmptyInvoiceException {
      messenger.showSnackBar(SnackBar(content: Text(l10n.addAtLeastOneItem)));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _searchCustomers(Invoice invoice) async {
    final customer = await showCustomerPicker(
      context,
      selectedId: invoice.customerId,
    );
    if (customer != null) {
      await ref
          .read(invoiceRepositoryProvider)
          .setCustomer(invoice.id, customer.id);
    }
  }

  Future<void> _addCustomer(Invoice invoice) async {
    final customer = await showCustomerForm(context);
    if (customer != null) {
      await ref
          .read(invoiceRepositoryProvider)
          .setCustomer(invoice.id, customer.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final invoice = ref.watch(invoiceProvider(widget.invoiceId)).value;
    final itemsValue = ref.watch(invoiceItemsProvider(widget.invoiceId)).value;
    final items = itemsValue ?? const <InvoiceItem>[];

    if (invoice == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final customers = ref.watch(customersProvider).value ?? const <Customer>[];
    final customer = customers
        .where((c) => c.id == invoice.customerId)
        .firstOrNull;
    final walkIn = customers.where((c) => c.isWalkIn).firstOrNull;
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final total = Money(invoice.totalKobo);
    final isDraft = invoice.status == InvoiceStatus.draft;
    final issued = invoice.issuedAt;
    // Only compare once the items have loaded (their arrival is not an edit).
    final hasEdits =
        !isDraft && itemsValue != null && _hasEdits(invoice, itemsValue);

    return PopScope(
      // Leaving a generated invoice with edits still saves them (stock and
      // the receipt stay in step). The repository needs no context, so this
      // is safe after the screen has gone.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && hasEdits && items.isNotEmpty) {
          ref.read(invoiceRepositoryProvider).generate(widget.invoiceId);
        }
      },
      child: Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpace.xl),
          children: [
            // A new invoice is just "New invoice"; the number, date and status
            // appear once it's generated.
            ScreenHeader(
              title: invoice.invoiceNumber ?? l10n.newInvoice,
              subtitle: isDraft || issued == null
                  ? null
                  : l10n.issuedOn(formatDate(issued.toLocal())),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isDraft) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InvoiceStatusChip(invoice.status),
                    ),
                    const SizedBox(height: AppSpace.xl),
                  ],

                  // Customer: adding one comes first; search finds saved ones.
                  // With none chosen, the sale is for a walk-in customer.
                  SectionTitle(l10n.customer),
                  GroupCard(
                    children: [
                      if (customer == null || customer.isWalkIn)
                        ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: AppSpace.lg,
                            right: AppSpace.sm,
                          ),
                          leading: const Icon(
                            Symbols.person_add,
                            color: AppColors.brand,
                          ),
                          title: Text(
                            l10n.addCustomer,
                            style: const TextStyle(color: AppColors.brand),
                          ),
                          trailing: IconButton(
                            tooltip: l10n.searchCustomers,
                            icon: const Icon(Symbols.search),
                            onPressed: () => _searchCustomers(invoice),
                          ),
                          onTap: () => _addCustomer(invoice),
                        )
                      else
                        ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: AppSpace.lg,
                            right: AppSpace.sm,
                          ),
                          leading: IconTile(
                            letter: customer.name.characters.first,
                            background: AppColors.white,
                          ),
                          title: Text(customer.name),
                          subtitle: switch (customer.phone) {
                            final phone? => Text(formatPhone(phone)),
                            null => null,
                          },
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l10n.searchCustomers,
                                icon: const Icon(Symbols.search),
                                onPressed: () => _searchCustomers(invoice),
                              ),
                              if (walkIn != null)
                                IconButton(
                                  tooltip: l10n.removeCustomer,
                                  icon: const Icon(Symbols.close),
                                  onPressed: () => ref
                                      .read(invoiceRepositoryProvider)
                                      .setCustomer(invoice.id, walkIn.id),
                                ),
                            ],
                          ),
                          onTap: () => _searchCustomers(invoice),
                        ),
                    ],
                  ),
                  if (customer == null || customer.isWalkIn) ...[
                    const SizedBox(height: AppSpace.sm),
                    NoteText(l10n.walkInNote),
                  ],
                  const SizedBox(height: AppSpace.xl),

                  // Items
                  SectionTitle(l10n.items),
                  GroupCard(
                    children: [
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(AppSpace.lg),
                          child: Text(l10n.noItemsYet, style: text.bodyMedium),
                        ),
                      for (final item in items) _ItemRow(item: item),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.lg,
                        ),
                        leading: const Icon(
                          Symbols.mic,
                          fill: 1,
                          color: AppColors.brand,
                        ),
                        title: Text(
                          l10n.speakItems,
                          style: const TextStyle(color: AppColors.brand),
                        ),
                        onTap: _speak,
                      ),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.lg,
                        ),
                        leading: const Icon(
                          Symbols.add,
                          color: AppColors.brand,
                        ),
                        title: Text(
                          l10n.addItem,
                          style: const TextStyle(color: AppColors.brand),
                        ),
                        onTap: () =>
                            showItemForm(context, invoiceId: invoice.id),
                      ),
                    ],
                  ),
                  if (products.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.md),
                    Text(l10n.quickAdd, style: text.bodySmall),
                    const SizedBox(height: AppSpace.sm),
                    // One row, scrolls sideways: keeps the totals in view.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final p in products) ...[
                            ActionChip(
                              avatar: const Icon(Symbols.add, size: 18),
                              label: Text(
                                '${p.name} · ${Money(p.defaultPriceKobo).format()}',
                              ),
                              onPressed: () => ref
                                  .read(invoiceRepositoryProvider)
                                  .addItem(
                                    invoice.id,
                                    description: p.name,
                                    quantity: 1,
                                    unitPrice: Money(p.defaultPriceKobo),
                                    unit: p.unit,
                                    productId: p.id,
                                  ),
                            ),
                            const SizedBox(width: AppSpace.sm),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.xl),

                  // Totals (discounts and VAT are out of scope for the MVP).
                  GroupCard(
                    children: [
                      AmountRow(label: l10n.subtotal, value: total.format()),
                      AmountRow(
                        label: l10n.total,
                        value: total.format(),
                        emphasis: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          above: Row(
            children: [
              Text(l10n.total, style: text.titleLarge),
              const Spacer(),
              Text(total.format(), style: text.headlineMedium),
            ],
          ),
          child: FilledButton(
            // Drafts: generate. Generated: Save lights up once something
            // has changed.
            onPressed: _generating || items.isEmpty || (!isDraft && !hasEdits)
                ? null
                : () => _generate(wasDraft: isDraft),
            child: _generating
                ? const ButtonSpinner()
                : Text(isDraft ? l10n.generateInvoice : l10n.save),
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final InvoiceItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final price = Money(item.unitPriceKobo);
    final unit = item.unit;
    final quantity = unit == null
        ? formatQuantity(item.quantity)
        : '${formatQuantity(item.quantity)} $unit';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      title: Text(item.description),
      subtitle: Text(l10n.quantityTimesPrice(quantity, price.format())),
      trailing: Text(
        lineTotal(quantity: item.quantity, unitPrice: price).format(),
        style: text.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: () => showItemForm(context, invoiceId: item.invoiceId, item: item),
    );
  }
}
