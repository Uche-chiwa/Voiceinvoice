import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'system_notifier.dart';

SystemNotifier createSystemNotifier() => _WebSystemNotifier();

/// The Notifications API. It only works while the page is open; showing
/// one when the app is closed needs web push (a later milestone).
class _WebSystemNotifier implements SystemNotifier {
  @override
  bool get isSupported => globalContext.has('Notification');

  String get _permission => isSupported ? web.Notification.permission : '';

  @override
  bool get isAllowed => _permission == 'granted';

  @override
  bool get canAsk => _permission == 'default';

  @override
  Future<bool> askPermission() async {
    if (!isSupported) return false;
    final result = await web.Notification.requestPermission().toDart;
    return result.toDart == 'granted';
  }

  @override
  void show(String title, String body) {
    if (!isAllowed) return;
    web.Notification(
      title,
      web.NotificationOptions(body: body, icon: 'icons/Icon-192.png'),
    );
  }
}
