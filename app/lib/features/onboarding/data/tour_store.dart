import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, per account on this device, that the home-screen tour was
/// seen. A convenience only: if storage is unavailable (private window),
/// the tour may show again, which is harmless.
abstract class TourStore {
  Future<bool> hasSeen(String userId);
  Future<void> markSeen(String userId);
  Future<void> reset(String userId);
}

class PrefsTourStore implements TourStore {
  static String _key(String userId) => 'home_tour_seen.$userId';

  @override
  Future<bool> hasSeen(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key(userId)) ?? false;
    } catch (e) {
      debugPrint('Tour storage unavailable: $e');
      return false;
    }
  }

  @override
  Future<void> markSeen(String userId) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_key(userId), true);
    } catch (e) {
      debugPrint('Tour storage unavailable: $e');
    }
  }

  @override
  Future<void> reset(String userId) async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key(userId));
    } catch (e) {
      debugPrint('Tour storage unavailable: $e');
    }
  }
}

final tourStoreProvider = Provider<TourStore>((ref) => PrefsTourStore());

/// Bumped by Settings → "Show tips again"; the home screen listens and
/// plays the tour.
class TourRequests extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final tourRequestsProvider = NotifierProvider<TourRequests, int>(
  TourRequests.new,
);
