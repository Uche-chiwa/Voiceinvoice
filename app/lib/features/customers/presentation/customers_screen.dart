import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/customer_repository.dart';
import 'customer_form_sheet.dart';

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final customers = ref.watch(customersProvider);
    return Scaffold(
      appBar: AppBar(),
      body: customers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.somethingWentWrong)),
        data: (items) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: ScreenHeader(title: l10n.customers)),
            SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(indent: 88),
              itemBuilder: (context, i) => _CustomerRow(customer: items[i]),
            ),
            if (items.every((c) => c.isWalkIn))
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Symbols.group,
                  message: l10n.noCustomersYet,
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: () => showCustomerForm(context),
          child: Text(l10n.addCustomer),
        ),
      ),
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (customer.isWalkIn) {
      return ListTile(
        leading: const IconTile(icon: Symbols.directions_walk),
        title: Text(l10n.walkInCustomer),
      );
    }
    // Phone under the name; the reference number stands on its own at the
    // right so the two never read as one value.
    final phone = customer.phone;
    final reference = customer.referenceNumber;
    return ListTile(
      leading: IconTile(letter: customer.name.characters.first),
      title: Text(customer.name),
      subtitle: phone == null ? null : Text(formatPhone(phone)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reference != null)
            Text(reference, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: AppSpace.xs),
          const Icon(Symbols.chevron_right),
        ],
      ),
      onTap: () => showCustomerForm(context, customer: customer),
    );
  }
}
