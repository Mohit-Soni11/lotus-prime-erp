import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/models/setting/tax_gst/gst_slab_model.dart';
import 'package:lotus_erp/models/setting/tax_gst/hsn_code_model.dart';

class TaxGstSettingsRepository {
  final AppDatabase _db;
  TaxGstSettingsRepository({AppDatabase? database})
      : _db = database ?? AppDatabase();
  Future<TaxGstConfigData?> fetchConfig() => _db.taxGstDao.fetchConfig();
  Future<void> saveRegistrationFallback(
          {String? legalName,
          String? gstin,
          String? taxpayerType,
          String? stateName,
          String? stateCode,
          String? address}) =>
      _db.taxGstDao.saveRegistrationFallback(
          legalName: legalName,
          gstin: gstin,
          taxpayerType: taxpayerType,
          stateName: stateName,
          stateCode: stateCode,
          address: address);
  Future<void> saveRates(List<GstSlabModel> rates) =>
      _db.taxGstDao.saveSlabsOnly(gstSlabListToJson(rates));
  Future<void> saveCodes(List<HsnCodeModel> codes) =>
      _db.taxGstDao.saveHsnOnly(hsnListToJson(codes));
}
