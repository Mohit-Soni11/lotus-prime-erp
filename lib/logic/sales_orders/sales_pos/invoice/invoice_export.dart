part of '../pos_invoice_controller.dart';

extension _InvoiceExport on PosInvoiceController {
  Future<bool> _printInvoice(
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

  Future<Uint8List?> _buildPrintPdfBytes(PrintFormat format) async {
    if (!isSavedToDb && format != selectedFormat) {
      selectedFormat = format;
      await _refreshActivePreviewPdf();
    }
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return null;
    return _readIssuedPdf();
  }

  Future<void> _shareInvoicePdf() async {
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return;
    await _outputService.shareInvoicePdf(
      invoice: invoice!,
      buildPdfBytes: _readIssuedPdf,
    );
  }

  Future<Uint8List?> _buildExportPdfBytes() async {
    await finalizeInvoiceIfNeeded();
    if (invoice == null) return null;
    return _readIssuedPdf();
  }

  Future<String?> _downloadPdf() async {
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

  Future<void> _switchFormat(PrintFormat fmt) async {
    selectedFormat = fmt;
    notifyListeners();
    if (invoice != null) {
      await _refreshActivePreviewPdf();
      notifyListeners();
    }
  }

  Future<void> _setDueDate(DateTime? date) async {
    dueDate = date;
    if (invoice != null) {
      invoice = invoice!.copyWith(promiseDate: dueDate);
      await _refreshActivePreviewPdf();
    }
    notifyListeners();
  }

  void _reset() {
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

  String _stateCodeFromGstin(String gstin) {
    final normalized = gstin.trim().toUpperCase();
    if (normalized.length < 2) return '';
    final prefix = normalized.substring(0, 2);
    return RegExp(r'^\d{2}$').hasMatch(prefix) ? prefix : '';
  }
}
