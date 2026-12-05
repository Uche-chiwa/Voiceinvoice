import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_service.dart';
import 'sync_engine.dart';

enum SyncPhase {
  /// No backend configured, or signed out.
  disabled,

  /// Nothing waiting to upload.
  upToDate,

  /// Changes waiting (offline, or between attempts).
  pending,
  syncing,

  /// Last attempt failed; will retry.
  failed,
}

@immutable
class SyncStatus {
  const SyncStatus(this.phase, {this.pending = 0, this.online = true});

  final SyncPhase phase;
  final int pending;
  final bool online;
}

/// Decides *when* to sync: after local changes (debounced), when the device
/// comes back online, and periodically while anything is waiting.
class SyncController extends Notifier<SyncStatus> {
  static const debounce = Duration(seconds: 2);
  static const retryEvery = Duration(seconds: 60);

  Timer? _debounce;
  bool _running = false;
  bool _online = true;
  int _pending = 0;
  String? _userId;

  Future<int> _pendingForUser(SyncEngine engine) {
    final id = _userId;
    return id == null ? engine.pendingCount() : engine.pendingCountFor(id);
  }

  @override
  SyncStatus build() {
    final engine = ref.watch(syncEngineProvider);
    final user = ref.watch(authUserProvider).value;
    _userId = user?.id;
    if (!engine.canSync || user == null) {
      return const SyncStatus(SyncPhase.disabled);
    }

    final subscriptions = <StreamSubscription<Object?>>[
      // Any queue change → count only this account's entries (other people
      // who used this browser keep theirs until they sign back in).
      engine.watchPendingCount().listen((_) async {
        final count = await _pendingForUser(engine);
        if (!ref.mounted) return;
        _pending = count;
        if (!_running) {
          _publish(count == 0 ? SyncPhase.upToDate : SyncPhase.pending);
        }
        if (count > 0) _schedule(debounce);
      }),
      ref.watch(connectivityProvider).listen((online) {
        _online = online;
        _publish(state.phase);
        if (online) _schedule(Duration.zero);
      }),
    ];
    final retry = Timer.periodic(retryEvery, (_) {
      if (_pending > 0) _schedule(Duration.zero);
    });
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
      retry.cancel();
      _debounce?.cancel();
    });
    return const SyncStatus(SyncPhase.pending);
  }

  void _schedule(Duration delay) {
    _debounce?.cancel();
    _debounce = Timer(delay, syncNow);
  }

  void _publish(SyncPhase phase) {
    if (!ref.mounted) return;
    state = SyncStatus(phase, pending: _pending, online: _online);
  }

  Future<void> syncNow() async {
    if (_running || !_online || !ref.mounted) return;
    final engine = ref.read(syncEngineProvider);
    _running = true;
    _publish(SyncPhase.syncing);
    try {
      await engine.pushPending(ownerId: _userId);
      _pending = await _pendingForUser(engine);
      _publish(_pending == 0 ? SyncPhase.upToDate : SyncPhase.pending);
    } catch (error) {
      debugPrint('Sync failed: $error');
      _pending = await _pendingForUser(engine);
      _publish(SyncPhase.failed);
    } finally {
      _running = false;
    }
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

/// Emits whether the device is online now, then on every change.
Stream<bool> watchOnline() async* {
  final connectivity = Connectivity();
  bool online(List<ConnectivityResult> r) =>
      r.any((c) => c != ConnectivityResult.none);
  try {
    yield online(await connectivity.checkConnectivity());
  } catch (_) {
    yield true; // Unknown: assume online and let the upload decide.
  }
  yield* connectivity.onConnectivityChanged.map(online);
}

/// Overridable in tests.
final connectivityProvider = Provider<Stream<bool>>((ref) => watchOnline());
