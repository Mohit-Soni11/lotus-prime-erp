import 'package:lotus_erp/core/printing/issued_pdf_print.dart';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/printing/lotus_pdf_print_dispatcher.dart';
import '../../core/storage/app_temporary_files.dart';
import '../../features/print_templates/domain/print_template_registry.dart';
import '../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../models/girvi/girvi_invoice_draft.dart';
import '../../models/girvi/girvi_invoice_branding.dart';
import '../../models/setting/billing_setup/girvi_billing_model.dart';
import '../../repositories/girvi/girvi_invoice_branding_repository.dart';
import '../../repositories/setting/billing_setup/girvi_billing_repo.dart';
import 'girvi_invoice_document_store.dart';
import 'girvi_invoice_pdf_service.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
part 'girvi_invoice_hub_display_settings.dart';
part 'girvi_invoice_hub_document_actions.dart';

enum GirviInvoiceHubState { idle, generating, ready, error }

class GirviInvoiceHubController extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  GirviInvoiceHubController({
    required this.draft,
    required Future<bool> Function() onFinalize,
    GirviInvoicePdfService? pdfService,
    GirviBillingRepo? billingRepo,
    Future<GirviBillingModel> Function()? settingsLoader,
    Future<bool> Function(GirviBillingModel model)? settingsSaver,
    Future<GirviInvoiceBranding> Function()? brandingLoader,
    ShopPrintInformationRepository? shopPrintRepository,
    GirviInvoiceDocumentStore? documentStore,
    LotusPdfPrintDispatcher? printDispatcher,
    Future<int?> Function()? finalizedLoanIdResolver,
  })  : _onFinalize = onFinalize,
        _pdfService = pdfService ?? GirviInvoicePdfService(),
        _brandingLoader =
            brandingLoader ?? GirviInvoiceBrandingRepository().fetch,
        _documentStore = documentStore ?? const GirviInvoiceDocumentStore(),
        _printDispatcher = printDispatcher ?? const LotusPdfPrintDispatcher(),
        _finalizedLoanIdResolver = finalizedLoanIdResolver,
        _shopPrintRepository =
            shopPrintRepository ?? ShopPrintInformationRepository() {
    final resolvedBillingRepo = billingRepo ?? GirviBillingRepo();
    _settingsLoader = settingsLoader ?? resolvedBillingRepo.fetch;
    _settingsSaver = settingsSaver ?? resolvedBillingRepo.save;
  }

  final GirviInvoiceDraft draft;
  final Future<bool> Function() _onFinalize;
  final GirviInvoicePdfService _pdfService;
  late final Future<GirviBillingModel> Function() _settingsLoader;
  late final Future<bool> Function(GirviBillingModel model) _settingsSaver;
  final Future<GirviInvoiceBranding> Function() _brandingLoader;
  final GirviInvoiceDocumentStore _documentStore;
  final LotusPdfPrintDispatcher _printDispatcher;
  final Future<int?> Function()? _finalizedLoanIdResolver;
  final ShopPrintInformationRepository _shopPrintRepository;

  GirviInvoiceHubState state = GirviInvoiceHubState.idle;
  GirviBillingModel invoiceSettings = GirviBillingModel.defaults;
  GirviInvoiceBranding invoiceBranding = GirviInvoiceBranding.fallback;
  GirviInvoiceFormat selectedFormat = GirviInvoiceFormat.a4;
  GirviReceiptMode selectedReceiptMode = GirviReceiptMode.pledge;
  String selectedTemplateId = PrintTemplateRegistry.defaultTemplateId;
  Uint8List? pdfBytes;
  Uint8List? _issuedPdfBytes;
  String? errorMessage;
  int printCopies = 1;
  bool includeDuplicateStamp = false;
  bool usePrinterDriverSettings = false;
  LotusPrintColorMode printColorMode = LotusPrintColorMode.color;
  bool isFinalized = false;
  bool _invoiceSnapshotSaved = false;
  bool isFinalizing = false;
  bool isExporting = false;
  bool isSharing = false;
  bool _settingsLoaded = false;
  bool _brandingLoaded = false;
  ShopPrintInformationState? _shopPrintState;
  String? activePrintMetal;

  bool get isReady => state == GirviInvoiceHubState.ready && pdfBytes != null;
  bool get isIssuedPdfSaved =>
      isFinalized && _invoiceSnapshotSaved && _issuedPdfBytes != null;

  ShopPrintInformationState? get shopPrintInformationState => _shopPrintState;

  GirviInvoiceDraft get printableDraft =>
      draft.copyWith(mode: selectedReceiptMode);

  List<String> get presentMetals {
    final detected = draft.items
        .map((item) => GirviBillingMetal.normalize(item.metal))
        .toSet();
    const ordered = [
      GirviBillingMetal.gold,
      GirviBillingMetal.silver,
      GirviBillingMetal.platinum,
      GirviBillingMetal.diamond,
      GirviBillingMetal.other,
    ];
    return ordered.where(detected.contains).toList();
  }

  String? get effectiveActiveMetal {
    final metals = presentMetals;
    if (metals.isEmpty) return null;
    if (activePrintMetal != null && metals.contains(activePrintMetal)) {
      return activePrintMetal;
    }
    return metals.first;
  }

  GirviInvoiceFieldSettings getMetalSettings(String metal) {
    return invoiceSettings.settingsForMetal(metal);
  }

  Future<void> generatePreview() async {
    if (isFinalized && _issuedPdfBytes != null) {
      pdfBytes = _issuedPdfBytes;
      state = GirviInvoiceHubState.ready;
      notifyListeners();
      return;
    }
    state = GirviInvoiceHubState.generating;
    errorMessage = null;
    notifyListeners();
    try {
      if (!_settingsLoaded) {
        await _loadSavedSettings();
      }
      _shopPrintState ??= await _loadShopPrintState();
      if (!_brandingLoaded) {
        await _loadShopBranding();
      }
      pdfBytes = await _pdfService.build(
        draft: printableDraft,
        format: selectedFormat,
        settings: invoiceSettings,
        branding: invoiceBranding,
        templateId: selectedTemplateId,
        copies: printCopies,
        duplicateStamp: includeDuplicateStamp,
      );
      state = GirviInvoiceHubState.ready;
    } catch (error) {
      state = GirviInvoiceHubState.error;
      errorMessage = 'Invoice preview could not be generated.';
      AppLogger.debug(
          'GirviInvoiceHubController.generatePreview error: $error');
    }
    notifyListeners();
  }

  Future<void> _loadShopBranding() async {
    try {
      invoiceBranding = await _brandingLoader();
      final shopPrintState = _shopPrintState;
      if (shopPrintState != null) {
        await _applyShopPrintProfile(shopPrintState);
      }
    } catch (error) {
      invoiceBranding = GirviInvoiceBranding.fallback;
      AppLogger.debug('Girvi shop profile fallback: $error');
    }
    _brandingLoaded = true;
  }

  Future<ShopPrintInformationState> _loadShopPrintState() async {
    try {
      return await _shopPrintRepository.load();
    } catch (error) {
      AppLogger.debug('Girvi shop print setup fallback: $error');
      return const ShopPrintInformationState(
        tenantId: '',
        fields: <ShopPrintField>[],
        enabledFieldIds: <String>{},
      );
    }
  }

  Future<void> _applyShopPrintProfile(
    ShopPrintInformationState state,
  ) async {
    if (state.tenantId.isEmpty) return;
    final profile = await _shopPrintRepository.buildDocumentProfile(state);
    invoiceBranding = invoiceBranding.withPrintProfile(profile);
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
    await _applyShopPrintProfile(_shopPrintState!);
    await generatePreview();
  }

  Future<void> restoreShopPrintInformationSetup() async {
    _shopPrintState = await _loadShopPrintState();
    await _applyShopPrintProfile(_shopPrintState!);
    await generatePreview();
  }

  Future<void> saveShopPrintInformationSetup() async {
    final state = _shopPrintState;
    if (state == null || state.tenantId.isEmpty) return;
    await _shopPrintRepository.save(state);
  }

  Future<void> _loadSavedSettings() async {
    try {
      invoiceSettings = await _settingsLoader();
      selectedTemplateId = _resolveTemplateId(invoiceSettings.selectedTemplate);
    } catch (error) {
      invoiceSettings = GirviBillingModel.defaults;
      selectedTemplateId = PrintTemplateRegistry.defaultTemplateId;
      AppLogger.debug('Girvi invoice setup fallback: $error');
    }
    activePrintMetal = effectiveActiveMetal;
    selectedReceiptMode = draft.mode;
    _settingsLoaded = true;
  }

  void setActivePrintMetal(String metal) {
    final normalized = GirviBillingMetal.normalize(metal);
    if (!presentMetals.contains(normalized) || activePrintMetal == normalized) {
      return;
    }
    activePrintMetal = normalized;
    notifyListeners();
  }

  bool getMetalCustomizationValue(String metal, String key) =>
      _runGetMetalCustomizationValue(metal, key);

  bool getCombinedCustomizationValue(String key) =>
      _runGetCombinedCustomizationValue(key);

  Future<void> setMetalCustomization(
    String metal,
    String key,
    bool value,
  ) =>
      _runSetMetalCustomization(metal, key, value);

  Future<void> setCombinedCustomization(String key, bool value) =>
      _runSetCombinedCustomization(key, value);

  bool getDocumentCustomizationValue(String key) =>
      _runGetDocumentCustomizationValue(key);

  Future<void> setDocumentCustomization(String key, bool value) =>
      _runSetDocumentCustomization(key, value);

  Future<void> restoreMetalSavedSetup(String metal) =>
      _runRestoreMetalSavedSetup(metal);

  Future<void> restoreCombinedSavedSetup() => _runRestoreCombinedSavedSetup();

  Future<void> restoreDocumentSavedSetup() => _runRestoreDocumentSavedSetup();

  Future<bool> saveInvoiceDisplaySetup() => _runSaveInvoiceDisplaySetup();

  Future<void> switchFormat(GirviInvoiceFormat format) =>
      _runSwitchFormat(format);

  Future<void> switchTemplate(String templateId) =>
      _runSwitchTemplate(templateId);

  Future<void> updatePrintOptions({
    required int copies,
    required bool duplicate,
    bool? useDriverSettings,
    LotusPrintColorMode? colorMode,
  }) async {
    if (isFinalized) return;
    final normalizedCopies = copies.clamp(1, 5).toInt();
    printCopies = normalizedCopies;
    includeDuplicateStamp = normalizedCopies > 1 && duplicate;
    usePrinterDriverSettings = useDriverSettings ?? usePrinterDriverSettings;
    printColorMode = colorMode ?? printColorMode;
    await generatePreview();
  }

  Future<bool> finalizeIfNeeded() => _runFinalizeIfNeeded();

  Future<LotusPdfPrintResult> printInvoice([BuildContext? context]) =>
      _runPrintInvoice(context);

  Future<Uint8List?> buildPrintPdfBytes() => _runBuildPrintPdfBytes();

  Future<bool> shareInvoicePdf() => _runShareInvoicePdf();

  Future<String?> exportPdf() => _runExportPdf();
}
