import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../config/env.dart';
import '../utils/phone.dart';
import 'web_redirect.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    this.phone,
    this.email,
    this.name,
    this.hasPassword = false,
  });

  final String id;

  /// From sign-up (or the Google account).
  final String? name;

  /// Signed up with email and password (so they can change them). Google
  /// accounts have neither.
  final bool hasPassword;

  // Same person, same details: Supabase repeats the user on every token
  // refresh, and that mustn't reload everything that depends on them.
  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.phone == phone &&
      other.email == email &&
      other.name == name &&
      other.hasPassword == hasPassword;

  @override
  int get hashCode => Object.hash(id, phone, email, name, hasPassword);

  /// E.164 (`+2348031234567`) for phone sign-ins; null for Google.
  final String? phone;
  final String? email;
}

/// Thrown for failures the UI should explain to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.kind, [this.detail]);

  final AuthFailureKind kind;
  final String? detail;

  @override
  String toString() => 'AuthFailure($kind, $detail)';
}

enum AuthFailureKind {
  notConfigured,
  invalidCode,
  rateLimited,
  network,

  /// Email sign-in: wrong email or password.
  wrongPassword,
  emailTaken,
  weakPassword,
  invalidEmail,

  /// Signed up, but the project asks people to confirm by email first.
  checkEmail,

  /// Changing email: another account already uses the new one.
  sameEmail,

  /// The SMS provider won't text this number (a Twilio trial account only
  /// texts numbers verified in Twilio).
  numberNotAllowed,
  other,
}

abstract interface class AuthService {
  bool get isConfigured;
  AuthUser? get currentUser;

  /// True while the page has just come back from Google with a sign-in
  /// still being completed, so "no user yet" doesn't mean signed out.
  bool get isFinishingSignIn;
  Stream<AuthUser?> authStateChanges();

  /// Sends a 6-digit SMS code to [phone] (E.164).
  Future<void> sendPhoneCode(String phone);
  Future<void> verifyPhoneCode(String phone, String code);

  /// Creates an account and signs in.
  Future<void> signUpWithEmail({
    String? name,
    required String email,
    required String password,
  });

  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  /// On web this redirects to Google and back; the session is picked up
  /// when the app reloads.
  Future<void> signInWithGoogle();
  Future<void> signOut();

  /// Emails [email] a link that brings them back here, signed in, to choose
  /// a new password.
  Future<void> sendPasswordReset(String email);

  /// True when the page was opened from a password-reset link.
  bool get openedFromPasswordReset;

  /// Fires when Supabase signs someone in from a password-reset link.
  Stream<void> passwordRecoveries();

  /// For the signed-in user (after a reset link, or from Settings).
  Future<void> updatePassword(String password);

  /// Emails a confirmation link to [email]; the change happens when it is
  /// opened.
  Future<void> changeEmail(String email);

  /// Deletes the account and everything saved online. The caller then
  /// clears this device and signs out.
  Future<void> deleteAccount();
}

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._auth);

  final sb.GoTrueClient _auth;

  /// Added to the reset link so the app knows why it was opened.
  static const _resetMarker = 'reset';

  @override
  bool get openedFromPasswordReset =>
      kIsWeb && Uri.base.queryParameters.containsKey(_resetMarker);

  @override
  bool get isFinishingSignIn =>
      kIsWeb &&
      (Uri.base.queryParameters.containsKey('code') ||
          Uri.base.fragment.contains('access_token='));

  @override
  bool get isConfigured => true;

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.onAuthStateChange.map((state) => _toUser(state.session?.user));

  @override
  Future<void> sendPhoneCode(String phone) =>
      _guard(() => _auth.signInWithOtp(phone: phone));

  @override
  Future<void> verifyPhoneCode(String phone, String code) => _guard(
    () => _auth.verifyOTP(type: sb.OtpType.sms, phone: phone, token: code),
  );

  @override
  Future<void> signUpWithEmail({
    String? name,
    required String email,
    required String password,
  }) => _guard(() async {
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        if (name != null && name.trim().isNotEmpty) 'full_name': name.trim(),
      },
    );
    // No session: "Confirm email" is on in Supabase.
    if (res.session == null) {
      throw const AuthFailure(AuthFailureKind.checkEmail);
    }
  });

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) => _guard(
    () => _auth.signInWithPassword(email: email.trim(), password: password),
  );

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    if (kIsWeb) {
      final res = await _auth.getOAuthSignInUrl(
        provider: sb.OAuthProvider.google,
        redirectTo: Uri.base.origin,
      );
      goToUrl(res.url);
      return;
    }
    final opened = await _auth.signInWithOAuth(sb.OAuthProvider.google);
    if (!opened) {
      throw const AuthFailure(AuthFailureKind.other, 'Could not open Google');
    }
  });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: kIsWeb ? '${Uri.base.origin}/?$_resetMarker=1' : null,
    ),
  );

  @override
  Stream<void> passwordRecoveries() => _auth.onAuthStateChange.where(
    (state) => state.event == sb.AuthChangeEvent.passwordRecovery,
  );

  @override
  Future<void> updatePassword(String password) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: password)));

  @override
  Future<void> changeEmail(String email) => _guard(
    () => _auth.updateUser(
      sb.UserAttributes(email: email.trim()),
      emailRedirectTo: kIsWeb ? Uri.base.origin : null,
    ),
  );

  @override
  Future<void> deleteAccount() async {
    try {
      await sb.Supabase.instance.client.functions
          .invoke('delete-account')
          .timeout(const Duration(seconds: 30));
    } on sb.FunctionException catch (e) {
      throw AuthFailure(AuthFailureKind.other, '${e.status} ${e.details}');
    } on TimeoutException {
      throw const AuthFailure(AuthFailureKind.network);
    } on Exception catch (e) {
      throw AuthFailure(AuthFailureKind.network, '$e');
    }
  }

  static AuthUser? _toUser(sb.User? user) {
    if (user == null) return null;
    final phone = user.phone;
    return AuthUser(
      id: user.id,
      // Supabase returns phones without the leading +.
      phone: phone == null || phone.isEmpty ? null : normalizePhone('+$phone'),
      email: user.email,
      name: switch (user.userMetadata) {
        {'full_name': final String n} when n.isNotEmpty => n,
        {'name': final String n} when n.isNotEmpty => n,
        _ => null,
      },
      hasPassword: switch (user.appMetadata['providers']) {
        final List<dynamic> providers => providers.contains('email'),
        _ => user.appMetadata['provider'] == 'email',
      },
    );
  }

  static Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } on sb.AuthRetryableFetchException catch (e) {
      throw AuthFailure(AuthFailureKind.network, e.message);
    } on sb.AuthWeakPasswordException catch (e) {
      throw AuthFailure(AuthFailureKind.weakPassword, e.message);
    } on sb.AuthException catch (e) {
      final message = e.message.toLowerCase();
      final status = e.statusCode;
      // Email sign-in, checked before "invalid" (a wrong code).
      if (message.contains('invalid login credentials')) {
        throw AuthFailure(AuthFailureKind.wrongPassword, e.message);
      }
      if (message.contains('already been registered') &&
          message.contains('email address')) {
        // updateUser(email:) to an address another account has.
        throw AuthFailure(AuthFailureKind.sameEmail, e.message);
      }
      if (message.contains('already registered') ||
          message.contains('already been registered')) {
        throw AuthFailure(AuthFailureKind.emailTaken, e.message);
      }
      if (message.contains('email not confirmed')) {
        throw AuthFailure(AuthFailureKind.checkEmail, e.message);
      }
      if (message.contains('password should')) {
        throw AuthFailure(AuthFailureKind.weakPassword, e.message);
      }
      if (message.contains('email') && message.contains('invalid')) {
        throw AuthFailure(AuthFailureKind.invalidEmail, e.message);
      }
      // Checked first: Twilio's wording can also contain "invalid".
      if (message.contains('unverified') || message.contains('trial account')) {
        throw AuthFailure(AuthFailureKind.numberNotAllowed, e.message);
      }
      if (message.contains('expired') || message.contains('invalid')) {
        throw AuthFailure(AuthFailureKind.invalidCode, e.message);
      }
      if (status == '429' || message.contains('rate limit')) {
        throw AuthFailure(AuthFailureKind.rateLimited, e.message);
      }
      throw AuthFailure(AuthFailureKind.other, e.message);
    }
  }
}

/// Used until SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY are provided.
class UnconfiguredAuthService implements AuthService {
  const UnconfiguredAuthService();

  @override
  bool get isFinishingSignIn => false;

  @override
  bool get isConfigured => false;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  static const _failure = AuthFailure(AuthFailureKind.notConfigured);

  @override
  Future<void> sendPhoneCode(String phone) => Future.error(_failure);

  @override
  Future<void> verifyPhoneCode(String phone, String code) =>
      Future.error(_failure);

  @override
  Future<void> signUpWithEmail({
    String? name,
    required String email,
    required String password,
  }) => Future.error(_failure);

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) => Future.error(_failure);

  @override
  Future<void> signInWithGoogle() => Future.error(_failure);

  @override
  Future<void> signOut() async {}

  @override
  bool get openedFromPasswordReset => false;

  @override
  Stream<void> passwordRecoveries() => const Stream.empty();

  @override
  Future<void> sendPasswordReset(String email) => Future.error(_failure);

  @override
  Future<void> updatePassword(String password) => Future.error(_failure);

  @override
  Future<void> changeEmail(String email) => Future.error(_failure);

  @override
  Future<void> deleteAccount() => Future.error(_failure);
}

final authServiceProvider = Provider<AuthService>(
  (ref) => Env.hasSupabase
      ? SupabaseAuthService(sb.Supabase.instance.client.auth)
      : const UnconfiguredAuthService(),
);

/// The signed-in user, or null. Emits the current user straight away,
/// except just back from Google, where it waits (briefly) for the session
/// rather than flashing the sign-up screen.
final authUserProvider = StreamProvider<AuthUser?>((ref) async* {
  final auth = ref.watch(authServiceProvider);
  final current = auth.currentUser;
  if (current == null && auth.isFinishingSignIn) {
    yield await auth
        .authStateChanges()
        .firstWhere((user) => user != null)
        .timeout(const Duration(seconds: 10), onTimeout: () => null);
  } else {
    yield current;
  }
  yield* auth.authStateChanges().distinct();
});

/// True from opening a password-reset link until the new password is saved:
/// the router keeps the person on the new-password page meanwhile.
class PasswordResetNotifier extends Notifier<bool> {
  @override
  bool build() {
    final auth = ref.watch(authServiceProvider);
    final sub = auth.passwordRecoveries().listen((_) => state = true);
    ref.onDispose(sub.cancel);
    return auth.openedFromPasswordReset;
  }

  void done() => state = false;
}

final passwordResetProvider = NotifierProvider<PasswordResetNotifier, bool>(
  PasswordResetNotifier.new,
);
