import 'package:voice_invoice/features/notifications/data/notification_store.dart';
import 'package:voice_invoice/features/notifications/domain/app_notification.dart';

/// In-memory notifications.
class FakeNotificationStore implements NotificationStore {
  final _saved = <String, List<AppNotification>>{};

  @override
  Future<List<AppNotification>> load(String businessId) async =>
      _saved[businessId] ?? const [];

  @override
  Future<void> save(
    String businessId,
    List<AppNotification> notifications,
  ) async => _saved[businessId] = notifications;
}
