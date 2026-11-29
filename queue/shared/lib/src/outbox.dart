class OutboxEntry {
  const OutboxEntry({
    required this.id,
    required this.idempotency_key,
    required this.path,
    required this.body,
    required this.summary,
    this.last_error,
  });
  final int id;
  final String idempotency_key;
  final String path;
  final Map<String, Object?> body;
  final String summary;
  final String? last_error;
}

abstract class OutboxStore {
  Future<List<OutboxEntry>> pending(int user_id);
  Future<void> remove(int id);
  Future<void> mark_failed(int id, String message);
}

class SendResult {
  const SendResult(this.status_code, [this.message = '']);
  final int status_code;
  final String message;
}

class SyncReport {
  int sent = 0;
  int failed = 0;
  bool stopped = false;
}

typedef OutboxSender = Future<SendResult> Function(OutboxEntry entry);

bool is_retryable_status(int status_code) =>
    status_code == 0 ||
    status_code == 401 ||
    status_code == 408 ||
    status_code == 429 ||
    status_code >= 500;

Future<SyncReport> sync_outbox(
  OutboxStore store,
  int user_id,
  OutboxSender send,
) async {
  final report = SyncReport();
  for (final entry in await store.pending(user_id)) {
    if (entry.last_error != null) continue;
    final result = await send(entry);
    if (result.status_code >= 200 && result.status_code < 300) {
      await store.remove(entry.id);
      report.sent++;
    } else if (is_retryable_status(result.status_code)) {
      report.stopped = true;
      break;
    } else {
      await store.mark_failed(entry.id, result.message);
      report.failed++;
    }
  }
  return report;
}
