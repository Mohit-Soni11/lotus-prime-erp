import 'package:lotus_erp/database/db/app_database.dart';

abstract class MetalValuationChangeStream {
  Stream<void> watch();
}

class MetalValuationChangeWatcher implements MetalValuationChangeStream {
  final AppDatabase _db;

  MetalValuationChangeWatcher({AppDatabase? database})
      : _db = database ?? AppDatabase();

  // Drift does not send table notifications for raw SQL writes to the
  // inventory and return tables. SQLite's two counters cover this connection
  // and commits by other connections without repeatedly scanning the stock.
  @override
  Stream<void> watch() {
    Future<(int, int)> version() async {
      final row = await _db
          .customSelect(
            'SELECT total_changes() AS local_version, data_version FROM pragma_data_version',
          )
          .getSingle();
      return (row.read<int>('local_version'), row.read<int>('data_version'));
    }

    Stream<(int, int)> versions() async* {
      yield await version();
      yield* Stream.periodic(const Duration(milliseconds: 200), (i) => i)
          .asyncMap((_) => version());
    }

    return versions().distinct().map((_) {});
  }
}
