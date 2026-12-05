import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../onboarding/data/tour_store.dart';

/// Business profile and tips; Login (change email or password, for email
/// accounts); and at the bottom, Account: sign out and delete account.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authUserProvider).value;
    final account = switch (user) {
      AuthUser(:final phone?) => formatPhone(phone),
      AuthUser(:final email?, :final name?) => '$name · $email',
      AuthUser(:final email?) => email,
      _ => null,
    };

    Future<void> signOut() async {
      final confirmed = await showConfirmDialog(
        context,
        icon: Symbols.logout,
        title: l10n.signOutTitle,
        message: l10n.signOutMessage,
        confirmLabel: l10n.signOut,
      );
      if (confirmed) await ref.read(authServiceProvider).signOut();
    }

    Future<void> deleteAccount() async {
      final confirmed = await showConfirmDialog(
        context,
        icon: Symbols.delete_forever,
        title: l10n.deleteAccountTitle,
        message: l10n.deleteAccountMessage,
        points: [
          l10n.deleteLosesProfile,
          l10n.deleteLosesInvoices,
          l10n.deleteLosesCustomers,
          l10n.deleteLosesProducts,
          l10n.deleteLosesPayments,
        ],
        acknowledge: l10n.deleteAcknowledge,
        confirmLabel: l10n.deleteEverything,
        destructive: true,
      );
      if (!confirmed || !context.mounted || user == null) return;
      final auth = ref.read(authServiceProvider);
      final db = ref.read(appDatabaseProvider);
      final messenger = ScaffoldMessenger.of(context);
      final dialog = Navigator.of(context, rootNavigator: true);
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      var deleted = false;
      try {
        await auth.deleteAccount();
        deleted = true;
        await db.forgetOwner(user.id);
      } catch (_) {
        if (!deleted) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.deleteAccountFailed)),
          );
        }
      } finally {
        dialog.pop();
      }
      // Gone online, so leave even if this device couldn't be tidied.
      if (deleted) await auth.signOut().catchError((_) {});
    }

    Widget section(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.xl,
        AppSpace.page,
        0,
      ),
      child: SectionTitle(title),
    );

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.xl),
        children: [
          ScreenHeader(title: l10n.settings),
          ListTile(
            leading: const IconTile(icon: Symbols.storefront),
            title: Text(l10n.businessProfile),
            trailing: const Icon(Symbols.chevron_right),
            onTap: () => context.push(Routes.businessProfile),
          ),
          const Divider(indent: 88),
          ListTile(
            leading: const IconTile(icon: Symbols.lightbulb),
            title: Text(l10n.showTipsAgain),
            onTap: () {
              // Back home, then play the tour once the page is showing.
              final tour = ref.read(tourRequestsProvider.notifier);
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(Routes.dashboard);
              }
              Future<void>.delayed(
                const Duration(milliseconds: 400),
                tour.request,
              );
            },
          ),
          if (user?.hasPassword ?? false) ...[
            section(l10n.loginSection),
            ListTile(
              leading: const IconTile(icon: Symbols.mail),
              title: Text(l10n.changeEmail),
              subtitle: user?.email == null ? null : Text(user!.email!),
              trailing: const Icon(Symbols.chevron_right),
              onTap: () => context.push(Routes.changeEmail),
            ),
            const Divider(indent: 88),
            ListTile(
              leading: const IconTile(icon: Symbols.password),
              title: Text(l10n.changePassword),
              trailing: const Icon(Symbols.chevron_right),
              onTap: () => context.push(Routes.newPassword),
            ),
          ],
          section(l10n.accountSection),
          ListTile(
            key: const Key('signOut'),
            leading: const IconTile(icon: Symbols.logout),
            title: Text(l10n.signOut),
            subtitle: account == null ? null : Text(l10n.signedInAs(account)),
            onTap: signOut,
          ),
          const Divider(indent: 88),
          ListTile(
            key: const Key('deleteAccount'),
            leading: const IconTile(
              icon: Symbols.delete_forever,
              foreground: AppColors.danger,
            ),
            title: Text(
              l10n.deleteAccount,
              style: const TextStyle(color: AppColors.danger),
            ),
            subtitle: Text(l10n.deleteAccountHint),
            onTap: deleteAccount,
          ),
        ],
      ),
    );
  }
}
