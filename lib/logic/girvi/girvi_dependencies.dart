import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/girvi/girvi_lookup_repository.dart';
import 'new_girvi_controller.dart';
import 'girvi_account_detail_controller.dart';
import 'girvi_controllers.dart';
import 'notice_pdf/notice_item_photo_resolver.dart';
import '../../repositories/girvi/girvi_invoice_branding_repository.dart';
import '../../repositories/girvi/girvi_repository.dart';
import '../../repositories/customer/customer_profile_repository.dart';

class GirviDependencies {
  final AppDatabase _db;
  GirviDependencies({AppDatabase? database}) : _db = database ?? AppDatabase();
  late final lookups = GirviLookupRepository(_db);
  late final profiles = CustomerProfileRepository(db: _db);
  late final branding = GirviInvoiceBrandingRepository(db: _db);
  late final photos = NoticeItemPhotoResolver(_db);
  late final loans = GirviRepository(_db);
  GirviAccountDetailController accountController() =>
      GirviAccountDetailController(_db);
  GirviListController listController() => GirviListController(_db);
  NewGirviController entryController() => NewGirviController(_db);
  GirviInterestEntryController interestController() =>
      GirviInterestEntryController(_db);
}
