import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../l10n/gen/app_localizations.dart';
import 'update_checker.dart';

/// Wraps the whole app; slides an "Update ready" card in at the top when a
/// new build is deployed. "Later" hides it until the next app start.
class UpdateBanner extends ConsumerStatefulWidget {
  const UpdateBanner({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends ConsumerState<UpdateBanner> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final visible = ref.watch(updateAvailableProvider) && !_dismissed;
    return Stack(
      children: [
        widget.child,
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          left: 12,
          right: 12,
          top: visible ? 0 : -200,
          child: SafeArea(
            child: visible ? _card(context) : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Material(
      elevation: 6,
      color: colors.inverseSurface,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(
              Symbols.system_update,
              fill: 1,
              color: colors.onInverseSurface,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.updateReady,
                style: TextStyle(color: colors.onInverseSurface),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _dismissed = true),
              child: Text(
                l10n.later,
                style: TextStyle(color: colors.onInverseSurface),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
              onPressed: () =>
                  ref.read(updateAvailableProvider.notifier).applyUpdate(),
              child: Text(l10n.update),
            ),
          ],
        ),
      ),
    );
  }
}
