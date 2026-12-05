import 'system_notifier.dart';

/// Native apps get notifications with the Android milestone.
SystemNotifier createSystemNotifier() => const _NoSystemNotifier();

class _NoSystemNotifier implements SystemNotifier {
  const _NoSystemNotifier();

  @override
  bool get isSupported => false;

  @override
  bool get isAllowed => false;

  @override
  bool get canAsk => false;

  @override
  Future<bool> askPermission() async => false;

  @override
  void show(String title, String body) {}
}
