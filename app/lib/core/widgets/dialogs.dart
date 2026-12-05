import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../l10n/gen/app_localizations.dart';
import '../theme/app_theme.dart';

/// The app's one confirm pop-up: a sheet from the bottom with an icon, the
/// question, optional points ("You'll lose: …"), and the confirm and Cancel
/// buttons. With [acknowledge], the confirm button stays off until that box
/// is ticked (for things that can't be undone). Returns true only if the
/// user confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String message,
  required String confirmLabel,
  bool destructive = false,
  String? title,
  IconData? icon,
  List<String> points = const [],
  String? acknowledge,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ConfirmSheet(
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
      title: title,
      icon: icon,
      points: points,
      acknowledge: acknowledge,
    ),
  );
  return result ?? false;
}

class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({
    required this.message,
    required this.confirmLabel,
    required this.destructive,
    required this.title,
    required this.icon,
    required this.points,
    required this.acknowledge,
  });

  final String message;
  final String confirmLabel;
  final bool destructive;
  final String? title;
  final IconData? icon;
  final List<String> points;
  final String? acknowledge;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final strong = widget.destructive ? AppColors.danger : AppColors.brand;
    final soft = widget.destructive
        ? AppColors.dangerSoft
        : AppColors.brandSoft;
    final icon = widget.icon;
    final title = widget.title;
    final acknowledge = widget.acknowledge;
    final canConfirm = acknowledge == null || _understood;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          0,
          AppSpace.page,
          AppSpace.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: soft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: strong, size: 28, fill: 1),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
            ],
            if (title != null) ...[
              Text(title, style: text.headlineSmall),
              const SizedBox(height: AppSpace.sm),
              Text(widget.message, style: text.bodyLarge),
            ] else
              Text(widget.message, style: text.titleLarge),
            if (widget.points.isNotEmpty) ...[
              const SizedBox(height: AppSpace.lg),
              Container(
                padding: const EdgeInsets.all(AppSpace.lg),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, point) in widget.points.indexed) ...[
                      if (i > 0) const SizedBox(height: AppSpace.sm),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              widget.destructive
                                  ? Symbols.close
                                  : Symbols.check,
                              size: 18,
                              color: strong,
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Expanded(child: Text(point, style: text.bodyMedium)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (acknowledge != null) ...[
              const SizedBox(height: AppSpace.md),
              InkWell(
                key: const Key('confirmAcknowledge'),
                borderRadius: BorderRadius.circular(AppRadius.control),
                onTap: () => setState(() => _understood = !_understood),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                  child: Row(
                    children: [
                      Checkbox(
                        value: _understood,
                        activeColor: strong,
                        onChanged: (v) =>
                            setState(() => _understood = v ?? false),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Expanded(child: Text(acknowledge, style: text.bodyLarge)),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.xl),
            FilledButton(
              key: const Key('confirmButton'),
              style: widget.destructive
                  ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                  : null,
              onPressed: canConfirm ? () => Navigator.pop(context, true) : null,
              child: Text(widget.confirmLabel),
            ),
            const SizedBox(height: AppSpace.sm),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet container that stays above the keyboard.
class FormSheet extends StatelessWidget {
  const FormSheet({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpace.page,
        right: AppSpace.page,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpace.xl,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpace.xl),
            ...children,
          ],
        ),
      ),
    );
  }
}
