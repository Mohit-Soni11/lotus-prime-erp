part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _PrintActions on _CustomerMetalPurchaseInvoicePreviewScreenState {
  void _updatePrintOptions({
    required int copies,
    required bool duplicate,
    bool? useDriverSettings,
    LotusPrintColorMode? colorMode,
  }) {
    final normalizedCopies = copies.clamp(1, 5).toInt();
    _updateView(() {
      _printCopies = normalizedCopies;
      _includeDuplicateStamp = normalizedCopies > 1 && duplicate;
      _usePrinterDriverSettings =
          useDriverSettings ?? _usePrinterDriverSettings;
      _printColorMode = colorMode ?? _printColorMode;
    });
    _schedulePdfRebuild();
  }

  Future<bool> _printInvoice({
    Uint8List? invoiceBytes,
    String? invoiceFileName,
    bool showSuccess = true,
  }) async {
    final bytes = invoiceBytes ?? _pdfBytes;
    if (bytes == null || _isPrinting) return false;
    final fileName = invoiceFileName ?? _fileName();

    _updateView(() => _isPrinting = true);
    try {
      final result = await _printDispatcher.dispatch(
        context: context,
        bytes: bytes,
        documentName:
            fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), ''),
        outputFileName: fileName,
        printerPickerTitle: 'Select Purchase Invoice Printer',
        virtualSaveDialogTitle: 'Save Purchase Invoice Print Output As',
        usePrinterSettings: _usePrinterDriverSettings,
        colorMode: _printColorMode,
      );
      if (!result.completed) {
        if (result == LotusPdfPrintResult.failed && mounted) {
          AppFeedback.error(
            context,
            message: 'Unable to print invoice. Please try again.',
          );
        }
        return false;
      }

      if (!mounted) return true;
      _updateView(() => _hasPrintedPurchaseInvoice = true);
      if (showSuccess) {
        AppFeedback.success(context, message: 'Invoice sent to printer.');
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted) _updateView(() => _isPrinting = false);
    }
  }

  Future<bool> _finalizePurchaseForCompletion() async {
    if (_hasFinalizedPurchaseInvoice) return true;

    final saved = await widget.controller.savePurchase();
    if (!mounted) return saved;

    if (!saved) {
      AppFeedback.error(
        context,
        message: widget.controller.saveErrorMessage ??
            'Purchase could not be saved. Please review the details.',
      );
      return false;
    }

    _updateView(() => _hasFinalizedPurchaseInvoice = true);
    return true;
  }

  Future<void> _saveAndNewPurchase() async {
    if (_isCompletingPurchase || _isPrinting) return;

    _updateView(() => _isCompletingPurchase = true);
    final saved = await _finalizePurchaseForCompletion();
    if (!mounted) return;

    if (!saved) {
      _updateView(() => _isCompletingPurchase = false);
      return;
    }

    Navigator.of(context).pop();
    AppFeedback.success(
      context,
      message: 'Purchase saved successfully. New purchase is ready.',
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _finalizePrintAndNewPurchase() async {
    if (_isCompletingPurchase || _isPrinting) return;

    final bytes = _pdfBytes;
    if (bytes == null || _isBuilding) return;
    final fileName = _fileName();

    _updateView(() => _isCompletingPurchase = true);
    final saved = await _finalizePurchaseForCompletion();
    if (!mounted) return;

    if (!saved) {
      _updateView(() => _isCompletingPurchase = false);
      return;
    }

    final printed = await _printInvoice(
      invoiceBytes: bytes,
      invoiceFileName: fileName,
      showSuccess: false,
    );
    if (!mounted) return;

    Navigator.of(context).pop();
    if (printed) {
      AppFeedback.success(
        context,
        message:
            'Purchase saved and printed successfully. New purchase is ready.',
        duration: const Duration(seconds: 3),
      );
    } else {
      AppFeedback.warning(
        context,
        message: 'Purchase saved successfully. Print was not completed.',
        duration: const Duration(seconds: 3),
      );
    }
  }

  List<String> _presentMetalKeys() {
    final keys = <String>[];
    for (final item in widget.controller.items) {
      if (!item.hasContent || keys.contains(item.metal.name)) continue;
      keys.add(item.metal.name);
    }
    return keys.isEmpty ? ['gold'] : keys;
  }

  String _activeMetalKey() {
    final present = _presentMetalKeys();
    final active = _activeDisplayMetal;
    if (active != null && present.contains(active)) return active;
    return present.first;
  }

  PurchaseBillingModel _activePurchaseBillingSettings() {
    final metal = _activeMetalKey();
    return _purchaseBillingSettings[metal] ??
        PurchaseBillingModel.defaultFor(metal);
  }

  String _configuredTemplateForActiveMetal() {
    final configuredTemplate =
        _activePurchaseBillingSettings().selectedTemplate.trim();
    if (configuredTemplate.isEmpty) {
      return PrintTemplateRegistry.defaultTemplateId;
    }
    return PrintTemplateRegistry.byId(configuredTemplate).id;
  }

  String _fileName() {
    final seller = widget.controller.nameCtrl.text.trim().isEmpty
        ? 'customer-metal'
        : widget.controller.nameCtrl.text.trim();
    final cleanSeller = seller
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '')
        .toLowerCase();
    return '${cleanSeller}_${widget.controller.formattedPurchaseNo}_invoice.pdf';
  }
}
