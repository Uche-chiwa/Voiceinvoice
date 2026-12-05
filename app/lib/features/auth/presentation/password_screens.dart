import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/auth/web_redirect.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_messages.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(AppLocalizations l10n, String? value) =>
    _emailPattern.hasMatch((value ?? '').trim()) ? null : l10n.invalidEmail;

/// Signed out: ask for the email and send a reset link.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email});

  /// What was typed on the log-in page, if anything.
  final String? email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _sending = false;
  String? _error;

  /// The address the link went to, once sent.
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) setState(() => _sentTo = email);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(AppLocalizations.of(context), e),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sentTo = _sentTo;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            ScreenHeader(
              title: l10n.resetTitle,
              subtitle: sentTo == null ? l10n.resetSubtitle : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: sentTo != null
                  ? Column(
                      key: const Key('resetSent'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Symbols.mark_email_read,
                          size: 48,
                          color: AppColors.brand,
                        ),
                        const SizedBox(height: AppSpace.lg),
                        Text(
                          l10n.resetSent(sentTo),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpace.md),
                        NoteText(l10n.checkSpam),
                      ],
                    )
                  : LabeledField(
                      label: l10n.emailLabel,
                      child: TextFormField(
                        key: const Key('resetEmail'),
                        controller: _email,
                        autofocus: widget.email == null,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          hintText: 'you@example.com',
                          errorText: _error,
                        ),
                        validator: (v) => validateEmail(l10n, v),
                        onFieldSubmitted: (_) => _sending ? null : _send(),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: sentTo != null
            ? OutlinedButton(
                onPressed: () => context.go(Routes.login),
                child: Text(l10n.backToLogIn),
              )
            : FilledButton(
                onPressed: _sending ? null : _send,
                child: _sending ? const ButtonSpinner() : Text(l10n.sendLink),
              ),
      ),
    );
  }
}

/// Signed in: set a new password, after a reset link (the router keeps
/// people here until it's saved) or from Settings.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authServiceProvider).updatePassword(_password.text);
      TextInput.finishAutofillContext();
      final fromReset = ref.read(passwordResetProvider);
      if (fromReset) {
        dropQuery();
        ref.read(passwordResetProvider.notifier).done();
      }
      messenger.showSnackBar(SnackBar(content: Text(l10n.passwordSaved)));
      if (!mounted) return;
      if (!fromReset && context.canPop()) {
        context.pop();
      } else {
        context.go(Routes.dashboard);
      }
    } catch (e) {
      if (mounted) setState(() => _error = authErrorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fromReset = ref.watch(passwordResetProvider);
    final email = ref.watch(authUserProvider).value?.email;
    return Scaffold(
      // After a reset link there's nowhere to go back to.
      appBar: AppBar(automaticallyImplyLeading: !fromReset),
      body: Form(
        key: _formKey,
        child: AutofillGroup(
          child: ListView(
            children: [
              ScreenHeader(
                title: fromReset ? l10n.newPasswordTitle : l10n.changePassword,
                subtitle: email == null
                    ? null
                    : l10n.newPasswordSubtitle(email),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
                child: LabeledField(
                  label: l10n.newPasswordLabel,
                  child: TextFormField(
                    key: const Key('newPassword'),
                    controller: _password,
                    autofocus: true,
                    obscureText: !_show,
                    autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(
                      hintText: l10n.passwordHint,
                      errorText: _error,
                      suffixIcon: IconButton(
                        tooltip: _show ? l10n.hidePassword : l10n.showPassword,
                        icon: Icon(
                          _show ? Symbols.visibility_off : Symbols.visibility,
                        ),
                        onPressed: () => setState(() => _show = !_show),
                      ),
                    ),
                    validator: (v) =>
                        (v ?? '').length < 6 ? l10n.passwordTooShort : null,
                    onFieldSubmitted: (_) => _saving ? null : _save(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving ? const ButtonSpinner() : Text(l10n.savePassword),
        ),
      ),
    );
  }
}

/// Settings → Change email: sends a confirmation link to the new address.
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sending = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      await ref.read(authServiceProvider).changeEmail(email);
      if (mounted) setState(() => _sentTo = email);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(AppLocalizations.of(context), e),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(authUserProvider).value?.email;
    final sentTo = _sentTo;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            ScreenHeader(
              title: l10n.changeEmail,
              subtitle: sentTo == null ? l10n.changeEmailSubtitle : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: sentTo != null
                  ? Column(
                      key: const Key('emailChangeSent'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Symbols.mark_email_read,
                          size: 48,
                          color: AppColors.brand,
                        ),
                        const SizedBox(height: AppSpace.lg),
                        Text(
                          l10n.emailChangeSent(sentTo),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpace.md),
                        NoteText(l10n.emailChangeBothNote),
                        const SizedBox(height: AppSpace.sm),
                        NoteText(l10n.checkSpam),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (current != null) ...[
                          NoteText(l10n.currentEmail(current)),
                          const SizedBox(height: AppSpace.lg),
                        ],
                        LabeledField(
                          label: l10n.newEmailLabel,
                          child: TextFormField(
                            key: const Key('newEmail'),
                            controller: _email,
                            autofocus: true,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              hintText: 'you@example.com',
                              errorText: _error,
                            ),
                            validator: (v) {
                              final invalid = validateEmail(l10n, v);
                              if (invalid != null) return invalid;
                              return v!.trim().toLowerCase() ==
                                      current?.toLowerCase()
                                  ? l10n.emailUnchanged
                                  : null;
                            },
                            onFieldSubmitted: (_) => _sending ? null : _send(),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: sentTo != null
            ? OutlinedButton(
                onPressed: () => context.pop(),
                child: Text(l10n.done),
              )
            : FilledButton(
                onPressed: _sending ? null : _send,
                child: _sending ? const ButtonSpinner() : Text(l10n.sendLink),
              ),
      ),
    );
  }
}
