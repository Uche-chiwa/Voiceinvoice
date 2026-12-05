import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'auth_messages.dart';

class PhoneSignInScreen extends ConsumerStatefulWidget {
  const PhoneSignInScreen({super.key});

  @override
  ConsumerState<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends ConsumerState<PhoneSignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final phone = normalizePhone(_phone.text)!;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authServiceProvider).sendPhoneCode(phone);
      if (mounted) {
        context.push(
          Uri(
            path: Routes.verifyCode,
            queryParameters: {'phone': phone},
          ).toString(),
        );
      }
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
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          children: [
            ScreenHeader(
              title: l10n.enterPhoneTitle,
              subtitle: l10n.enterPhoneSubtitle,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: LabeledField(
                label: l10n.phoneNumber,
                required: true,
                child: TextFormField(
                  controller: _phone,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  inputFormatters: const [PhoneInputFormatter()],
                  style: text.bodyLarge,
                  decoration: InputDecoration(
                    prefixIcon: const PhonePrefix(),
                    hintText: '803 123 4567',
                    errorText: _error,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.fieldRequired;
                    }
                    return normalizePhone(v) == null ? l10n.invalidPhone : null;
                  },
                  onFieldSubmitted: (_) => _send(),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: _sending ? null : _send,
          child: _sending ? const ButtonSpinner() : Text(l10n.sendCode),
        ),
      ),
    );
  }
}
