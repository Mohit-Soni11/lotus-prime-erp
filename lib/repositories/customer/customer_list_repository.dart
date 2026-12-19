// -----------------------------------------------------------------------------
// FILE: customer_list_repository.dart
// MODULE: Customer -> Customer List
// DESCRIPTION: Aggregates customer directory data from billing, advance, and
//              girvi records into fast UI-ready models.
// -----------------------------------------------------------------------------

import 'package:lotus_erp/database/db/app_database.dart';

import '../../models/customer/customer_enums/customer_list_enums.dart';
import '../../models/customer/customer_list/customer_list_ui_model.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
import 'customer_list_activity_loader.dart';
import 'customer_directory.dart';
export 'customer_directory.dart' show CustomerDirectory;
import '../../features/customer/category/data/customer_category_repository.dart';

class CustomerListRepository {
  final AppDatabase _db;

  CustomerListRepository({AppDatabase? db}) : _db = db ?? AppDatabase();

  Stream<void> watchChanges() {
    return _db
        .customSelect(
          'SELECT 1 AS watch_key',
          readsFrom: {
            _db.customers,
            _db.bills,
            _db.salesOrders,
            _db.girviLoans,
            _db.billItems,
            _db.girviPayments,
            _db.orderAdvances,
            _db.stockMovements,
          },
        )
        .watch()
        .skip(1)
        .map((_) {});
  }

  Future<CustomerDirectory> openDirectory() async {
    final row = await _db
        .customSelect('SELECT COUNT(*) AS n FROM customers')
        .getSingle();
    if (row.read<int>('n') <= CustomerDirectory.pageSize) {
      return CustomerDirectory.local(await getAllCustomers());
    }
    return CustomerDirectory.open(_db);
  }

  Future<List<CustomerListItemModel>> getAllCustomers({
    CustomerFilter filter = CustomerFilter.all,
    CustomerSort sort = CustomerSort.newest,
  }) async {
    try {
      final rows = await _db.select(_db.customers).get();
      final categoryRepository = CustomerCategoryRepository(_db);
      final scores = await categoryRepository
          .scoresFor(rows.map((customer) => customer.id));
      final models = await CustomerListActivityLoader(_db).load(rows, scores);
      return filterAndSort(models, filter: filter, sort: sort);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Customer list fetch failed.',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  List<CustomerListItemModel> filterAndSort(
    List<CustomerListItemModel> customers, {
    CustomerFilter filter = CustomerFilter.all,
    CustomerSort sort = CustomerSort.newest,
  }) {
    return CustomerDirectory.selectLocal(customers, filter: filter, sort: sort);
  }
}
