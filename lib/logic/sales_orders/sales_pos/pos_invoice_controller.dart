import 'dart:async';

//  Database persistence dependencies
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../core/documents/issued_invoice_archive.dart';
import '../../../core/formatting/invoice_address_formatter.dart';
import '../../../features/sales_pos/application/documents/pos_issued_document_store.dart';
import '../../../features/print_templates/domain/print_template_registry.dart';
import '../../../features/sales_pos/application/pdf/pos_invoice_pdf_builder.dart';
import '../../../features/sales_pos/application/pdf/pos_invoice_print_config.dart';
import '../../../features/sales_pos/application/services/pos_invoice_output_service.dart';
import '../../../features/sales_pos/application/services/pos_invoice_preview_cache.dart';
import '../../../features/sales_pos/application/services/pos_invoice_scope_service.dart';
import '../../../features/sales_pos/domain/services/pos_invoice_file_naming.dart';
import '../../../features/sales_pos/domain/services/sales_invoice_tax_policy.dart';
import '../../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';

import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../repositories/sales_orders/pos/pos_checkout_repository.dart';
import '../../../models/setting/billing_setup/sales_billing_model.dart';
import '../../../repositories/setting/billing_setup/sales_billing_repo.dart';
import '../../../repositories/setting/shop_setup/shop_setup_repository.dart';
import '../../../repositories/setting/shop_setup/shop_session_manager.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/printing/lotus_pdf_print_dispatcher.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

export '../../../features/sales_pos/application/pdf/pos_invoice_print_config.dart';
part 'invoice/metal_customization.dart';
part 'invoice/shop_print_settings.dart';
part 'invoice/invoice_snapshot.dart';
part 'invoice/issue_invoice.dart';
part 'invoice/preview_cache.dart';
part 'invoice/invoice_export.dart';

enum InvoiceGenState { idle, generating, ready, error }

class PosInvoiceController extends ChangeNotifier {
  bool _isDisposed = false;

  @override
  void notifyListeners() {
    if (_isDisposed) {
      return;
    }
    super.notifyListeners();
  }

  final PosBillingController billing;
  final Future<Map<String, dynamic>?> Function(String) _shopSetupLoader;
  final ShopPrintInformationRepository _shopPrintRepo;
  final SalesBillingRepo _salesBillingRepo;
  final PosInvoiceScopeService _scopeService = const PosInvoiceScopeService();
  final PosInvoicePdfBuilder _pdfBuilder = const PosInvoicePdfBuilder();
  final PosIssuedDocumentStore _issuedDocumentStore;
  final PosInvoiceOutputService _outputService =
      const PosInvoiceOutputService();

  final InvoicePrintConfig printConfig = InvoicePrintConfig();
  final Map<MetalType, BillSettings> metalPrintSettings = {};

  PosInvoiceController({
    required this.billing,
    AppDatabase? database,
    SalesBillingRepo? salesBillingRepo,
    PosCheckoutRepository? checkoutRepository,
    IssuedInvoiceArchive issuedInvoiceArchive = const IssuedInvoiceArchive(),
    Future<Map<String, dynamic>?> Function(String)? shopSetupLoader,
    ShopPrintInformationRepository? shopPrintRepository,
  })  : _db = database ?? AppDatabase(),
        _shopSetupLoader =
            shopSetupLoader ?? ShopSetupRepository().fetchExistingSetup,
        _shopPrintRepo =
            shopPrintRepository ?? ShopPrintInformationRepository(),
        _issuedDocumentStore =
            PosIssuedDocumentStore(archive: issuedInvoiceArchive),
        _salesBillingRepo = salesBillingRepo ?? SalesBillingRepo(db: database),
        _checkoutRepo =
            checkoutRepository ?? PosCheckoutRepository(db: database);

  InvoiceGenState genState = InvoiceGenState.idle;
  PosInvoiceModel? invoice;
  Uint8List? pdfBytes;
  String? errorMessage;

  //  Database save state
  bool isSavedToDb = false;
  bool isIssuedPdfSaved = false;
  int? savedBillDbId;
  bool _newSaleAwaitingArchive = false;
  bool _saleRevisionAwaitingArchive = false;
  Future<void>? _finalizationFuture;
  final AppDatabase _db;
  final PosCheckoutRepository _checkoutRepo;

  PrintFormat selectedFormat = PrintFormat.a4;
  String selectedTemplateId = PrintTemplateRegistry.defaultTemplateId;
  int printCopies = 1;
  bool includeDuplicateStamp = false;
  bool usePrinterDriverSettings = false;
  LotusPrintColorMode printColorMode = LotusPrintColorMode.color;
  MetalType? activePrintMetal;
  final PosInvoicePreviewCache _previewCache = PosInvoicePreviewCache();
  int _previewBuildSerial = 0;
  int _shopPrintProfileSerial = 0;
  Timer? _previewRefreshDebounce;
  Timer? _previewPrewarmTimer;
  Timer? _shopPrintProfileDebounce;
  bool _hasWorkspaceTemplateSelection = false;

  DateTime? dueDate;

  String _realShopName = "Shop Name Not Set";
  String _realShopAddress = "Address not set";
  String _realShopPhone = "Phone not set";
  String _realShopGstin = "Not Registered";
  String _realShopStateCode = "";
  String _realShopLogoPath = "";
  String _realShopLogoShape = "square";
  ShopPrintDocumentProfile _shopPrintProfile = ShopPrintDocumentProfile.empty;
  ShopPrintInformationState? _shopPrintState;

  ShopPrintInformationState? get shopPrintInformationState => _shopPrintState;

  BillSettings getActiveConfig(BillingMode mode, BillType type) =>
      _getActiveConfig(mode, type);

  PrintTemplateDefinition get selectedTemplate {
    return PrintTemplateRegistry.byId(selectedTemplateId);
  }

  List<MetalType> get presentMetals => _presentMetals;

  MetalType? get effectiveActiveMetal => _effectiveActiveMetal;

  Map<MetalType, Uint8List> get readyMetalPreviews => _previewCache.ready;

  bool get hasMultipleMetalInvoices => presentMetals.length > 1;

  Future<void> setActivePrintMetal(MetalType metal) =>
      _setActivePrintMetal(metal);

  BillSettings getMetalConfig(MetalType metal) => _getMetalConfig(metal);

  bool getMetalCustomizationValue(MetalType metal, String key) =>
      _getMetalCustomizationValue(metal, key);

  Future<void> setMetalCustomization(
    MetalType metal,
    String key,
    bool value,
  ) =>
      _setMetalCustomization(metal, key, value);

  Future<void> toggleMetalCustomization(MetalType metal, String key) =>
      _toggleMetalCustomization(metal, key);

  Future<void> restoreMetalSavedSetup(MetalType metal) =>
      _restoreMetalSavedSetup(metal);

  Future<void> applySalesBillingSetupModel(SalesBillingModel model) =>
      _applySalesBillingSetupModel(model);

  Future<void> setMetalCopySuiteEnabled(MetalType metal, bool enabled) =>
      _setMetalCopySuiteEnabled(metal, enabled);

  bool getShopPrintFieldValue(String fieldId) =>
      _getShopPrintFieldValue(fieldId);

  Future<void> setShopPrintFieldEnabled(
    ShopPrintField field,
    bool enabled,
  ) =>
      _setShopPrintFieldEnabled(field, enabled);

  Future<void> restoreShopPrintInformationSetup() =>
      _restoreShopPrintInformationSetup();

  Future<void> saveShopPrintInformationSetup() =>
      _saveShopPrintInformationSetup();

  Future<void> updatePrintOptions({
    required int copies,
    required bool duplicate,
    bool? useDriverSettings,
    LotusPrintColorMode? colorMode,
  }) =>
      _updatePrintOptions(
          copies: copies,
          duplicate: duplicate,
          useDriverSettings: useDriverSettings,
          colorMode: colorMode);

  Future<void> selectPrintTemplate(String templateId) =>
      _selectPrintTemplate(templateId);

  Future<void> toggleCustomization(
          String key, BillingMode mode, BillType type) =>
      _toggleCustomization(key, mode, type);

  Future<void> finalizeInvoiceIfNeeded() => _ensureFinalized();

  Future<void> generateInvoice() => _generateInvoice();

  Future<Uint8List?> generatePreviewPdfBytes({
    PrintFormat format = PrintFormat.a4,
    bool includeAllMetals = true,
    double? balanceDueOverride,
  }) =>
      _generatePreviewPdfBytes(
          format: format,
          includeAllMetals: includeAllMetals,
          balanceDueOverride: balanceDueOverride);

  Future<LotusPdfPrintResult> printInvoice(
    PrintFormat format, {
    required BuildContext context,
  }) =>
      _printInvoice(format, context: context);

  Future<Uint8List?> buildPrintPdfBytes(PrintFormat format) =>
      _buildPrintPdfBytes(format);

  Future<void> shareInvoicePdf() => _shareInvoicePdf();

  Future<void> openDirectWhatsAppChat() async {
    final issued = invoice;
    if (issued == null || !isIssuedPdfSaved) return;
    await _outputService.openWhatsAppInvoice(issued);
  }

  Future<Uint8List?> buildExportPdfBytes() => _buildExportPdfBytes();

  Future<String?> downloadPdf() => _downloadPdf();

  Future<void> switchFormat(PrintFormat fmt) => _switchFormat(fmt);

  Future<void> setDueDate(DateTime? date) => _setDueDate(date);

  void reset() => _reset();

  @override
  void dispose() {
    _isDisposed = true;
    _resetState();
    super.dispose();
  }
}
