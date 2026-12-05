import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/auth/auth_service.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/tour_store.dart';
import 'coach_tour.dart';

/// The home-screen widgets the tour points at.
abstract final class HomeTourKeys {
  static final speak = GlobalKey(debugLabel: 'tour.speak');
  static final products = GlobalKey(debugLabel: 'tour.products');
  static final owed = GlobalKey(debugLabel: 'tour.owed');
  static final bell = GlobalKey(debugLabel: 'tour.bell');
  static final menu = GlobalKey(debugLabel: 'tour.menu');
}

/// Plays the home-screen tour the first time each account lands here, and
/// again when Settings asks ("Show tips again").
class HomeTour extends ConsumerStatefulWidget {
  const HomeTour({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HomeTour> createState() => _HomeTourState();
}

class _HomeTourState extends ConsumerState<HomeTour> {
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startIfNew());
  }

  Future<void> _startIfNew() async {
    final userId = ref.read(authUserProvider).value?.id;
    if (userId == null) return;
    if (await ref.read(tourStoreProvider).hasSeen(userId)) return;
    // Let the page settle (fonts, figures) before measuring targets.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await _play();
  }

  Future<void> _play() async {
    final userId = ref.read(authUserProvider).value?.id;
    // Only when home is the page on show (not under a pushed page).
    if (_playing ||
        userId == null ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _playing = true;
    final l10n = AppLocalizations.of(context);
    try {
      await showCoachTour(context, [
        TourStep(
          target: HomeTourKeys.speak,
          icon: Symbols.mic,
          title: l10n.tourSpeakTitle,
          body: l10n.tourSpeakBody,
        ),
        TourStep(
          target: HomeTourKeys.products,
          icon: Symbols.inventory_2,
          title: l10n.tourProductsTitle,
          body: l10n.tourProductsBody,
        ),
        TourStep(
          target: HomeTourKeys.owed,
          icon: Symbols.account_balance_wallet,
          title: l10n.tourOwedTitle,
          body: l10n.tourOwedBody,
        ),
        TourStep(
          target: HomeTourKeys.bell,
          icon: Symbols.notifications,
          title: l10n.tourBellTitle,
          body: l10n.tourBellBody,
        ),
        TourStep(
          target: HomeTourKeys.menu,
          icon: Symbols.menu,
          title: l10n.tourMenuTitle,
          body: l10n.tourMenuBody,
        ),
      ]);
      await ref.read(tourStoreProvider).markSeen(userId);
    } finally {
      _playing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tourRequestsProvider, (_, _) => _play());
    return widget.child;
  }
}
