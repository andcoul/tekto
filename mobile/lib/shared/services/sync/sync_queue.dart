import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../api/supabase_client.dart';
import '../local_db/database.dart';

const _maxRetries = 3;
const _pending = 'pending';
const _failed = 'failed';

/// Offline-first write queue (Principle I: every live-workout write goes through here).
///
/// Writes are stored locally in Drift's `sync_queue` table. On reconnect,
/// [flush] processes the queue in insertion order and replays each operation
/// against the Supabase REST API via [TektoDioClient].
class SyncQueue {
  /// [connectivityChanges] defaults to the platform connectivity stream; tests inject their own.
  SyncQueue({
    required this.db,
    required this.dio,
    Stream<List<ConnectivityResult>>? connectivityChanges,
  }) {
    _connectivitySub = (connectivityChanges ?? Connectivity().onConnectivityChanged).listen((results) {
      _online = results.any((r) => r != ConnectivityResult.none);
      if (_online) unawaited(flush());
    });
  }

  final AppDatabase db;
  final TektoDioClient dio;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Future<void>? _running;

  /// Last known state; false until the platform reports a network.
  bool _online = false;

  /// Completes when no flush is in progress.
  Future<void> get idle => _running ?? Future<void>.value();

  /// Enqueue a write operation. Returns immediately — does NOT wait for network. While online it
  /// is sent right away, in the background.
  Future<void> enqueue({
    required String operation, // 'insert' | 'update' | 'delete' (case-insensitive)
    required String tableName,
    required Map<String, dynamic> payload,
  }) async {
    await db.into(db.syncQueueTable).insert(
          SyncQueueTableCompanion.insert(
            operation: operation.toLowerCase(),
            tableName_: tableName,
            payload: jsonEncode(payload),
          ),
        );
    if (_online) unawaited(flush());
  }

  /// Process all pending queue entries in insertion order.
  /// Called automatically on reconnect and manually after app foreground.
  /// A row that fails [_maxRetries] times is marked `failed` for manual review and
  /// never blocks the rows after it. Overlapping calls share one pass, so a row is
  /// never sent twice (reconnect events and foreground flushes can coincide). When the server
  /// cannot be reached at all, the pass stops and no row loses a try.
  Future<void> flush() {
    return _running ??= _flushPending().whenComplete(() => _running = null);
  }

  Future<void> _flushPending() async {
    var last = 0;
    // Rows added while a pass runs are picked up by the next round.
    while (true) {
      final pending = await (db.select(db.syncQueueTable)
            ..where((q) => q.status.equals(_pending) & q.id.isBiggerThanValue(last))
            ..orderBy([(q) => OrderingTerm.asc(q.id)]))
          .get();
      if (pending.isEmpty || !await _send(pending)) return;
      last = pending.last.id;
    }
  }

  /// False when the server could not be reached.
  Future<bool> _send(List<SyncQueueTableData> pending) async {
    for (final entry in pending) {
      try {
        await _replay(entry);
        await (db.delete(db.syncQueueTable)..where((q) => q.id.equals(entry.id))).go();
      } on Exception catch (e) {
        if (e is DioException && e.response == null && e.type != DioExceptionType.receiveTimeout) return false;
        final retries = entry.retryCount + 1;
        await (db.update(db.syncQueueTable)..where((q) => q.id.equals(entry.id))).write(SyncQueueTableCompanion(
          retryCount: Value(retries),
          status: Value(retries >= _maxRetries ? _failed : _pending),
        ));
      }
    }
    return true;
  }

  Future<void> _replay(SyncQueueTableData entry) async {
    final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
    final path = '/rest/v1/${entry.tableName_}';

    switch (entry.operation) {
      case 'insert':
        await dio.post<dynamic>(path, data: payload);
      case 'update':
        final id = payload['id'] as String?;
        if (id == null) return;
        await dio.patch<dynamic>('$path?id=eq.$id', data: payload);
      case 'delete':
        final id = payload['id'] as String?;
        if (id == null) return;
        await dio.delete<dynamic>('$path?id=eq.$id');
    }
  }

  Future<int> pendingCount() => db.syncQueueTable.count(where: (q) => q.status.equals(_pending)).getSingle();

  /// Sends what is waiting, then says whether nothing for [tables] is left to send.
  Future<bool> flushed(Set<String> tables) async {
    await flush();
    final left = await (db.select(db.syncQueueTable)
          ..where((q) => q.status.equals(_pending) & q.tableName_.isIn(tables))
          ..limit(1))
        .get();
    return left.isEmpty;
  }

  /// Every change not on the server yet, including those the queue gave up on.
  Future<int> unsentCount() => db.syncQueueTable.count().getSingle();

  void dispose() {
    _connectivitySub?.cancel();
  }
}
