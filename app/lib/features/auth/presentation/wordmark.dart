import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';

/// "VoiceInvoice" set large and tight, white on brand (the splash screen).
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).appTitle,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.displaySmall
        ?.copyWith(color: AppColors.white),
  );
}
