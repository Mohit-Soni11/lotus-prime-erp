part of '../../inventory_screen.dart';

class _BatchDossierHeader extends StatelessWidget {
  final StockMetalUiData ui;
  final String title;
  final _InventoryBatchGroup batch;
  final StockCategory metal;
  final VoidCallback onDocuments;
  final VoidCallback? onCloseVariance;
  final bool isClosingVariance;

  const _BatchDossierHeader({
    required this.ui,
    required this.title,
    required this.batch,
    required this.metal,
    required this.onDocuments,
    required this.onCloseVariance,
    required this.isClosingVariance,
  });

  @override
  Widget build(BuildContext context) {
    final statusAccent = _dossierBatchStatusAccent(batch);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: ui.gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: ui.accent.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
            ),
            child: Icon(ui.icon, color: ui.textOnGradient, size: 28),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        batch.batchCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: ui.textOnGradient,
                        ),
                      ),
                    ),
                    if (batch.isGst) ...[
                      const SizedBox(width: 10),
                      _HeaderGstTag(textColor: ui.textOnGradient),
                    ],
                    const SizedBox(width: 10),
                    _DossierHeaderStatusTag(
                      label: batch.stockStatusLabel,
                      accent: statusAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  batch.dossierSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ui.textOnGradient.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HeaderMetric(
                label: 'Quantity',
                value: batch.quantityBalanceLabel,
                textColor: ui.textOnGradient,
              ),
              if (batch.purchaseRatePerGram > 0)
                _HeaderMetric(
                  label: 'Purchase Rate',
                  value: batch.hasMixedPurchaseRates
                      ? 'Mixed Rates'
                      : _purchaseRateDisplayValue(
                          metal,
                          batch.purchaseRatePerGram,
                        ),
                  textColor: ui.textOnGradient,
                ),
              _HeaderMetric(
                label: 'Actual Fine',
                value: '${_weight(batch.actualFine)} g',
                textColor: ui.textOnGradient,
              ),
              if (onCloseVariance != null)
                _HeaderActionButton(
                  label: isClosingVariance ? 'Closing...' : 'Close Variance',
                  icon: Icons.fact_check_rounded,
                  textColor: ui.textOnGradient,
                  onTap: isClosingVariance ? null : onCloseVariance,
                ),
              _HeaderActionButton(
                label: 'Documents',
                icon: Icons.description_rounded,
                textColor: ui.textOnGradient,
                onTap: onDocuments,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InventoryBatchPdfPreviewScreen extends StatelessWidget {
  final StockCategory metal;
  final _InventoryGradeSummary grade;
  final _InventoryBatchGroup batch;
  final _InventoryBatchDocumentType type;

  const _InventoryBatchPdfPreviewScreen({
    required this.metal,
    required this.grade,
    required this.batch,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InvColors.bodyBg,
      appBar: _InventoryAppBar(onBack: () => Navigator.of(context).maybePop()),
      body: PdfPreview(
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: _batchPdfFileName(batch, type),
        build: (_) => _buildBatchPdfBytes(
          metal: metal,
          grade: grade,
          batch: batch,
          type: type,
        ),
      ),
    );
  }
}

class _InventoryBatchDocumentDialog extends StatelessWidget {
  final ValueChanged<_InventoryBatchDocumentType> onView;
  final ValueChanged<_InventoryBatchDocumentType> onPrint;
  final ValueChanged<_InventoryBatchDocumentType> onDownload;

  const _InventoryBatchDocumentDialog({
    required this.onView,
    required this.onPrint,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 18,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: InvColors.brandGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: InvColors.brandGold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Batch Documents',
                          style: GoogleFonts.inter(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: InvColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Preview, print or download professional inventory PDFs.',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: InvColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (final type in _InventoryBatchDocumentType.values) ...[
                _InventoryBatchDocumentOption(
                  type: type,
                  onView: () => onView(type),
                  onPrint: () => onPrint(type),
                  onDownload: () => onDownload(type),
                ),
                if (type != _InventoryBatchDocumentType.values.last)
                  const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InventoryBatchDocumentOption extends StatelessWidget {
  final _InventoryBatchDocumentType type;
  final VoidCallback onView;
  final VoidCallback onPrint;
  final VoidCallback onDownload;

  const _InventoryBatchDocumentOption({
    required this.type,
    required this.onView,
    required this.onPrint,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InvColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: InvColors.brandGold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              type == _InventoryBatchDocumentType.fullDossier
                  ? Icons.assignment_rounded
                  : Icons.fact_check_rounded,
              color: InvColors.brandGold,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: InvColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  type.description,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: InvColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _DocumentMiniAction(
            label: 'View',
            icon: Icons.visibility_rounded,
            onTap: onView,
          ),
          const SizedBox(width: 8),
          _DocumentMiniAction(
            label: 'Print',
            icon: Icons.print_rounded,
            onTap: onPrint,
          ),
          const SizedBox(width: 8),
          _DocumentMiniAction(
            label: 'Download',
            icon: Icons.download_rounded,
            onTap: onDownload,
          ),
        ],
      ),
    );
  }
}

class _DocumentMiniAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _DocumentMiniAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: InvColors.brandGold.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: InvColors.brandGold.withValues(alpha: 0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: InvColors.brandGold),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: InvColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
