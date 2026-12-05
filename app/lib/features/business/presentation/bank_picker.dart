import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Banks and payment apps traders commonly receive money in, by the name
/// customers know them by. Not exhaustive: the picker also takes a typed
/// name.
const nigerianBanks = [
  'Access Bank',
  'Citibank',
  'Ecobank',
  'Fidelity Bank',
  'First Bank',
  'FCMB',
  'Globus Bank',
  'GTBank',
  'Jaiz Bank',
  'Keystone Bank',
  'Kuda',
  'Lotus Bank',
  'Moniepoint',
  'Opay',
  'Optimus Bank',
  'Palmpay',
  'Paga',
  'Parallex Bank',
  'Polaris Bank',
  'PremiumTrust Bank',
  'Providus Bank',
  'Signature Bank',
  'Stanbic IBTC',
  'Standard Chartered',
  'Sterling Bank',
  'SunTrust Bank',
  'TAJBank',
  'Titan Trust Bank',
  'UBA',
  'Union Bank',
  'Unity Bank',
  'VFD Microfinance Bank',
  'Wema Bank (ALAT)',
  'Zenith Bank',
  'FairMoney',
  'Carbon',
  '9PSB',
];

/// A searchable list of banks; returns the one tapped, or null.
Future<String?> showBankPicker(BuildContext context, {String? current}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BankPicker(current: current),
    );

class _BankPicker extends StatefulWidget {
  const _BankPicker({this.current});

  final String? current;

  @override
  State<_BankPicker> createState() => _BankPickerState();
}

class _BankPickerState extends State<_BankPicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _search.text.trim();
    final q = query.toLowerCase();
    final matches = nigerianBanks
        .where((b) => b.toLowerCase().contains(q))
        .toList();
    final exact = nigerianBanks.any((b) => b.toLowerCase() == q);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                0,
                AppSpace.page,
                AppSpace.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.chooseBank,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpace.lg),
                  TextField(
                    key: const Key('bankSearch'),
                    controller: _search,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: l10n.searchBanks,
                      prefixIcon: const Icon(Symbols.search),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final bank in matches)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.page,
                      ),
                      title: Text(bank),
                      trailing: bank == widget.current
                          ? const Icon(Symbols.check, color: AppColors.brand)
                          : null,
                      onTap: () => Navigator.pop(context, bank),
                    ),
                  // Not listed: use what they typed.
                  if (query.isNotEmpty && !exact)
                    ListTile(
                      key: const Key('useTypedBank'),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.page,
                      ),
                      leading: const Icon(Symbols.add),
                      title: Text(l10n.useTypedBank(query)),
                      onTap: () => Navigator.pop(context, query),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
