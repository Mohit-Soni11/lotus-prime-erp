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
  bool usePrinterDriverSettings = true;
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

  BillSettings getActiveConfig(BillingMode mode, BillType type) {
    if (mode == BillingMode.retail) {
      return type == BillType.normal
          ? printConfig.retailNormal
          : printConfig.retailGst;
    } else {
      return type == BillType.normal
          ? printConfig.wholesaleNormal
          : printConfig.wholesaleGst;
    }
  }

  PrintTemplateDefinition get selectedTemplate {
    return PrintTemplateRegistry.byId(selectedTemplateId);
  }

  List<MetalType> get presentMetals {
    final saleItems = invoice?.saleItems ?? billing.saleItems;
    final tradeInItems = invoice?.tradeInItems ?? billing.tradeInItems;
    final present = <MetalType>{
      ...saleItems.map((item) => item.metal),
      ...tradeInItems.map((item) => item.metal),
    };

    const ordered = [
      MetalType.gold,
      MetalType.silver,
      MetalType.platinum,
      MetalType.diamond,
    ];
    return ordered.where(present.contains).toList();
  }

  MetalType? get effectiveActiveMetal {
    final metals = presentMetals;
    if (metals.isEmpty) return null;
    if (activePrintMetal != null && metals.contains(activePrintMetal)) {
      return activePrintMetal;
    }
    return metals.first;
  }

  Map<MetalType, Uint8List> get readyMetalPreviews => _previewCache.ready;

  bool get hasMultipleMetalInvoices => presentMetals.length > 1;

  Future<void> setActivePrintMetal(MetalType metal) async {
    if (activePrintMetal == metal) return;
    activePrintMetal = metal;
    notifyListeners();
    await _refreshActivePreviewPdf(reusePreviewCache: true);
    notifyListeners();
  }

  BillSettings getMetalConfig(MetalType metal) {
    return metalPrintSettings.putIfAbsent(
      metal,
      () => _defaultSettingsForMetal(metal),
    );
  }

  bool getMetalCustomizationValue(MetalType metal, String key) {
    final config = getMetalConfig(metal);
    switch (key) {
      case 'huid':
        return config.showHuid;
      case 'pcs':
        return config.showPcs;
      case 'gw':
        return config.showGrossWt;
      case 'lw':
        return config.showLessWt;
      case 'net':
        return config.showNetWt;
      case 'purity':
        return config.showPurity;
      case 'rate':
        return config.showRate;
      case 'making':
        return config.showMaking;
      case 'makingType':
        return config.showMakingType;
      case 'stoneDetails':
        return config.showStoneDetails;
      case 'stoneValue':
        return config.showStoneValue;
      case 'amount':
        return config.showAmount;
      case 'exchange':
        return config.showExchangeBreakdown;
      case 'wastage':
        return config.showWastage;
      case 'diamondClarity':
        return config.showDiamondClarity;
      case 'certificationNo':
        return config.showCertificationNo;
      case 'diamondCarats':
        return config.showDiamondCarats;
      case 'diamondPieces':
        return config.showDiamondPieces;
      case 'metalWeight':
        return config.showMetalWeight;
      case 'fineWeight':
        return config.showFineWeight;
      case 'gstBreakup':
        return config.showGstBreakup;
      case 'hsnCode':
        return config.showHsnCode;
      case 'printTerms':
        return config.printTermsAndConditions;
      case 'printReturnPolicy':
        return config.printReturnPolicy;
      case 'printBuybackPolicy':
        return config.printBuybackPolicy;
      case 'printFooter':
        return config.printFooterMessage;
      default:
        return false;
    }
  }

  Future<void> setMetalCustomization(
    MetalType metal,
    String key,
    bool value,
  ) async {
    final config = getMetalConfig(metal);
    metalPrintSettings[metal] = config;

    switch (key) {
      case 'huid':
        config.showHuid = value;
        break;
      case 'pcs':
        config.showPcs = value;
        break;
      case 'gw':
        config.showGrossWt = value;
        break;
      case 'lw':
        config.showLessWt = value;
        break;
      case 'net':
        config.showNetWt = value;
        break;
      case 'purity':
        config.showPurity = value;
        break;
      case 'rate':
        config.showRate = value;
        break;
      case 'making':
        config.showMaking = value;
        break;
      case 'makingType':
        config.showMakingType = value;
        break;
      case 'stoneDetails':
        config.showStoneDetails = value;
        break;
      case 'stoneValue':
        config.showStoneValue = value;
        break;
      case 'amount':
        config.showAmount = value;
        break;
      case 'exchange':
        config.showExchangeBreakdown = value;
        break;
      case 'wastage':
        config.showWastage = value;
        break;
      case 'diamondClarity':
        config.showDiamondClarity = value;
        break;
      case 'certificationNo':
        config.showCertificationNo = value;
        break;
      case 'diamondCarats':
        config.showDiamondCarats = value;
        break;
      case 'diamondPieces':
        config.showDiamondPieces = value;
        break;
      case 'metalWeight':
        config.showMetalWeight = value;
        break;
      case 'fineWeight':
        config.showFineWeight = value;
        break;
      case 'gstBreakup':
        config.showGstBreakup = value;
        break;
      case 'hsnCode':
        config.showHsnCode = value;
        break;
      case 'printTerms':
        config.printTermsAndConditions = value;
        break;
      case 'printReturnPolicy':
        config.printReturnPolicy = value;
        break;
      case 'printBuybackPolicy':
        config.printBuybackPolicy = value;
        break;
      case 'printFooter':
        config.printFooterMessage = value;
        break;
    }

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> toggleMetalCustomization(MetalType metal, String key) async {
    final value = !getMetalCustomizationValue(metal, key);
    await setMetalCustomization(metal, key, value);
  }

  Future<void> restoreMetalSavedSetup(MetalType metal) async {
    late BillSettings restored;
    try {
      final setup = await _salesBillingRepo.fetchForMetal(metal.name);
      restored = _settingsFromBillingSetup(setup);
    } catch (_) {
      restored = _defaultSettingsForMetal(metal);
    }

    metalPrintSettings[metal] = restored;
    _applyTemplateForActiveMetal(preferredMetal: metal);

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> applySalesBillingSetupModel(SalesBillingModel model) async {
    final metal = _metalTypeFor(model.metal);
    if (metal == null) return;

    metalPrintSettings[metal] = _settingsFromBillingSetup(model);
    _applyTemplateForActiveMetal(preferredMetal: metal);

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> setMetalCopySuiteEnabled(MetalType metal, bool enabled) async {
    final config = getMetalConfig(metal);
    config.printTermsAndConditions = enabled;
    config.printReturnPolicy = enabled;
    config.printBuybackPolicy = enabled;
    config.printFooterMessage = enabled;

    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  bool getShopPrintFieldValue(String fieldId) {
    final state = _shopPrintState;
    if (state == null) return false;
    for (final field in state.fields) {
      if (field.id == fieldId) return state.isEnabled(field);
    }
    return false;
  }

  Future<void> setShopPrintFieldEnabled(
    ShopPrintField field,
    bool enabled,
  ) async {
    final state = _shopPrintState;
    if (state == null || !field.isConfigured) return;

    final enabledIds = {...state.enabledFieldIds};
    if (enabled) {
      enabledIds.add(field.id);
    } else {
      enabledIds.remove(field.id);
    }

    _shopPrintState = state.copyWith(enabledFieldIds: enabledIds);
    notifyListeners();
    _scheduleShopPrintProfileRefresh();
  }

  Future<void> restoreShopPrintInformationSetup() async {
    _shopPrintState = await _shopPrintRepo.load();
    await _refreshShopPrintProfile();
    notifyListeners();
  }

  Future<void> saveShopPrintInformationSetup() async {
    final state = _shopPrintState;
    if (state == null) return;
    await _shopPrintRepo.save(state);
  }

  Future<void> _ensureShopPrintStateLoaded() async {
    _shopPrintState ??= await _shopPrintRepo.load();
  }

  Future<void> _refreshShopPrintProfile() async {
    await _ensureShopPrintStateLoaded();
    final state = _shopPrintState;
    if (state == null) return;

    final printProfile = await _shopPrintRepo.buildDocumentProfile(state);
    _applyShopPrintProfile(printProfile);

    if (invoice != null) {
      invoice = _buildInvoiceSnapshot();
      await _refreshActivePreviewPdf();
    }
  }

  void _scheduleShopPrintProfileRefresh({
    Duration delay = const Duration(milliseconds: 180),
  }) {
    _shopPrintProfileDebounce?.cancel();
    final profileSerial = ++_shopPrintProfileSerial;
    _shopPrintProfileDebounce = Timer(delay, () async {
      await _ensureShopPrintStateLoaded();
      final state = _shopPrintState;
      if (state == null) return;

      final printProfile = await _shopPrintRepo.buildDocumentProfile(state);
      if (_isDisposed || profileSerial != _shopPrintProfileSerial) return;

      _applyShopPrintProfile(printProfile);
      if (invoice != null) {
        invoice = _buildInvoiceSnapshot();
        _scheduleActivePreviewPdfRefresh(delay: Duration.zero);
      }
      notifyListeners();
    });
  }

  Future<void> _loadMetalBillingSettings(PosInvoiceModel inv) async {
    final settings = <MetalType, BillSettings>{};
    final metals = _collectMetals(inv);

    for (final metal in metals) {
      try {
        final setup = await _salesBillingRepo.fetchForMetal(metal.name);
        settings[metal] = _settingsFromBillingSetup(setup);
      } catch (_) {
        settings[metal] = _defaultSettingsForMetal(metal);
      }
    }

    metalPrintSettings
      ..clear()
      ..addAll(settings);
    if (metals.isEmpty) {
      activePrintMetal = null;
    } else if (activePrintMetal == null || !metals.contains(activePrintMetal)) {
      activePrintMetal = metals.first;
    }
    if (metals.isNotEmpty && !_hasWorkspaceTemplateSelection) {
      _applyTemplateForActiveMetal();
    }
  }

  void _applyTemplateForActiveMetal({MetalType? preferredMetal}) {
    if (_hasWorkspaceTemplateSelection) return;
    final metal = preferredMetal ?? effectiveActiveMetal;
    if (metal == null) return;
    if (preferredMetal != null && effectiveActiveMetal != preferredMetal) {
      return;
    }

    final configuredTemplate =
        metalPrintSettings[metal]?.selectedTemplate.trim() ?? '';
    if (configuredTemplate.isEmpty) return;
    selectedTemplateId = PrintTemplateRegistry.byId(configuredTemplate).id;
  }

  List<MetalType> _collectMetals(PosInvoiceModel inv) {
    return _scopeService.collectMetals(inv);
  }

  BillSettings _settingsFromBillingSetup(SalesBillingModel model) {
    return BillSettings.fromSalesBilling(model);
  }

  BillSettings _defaultSettingsForMetal(MetalType metal) {
    return BillSettings.fromSalesBilling(
      SalesBillingModel.defaultFor(metal.name),
    );
  }

  MetalType? _metalTypeFor(String metal) {
    for (final type in MetalType.values) {
      if (type.name == metal) return type;
    }
    return null;
  }

  Future<void> updatePrintOptions({
    required int copies,
    required bool duplicate,
    bool? useDriverSettings,
    LotusPrintColorMode? colorMode,
  }) async {
    final normalizedCopies = copies.clamp(1, 5).toInt();
    printCopies = normalizedCopies;
    includeDuplicateStamp = normalizedCopies > 1 && duplicate;
    usePrinterDriverSettings = useDriverSettings ?? usePrinterDriverSettings;
    printColorMode = colorMode ?? printColorMode;
    notifyListeners();
    if (invoice != null) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> selectPrintTemplate(String templateId) async {
    final resolvedTemplate = PrintTemplateRegistry.byId(templateId);
    _hasWorkspaceTemplateSelection = true;
    if (selectedTemplateId == resolvedTemplate.id) return;

    selectedTemplateId = resolvedTemplate.id;
    notifyListeners();
    if (invoice != null) {
      await _refreshActivePreviewPdf();
      notifyListeners();
    }
  }

  Future<void> toggleCustomization(
      String key, BillingMode mode, BillType type) async {
    BillSettings config = getActiveConfig(mode, type);

    switch (key) {
      case 'huid':
        config.showHuid = !config.showHuid;
        break;
      case 'pcs':
        config.showPcs = !config.showPcs;
        break;
      case 'gw':
        config.showGrossWt = !config.showGrossWt;
        break;
      case 'lw':
        config.showLessWt = !config.showLessWt;
        break;
      case 'making':
        config.showMaking = !config.showMaking;
        break;
      case 'makingType':
        config.showMakingType = !config.showMakingType;
        break;
      case 'exchange':
        config.showExchangeBreakdown = !config.showExchangeBreakdown;
        break;
      case 'printTerms':
        config.printTermsAndConditions = !config.printTermsAndConditions;
        break;
      case 'printReturnPolicy':
        config.printReturnPolicy = !config.printReturnPolicy;
        break;
      case 'printBuybackPolicy':
        config.printBuybackPolicy = !config.printBuybackPolicy;
        break;
      case 'printFooter':
        config.printFooterMessage = !config.printFooterMessage;
        break;
    }

    notifyListeners();
    if (invoice != null &&
        invoice!.billingMode == mode &&
        invoice!.billType == type) {
      _scheduleActivePreviewPdfRefresh();
    }
  }

  Future<void> _fetchRealShopData() async {
    try {
      final String activeTenantId =
          await ShopSessionManager.getPermanentTenantId();
      final shopData = await _shopSetupLoader(activeTenantId);

      if (shopData != null) {
        final basicInfo = shopData['basic_info'] as Map<String, dynamic>?;
        final addressData = shopData['address'] as Map<String, dynamic>?;
        final taxData = shopData['tax_compliance'] as Map<String, dynamic>?;

        if (basicInfo != null) {
          final brandName = basicInfo['brand_display_name']?.toString() ?? '';
          final displayName = basicInfo['display_name']?.toString() ?? '';
          _realShopName = brandName.isNotEmpty
              ? brandName
              : displayName.isNotEmpty
                  ? displayName
                  : "Shop Name Not Set";

          final shopPhone = basicInfo['shop_phone']?.toString() ?? '';
          final ownerPhone = basicInfo['owner_phone']?.toString() ?? '';
          _realShopPhone = shopPhone.isNotEmpty
              ? shopPhone
              : ownerPhone.isNotEmpty
                  ? ownerPhone
                  : "Phone not set";

          _realShopLogoPath = basicInfo['logo_path']?.toString().trim() ?? '';
          _realShopLogoShape =
              basicInfo['logo_shape']?.toString().trim().toLowerCase() ??
                  'square';
        }

        if (addressData != null) {
          final addrLine = addressData['addr1']?.toString() ?? '';
          final city = addressData['city']?.toString() ?? '';
          final state = addressData['state']?.toString() ?? '';
          final pincode = addressData['pincode']?.toString() ?? '';

          final parts = [addrLine, city, state, pincode]
              .where((p) => p.isNotEmpty)
              .toList();
          _realShopAddress =
              parts.isNotEmpty ? parts.join(', ') : "Address not set";
        }

        if (taxData != null) {
          final gstin = taxData['gstin']?.toString() ?? '';
          _realShopGstin = gstin.isNotEmpty ? gstin : "Not Registered";
          _realShopStateCode =
              taxData['state_code']?.toString() ?? _stateCodeFromGstin(gstin);
        }

        AppLogger.debug(
            " [INVOICE] Shop data loaded: $_realShopName | $_realShopPhone | $_realShopAddress");
      } else {
        AppLogger.debug(
            " [INVOICE] No shop profile found in DB. Using defaults.");
        _realShopName = "Shop Name Not Set";
        _realShopAddress = "Please complete Shop Setup";
        _realShopPhone = "Phone not set";
      }

      await _ensureShopPrintStateLoaded();
      final printProfile = await _shopPrintRepo.buildDocumentProfile(
        _shopPrintState!,
      );
      _applyShopPrintProfile(printProfile);
    } catch (e) {
      AppLogger.error(" [INVOICE] Error fetching shop data: $e");
      _realShopName =
          billing.shopName.isNotEmpty ? billing.shopName : "Shop Name Not Set";
      _realShopLogoPath = "";
      _realShopLogoShape = "square";
      _shopPrintProfile = ShopPrintDocumentProfile.empty;
    }
  }

  void _applyShopPrintProfile(ShopPrintDocumentProfile profile) {
    _shopPrintProfile = profile;
    _realShopName = profile.invoiceHeaderName;
    _realShopAddress = profile.primaryAddress;
    _realShopPhone = profile.primaryPhone;
    _realShopGstin =
        profile.gstin.isNotEmpty ? profile.gstin : "Not Registered";
    _realShopLogoPath = profile.logoPath ?? '';
    _realShopLogoShape = profile.logoShape;
  }

  PosInvoiceModel _buildInvoiceSnapshot() {
    final billType = billing.billType;
    final gstPricingMode = SalesInvoiceTaxPolicy.appliesGst(billType) &&
            billing.isEditingExistingBill &&
            billing.gstPricingMode == GstPricingMode.inclusive
        ? GstPricingMode.inclusive
        : SalesInvoiceTaxPolicy.gstPricingModeFor(billType);
    return PosInvoiceModel(
      invoiceNumber: billing.formattedInvoice,
      invoiceDate: billing.editingBillDate ?? DateTime.now(),
      billType: billType,
      gstPricingMode: gstPricingMode,
      documentType: SalesInvoiceTaxPolicy.documentTypeFor(billType),
      billingMode: billing.billingMode,
      shopName: _realShopName,
      shopAddress: _realShopAddress,
      shopPhone: _realShopPhone,
      shopGstin: _realShopGstin,
      shopStateCode: _realShopStateCode,
      shopLogoPath: _realShopLogoPath,
      shopLogoShape: _realShopLogoShape,
      shopPrintFields: _shopPrintProfile.fields,
      shopPrintProfileApplied: _shopPrintProfile.tenantId.isNotEmpty,
      shopSignaturePath: _shopPrintProfile.signaturePath ?? '',
      shopSignatureShape: _shopPrintProfile.signatureShape,
      customerName: billing.nameCtrl.text,
      customerMobile: billing.mobileCtrl.text,
      customerCity: _customerAddressForInvoice(),
      customerPan: billing.panCtrl.text,
      customerAadhaar: billing.selectedCustomer?.aadhaarNumber ?? '',
      customerGstin: billing.gstCtrl.text,
      customerStateCode: billing.placeOfSupplyStateCode,
      placeOfSupply: billing.placeOfSupplyName,
      tradeInMode: billing.tradeInMode,
      customerMetalSettlementType: billing.customerMetalSettlementType,
      saleItems: _buildPrintableSaleItemSnapshots(),
      tradeInItems: List.from(billing.tradeInItems),
      grossAmount: billing.grossAmount,
      discountAmount: billing.discountAmount,
      taxableAmount: billing.taxableAmount,
      cgst: billing.outputCgst,
      sgst: billing.outputSgst,
      totalGst: billing.totalGst,
      totalTradeInDeduction: billing.tradeInCashDeduction,
      grandTotal: billing.grandTotal,
      roundOffAmount: billing.roundOffAmount,
      totalMakingCharge: billing.totalMakingCharge,
      cashPaid: billing.cashPaidAmount,
      upiPaid: billing.upiPaidAmount,
      cardPaid: billing.cardPaidAmount,
      upiBankAccountId: billing.upiBankAccountId,
      cardBankAccountId: billing.cardBankAccountId,
      refundBankAccountId: billing.refundBankAccountId,
      advancePaid: billing.advancePaidAmount,
      dueCollectionPaid: billing.laterReceipts,
      balanceDue: billing.invoiceBalanceDue,
      changeSettlementMethod: billing.changeReturnMethod,
      changeSettlementAmount: billing.changeReturnAmount,
      changeSettlementPaymentMode: billing.changeCreditSourcePaymentMode,
      promiseDate: dueDate,
      metalPaymentAllocations: billing.metalPaymentAllocations,
    );
  }

  String _customerAddressForInvoice() {
    final enteredAddress = InvoiceAddressFormatter.withoutCountry(
      billing.cityCtrl.text,
    );
    final selectedCustomer = billing.selectedCustomer;
    final selectedAddress = selectedCustomer == null
        ? ''
        : InvoiceAddressFormatter.fromParts(
            street: selectedCustomer.addressLine1,
            addressLine2: selectedCustomer.addressLine2,
            city: selectedCustomer.city,
            state: selectedCustomer.state,
            pincode: selectedCustomer.pincode,
          );
    if (selectedAddress.isEmpty) return enteredAddress;
    if (enteredAddress.isEmpty) return selectedAddress;

    final normalizedEntered = _normalizeAddressForComparison(enteredAddress);
    final normalizedSelected = _normalizeAddressForComparison(selectedAddress);
    final normalizedCity =
        _normalizeAddressForComparison(selectedCustomer?.city ?? '');
    if (normalizedSelected.length > normalizedEntered.length &&
        (normalizedEntered == normalizedCity ||
            normalizedSelected.contains(normalizedEntered))) {
      return selectedAddress;
    }
    return enteredAddress;
  }

  String _normalizeAddressForComparison(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  List<SaleItemModel> _buildPrintableSaleItemSnapshots() {
    return billing.saleItems.map((source) {
      final item = SaleItemModel(
        metal: source.metal,
        makingChargeType: source.makingChargeType,
        isLessPerPiece: source.isLessPerPiece,
      );
      item.descCtrl.text = source.descCtrl.text;
      item.pcsCtrl.text = source.pcs.toString();
      item.setUnitProfile(source.unitProfile);
      item.setHuidText(source.huidText);
      item.purityCtrl.text = source.purityCtrl.text;
      item.grossCtrl.text = source.grossCtrl.text;
      item.lessCtrl.text = source.lessCtrl.text;
      item.rateCtrl.text = source.rateCtrl.text;
      item.makingCtrl.text = source.makingCtrl.text;
      item.setInvoiceHsnCode(billing.invoiceHsnCodeForMetal(source.metal));
      if (source.linkedStockItemId != null) {
        item.attachStockReference(
          stockItemId: source.linkedStockItemId!,
          stockUnitId: source.linkedStockUnitId,
          stockUnitCost: source.linkedStockUnitCost,
          stockSnapshotNetWeight: source.linkedStockSnapshotNetWeight,
          sku: source.linkedStockSku ?? '',
        );
      }
      return item;
    }).toList(growable: false);
  }

  // Reserve the next sequence number from the database for the preview invoice.
  Future<void> _syncNextInvoicePreview() async {
    if (billing.isCurrentSaleCommitted) {
      return;
    }

    try {
      final nextSequence = await _checkoutRepo.fetchNextInvoiceSequence(
        shopInitials: billing.shopInitials,
        financialYear: billing.currentFinancialYear,
        billType: billing.billType,
      );
      billing.updateInvoiceSequencePreview(nextSequence);
    } catch (_) {
      // Fall back to the invoice already held in preview memory.
    }
  }

  // Persist the bill and line items to the database.
  PosInvoiceModel _copyInvoiceWithNumber(
    PosInvoiceModel source,
    String invoiceNumber,
  ) {
    return source.copyWith(invoiceNumber: invoiceNumber);
  }

  PosInvoiceModel _copyInvoiceWithSaleItems(
    PosInvoiceModel source,
    List<SaleItemModel> saleItems,
  ) {
    return source.copyWith(saleItems: saleItems);
  }

  Future<void> _saveBillToDatabase(PosInvoiceModel inv) async {
    if (isSavedToDb) return;

    final editingBillId = billing.editingBillId;
    if (editingBillId != null) {
      final lockedBill = await (_db.select(_db.bills)
            ..where((tbl) => tbl.id.equals(editingBillId)))
          .getSingleOrNull();
      final lockedInvoiceNumber = lockedBill?.billNo ?? inv.invoiceNumber;
      await _checkoutRepo.updateSale(
        billId: editingBillId,
        expectedReceipts: billing.laterReceipts,
        invoice: inv,
        customerId: billing.selectedCustomer?.id,
      );
      savedBillDbId = editingBillId;
      _saleRevisionAwaitingArchive = true;
      invoice = lockedInvoiceNumber == inv.invoiceNumber
          ? inv
          : _copyInvoiceWithNumber(inv, lockedInvoiceNumber);
      await _syncPrintableInvoiceLinesFromDatabase();
      billing.markCurrentSaleCommitted(lockedInvoiceNumber);
      isSavedToDb = true;
      return;
    }

    if (billing.isCurrentSaleCommitted) {
      final existingBill = await (_db.select(_db.bills)
            ..where((tbl) => tbl.billNo.equals(inv.invoiceNumber)))
          .getSingleOrNull();
      if (existingBill == null) {
        throw StateError(
          'The finalized invoice ${inv.invoiceNumber} is missing from the database. Verify the sale before printing or exporting.',
        );
      }
      savedBillDbId = existingBill.id;
      await _syncPrintableInvoiceLinesFromDatabase();
      isSavedToDb = true;
      return;
    }

    // --- Insert the bill header record. ---
    final result = await _checkoutRepo.finalizeSale(
      invoice: inv,
      customerId: billing.selectedCustomer?.id,
      sourceAdvanceOrderId: billing.convertedAdvanceOrderId,
      sourceAdvanceOrderNo: billing.convertedAdvanceOrderNo,
    );

    savedBillDbId = result.billId;
    _newSaleAwaitingArchive = true;

    billing.markCurrentSaleCommitted(result.invoiceNumber);
    billing.updateInvoiceSequencePreview(result.invoiceSequence + 1);
    billing.finishAdvanceConversion();

    if (result.invoiceNumber != inv.invoiceNumber) {
      invoice = _copyInvoiceWithNumber(inv, result.invoiceNumber);
    } else {
      invoice = inv;
    }
    await _syncPrintableInvoiceLinesFromDatabase();

    isSavedToDb = true;
  }

  Future<void> _syncPrintableInvoiceLinesFromDatabase() async {
    final billId = savedBillDbId;
    final currentInvoice = invoice;
    if (billId == null || currentInvoice == null) {
      return;
    }

    final persistedItems = await _checkoutRepo.fetchPrintableSaleItems(billId);
    if (persistedItems.isEmpty) {
      return;
    }

    invoice = _copyInvoiceWithSaleItems(currentInvoice, persistedItems);
  }

  Future<void> finalizeInvoiceIfNeeded() {
    final inProgress = _finalizationFuture;
    if (inProgress != null) return inProgress;

    final future = _finalizeInvoiceIfNeeded();
    _finalizationFuture = future.whenComplete(() => _finalizationFuture = null);
    return _finalizationFuture!;
  }

  Future<void> _finalizeInvoiceIfNeeded() async {
    if (isSavedToDb && isIssuedPdfSaved && pdfBytes != null) return;
    if (invoice == null) {
      await generateInvoice();
    }
    if (invoice == null) {
      throw StateError('The invoice preview could not be prepared.');
    }
    try {
      await _saveBillToDatabase(invoice!);
      if (_newSaleAwaitingArchive || _saleRevisionAwaitingArchive) {
        final billId = savedBillDbId;
        final issuedInvoice = invoice;
        if (billId == null || issuedInvoice == null) {
          throw StateError('The issued invoice could not be archived.');
        }
        // The workspace previews one metal at a time. Issue the complete
        // invoice so every metal page is preserved in the archived document.
        final bytes = await _buildPdf(
          issuedInvoice,
          selectedFormat,
          includeAllMetals: true,
        );
        pdfBytes = await _issuedDocumentStore.issue(
          billId: billId,
          billNo: issuedInvoice.invoiceNumber,
          previewBytes: bytes,
          revision: _saleRevisionAwaitingArchive,
          templateId: selectedTemplateId,
          format: selectedFormat.name,
          paidAmount: issuedInvoice.totalPaid,
          dueAmount: issuedInvoice.balanceDue,
        );
        _newSaleAwaitingArchive = false;
        _saleRevisionAwaitingArchive = false;
        isIssuedPdfSaved = true;
        notifyListeners();
      } else if (savedBillDbId != null) {
        pdfBytes = await _issuedDocumentStore.require(
          billId: savedBillDbId!,
          billNo: invoice!.invoiceNumber,
        );
        isIssuedPdfSaved = true;
        notifyListeners();
      }
    } catch (e) {
      errorMessage = e.toString();
      isIssuedPdfSaved = false;
      genState = invoice != null && pdfBytes != null
          ? InvoiceGenState.ready
          : InvoiceGenState.error;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> generateInvoice() async {
    genState = InvoiceGenState.generating;
    errorMessage = null;
    if (!billing.isCurrentSaleCommitted) {
      isSavedToDb = false;
      isIssuedPdfSaved = false;
      savedBillDbId = null;
      _newSaleAwaitingArchive = false;
      _saleRevisionAwaitingArchive = false;
    }
    notifyListeners();
    try {
      await Future.wait([
        _fetchRealShopData(),
        _syncNextInvoicePreview(),
      ]);

      dueDate = billing.promiseDate;
      invoice = _buildInvoiceSnapshot();
      await _loadMetalBillingSettings(invoice!);

      if (billing.isCurrentSaleCommitted && billing.editingBillId == null) {
        final existingBill = await (_db.select(_db.bills)
              ..where((bill) => bill.billNo.equals(invoice!.invoiceNumber)))
            .getSingleOrNull();
        if (existingBill != null) {
          savedBillDbId = existingBill.id;
          isSavedToDb = true;
          pdfBytes = await _issuedDocumentStore.require(
            billId: existingBill.id,
            billNo: existingBill.billNo,
          );
          isIssuedPdfSaved = true;
          genState = InvoiceGenState.ready;
          notifyListeners();
          return;
        }
      }

      await _refreshActivePreviewPdf();
      genState = InvoiceGenState.ready;
    } catch (e) {
      errorMessage = e.toString();
      genState = InvoiceGenState.error;
    }
    notifyListeners();
  }

  Future<Uint8List?> generatePreviewPdfBytes({
    PrintFormat format = PrintFormat.a4,
    bool includeAllMetals = true,
    double? balanceDueOverride,
  }) async {
    selectedFormat = format;
    await generateInvoice();
    var currentInvoice = invoice;
    if (currentInvoice == null || genState == InvoiceGenState.error) {
      return null;
    }
    if (balanceDueOverride != null) {
      currentInvoice = currentInvoice.copyWith(
        balanceDue: balanceDueOverride.clamp(0.0, double.infinity).toDouble(),
      );
    }
    return _buildPdf(
      currentInvoice,
      format,
      includeAllMetals: includeAllMetals,
    );
  }

  Future<void> _refreshActivePreviewPdf(
      {bool reusePreviewCache = false}) async {
    if (invoice == null) return;
    if (!reusePreviewCache) {
      _previewPrewarmTimer?.cancel();
      _previewCache.invalidate();
    }
    final buildSerial = ++_previewBuildSerial;
    final previewRevision = _previewCache.revision;
    final activeMetal = effectiveActiveMetal;
    final format = selectedFormat;
    final templateId = selectedTemplateId;
    final billId = savedBillDbId;
    final bytes = isIssuedPdfSaved &&
            billId != null &&
            !_newSaleAwaitingArchive &&
            !_saleRevisionAwaitingArchive
        ? await _issuedDocumentStore.require(
            billId: billId,
            billNo: invoice!.invoiceNumber,
          )
        : activeMetal == null
            ? await _buildPdf(invoice!, format)
            : await _previewCache.load(
                activeMetal,
                () => _buildPdf(
                  invoice!,
                  format,
                  activeMetal: activeMetal,
                ),
              );
    if (buildSerial != _previewBuildSerial ||
        previewRevision != _previewCache.revision ||
        activeMetal != effectiveActiveMetal ||
        format != selectedFormat ||
        templateId != selectedTemplateId) {
      return;
    }
    pdfBytes = bytes;
    _scheduleInactivePreviewPrewarm();
  }

  void _scheduleInactivePreviewPrewarm() {
    _previewPrewarmTimer?.cancel();
    if (isIssuedPdfSaved ||
        _newSaleAwaitingArchive ||
        _saleRevisionAwaitingArchive ||
        presentMetals.length <= 1) {
      return;
    }
    final revision = _previewCache.revision;
    _previewPrewarmTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_prewarmInactiveMetalPreviews(revision));
    });
  }

  Future<void> _prewarmInactiveMetalPreviews(int revision) async {
    final currentInvoice = invoice;
    if (currentInvoice == null) return;
    for (final metal in presentMetals) {
      if (_isDisposed || revision != _previewCache.revision) return;
      if (metal == effectiveActiveMetal) continue;
      try {
        await _previewCache.load(
          metal,
          () => _buildPdf(
            currentInvoice,
            selectedFormat,
            activeMetal: metal,
          ),
        );
        if (!_isDisposed && revision == _previewCache.revision) {
          notifyListeners();
        }
      } catch (_) {
        // A failed background build can be retried when the metal is selected.
      }
    }
  }

  void _scheduleActivePreviewPdfRefresh({
    Duration delay = const Duration(milliseconds: 180),
  }) {
    _previewRefreshDebounce?.cancel();
    _previewPrewarmTimer?.cancel();
    _previewCache.invalidate();
    _previewRefreshDebounce = Timer(delay, () async {
      await _refreshActivePreviewPdf(reusePreviewCache: true);
      if (!_isDisposed) {
        notifyListeners();
      }
    });
  }

  Future<Uint8List> _buildPdf(
    PosInvoiceModel inv,
    PrintFormat fmt, {
    MetalType? activeMetal,
    bool includeAllMetals = false,
  }) async {
    await _refreshSavedPrintCopy(inv);
    return _pdfBuilder.build(
      invoice: inv,
      options: PosInvoicePdfBuildOptions(
        format: fmt,
        copies: printCopies,
        includeDuplicateStamp: includeDuplicateStamp,
        templateId: selectedTemplateId,
        activeMetal: activeMetal,
        includeAllMetals: includeAllMetals,
        metalPrintSettings: metalPrintSettings,
      ),
    );
  }

  Future<void> _refreshSavedPrintCopy(PosInvoiceModel inv) async {
    for (final metal in _collectMetals(inv)) {
      try {
        final setup = await _salesBillingRepo.fetchForMetal(metal.name);
        final latest = _settingsFromBillingSetup(setup);
        final current = metalPrintSettings[metal];
        if (current == null) {
          metalPrintSettings[metal] = latest;
          continue;
        }

        current.termsAndConditions = latest.termsAndConditions;
        current.returnPolicyText = latest.returnPolicyText;
        current.buybackPolicyText = latest.buybackPolicyText;
        current.footerMessage = latest.footerMessage;
      } catch (_) {
        metalPrintSettings.putIfAbsent(
          metal,
          () => _defaultSettingsForMetal(metal),
        );
      }
    }
  }

  Future<bool> printInvoice(
    PrintFormat format, {
    required BuildContext context,
  }) async {
    if (!isSavedToDb && format != selectedFormat) {
      selectedFormat = format;
      await _refreshActivePreviewPdf();
    }
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return false;
    final printBytes = await buildPrintPdfBytes(format);
    if (printBytes == null) return false;
    if (!context.mounted) return false;
    return _outputService.printPdf(
      context: context,
      bytes: printBytes,
      invoice: invoice!,
      usePrinterSettings: usePrinterDriverSettings,
      colorMode: printColorMode,
    );
  }

  Future<Uint8List?> buildPrintPdfBytes(PrintFormat format) async {
    if (!isSavedToDb && format != selectedFormat) {
      selectedFormat = format;
      await _refreshActivePreviewPdf();
    }
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return null;
    return _readIssuedPdf();
  }

  Future<void> shareInvoicePdf() async {
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return;
    await _outputService.shareInvoicePdf(
      invoice: invoice!,
      buildPdfBytes: _readIssuedPdf,
    );
  }

  Future<void> openDirectWhatsAppChat() async {
    await shareInvoicePdf();
  }

  Future<Uint8List?> buildExportPdfBytes() async {
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return null;
    return _readIssuedPdf();
  }

  Future<String?> downloadPdf() async {
    await finalizeInvoiceIfNeeded();
    final currentInvoice = invoice;
    if (currentInvoice == null) return null;

    return _outputService.downloadPdf(
      invoice: currentInvoice,
      fileName:
          '${PosInvoiceFileNaming.pdfBaseName(currentInvoice)}_All_Metals.pdf',
      buildPdfBytes: _readIssuedPdf,
    );
  }

  Future<Uint8List> _readIssuedPdf() async {
    final billId = savedBillDbId;
    final billNo = invoice?.invoiceNumber;
    if (billId == null || billNo == null) {
      throw StateError('The issued invoice has not been saved.');
    }
    return _issuedDocumentStore.require(
      billId: billId,
      billNo: billNo,
    );
  }

  Future<void> switchFormat(PrintFormat fmt) async {
    selectedFormat = fmt;
    notifyListeners();
    if (invoice != null) {
      await _refreshActivePreviewPdf();
      notifyListeners();
    }
  }

  Future<void> setDueDate(DateTime? date) async {
    dueDate = date;
    if (invoice != null) {
      invoice = invoice!.copyWith(promiseDate: dueDate);
      await _refreshActivePreviewPdf();
    }
    notifyListeners();
  }

  void reset() {
    _resetState();
    notifyListeners();
  }

  void _resetState() {
    _previewRefreshDebounce?.cancel();
    _previewPrewarmTimer?.cancel();
    _shopPrintProfileDebounce?.cancel();
    _previewCache.invalidate();
    genState = InvoiceGenState.idle;
    invoice = null;
    pdfBytes = null;
    errorMessage = null;
    isSavedToDb = false;
    isIssuedPdfSaved = false;
    savedBillDbId = null;
    _previewBuildSerial++;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _resetState();
    super.dispose();
  }

  String _stateCodeFromGstin(String gstin) {
    final normalized = gstin.trim().toUpperCase();
    if (normalized.length < 2) return '';
    final prefix = normalized.substring(0, 2);
    return RegExp(r'^\d{2}$').hasMatch(prefix) ? prefix : '';
  }
}
