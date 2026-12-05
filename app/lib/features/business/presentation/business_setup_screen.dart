import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/auth/auth_service.dart';
import '../../../core/database/app_database.dart';
import '../../../core/files/stored_file_repository.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/invoice_number.dart';
import '../../../core/utils/phone.dart';
import '../../../core/utils/phone_input_formatter.dart';
import '../../../core/utils/text.dart';
import '../../../core/widgets/photo_picker_tile.dart';
import '../../../core/widgets/ui.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/business_repository.dart';
import 'bank_picker.dart';
import 'business_type_labels.dart';

/// First-time setup (name + phone required) and, with [editing], the
/// editor opened from the profile's pencil: the same fields plus how
/// customers pay and the optional shop details.
///
/// The invoice code is set once from the business name and never edited,
/// so invoice numbers stay consistent.
class BusinessSetupScreen extends ConsumerStatefulWidget {
  const BusinessSetupScreen({super.key, this.editing = false});

  final bool editing;

  @override
  ConsumerState<BusinessSetupScreen> createState() =>
      _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends ConsumerState<BusinessSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _phoneFocus = FocusNode();
  final _address = TextEditingController();
  final _bankName = TextEditingController();
  final _accountNumber = TextEditingController();
  final _accountName = TextEditingController();
  Business? _business;
  String? _businessType;

  /// True when the phone came from sign-in and the user hasn't chosen to
  /// use a different business line.
  bool _phoneLocked = false;
  PickedPhoto? _newStorefront;
  PickedPhoto? _newCertificate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final business = widget.editing
        ? ref.read(currentBusinessProvider).value
        : null;
    if (business != null) {
      _business = business;
      _name.text = business.name;
      _phone.text = formatPhoneNational(business.phone);
      _address.text = business.address ?? '';
      _bankName.text = business.bankName ?? '';
      _accountNumber.text = business.accountNumber ?? '';
      _accountName.text = business.accountName ?? '';
      _businessType = business.category;
      return;
    }
    // New business: start from the number the user verified at sign-in.
    final signedInPhone = ref.read(authUserProvider).value?.phone;
    if (signedInPhone != null) {
      _phone.text = formatPhoneNational(signedInPhone);
      _phoneLocked = true;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _address,
      _bankName,
      _accountNumber,
      _accountName,
    ]) {
      c.dispose();
    }
    _phoneFocus.dispose();
    super.dispose();
  }

  void _unlockPhone() {
    setState(() => _phoneLocked = false);
    _phoneFocus.requestFocus();
    _phone.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _phone.text.length,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(businessRepositoryProvider);
    final phone = normalizePhone(_phone.text)!;

    setState(() => _saving = true);
    try {
      final business = _business;
      if (business == null) {
        final user = ref.read(authUserProvider).requireValue!;
        await repo.create(
          ownerId: user.id,
          name: _name.text,
          phone: phone,
          invoicePrefix: InvoiceNumber.prefixFromBusinessName(_name.text),
        );
        if (mounted) context.go(Routes.dashboard);
        return;
      }

      final files = ref.read(storedFileRepositoryProvider);
      Future<String?> store(PickedPhoto? photo) async => photo == null
          ? null
          : (await files.save(
              businessId: business.id,
              bytes: photo.bytes,
              mimeType: photo.mimeType,
            )).id;
      final storefrontId = await store(_newStorefront);
      final certificateId = await store(_newCertificate);

      await repo.update(
        business.id,
        BusinessesCompanion(
          name: Value(_name.text.trim()),
          phone: Value(phone),
          address: Value(blankToNull(_address.text)),
          category: Value(_businessType),
          bankName: Value(blankToNull(_bankName.text)),
          accountNumber: Value(blankToNull(_accountNumber.text)),
          accountName: Value(blankToNull(_accountName.text)),
          storefrontImagePath: storefrontId == null
              ? const Value.absent()
              : Value(storefrontId),
          certificateImagePath: certificateId == null
              ? const Value.absent()
              : Value(certificateId),
        ),
      );
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Uint8List? _photoBytes(PickedPhoto? picked, String? storedId) {
    if (picked != null) return picked.bytes;
    if (storedId == null) return null;
    return ref.watch(storedFileBytesProvider(storedId)).value;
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
          padding: const EdgeInsets.only(bottom: AppSpace.xl),
          children: [
            ScreenHeader(
              title: widget.editing
                  ? l10n.editBusiness
                  : l10n.businessSetupTitle,
              subtitle: widget.editing ? null : l10n.businessSetupSubtitle,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LabeledField(
                    label: l10n.businessName,
                    required: true,
                    child: TextFormField(
                      key: const Key('businessName'),
                      controller: _name,
                      autofocus: !widget.editing,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? l10n.fieldRequired
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  LabeledField(
                    label: l10n.businessPhone,
                    required: true,
                    child: TextFormField(
                      key: const Key('businessPhone'),
                      controller: _phone,
                      focusNode: _phoneFocus,
                      readOnly: _phoneLocked,
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [PhoneInputFormatter()],
                      decoration: InputDecoration(
                        prefixIcon: const PhonePrefix(),
                        hintText: '803 123 4567',
                        suffixIcon: _phoneLocked
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  right: AppSpace.xs,
                                ),
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.brand,
                                  ),
                                  onPressed: _unlockPhone,
                                  child: Text(l10n.change),
                                ),
                              )
                            : null,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l10n.fieldRequired;
                        }
                        return normalizePhone(v) == null
                            ? l10n.invalidPhone
                            : null;
                      },
                    ),
                  ),
                  if (_phoneLocked) ...[
                    const SizedBox(height: AppSpace.sm),
                    Row(
                      children: [
                        const Icon(
                          Symbols.check_circle,
                          size: 18,
                          fill: 1,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Text(l10n.verifiedAtSignIn, style: text.bodyMedium),
                      ],
                    ),
                  ],
                  if (widget.editing) ..._moreDetails(context),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving ? const ButtonSpinner() : Text(l10n.save),
        ),
      ),
    );
  }

  List<Widget> _moreDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final business = _business!;
    final example = InvoiceNumber(
      prefix: business.invoicePrefix,
      year: DateTime.now().year,
      sequence: 1,
    ).toString();
    return [
      // First: it's what gets customers paying. Printed on debt reminders.
      const SizedBox(height: AppSpace.xxl),
      SectionTitle(l10n.howCustomersPay),
      NoteText(l10n.howCustomersPayHint),
      const SizedBox(height: AppSpace.lg),
      LabeledField(
        label: l10n.bankName,
        child: TextFormField(
          key: const Key('bankName'),
          controller: _bankName,
          // Picked from the list (or typed there), so names stay consistent.
          readOnly: true,
          onTap: () async {
            final bank = await showBankPicker(context, current: _bankName.text);
            if (bank != null) setState(() => _bankName.text = bank);
          },
          decoration: InputDecoration(
            hintText: l10n.chooseBank,
            suffixIcon: const Icon(Symbols.expand_more),
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty && _accountNumber.text.isNotEmpty
              ? l10n.chooseBankFirst
              : null,
        ),
      ),
      const SizedBox(height: AppSpace.xl),
      LabeledField(
        label: l10n.accountNumber,
        child: TextFormField(
          key: const Key('accountNumber'),
          controller: _accountNumber,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          decoration: const InputDecoration(hintText: '0123456789'),
          // Nigerian account numbers (NUBAN) have 10 digits.
          validator: (v) => (v == null || v.isEmpty || v.length == 10)
              ? null
              : l10n.accountNumberInvalid,
        ),
      ),
      const SizedBox(height: AppSpace.xl),
      LabeledField(
        label: l10n.accountName,
        child: TextFormField(
          key: const Key('accountName'),
          controller: _accountName,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(hintText: business.name),
          validator: (v) =>
              (v ?? '').trim().isEmpty && _accountNumber.text.isNotEmpty
              ? l10n.accountNameNeeded
              : null,
        ),
      ),
      const SizedBox(height: AppSpace.sm),
      NoteText(l10n.accountNameHint),
      const SizedBox(height: AppSpace.xxl),
      SectionTitle(l10n.moreDetails),
      LabeledField(
        label: l10n.shopAddress,
        child: TextFormField(
          controller: _address,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 2,
          minLines: 1,
          decoration: const InputDecoration(),
        ),
      ),
      const SizedBox(height: AppSpace.xl),
      LabeledField(
        label: l10n.businessType,
        child: DropdownButtonFormField<String>(
          initialValue: BusinessType.values.any((t) => t.name == _businessType)
              ? _businessType
              : null,
          isExpanded: true,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          dropdownColor: AppColors.white,
          hint: Text(l10n.selectOne),
          decoration: const InputDecoration(),
          items: [
            for (final type in BusinessType.values)
              DropdownMenuItem(
                value: type.name,
                child: Text(businessTypeLabel(l10n, type)),
              ),
          ],
          onChanged: (value) => setState(() => _businessType = value),
        ),
      ),
      const SizedBox(height: AppSpace.xl),
      PhotoPickerTile(
        title: l10n.storefrontPhoto,
        hint: l10n.storefrontPhotoHint,
        icon: Symbols.storefront,
        bytes: _photoBytes(_newStorefront, business.storefrontImagePath),
        onPicked: (photo) => setState(() => _newStorefront = photo),
      ),
      const SizedBox(height: AppSpace.md),
      PhotoPickerTile(
        title: l10n.certificatePhoto,
        hint: l10n.certificatePhotoHint,
        icon: Symbols.workspace_premium,
        bytes: _photoBytes(_newCertificate, business.certificateImagePath),
        onPicked: (photo) => setState(() => _newCertificate = photo),
      ),
      const SizedBox(height: AppSpace.xl),
      NoteText(l10n.invoiceCodeNote(example)),
    ];
  }
}
