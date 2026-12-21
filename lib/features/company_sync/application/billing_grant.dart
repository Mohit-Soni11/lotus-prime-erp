import 'dart:async';
import 'package:sqlite3/sqlite3.dart';
import '../data/sync_binding.dart';

/// Runs on the Drift connection. A transaction crossing the deadline rolls
/// back even if the Windows process slept through the expiry timer.
class BillingGrant {
  BillingGrant({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  final _elapsed = Stopwatch();
  int? _duration;
  int _start = 0;
  bool _locked = false;
  Timer? _expiry;
  void Function()? onExpired;
  void Function()? onCommit;
  StreamSubscription<void>? _listener;

  bool get writable {
    if (_locked) return false;
    final duration = _duration;
    if (duration == null) return true;
    final age = _now().millisecondsSinceEpoch - _start;
    return age >= 0 &&
        age < duration &&
        _elapsed.elapsedMilliseconds < duration;
  }

  void attach(Database db) {
    final existing = db.commitFilter;
    db.commitFilter = () => writable && (existing?.call() ?? true);
    unawaited(_listener?.cancel());
    _listener = db.commits.listen((_) {
      onCommit?.call();
    });
  }

  void install(SyncBinding? binding) {
    _expiry?.cancel();
    _locked = false;
    _duration = null;
    if (binding == null || binding.revision == 0) return;
    _start = _now().millisecondsSinceEpoch;
    _elapsed
      ..reset()
      ..start();
    _duration = binding.until - _start;
    if (!binding.allowedAt(_start)) {
      lock();
      return;
    }
    _expiry = Timer(Duration(milliseconds: _duration!), () {
      lock();
      onExpired?.call();
    });
  }

  void lock() {
    _locked = true;
    _expiry?.cancel();
  }

  void dispose() {
    lock();
    unawaited(_listener?.cancel());
  }
}
