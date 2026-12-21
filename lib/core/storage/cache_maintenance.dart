import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import 'app_temporary_files.dart';

final class CacheMaintenance {
  CacheMaintenance(this.files);

  static final instance = CacheMaintenance(AppTemporaryFiles());
  static const _key = 'backup.cache.days';
  static const choices = [1, 3, 7];
  final AppTemporaryFiles files;
  Timer? _timer;
  Future<CacheReport>? _running;

  Future<int> days() async {
    final value = (await SharedPreferences.getInstance()).getInt(_key);
    return choices.contains(value) ? value! : choices.first;
  }

  Future<void> setDays(int value) async {
    if (!choices.contains(value)) throw ArgumentError.value(value);
    if (!await (await SharedPreferences.getInstance()).setInt(_key, value)) {
      throw StateError('Could not save the cleanup schedule.');
    }
  }

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(hours: 6), (_) => _scheduled());
    unawaited(_scheduled());
  }

  Future<void> _scheduled() async {
    try {
      await clean();
    } catch (error, trace) {
      AppLogger.error('Temporary cleanup deferred.',
          error: error, stackTrace: trace);
    }
  }

  Future<CacheReport> clean() =>
      _running ??= _clean().whenComplete(() => _running = null);

  Future<CacheReport> _clean() async =>
      files.inspect(maxAge: Duration(days: await days()), clean: true);
}
