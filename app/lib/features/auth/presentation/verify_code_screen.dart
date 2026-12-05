import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/widgets/code_input.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_messages.dart';

/// 6-digit SMS code entry. Verifies automatically once 6 digits are typed;
/// on success the router moves on (auth state changes).
class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({super.key, required this.phone});

  /// E.164.
  final String phone;

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
  static const _codeLength = 6;
  static const _resendDelay = 60;

  final _code = TextEditingController();
  Timer? _timer;
  int _secondsLeft = _resendDelay;
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _resendDelay);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 1) t.cancel();
      setState(() => _secondsLeft--);
    });
  }

  Future<void> _verify() async {
    if (_code.text.length != _codeLength || _verifying) return;
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await ref
          .read(authServiceProvider)
          .verifyPhoneCode(widget.phone, _code.text);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(AppLocalizations.of(context), e),
        );
        _code.clear();
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _error = null);
    try {
      await ref.read(authServiceProvider).sendPhoneCode(widget.phone);
      _startResendTimer();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(AppLocalizations.of(context), e),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        children: [
          ScreenHeader(
            title: l10n.enterCodeTitle,
            subtitle: l10n.codeSentTo(formatPhone(widget.phone)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: CodeInput(
              controller: _code,
              length: _codeLength,
              errorText: _error,
              onCompleted: (_) => _verify(),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _secondsLeft > 0 ? null : _resend,
                child: Text(
                  _secondsLeft > 0
                      ? l10n.resendIn(_secondsLeft)
                      : l10n.resendCode,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: _verifying ? null : _verify,
          child: _verifying ? const ButtonSpinner() : Text(l10n.verify),
        ),
      ),
    );
  }
}
