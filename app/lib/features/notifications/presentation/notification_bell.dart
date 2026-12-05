import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/daily_digest.dart';
import '../data/notification_store.dart';

/// The bell on home, with a red dot while there's something unread. Being
/// on home, it also starts the evening summaries (fills in missed days and
/// sets the 7 pm timer).
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(dailyDigestProvider)
          .start(Localizations.localeOf(context).languageCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(unreadNotificationsProvider);
    return IconButton(
      style: homeIconButtonStyle,
      tooltip: unread > 0
          ? l10n.notificationsUnread(unread)
          : l10n.notificationsTitle,
      onPressed: () => context.push(Routes.notifications),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Symbols.notifications),
          if (unread > 0)
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The home top bar's icon buttons: light grey 48px circles, the same size
/// as the profile picture beside them.
final homeIconButtonStyle = IconButton.styleFrom(
  backgroundColor: AppColors.fill,
  foregroundColor: AppColors.ink,
  fixedSize: const Size.square(48),
  minimumSize: const Size.square(48),
  padding: EdgeInsets.zero,
  shape: const CircleBorder(),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);
