import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:queue_shared/queue_shared.dart';

import '../config/app_config.dart';
import 'api_client.dart';
import 'local_db.dart';

class SyncService extends ChangeNotifier {
  SyncService(this.db, this.api) {
    _timer = Timer.periodic(SYNC_INTERVAL, (_) => flush());
  }
  final LocalDb db;
  final ApiClient api;
  Timer? _timer;
  Future<void> _queue = Future.value();
  final _errors = <int, ApiException>{};
  int pending_count = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> refresh_count() async {
    final user_id = api.user_id;
    pending_count = user_id == null ? 0 : (await db.pending(user_id)).length;
    notifyListeners();
  }

  Future<void> flush() => _queue = _queue
      .then((_) => _run())
      .catchError(
        (Object error) => debugPrint('sync failed: ${error.runtimeType}'),
      );

  Future<void> _run() async {
    final user_id = api.user_id;
    if (user_id == null || api.token == null) return;
    await sync_outbox(db, user_id, (entry) async {
      if (api.user_id != user_id) return const SendResult(0);
      try {
        await api.send(
          'POST',
          entry.path,
          entry.body,
          idempotency_key: entry.idempotency_key,
        );
        return const SendResult(200);
      } on ApiException catch (error) {
        _errors[entry.id] = error;
        final status = error.code == 'password_change_required'
            ? 401
            : error.status;
        return SendResult(
          status,
          error.fields.values.isEmpty
              ? error.message
              : error.fields.values.first,
        );
      }
    });
    await refresh_count();
  }

  Future<bool> submit(
    String path,
    Map<String, Object?> body,
    String summary,
  ) async {
    final random = Random.secure();
    final key = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final user_id = api.user_id!;
    final id = await db.add_to_outbox(user_id, key, path, body, summary);
    await flush();
    final waiting = (await db.pending(user_id)).where((e) => e.id == id);
    if (waiting.isEmpty) return true;
    final error = _errors.remove(id);
    if (waiting.first.last_error != null && error != null) {
      await db.remove(id);
      await refresh_count();
      throw error;
    }
    await refresh_count();
    return false;
  }
}
