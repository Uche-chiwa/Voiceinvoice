import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'reload.dart';

/// Returns the id of the build currently deployed, or null if unknown
/// (offline, not a release web build, …).
typedef BuildIdFetcher = Future<String?> Function();

/// Web only: fingerprints the deployed `main.dart.js` from its response
/// headers (the compiled app changes on every build). `.last_build_id` is
/// not usable: Flutter keeps it the same across builds of changed code.
Future<String?> fetchDeployedBuildId() async {
  try {
    final url = Uri.base.resolve(
      'main.dart.js?t=${DateTime.now().millisecondsSinceEpoch}',
    );
    final response = await http.head(url);
    if (response.statusCode != 200) return null;
    final headers = response.headers;
    return headers['etag'] ??
        headers['last-modified'] ??
        headers['content-length'];
  } catch (_) {
    return null; // Offline: keep running the current build.
  }
}

final buildIdFetcherProvider = Provider<BuildIdFetcher?>(
  (ref) => kIsWeb ? fetchDeployedBuildId : null,
);

/// True once a newer build has been deployed than the one running.
///
/// The app never reloads on its own (that could wipe a half-typed invoice);
/// it shows an "Update ready" banner and the trader chooses when.
class UpdateAvailableNotifier extends Notifier<bool> {
  static const interval = Duration(seconds: 30);

  String? _runningBuild;

  @override
  bool build() {
    final fetch = ref.watch(buildIdFetcherProvider);
    if (fetch == null) return false;
    final timer = Timer.periodic(interval, (_) => check(fetch));
    ref.onDispose(timer.cancel);
    unawaited(check(fetch));
    return false;
  }

  @visibleForTesting
  Future<void> check(BuildIdFetcher fetch) async {
    final id = await fetch();
    if (id == null || !ref.mounted) return;
    final running = _runningBuild ??= id;
    if (id != running) state = true;
  }

  void applyUpdate() => reloadPage();
}

final updateAvailableProvider = NotifierProvider<UpdateAvailableNotifier, bool>(
  UpdateAvailableNotifier.new,
);
