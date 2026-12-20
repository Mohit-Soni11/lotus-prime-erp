part of 'return_reversal_voucher_preview_controller.dart';

extension _ReturnReversalVoucherPreviewRendering
    on ReturnReversalVoucherPreviewController {
  Future<Uint8List?> _latestBytes() async {
    if (pdfBytes == null || genState != ReturnReversalVoucherGenState.ready) {
      await generateVoucher();
    }
    return pdfBytes;
  }

  void _handleDeskStateChanged() {
    _normalizeSelectedOutputDocument();
    _normalizeSelectedInvoiceMetal();
    final currentIds =
        supportedTemplates.map((template) => template.id).toSet();
    if (!currentIds.contains(selectedTemplateId)) {
      selectedTemplateId = supportedTemplates.first.id;
    }
    generateVoucher();
  }

  void _normalizeSelectedTemplate() {
    final currentIds =
        supportedTemplates.map((template) => template.id).toSet();
    if (!currentIds.contains(selectedTemplateId)) {
      selectedTemplateId = supportedTemplates.first.id;
    }
  }

  void _normalizeSelectedOutputDocument() {
    if (!isOutputDocumentEnabled(selectedOutputDocument)) {
      selectedOutputDocument = ReturnReversalOutputDocumentKind.returnVoucher;
    }
    if (!availableOutputDocuments.contains(selectedOutputDocument)) {
      selectedOutputDocument = ReturnReversalOutputDocumentKind.returnVoucher;
    }
  }

  void _normalizeSelectedInvoiceMetal() {
    if (!showsInvoiceMetalScope) {
      selectedInvoiceMetal = null;
      return;
    }
    final metals = availableInvoiceMetals;
    if (selectedInvoiceMetal != null &&
        !metals.contains(selectedInvoiceMetal)) {
      selectedInvoiceMetal = null;
    }
    if (metals.length <= 1) {
      selectedInvoiceMetal = metals.isEmpty ? null : metals.first;
    }
  }

  Future<Uint8List> _buildSelectedDocumentBytes() {
    return switch (selectedOutputDocument) {
      ReturnReversalOutputDocumentKind.returnVoucher =>
        ReturnReversalVoucherPdfService.buildVoucherBytes(
          state: deskController.state,
          options: options,
        ),
      ReturnReversalOutputDocumentKind.originalSalesInvoice =>
        ReturnReversalSalesInvoicePdfService.buildInvoiceBytes(
          state: deskController.state,
          options: options,
          mode: ReturnReversalSalesInvoiceCopyMode.original,
          activeMetal: selectedInvoiceMetal,
          includeAllMetals: selectedInvoiceMetal == null,
        ),
      ReturnReversalOutputDocumentKind.updatedSalesInvoice =>
        ReturnReversalSalesInvoicePdfService.buildInvoiceBytes(
          state: deskController.state,
          options: options,
          mode: ReturnReversalSalesInvoiceCopyMode.updatedAfterReturn,
          activeMetal: selectedInvoiceMetal,
          includeAllMetals: selectedInvoiceMetal == null,
        ),
    };
  }

  String get _pdfBaseName {
    final sourceNo =
        deskController.state.selectedSourceDocument?.documentNo ?? 'DRAFT';
    final voucherNo = deskController.state.lastProcessResult?.voucherNo ??
        deskController.state.selectedSourceDocument?.reversalVoucherNo;
    final documentNo =
        (voucherNo?.trim().isNotEmpty ?? false) ? voucherNo!.trim() : sourceNo;
    final title = selectedOutputDocumentShortLabel;
    return '${title}_$documentNo'.replaceAll(' ', '_');
  }

  MetalType _metalFromSource(String value) {
    return switch (value.trim().toUpperCase()) {
      'SILVER' => MetalType.silver,
      'PLATINUM' => MetalType.platinum,
      'DIAMOND' => MetalType.diamond,
      _ => MetalType.gold,
    };
  }

  String get _pdfFileName {
    final sanitized = _pdfBaseName.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '-');
    return sanitized.toLowerCase().endsWith('.pdf')
        ? sanitized
        : '$sanitized.pdf';
  }
}
