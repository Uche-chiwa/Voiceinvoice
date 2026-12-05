import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';

/// "By continuing, you agree to the Terms of Service and Privacy Policy",
/// with both opening the terms page. Text, not a box to tick, so signing up
/// stays short.
class TermsNote extends StatelessWidget {
  const TermsNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.inkSecondary);
    final link = style?.copyWith(
      color: AppColors.brand,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.brand,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text('${l10n.byContinuing} ', style: style),
        GestureDetector(
          onTap: () => context.push(Routes.terms),
          child: Text(l10n.termsOfService, style: link),
        ),
        Text(' ${l10n.and} ', style: style),
        GestureDetector(
          onTap: () => context.push(Routes.terms),
          child: Text(l10n.privacyPolicy, style: link),
        ),
      ],
    );
  }
}
