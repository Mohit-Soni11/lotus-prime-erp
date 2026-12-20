part of 'girvi_invoice_hub_controller.dart';

extension _GirviInvoiceHubDocumentActions on GirviInvoiceHubController {
  Future<bool> _runFinalizeIfNeeded() async {
    if (isIssuedPdfSaved) return true;
    if (isFinalizing) return false;

    isFinalizing = true;
    errorMessage = null;
    _publishChange();
    try {
      if (!isFinalized) isFinalized = await _onFinalize();
      if (!isFinalized) {
        errorMessage = 'Girvi ticket could not be saved.';
      } else {
        _invoiceSnapshotSaved = await _saveFinalizedInvoiceSnapshot();
        if (!_invoiceSnapshotSaved) {
          errorMessage =
              'Ticket saved, but its original PDF was not saved. Retry to save the PDF.';
        }
      }
      return isFinalized && _invoiceSnapshotSaved;
    } catch (error) {
      errorMessage = 'Girvi ticket could not be saved.';
      AppLogger.debug(
          'GirviInvoiceHubController.finalizeIfNeeded error: $error');
      return false;
    } finally {
      isFinalizing = false;
      _publishChange();
    }
  }

  Future<bool> _saveFinalizedInvoiceSnapshot() async {
    try {
      if (!_settingsLoaded) await _loadSavedSettings();
      _shopPrintState ??= await _loadShopPrintState();
      if (!_brandingLoaded) await _loadShopBranding();
      final bytes = pdfBytes ?? await _buildPdfBytes();
      final loanId = draft.loanId ?? await _finalizedLoanIdResolver?.call();
      final savedFile = await _documentStore.saveInvoice(
        loanId: loanId,
        ticketNo: draft.ticketNo,
        bytes: bytes,
      );
      if (savedFile == null) return false;
      final issuedBytes = await _documentStore.readInvoice(
        loanId: loanId,
        ticketNo: draft.ticketNo,
      );
      if (issuedBytes == null || !listEquals(issuedBytes, bytes)) return false;
      _issuedPdfBytes = issuedBytes;
      pdfBytes = issuedBytes;
      return true;
    } catch (error) {
      AppLogger.debug(
        'GirviInvoiceHubController: invoice snapshot was not saved: $error',
      );
      return false;
    }
  }

  Future<LotusPdfPrintResult> _runPrintInvoice([BuildContext? context]) async {
    if (!await finalizeIfNeeded()) return LotusPdfPrintResult.failed;
    final bytes = await buildPrintPdfBytes();
    if (bytes == null) return LotusPdfPrintResult.failed;
    if (context == null) {
      final printed = await Printing.layoutPdf(
        name: _fileName,
        onLayout: (_) async => bytes,
      );
      return printed
          ? LotusPdfPrintResult.printed
          : LotusPdfPrintResult.cancelled;
    }
    if (!context.mounted) return LotusPdfPrintResult.cancelled;

    return _printDispatcher.dispatch(
      context: context,
      bytes: bytes,
      documentName: _documentName,
      outputFileName: _fileName,
      printerPickerTitle: 'Select Girvi Invoice Printer',
      virtualSaveDialogTitle: 'Save Girvi Print Output As',
      usePrinterSettings: usePrinterDriverSettings,
      colorMode: printColorMode,
    );
  }

  Future<Uint8List?> _runBuildPrintPdfBytes() async {
    if (!await finalizeIfNeeded()) return null;
    return _issuedPdfBytes;
  }

  Future<bool> _runShareInvoicePdf() async {
    if (!await finalizeIfNeeded()) return false;
    final bytes = _issuedPdfBytes;
    if (bytes == null) return false;

    isSharing = true;
    errorMessage = null;
    _publishChange();
    try {
      final shareFile = await _writeTemporaryShareFile(_fileName, bytes);
      final result = await SharePlus.instance.share(
        ShareParams(
          title: 'Share Girvi Invoice PDF',
          subject: 'Girvi Invoice ${draft.ticketNo}',
          text: _shareMessage,
          files: [
            XFile(
              shareFile.path,
              mimeType: 'application/pdf',
              name: _fileName,
            ),
          ],
          fileNameOverrides: [_fileName],
        ),
      );
      if (result.status != ShareResultStatus.dismissed) return true;

      return Printing.sharePdf(
        bytes: bytes,
        filename: _fileName,
        subject: 'Girvi Invoice ${draft.ticketNo}',
      );
    } catch (error) {
      errorMessage = 'Invoice PDF could not be shared.';
      AppLogger.debug(
          'GirviInvoiceHubController.shareInvoicePdf error: $error');
      return false;
    } finally {
      isSharing = false;
      _publishChange();
    }
  }

  Future<String?> _runExportPdf() async {
    if (!await finalizeIfNeeded()) return null;
    final bytes = _issuedPdfBytes;
    if (bytes == null) return null;
    isExporting = true;
    _publishChange();
    try {
      final selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export Girvi Invoice PDF',
        fileName: _fileName,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        lockParentWindow: true,
      );
      if (selectedPath == null) return null;

      final outputPath = selectedPath.toLowerCase().endsWith('.pdf')
          ? selectedPath
          : '$selectedPath.pdf';
      await File(outputPath).writeAsBytes(bytes, flush: true);
      return outputPath;
    } catch (error) {
      errorMessage = 'Invoice PDF could not be exported.';
      AppLogger.debug('GirviInvoiceHubController.exportPdf error: $error');
      return null;
    } finally {
      isExporting = false;
      _publishChange();
    }
  }

  Future<Uint8List> _buildPdfBytes() {
    return _pdfService.build(
      draft: printableDraft,
      format: selectedFormat,
      settings: invoiceSettings,
      branding: invoiceBranding,
      templateId: selectedTemplateId,
      copies: printCopies,
      duplicateStamp: includeDuplicateStamp,
    );
  }

  Future<File> _writeTemporaryShareFile(
      String fileName, Uint8List bytes) async {
    return AppTemporaryFiles().writeShare(fileName, bytes);
  }

  String get _documentName => 'Girvi Invoice ${draft.ticketNo}';

  String get _fileName {
    final safeTicket = draft.ticketNo.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_');
    return 'girvi_invoice_$safeTicket.pdf';
  }

  String get _shareMessage {
    final customer = draft.customerName.trim().isEmpty
        ? 'Customer'
        : draft.customerName.trim();
    return [
      'Dear $customer,',
      '',
      'Your Girvi invoice is attached.',
      'Invoice No: ${draft.ticketNo}',
      'Loan Amount: Rs ${draft.loanAmount.toStringAsFixed(2)}',
    ].join('\n');
  }

  String _resolveTemplateId(String templateId) {
    final template = PrintTemplateRegistry.byId(templateId);
    if (template.supports(PrintTemplateDocumentType.girviReceipt)) {
      return template.id;
    }
    return PrintTemplateRegistry.defaultTemplateId;
  }
}
