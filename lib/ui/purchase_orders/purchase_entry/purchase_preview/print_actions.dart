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

  Future<LotusPdfPrintResult> _printInvoice(Uint8List bytes, String fileName) {
    return _printDispatcher.dispatch(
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

    if (_isBuilding) return;
    if (_pdfRebuildDebounce?.isActive == true) {
      _pdfRebuildDebounce?.cancel();
      await _buildPdf();
      if (!mounted || _isBuilding || _isPrinting || _isCompletingPurchase) {
        return;
      }
    }
    final bytes = _pdfBytes;
    if (bytes == null) return;
    final fileName = _issuedFileName ?? _fileName();

    _updateView(() => _isCompletingPurchase = true);
    final saved = await _finalizePurchaseForCompletion();
    if (!mounted) return;

    if (!saved) {
      _updateView(() => _isCompletingPurchase = false);
      return;
    }

    _pdfBuildSerial++;
    _pdfBytes = bytes;
    _issuedFileName = fileName;
    _updateView(() => _isPrinting = true);
    final result = await _printInvoice(bytes, fileName);
    if (!mounted) return;
    _updateView(() {
      _isPrinting = false;
      _isCompletingPurchase = false;
      _hasPrintedPurchaseInvoice = result == LotusPdfPrintResult.printed;
    });
    final message = 'Purchase saved. ${result.feedback}';
    if (!result.completed) {
      AppFeedback.warning(context, message: message);
      return;
    }
    Navigator.of(context).pop();
    AppFeedback.success(context, message: message);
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
