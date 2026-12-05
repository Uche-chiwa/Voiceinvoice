import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Terms of Service and Privacy Policy for the test version.
///
/// DRAFT for people trying the app out. It is not legal advice; replace it
/// with reviewed terms (e.g. against the Nigeria Data Protection Act 2023)
/// before any public launch.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const _sections = <(String, List<String>)>[
    (
      'Terms of Service',
      [
        'VoiceInvoice is a test version shared so people can try it out. '
            'It may change, have mistakes, or be unavailable at times.',
        'You are responsible for the invoices you create and the details you '
            'enter, such as prices, quantities and customer information.',
        'Do not use the app for anything illegal or to mislead customers.',
        'Test data may be reset. Download a PDF of any invoice you need to '
            'keep.',
        'The app is provided "as is", without any guarantee.',
      ],
    ),
    (
      'Privacy Policy',
      [
        'What we collect: the phone number or Google email you sign in with; '
            'the business details, products, customers, invoices and payments '
            'you enter; and any photos you add (shop photo, certificate).',
        'Where it is kept: on your device, and backed up to our online '
            'database (Supabase), whose servers may be outside Nigeria. Sign-in '
            'codes are sent by SMS through Twilio.',
        "AI: the words of a spoken list, and the day's figures with customer "
            "names for the daily summary, are sent to Anthropic's AI service "
            '(Claude) to read the list and write the summary.',
        'Who can see it: only your account. We do not sell your information.',
        'Your customers: ask your customers before saving their phone numbers.',
        'Deleting your data: ask the person who shared this app with you to '
            'delete your account and everything in it.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.xxl),
        children: [
          ScreenHeader(
            title: '${l10n.termsOfService} & ${l10n.privacyPolicy}',
            subtitle: l10n.termsDraftNote,
          ),
          for (final (title, points) in _sections)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                0,
                AppSpace.page,
                AppSpace.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(title),
                  for (final point in points)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('•  ', style: text.bodyLarge),
                          Expanded(child: Text(point, style: text.bodyLarge)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
