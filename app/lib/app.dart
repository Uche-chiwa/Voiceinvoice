import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/fallback_localizations.dart';
import 'core/router/app_router.dart';
import 'core/sync/sync_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/update/update_banner.dart';
import 'l10n/gen/app_localizations.dart';

class VoiceInvoiceApp extends ConsumerWidget {
  const VoiceInvoiceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep background sync running for the whole session (listen, not
    // watch, so status changes don't rebuild the app).
    ref.listen(syncControllerProvider, (_, _) {});
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => UpdateBanner(child: child!),
      // Everything the app shows and writes is in English. Traders can still
      // speak Pidgin to the voice reader; the Pidgin strings are kept for
      // later.
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        // Flutter has no built-in Material strings for Nigerian Pidgin (pcm);
        // these fall back to English for framework widgets.
        FallbackMaterialLocalizationsDelegate(),
        FallbackCupertinoLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
