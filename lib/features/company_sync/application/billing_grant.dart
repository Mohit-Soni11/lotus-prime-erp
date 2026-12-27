import 'dart:async';
import 'package:sqlite3/sqlite3.dart';
import '../data/sync_binding.dart';

/// Cloud deadlines coordinate takeover. Only a known handoff or revocation
/// blocks an active local writer, including transactions already in progress.
class BillingGrant {
  bool _locked = false;
  void Function()? onCommit;
  StreamSubscription<void>? _listener;

  bool get writable => !_locked;

  void attach(Database db) {
    final existing = db.commitFilter;
    db.commitFilter = () => writable && (existing?.call() ?? true);
    unawaited(_listener?.cancel());
    _listener = db.commits.listen((_) {
      onCommit?.call();
    });
  }

  void install(SyncBinding? binding) {
    _locked = binding != null && binding.access != BillingAccess.active;
  }

  void lock() => _locked = true;

  void dispose() {
    lock();
    unawaited(_listener?.cancel());
  }
}
