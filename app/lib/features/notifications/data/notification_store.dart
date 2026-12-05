import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../business/data/business_repository.dart';
import '../domain/app_notification.dart';

/// Notifications kept on this device, per business (newest first, the last
/// [keep]). Daily summaries can always be rebuilt from the records, so
/// losing them (cleared browser) costs nothing.
abstract class NotificationStore {
  static const keep = 30;

  Future<List<AppNotification>> load(String businessId);
  Future<void> save(String businessId, List<AppNotification> notifications);
}

class PrefsNotificationStore implements NotificationStore {
  static String _key(String businessId) => 'notifications.$businessId';

  @override
  Future<List<AppNotification>> load(String businessId) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        _key(businessId),
      );
      if (raw == null) return const [];
      return [
        for (final item in jsonDecode(raw) as List)
          AppNotification.fromJson(item as Map<String, dynamic>),
      ];
    } catch (e) {
      debugPrint('Notification storage unavailable: $e');
      return const [];
    }
  }

  @override
  Future<void> save(
    String businessId,
    List<AppNotification> notifications,
  ) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key(businessId),
        jsonEncode([for (final n in notifications) n.toJson()]),
      );
    } catch (e) {
      debugPrint('Notification storage unavailable: $e');
    }
  }
}

final notificationStoreProvider = Provider<NotificationStore>(
  (ref) => PrefsNotificationStore(),
);

/// The signed-in business's notifications, newest first.
class Notifications extends AsyncNotifier<List<AppNotification>> {
  String? get _businessId => ref.read(currentBusinessProvider).value?.id;

  @override
  Future<List<AppNotification>> build() async {
    final businessId = ref.watch(
      currentBusinessProvider.select((b) => b.value?.id),
    );
    if (businessId == null) return const [];
    return ref.read(notificationStoreProvider).load(businessId);
  }

  /// Adds [notification], replacing one with the same id.
  Future<void> put(AppNotification notification) async {
    final businessId = _businessId;
    if (businessId == null) return;
    final current = await future;
    final next = [
      notification,
      for (final n in current)
        if (n.id != notification.id) n,
    ]..sort((a, b) => b.day.compareTo(a.day));
    final kept = next.take(NotificationStore.keep).toList();
    state = AsyncData(kept);
    await ref.read(notificationStoreProvider).save(businessId, kept);
  }

  Future<void> markAllRead() async {
    final businessId = _businessId;
    if (businessId == null) return;
    final current = await future;
    if (current.every((n) => n.read)) return;
    final next = [for (final n in current) n.markedRead()];
    state = AsyncData(next);
    await ref.read(notificationStoreProvider).save(businessId, next);
  }
}

final notificationsProvider =
    AsyncNotifierProvider<Notifications, List<AppNotification>>(
      Notifications.new,
    );

final unreadNotificationsProvider = Provider<int>(
  (ref) => (ref.watch(notificationsProvider).value ?? const [])
      .where((n) => !n.read)
      .length,
);
