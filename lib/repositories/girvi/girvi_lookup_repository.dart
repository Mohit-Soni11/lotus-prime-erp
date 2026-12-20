import 'package:lotus_erp/database/db/app_database.dart';
import 'package:drift/drift.dart' show OrderingTerm;

class GirviLookupRepository {
  final AppDatabase _db;
  GirviLookupRepository(this._db);
  Future<List<Customer>> customersByName() =>
      (_db.select(_db.customers)..orderBy([(c) => OrderingTerm.asc(c.name)]))
          .get();
  Future<List<BankAccount>> activeBanks({bool sortByName = false}) async {
    final accounts = (await (_db.select(_db.bankAccounts)
              ..where((a) => a.isActive.equals(true)))
            .get())
        .toList(growable: false);
    if (sortByName) {
      accounts.sort((a, b) => a.accountName.compareTo(b.accountName));
    }
    return accounts;
  }
}
