import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases.dart';
import '../../injection.dart';

class SyncState {
  const SyncState({
    this.online = false,
    this.syncing = false,
    this.pending = 0,
    this.conflicts = 0,
    this.error,
    this.lastSync,
  });
  final bool online;
  final bool syncing;
  final int pending; // changes waiting in the outbox
  final int conflicts; // from the last sync run
  final String? error;
  final DateTime? lastSync;

  SyncState copyWith({
    bool? online,
    bool? syncing,
    int? pending,
    int? conflicts,
    String? error,
    bool clearError = false,
    DateTime? lastSync,
  }) => SyncState(
    online: online ?? this.online,
    syncing: syncing ?? this.syncing,
    pending: pending ?? this.pending,
    conflicts: conflicts ?? this.conflicts,
    error: clearError ? null : (error ?? this.error),
    lastSync: lastSync ?? this.lastSync,
  );
}

/// Decides WHEN to synchronise:
///  - when the app starts
///  - when internet comes back
///  - when a new local change is queued
///  - every 20 seconds as a retry, and on the Sync button
class SyncCubit extends Cubit<SyncState> {
  SyncCubit() : super(const SyncState()) {
    _start();
  }

  final _connectivity = Connectivity();
  final _subs = <StreamSubscription>[];
  Timer? _timer;

  bool _isOnline(List<ConnectivityResult> r) =>
      !r.contains(ConnectivityResult.none);

  Future<void> _start() async {
    emit(
      state.copyWith(
        online: _isOnline(await _connectivity.checkConnectivity()),
      ),
    );

    _subs.add(
      _connectivity.onConnectivityChanged.listen((r) {
        final wasOnline = state.online;
        emit(state.copyWith(online: _isOnline(r)));
        if (!wasOnline && state.online) syncNow();
      }),
    );

    _subs.add(
      sl<WatchPending>()().listen((n) {
        emit(state.copyWith(pending: n));
        if (n > 0 && state.online) syncNow();
      }),
    );

    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (state.online) syncNow();
    });

    syncNow();
  }

  Future<void> syncNow() async {
    if (state.syncing || !state.online || isClosed) return;
    emit(state.copyWith(syncing: true, clearError: true));
    try {
      final r = await sl<SyncNow>()();
      if (!isClosed) {
        emit(
          state.copyWith(
            syncing: false,
            conflicts: r.conflicts,
            lastSync: DateTime.now(),
          ),
        );
      }
    } catch (e) {
      // network dropped or server error: keep the outbox and try again later
      if (!isClosed)
        emit(state.copyWith(syncing: false, error: 'Sync failed: $e'));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    return super.close();
  }
}
