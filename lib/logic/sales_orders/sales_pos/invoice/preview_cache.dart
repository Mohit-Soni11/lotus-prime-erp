part of '../pos_invoice_controller.dart';

extension _PreviewCache on PosInvoiceController {
  Future<Uint8List?> _generatePreviewPdfBytes({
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
}
