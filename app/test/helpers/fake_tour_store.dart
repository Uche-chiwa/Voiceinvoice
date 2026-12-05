import 'package:voice_invoice/features/onboarding/data/tour_store.dart';

/// In-memory tour flags. [seenByDefault] keeps the tour out of tests that
/// aren't about it.
class FakeTourStore implements TourStore {
  FakeTourStore({this.seenByDefault = true});

  final bool seenByDefault;
  final _seen = <String, bool>{};

  @override
  Future<bool> hasSeen(String userId) async => _seen[userId] ?? seenByDefault;

  @override
  Future<void> markSeen(String userId) async => _seen[userId] = true;

  @override
  Future<void> reset(String userId) async => _seen[userId] = false;
}
