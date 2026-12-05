import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'system_notifier_stub.dart'
    if (dart.library.js_interop) 'system_notifier_web.dart';

/// A pop-up outside the page (the browser's own notification), shown when
/// the evening summary is ready while the app is open in a tab. Optional:
/// the bell has everything either way.
abstract class SystemNotifier {
  bool get isSupported;

  /// True once the trader has allowed pop-ups.
  bool get isAllowed;

  /// True when the trader hasn't been asked yet.
  bool get canAsk;

  Future<bool> askPermission();

  void show(String title, String body);
}

final systemNotifierProvider = Provider<SystemNotifier>(
  (ref) => createSystemNotifier(),
);
