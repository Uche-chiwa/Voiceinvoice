import 'dart:async';

import 'package:voice_invoice/core/auth/auth_service.dart';

/// In-memory auth for tests. Any phone verifies with [validCode].
class FakeAuthService implements AuthService {
  FakeAuthService({AuthUser? signedIn, this.openedFromPasswordReset = false})
    : _user = signedIn;

  static const validCode = '123456';

  AuthUser? _user;
  final _changes = StreamController<AuthUser?>.broadcast();
  final sentCodes = <String>[];

  @override
  bool get isConfigured => true;

  @override
  bool get isFinishingSignIn => false;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() => _changes.stream;

  @override
  Future<void> sendPhoneCode(String phone) async => sentCodes.add(phone);

  @override
  Future<void> verifyPhoneCode(String phone, String code) async {
    if (code != validCode) {
      throw const AuthFailure(AuthFailureKind.invalidCode);
    }
    _set(AuthUser(id: 'user-$phone', phone: phone));
  }

  /// Email accounts made with [signUpWithEmail]: email → password.
  final accounts = <String, String>{};

  @override
  Future<void> signUpWithEmail({
    String? name,
    required String email,
    required String password,
  }) async {
    if (accounts.containsKey(email)) {
      throw const AuthFailure(AuthFailureKind.emailTaken);
    }
    accounts[email] = password;
    _set(
      AuthUser(id: 'email-$email', email: email, name: name, hasPassword: true),
    );
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (accounts[email] != password) {
      throw const AuthFailure(AuthFailureKind.wrongPassword);
    }
    _set(AuthUser(id: 'email-$email', email: email, hasPassword: true));
  }

  @override
  Future<void> signInWithGoogle() async =>
      _set(const AuthUser(id: 'google-user', email: 'trader@example.com'));

  @override
  Future<void> signOut() async => _set(null);

  /// What Supabase does on a token refresh: the same user again, as a new
  /// object.
  void refreshToken() {
    final user = _user;
    if (user != null) {
      _set(
        AuthUser(
          id: user.id,
          phone: user.phone,
          email: user.email,
          name: user.name,
          hasPassword: user.hasPassword,
        ),
      );
    }
  }

  @override
  final bool openedFromPasswordReset;

  final _recoveries = StreamController<void>.broadcast();

  /// What Supabase does when someone opens a reset link: signs them in and
  /// reports a password recovery.
  void openResetLink(AuthUser user) {
    _set(user);
    _recoveries.add(null);
  }

  @override
  Stream<void> passwordRecoveries() => _recoveries.stream;

  final resetEmails = <String>[];

  @override
  Future<void> sendPasswordReset(String email) async => resetEmails.add(email);

  final newPasswords = <String>[];

  @override
  Future<void> updatePassword(String password) async {
    newPasswords.add(password);
    final email = _user?.email;
    if (email != null) accounts[email] = password;
  }

  final emailChanges = <String>[];

  @override
  Future<void> changeEmail(String email) async {
    if (accounts.containsKey(email)) {
      throw const AuthFailure(AuthFailureKind.sameEmail);
    }
    emailChanges.add(email);
  }

  /// Ids of accounts deleted with [deleteAccount].
  final deleted = <String>[];

  /// Set to make [deleteAccount] fail, like having no internet.
  bool failDelete = false;

  @override
  Future<void> deleteAccount() async {
    if (failDelete) throw const AuthFailure(AuthFailureKind.network);
    final user = _user;
    if (user == null) return;
    deleted.add(user.id);
    accounts.remove(user.email);
  }

  void _set(AuthUser? user) {
    _user = user;
    _changes.add(user);
  }
}
