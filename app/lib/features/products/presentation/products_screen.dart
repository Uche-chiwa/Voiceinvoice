import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/utils/quantity.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/product_repository.dart';
import 'product_form_sheet.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider);
    return Scaffold(
      appBar: AppBar(),
      body: products.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.somethingWentWrong)),
        data: (items) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: ScreenHeader(title: l10n.products)),
            if (items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Symbols.inventory_2,
                  message: l10n.noProductsYet,
                ),
              )
            else
              SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(indent: 88),
                itemBuilder: (context, i) => _ProductRow(product: items[i]),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: () => showProductForm(context),
          child: Text(l10n.addProduct),
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final unit = product.unit;
    final stock = product.stockQuantity;
    final details = [
      if (unit != null) l10n.perUnit(unit),
      if (stock != null)
        l10n.inStock(
          unit == null
              ? formatQuantity(stock)
              : '${formatQuantity(stock)} $unit',
        ),
    ].join(' · ');
    return ListTile(
      leading: IconTile(letter: product.name.characters.first),
      title: Text(product.name),
      subtitle: details.isEmpty ? null : Text(details),
      trailing: Text(
        Money(product.defaultPriceKobo).format(),
        style: text.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: () => showProductForm(context, product: product),
    );
  }
}
