import '../../../core/auth/auth_service.dart';
import '../../../l10n/gen/app_localizations.dart';

String authErrorMessage(AppLocalizations l10n, Object error) {
  if (error is! AuthFailure) return l10n.signInFailed;
  return switch (error.kind) {
    AuthFailureKind.notConfigured => l10n.signInNotConnected,
    AuthFailureKind.invalidCode => l10n.codeInvalid,
    AuthFailureKind.rateLimited => l10n.tooManyAttempts,
    AuthFailureKind.network => l10n.networkError,
    AuthFailureKind.numberNotAllowed => l10n.numberNotAllowed,
    AuthFailureKind.wrongPassword => l10n.wrongPassword,
    AuthFailureKind.emailTaken => l10n.emailTaken,
    AuthFailureKind.weakPassword => l10n.passwordTooShort,
    AuthFailureKind.invalidEmail => l10n.invalidEmail,
    AuthFailureKind.checkEmail => l10n.checkEmail,
    AuthFailureKind.sameEmail => l10n.emailInUse,
    AuthFailureKind.other => l10n.signInFailed,
  };
}
