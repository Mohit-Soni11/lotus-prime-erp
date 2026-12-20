part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _FormatPicker on _CustomerMetalPurchaseInvoicePreviewScreenState {
  Widget _header() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellBg,
        border: Border(
          bottom: BorderSide(
            color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: PurchaseEntryColors.shellTitle,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CUSTOMER METAL PURCHASE',
                  style: TextStyle(
                    color: PurchaseEntryColors.shellMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Generate Invoice',
                  style: TextStyle(
                    color: PurchaseEntryColors.shellTitle,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formatSelector() {
    final format = _selectedFormat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DOCUMENT FORMAT',
          style: TextStyle(
            color: PurchaseEntryColors.shellMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showDocumentFormatPicker(format),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PurchaseEntryColors.shellPanel,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: PurchaseEntryColors.purchaseAccent.withValues(
                  alpha: 0.45,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _FormatIcon(format: format),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            format.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PurchaseEntryColors.shellTitle,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _formatShortName(format),
                            style: const TextStyle(
                              color: PurchaseEntryColors.purchaseAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: PurchaseEntryColors.purchaseAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _FormatDetailPill(
                        icon: Icons.straighten_rounded,
                        label: _formatPaperSpec(format),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FormatDetailPill(
                        icon: Icons.verified_rounded,
                        label: _formatUseCase(format),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showDocumentFormatPicker(PrintFormat selectedFormat) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close document format selector',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: _DocumentFormatPickerPanel(
              selectedFormat: selectedFormat,
              formatShortName: _formatShortName,
              formatPaperSpec: _formatPaperSpec,
              formatUseCase: _formatUseCase,
              onSelect: (format) {
                _selectFormat(format);
                Navigator.of(dialogContext).pop();
              },
              onClose: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.12, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  String _formatShortName(PrintFormat format) {
    switch (format) {
      case PrintFormat.a4:
        return 'A4';
      case PrintFormat.thermal3inch:
        return '80 mm';
      case PrintFormat.thermal2inch:
        return '57 mm';
    }
  }

  String _formatPaperSpec(PrintFormat format) {
    switch (format) {
      case PrintFormat.a4:
        return '210 x 297 mm';
      case PrintFormat.thermal3inch:
        return '80 mm roll';
      case PrintFormat.thermal2inch:
        return '57 mm roll';
    }
  }

  String _formatUseCase(PrintFormat format) {
    switch (format) {
      case PrintFormat.a4:
        return 'Full invoice';
      case PrintFormat.thermal3inch:
        return 'Counter print';
      case PrintFormat.thermal2inch:
        return 'Compact receipt';
    }
  }
}
