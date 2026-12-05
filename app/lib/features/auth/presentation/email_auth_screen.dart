import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_messages.dart';
import 'terms_note.dart';

/// Sign up (name, email, password) or log in (email, password), each with
/// Continue with Google, and a link across to the other.
///
/// Kept short on purpose: Google is one tap; email needs only an email
/// and a password. The terms are a line of text with links, not a box to
/// tick.
class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({super.key, required this.signUp});

  final bool signUp;

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  bool _googleBusy = false;
  String? _error;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    for (final c in [_email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool google = false,
  }) async {
    setState(() {
      google ? _googleBusy = true : _busy = true;
      _error = null;
    });
    try {
      await action();
      // Signed in: the router moves on to setup or the dashboard.
      TextInput.finishAutofillContext();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(AppLocalizations.of(context), e),
        );
      }
    } finally {
      if (mounted) {
        setState(() => google ? _googleBusy = false : _busy = false);
      }
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authServiceProvider);
    _run(
      () => widget.signUp
          ? auth.signUpWithEmail(email: _email.text, password: _password.text)
          : auth.signInWithEmail(email: _email.text, password: _password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final signUp = widget.signUp;
    final configured = ref.watch(authServiceProvider).isConfigured;
    final message = _error ?? (configured ? null : l10n.signInNotConnected);
    final busy = _busy || _googleBusy;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.xl),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.xl,
                    AppSpace.page,
                    AppSpace.lg,
                  ),
                  child: Text(
                    l10n.appTitle,
                    style: text.titleLarge?.copyWith(color: AppColors.brand),
                  ),
                ),
                ScreenHeader(
                  title: signUp ? l10n.signUpTitle : l10n.logInTitle,
                  subtitle: signUp ? l10n.signUpSubtitle : l10n.logInSubtitle,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.page,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // One tap: the quickest way in, so it comes first.
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => _run(
                                ref.read(authServiceProvider).signInWithGoogle,
                                google: true,
                              ),
                        child: _googleBusy
                            ? const ButtonSpinner(color: AppColors.ink)
                            : Text(l10n.continueWithGoogle),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.md,
                            ),
                            child: Text(l10n.orDivider, style: text.bodySmall),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: AppSpace.lg),
                      LabeledField(
                        label: l10n.emailLabel,
                        child: TextFormField(
                          key: const Key('authEmail'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            hintText: 'you@example.com',
                          ),
                          validator: (v) =>
                              _emailPattern.hasMatch((v ?? '').trim())
                              ? null
                              : l10n.invalidEmail,
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      LabeledField(
                        label: l10n.passwordLabel,
                        child: TextFormField(
                          key: const Key('authPassword'),
                          controller: _password,
                          obscureText: !_showPassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: [
                            signUp
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          onFieldSubmitted: (_) => busy ? null : _submit(),
                          decoration: InputDecoration(
                            hintText: signUp ? l10n.passwordHint : null,
                            suffixIcon: IconButton(
                              tooltip: _showPassword
                                  ? l10n.hidePassword
                                  : l10n.showPassword,
                              icon: Icon(
                                _showPassword
                                    ? Symbols.visibility_off
                                    : Symbols.visibility,
                              ),
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                            ),
                          ),
                          validator: (v) => (v ?? '').length < 6
                              ? l10n.passwordTooShort
                              : null,
                        ),
                      ),
                      if (!signUp)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: busy
                                ? null
                                : () => context.push(
                                    Uri(
                                      path: Routes.forgotPassword,
                                      queryParameters:
                                          _email.text.trim().isEmpty
                                          ? null
                                          : {'email': _email.text.trim()},
                                    ).toString(),
                                  ),
                            child: Text(l10n.forgotPassword),
                          ),
                        ),
                      SizedBox(height: signUp ? AppSpace.xl : AppSpace.md),
                      if (message != null) ...[
                        Text(
                          message,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(height: AppSpace.lg),
                      ],
                      FilledButton(
                        onPressed: busy ? null : _submit,
                        child: _busy
                            ? const ButtonSpinner()
                            : Text(signUp ? l10n.createAccount : l10n.logIn),
                      ),
                      if (signUp) ...[
                        const SizedBox(height: AppSpace.lg),
                        const TermsNote(),
                      ],
                      const SizedBox(height: AppSpace.xl),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            signUp ? l10n.haveAccount : l10n.newHere,
                            style: text.bodyMedium,
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => context.go(
                                    signUp ? Routes.login : Routes.signUp,
                                  ),
                            child: Text(signUp ? l10n.logIn : l10n.createOne),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
