import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../core/feedback/app_feedback.dart';
import '../../../core/pdf/lotus_pdf_page_counter.dart';
import '../../../core/printing/lotus_pdf_print_dispatcher.dart';
import '../../../features/print_templates/domain/print_template_registry.dart';
import '../../../features/settings/billing_setup/purchase/domain/purchase_billing_metal_profile.dart';
import '../../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../../features/settings/billing_setup/shop_info/presentation/widgets/shop_print_information_widgets.dart';
import '../../../logic/purchase/customer_metal_purchase_invoice_service.dart';
import '../../../logic/purchase/purchase_entry_controller.dart';
import '../../../models/purchase/purchase_enums/purchase_enums.dart';
import '../../../models/setting/billing_setup/purchase_billing_model.dart';
import '../../../models/setting/billing_setup/sales_billing_model.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../repositories/setting/billing_setup/purchase_billing_repo.dart';
import '../../../theme/purchase/purchase_entry/purchase_entry_theme.dart';
import '../../sales_orders/sales_pos/pos_invoice_template_selector.dart';
part 'purchase_preview/profile_settings.dart';
part 'purchase_preview/print_actions.dart';
part 'purchase_preview/format_picker.dart';
part 'purchase_preview/invoice_customization.dart';
part 'purchase_preview/print_controls.dart';
part 'purchase_preview/action_bar.dart';
part 'purchase_preview/business_profile.dart';
part 'purchase_preview/shop_profile_drawer.dart';
part 'purchase_preview/format_panel.dart';
part 'purchase_preview/display_profile.dart';
part 'purchase_preview/display_drawer.dart';
part 'purchase_preview/display_toggles.dart';
part 'purchase_preview/format_options.dart';

class CustomerMetalPurchaseInvoicePreviewScreen extends StatefulWidget {
  final PurchaseEntryController controller;

  const CustomerMetalPurchaseInvoicePreviewScreen({
    super.key,
    required this.controller,
  });

  static Future<void> push(
    BuildContext context, {
    required PurchaseEntryController controller,
  }) {
    return Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) {
          return CustomerMetalPurchaseInvoicePreviewScreen(
            controller: controller,
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  State<CustomerMetalPurchaseInvoicePreviewScreen> createState() =>
      _CustomerMetalPurchaseInvoicePreviewScreenState();
}

class _CustomerMetalPurchaseInvoicePreviewScreenState
    extends State<CustomerMetalPurchaseInvoicePreviewScreen> {
  void _updateView(VoidCallback change) => setState(change);

  final PurchaseBillingRepo _billingRepo = PurchaseBillingRepo();
  final ShopPrintInformationRepository _shopPrintRepo =
      ShopPrintInformationRepository();
  final LotusPdfPrintDispatcher _printDispatcher =
      const LotusPdfPrintDispatcher();

  Uint8List? _pdfBytes;
  final Map<String, PurchaseBillingModel> _purchaseBillingSettings = {};
  ShopPrintInformationState? _shopPrintState;
  ShopPrintDocumentProfile _shopPrintProfile = ShopPrintDocumentProfile.empty;
  String _selectedTemplateId = PrintTemplateRegistry.defaultTemplateId;
  PrintFormat _selectedFormat = PrintFormat.a4;
  String? _activeDisplayMetal;
  int _printCopies = 1;
  bool _includeDuplicateStamp = false;
  bool _usePrinterDriverSettings = false;
  LotusPrintColorMode _printColorMode = LotusPrintColorMode.color;
  bool _isBuilding = true;
  bool _isPrinting = false;
  bool _isCompletingPurchase = false;
  String? _issuedFileName;
  bool _hasFinalizedPurchaseInvoice = false;
  bool _hasPrintedPurchaseInvoice = false;
  bool _hasWorkspaceTemplateSelection = false;
  bool _isLoadingDisplaySettings = true;
  bool _isLoadingShopPrintProfile = true;
  String? _errorMessage;
  int _pdfRevision = 0;
  int _pdfBuildSerial = 0;
  int _shopPrintSyncSerial = 0;
  Timer? _pdfRebuildDebounce;
  Timer? _shopPrintSyncDebounce;
  final Map<String, Timer> _purchaseBillingSaveDebounces = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialTemplateAndBuild();
    });
  }

  Future<void> _loadInitialTemplateAndBuild() async {
    await _loadPurchaseBillingSettings();
    await _loadShopPrintInformationSetup(rebuildPdf: false);
    await _buildPdf();
  }

  @override
  void dispose() {
    _pdfRebuildDebounce?.cancel();
    final shouldFlushShopPrint =
        _shopPrintSyncDebounce?.isActive == true && _shopPrintState != null;
    _shopPrintSyncDebounce?.cancel();
    if (shouldFlushShopPrint) {
      unawaited(_shopPrintRepo.save(_shopPrintState!));
    }
    for (final entry in _purchaseBillingSaveDebounces.entries) {
      entry.value.cancel();
      final latest = _purchaseBillingSettings[entry.key];
      if (latest != null) {
        unawaited(_billingRepo.saveForMetal(
          latest,
          preserveSelectedTemplate: true,
        ));
      }
    }
    _purchaseBillingSaveDebounces.clear();
    _pdfBuildSerial++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PurchaseEntryColors.bodyBg,
      body: SafeArea(
        child: Row(
          children: [
            Container(
              width: 420,
              color: PurchaseEntryColors.shellBg,
              child: Column(
                children: [
                  _header(),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_hasFinalizedPurchaseInvoice)
                            const Text(
                                'Purchase saved. Reprint this invoice or start a new purchase.')
                          else ...[
                            _formatSelector(),
                            const SizedBox(height: 22),
                            PosInvoiceTemplateSelector(
                              selectedTemplateId: _selectedTemplateId,
                              documentType:
                                  PrintTemplateDocumentType.purchaseVoucher,
                              title: 'INVOICE DESIGN',
                              onChanged: _selectTemplate,
                            ),
                            const SizedBox(height: 22),
                            _billContextPanel(),
                            const SizedBox(height: 18),
                            _businessPrintProfileSection(),
                            const SizedBox(height: 18),
                            _invoiceDisplaySection(),
                            const SizedBox(height: 18),
                            _printControlsSection(),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _actions(),
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: PurchaseEntryColors.bodyBorder.withValues(alpha: 0.35),
                child: _preview(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
