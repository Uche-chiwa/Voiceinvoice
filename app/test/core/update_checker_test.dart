import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/core/update/update_checker.dart';

void main() {
  test('flags an update only when the deployed build changes', () async {
    var deployed = 'build-1';
    Future<String?> fetch() async => deployed;

    final container = ProviderContainer(
      overrides: [buildIdFetcherProvider.overrideWithValue(fetch)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(updateAvailableProvider.notifier);

    await notifier.check(fetch);
    expect(container.read(updateAvailableProvider), isFalse);

    // Offline / unknown: no change.
    await notifier.check(() async => null);
    expect(container.read(updateAvailableProvider), isFalse);

    deployed = 'build-2';
    await notifier.check(fetch);
    expect(container.read(updateAvailableProvider), isTrue);
  });

  test('never checks off the web', () {
    final container = ProviderContainer(
      overrides: [buildIdFetcherProvider.overrideWithValue(null)],
    );
    addTearDown(container.dispose);
    expect(container.read(updateAvailableProvider), isFalse);
  });
}
