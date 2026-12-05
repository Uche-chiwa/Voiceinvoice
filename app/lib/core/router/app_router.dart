import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/email_auth_screen.dart';
import '../../features/auth/presentation/password_screens.dart';
import '../../features/auth/presentation/phone_sign_in_screen.dart';
import '../../features/auth/presentation/terms_screen.dart';
import '../../features/auth/presentation/verify_code_screen.dart';
import '../../features/auth/presentation/wordmark.dart';
import '../../features/business/data/business_repository.dart';
import '../../features/business/presentation/business_profile_screen.dart';
import '../../features/business/presentation/business_setup_screen.dart';
import '../../features/customers/presentation/customers_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/invoices/presentation/invoice_editor_screen.dart';
import '../../features/invoices/presentation/invoice_preview_screen.dart';
import '../../features/invoices/presentation/new_invoice_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/payments/presentation/debts_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../auth/auth_service.dart';
import '../theme/app_theme.dart';

abstract final class Routes {
  static const splash = '/splash';

  /// Where signed-out people land; links to [login].
  static const signUp = '/signup';
  static const login = '/login';

  /// Phone (SMS code) sign-in: kept for later, not linked for now (a
  /// Twilio trial only texts verified numbers).
  static const phoneSignIn = '/login/phone';
  static const verifyCode = '/login/verify';
  static const forgotPassword = '/login/forgot';

  /// Signed in: choose a new password (after a reset link, or Settings).
  static const newPassword = '/password';
  static const changeEmail = '/email';

  /// Readable signed in or out (linked from the sign-up checkbox).
  static const terms = '/terms';
  static const businessSetup = '/setup';
  static const businessProfile = '/business';

  /// Opened from the profile's pencil.
  static const editBusiness = '/business/edit';
  static const settings = '/settings';
  static const notifications = '/notifications';
  static const dashboard = '/';
  static const newInvoice = '/invoices/new';

  /// The invoice as a receipt (what history opens).
  static String invoice(String id) => '/invoices/$id';

  /// The editor. A sibling of [invoice], not a child, so a draft's editor
  /// doesn't sit on top of an unfinished receipt.
  static String editInvoice(String id) => '/edit-invoice/$id';
  static const debts = '/debts';
  static const customers = '/customers';
  static const products = '/products';
  static const reports = '/reports';

  /// Reachable while signed out.
  static const signedOut = {
    signUp,
    login,
    phoneSignIn,
    verifyCode,
    forgotPassword,
  };
}

/// How long the splash stays up at least, so it reads as a brand moment
/// rather than a flash. Tests set it to zero.
final splashMinimumProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 800),
);

final splashShownProvider = FutureProvider<void>(
  (ref) => Future<void>.delayed(ref.watch(splashMinimumProvider)),
);

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the user or their business changes.
  final refresh = ValueNotifier(0);
  ref.listen(authUserProvider, (_, _) => refresh.value++);
  ref.listen(currentBusinessProvider, (_, _) => refresh.value++);
  ref.listen(splashShownProvider, (_, _) => refresh.value++);
  ref.listen(passwordResetProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref, state),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const _SplashScreen()),
      GoRoute(
        path: Routes.signUp,
        builder: (_, _) => const EmailAuthScreen(signUp: true),
      ),
      GoRoute(
        path: Routes.login,
        builder: (_, _) => const EmailAuthScreen(signUp: false),
        routes: [
          GoRoute(
            path: _child(Routes.phoneSignIn, of: Routes.login),
            builder: (_, _) => const PhoneSignInScreen(),
          ),
          GoRoute(
            path: _child(Routes.verifyCode, of: Routes.login),
            builder: (_, state) => VerifyCodeScreen(
              phone: state.uri.queryParameters['phone'] ?? '',
            ),
          ),
          GoRoute(
            path: _child(Routes.forgotPassword, of: Routes.login),
            builder: (_, state) =>
                ForgotPasswordScreen(email: state.uri.queryParameters['email']),
          ),
        ],
      ),
      GoRoute(path: Routes.terms, builder: (_, _) => const TermsScreen()),
      GoRoute(
        path: Routes.businessSetup,
        builder: (_, _) => const BusinessSetupScreen(),
      ),
      // Pages nested under the dashboard so it is always underneath them
      // (back arrow works even after a browser refresh on a sub-page).
      GoRoute(
        path: Routes.dashboard,
        builder: (_, _) => const DashboardScreen(),
        routes: [
          GoRoute(
            path: _child(Routes.businessProfile),
            builder: (_, _) => const BusinessProfileScreen(),
            routes: [
              GoRoute(
                path: _child(Routes.editBusiness, of: Routes.businessProfile),
                builder: (_, _) => const BusinessSetupScreen(editing: true),
              ),
            ],
          ),
          GoRoute(
            path: _child(Routes.settings),
            builder: (_, _) => const SettingsScreen(),
          ),
          GoRoute(
            path: _child(Routes.newPassword),
            builder: (_, _) => const NewPasswordScreen(),
          ),
          GoRoute(
            path: _child(Routes.changeEmail),
            builder: (_, _) => const ChangeEmailScreen(),
          ),
          GoRoute(
            path: _child(Routes.notifications),
            builder: (_, _) => const NotificationsScreen(),
          ),
          // `new` must come before `:id`.
          GoRoute(
            path: _child(Routes.newInvoice),
            builder: (_, _) => const NewInvoiceScreen(),
          ),
          GoRoute(
            path: 'invoices/:id',
            builder: (_, state) =>
                InvoicePreviewScreen(invoiceId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'edit-invoice/:id',
            builder: (_, state) =>
                InvoiceEditorScreen(invoiceId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: _child(Routes.debts),
            builder: (_, _) => const DebtsScreen(),
          ),
          GoRoute(
            path: _child(Routes.customers),
            builder: (_, _) => const CustomersScreen(),
          ),
          GoRoute(
            path: _child(Routes.products),
            builder: (_, _) => const ProductsScreen(),
          ),
          GoRoute(
            path: _child(Routes.reports),
            builder: (_, _) => const ReportsScreen(),
          ),
        ],
      ),
    ],
  );
});

String? _redirect(Ref ref, GoRouterState state) {
  final user = ref.read(authUserProvider);
  final business = ref.read(currentBusinessProvider);
  final location = state.matchedLocation;
  if (location == Routes.terms) return null;

  final splashShown = !ref.read(splashShownProvider).isLoading;
  // Ready once we know who's here and have *their* business (or know
  // they have none). A background refresh of the same business doesn't
  // send anyone back to the splash.
  final userId = user.value?.id;
  final businessReady =
      userId == null ||
      (business.hasValue &&
          (business.value?.ownerId == userId || !business.isLoading));
  if (!splashShown || !user.hasValue || !businessReady) {
    // Remember where we were going (e.g. a browser refresh on
    // /products) so we can return there once everything has loaded.
    if (location == Routes.splash) return null;
    return Uri(
      path: Routes.splash,
      queryParameters: {'from': state.uri.toString()},
    ).toString();
  }

  if (user.value == null) {
    return Routes.signedOut.contains(location) ? null : Routes.signUp;
  }
  // Back from a reset link: choose the new password before anything else.
  if (ref.read(passwordResetProvider)) {
    return location == Routes.newPassword ? null : Routes.newPassword;
  }
  if (business.value == null) {
    return location == Routes.businessSetup ? null : Routes.businessSetup;
  }

  final fromSplash = location == Routes.splash;
  if (fromSplash) {
    final from = state.uri.queryParameters['from'];
    final fromPath = from == null ? null : Uri.parse(from).path;
    final canReturn =
        fromPath != null &&
        fromPath != Routes.splash &&
        fromPath != Routes.businessSetup &&
        !Routes.signedOut.contains(fromPath);
    return canReturn ? from : Routes.dashboard;
  }
  if (location == Routes.businessSetup || Routes.signedOut.contains(location)) {
    return Routes.dashboard;
  }
  return null;
}

/// `/products` → `products`: child routes are relative to their parent.
String _child(String path, {String of = '/'}) =>
    path.substring(of == '/' ? 1 : of.length + 1);

/// Brand green with the "VoiceInvoice" wordmark in the centre, while the
/// app loads. Matches the page's own splash in web/index.html.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: AppColors.brand,
    body: Center(child: Wordmark()),
  );
}
