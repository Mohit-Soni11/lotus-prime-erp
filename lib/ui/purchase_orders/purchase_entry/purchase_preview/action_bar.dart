part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _ActionBar on _CustomerMetalPurchaseInvoicePreviewScreenState {
  Widget _actions() {
    final canUsePdf = _pdfBytes != null && !_isBuilding;
    final isBusy =
        _isCompletingPurchase || _isPrinting || widget.controller.isSaving;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellBg,
        border: Border(
          top: BorderSide(
            color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: PurchaseEntryColors.shellPanel.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _hasFinalizedPurchaseInvoice
                ? PurchaseEntryColors.success.withValues(alpha: 0.34)
                : PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.34),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PurchaseInvoiceActionStatus(
                isReady: canUsePdf,
                isFinalized: _hasFinalizedPurchaseInvoice,
                isPrinted: _hasPrintedPurchaseInvoice,
                isBusy: isBusy,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _PurchaseInvoiceActionButton(
                      label: _hasFinalizedPurchaseInvoice
                          ? 'NEW PURCHASE'
                          : 'SAVE & NEW',
                      icon: Icons.done_all_rounded,
                      onPressed:
                          canUsePdf && !isBusy ? _saveAndNewPurchase : null,
                      accentColor: PurchaseEntryColors.success,
                      isPrimary: true,
                      isBusy: _isCompletingPurchase && !_isPrinting,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PurchaseInvoiceActionButton(
                      label: _isPrinting ? 'PRINTING...' : 'PRINT & NEW',
                      icon: Icons.print_rounded,
                      onPressed: canUsePdf && !isBusy
                          ? _finalizePrintAndNewPurchase
                          : null,
                      accentColor: PurchaseEntryColors.purchaseAccent,
                      filled: true,
                      isPrimary: true,
                      isBusy: _isPrinting,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    if (_isBuilding && _pdfBytes == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: PurchaseEntryColors.purchaseAccent,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: const TextStyle(
            color: PurchaseEntryColors.danger,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    final bytes = _pdfBytes;
    if (bytes == null) {
      return const SizedBox.shrink();
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Padding(
        key: ValueKey(
            '$_selectedTemplateId-${_selectedFormat.name}-${_activeMetalKey()}-${_printColorMode.name}-$_pdfRevision'),
        padding: const EdgeInsets.all(30),
        child: PdfPreview(
          build: (_) async => bytes,
          allowPrinting: false,
          allowSharing: false,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          initialPageFormat: _previewPageFormat(),
        ),
      ),
    );
  }

  PdfPageFormat _previewPageFormat() {
    switch (_selectedFormat) {
      case PrintFormat.a4:
        return PdfPageFormat.a4;
      case PrintFormat.thermal3inch:
        return const PdfPageFormat(
          80 * PdfPageFormat.mm,
          250 * PdfPageFormat.mm,
          marginAll: 4 * PdfPageFormat.mm,
        );
      case PrintFormat.thermal2inch:
        return const PdfPageFormat(
          57 * PdfPageFormat.mm,
          250 * PdfPageFormat.mm,
          marginAll: 3 * PdfPageFormat.mm,
        );
    }
  }
}
