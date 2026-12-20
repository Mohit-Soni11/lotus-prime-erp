part of '../../return_reversal_voucher_preview_screen.dart';

extension _ReturnReversalVoucherHubControls
    on _ReturnReversalVoucherPreviewScreenState {
  Widget _buildFormatGrid() {
    final selectedFormat = _voucherCtrl.selectedFormat;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('DOCUMENT FORMAT'),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showDocumentFormatPicker(selectedFormat),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SalesPosColors.shellPanelBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: SalesPosColors.brandGold.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _FormatIcon(format: selectedFormat),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedFormat.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: SalesPosColors.shellTextTitle,
                              fontSize: SalesPosStyles.fontLabel,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _formatShortName(selectedFormat),
                            style: const TextStyle(
                              color: SalesPosColors.brandGold,
                              fontSize: SalesPosStyles.fontCaption,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _ShellChangeButton(
                      label: 'Change',
                      onTap: () => _showDocumentFormatPicker(selectedFormat),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _FormatDetailPill(
                        icon: Icons.straighten_rounded,
                        label: _formatPaperSpec(selectedFormat),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FormatDetailPill(
                        icon: Icons.verified_rounded,
                        label: _formatUseCase(selectedFormat),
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
      pageBuilder: (dialogContext, _, __) {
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
                _voucherCtrl.switchFormat(format);
                Navigator.of(dialogContext).pop();
              },
              onClose: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, __, child) {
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

  Widget _buildTemplateSelector() {
    if (_voucherCtrl.selectedOutputDocument.requiresSalesInvoice) {
      return _buildLockedInvoiceTemplateSurface();
    }
    return PosInvoiceTemplateSelector(
      selectedTemplateId: _voucherCtrl.selectedTemplateId,
      documentType: _voucherCtrl.documentType,
      title: 'VOUCHER DESIGN',
      onChanged: (templateId) => _voucherCtrl.selectPrintTemplate(templateId),
    );
  }

  Widget _buildLockedInvoiceTemplateSurface() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('INVOICE DESIGN'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: SalesPosColors.brandGold.withValues(alpha: 0.32),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.28),
                  ),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: SalesPosColors.brandGold,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Locked from Sales Billing',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SalesPosColors.shellTextTitle,
                        fontSize: SalesPosStyles.fontLabel,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Template, policies and display fields follow sales setup',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SalesPosColors.shellTextMuted,
                        fontSize: SalesPosStyles.fontCaption,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVoucherContext(ReturnReversalSourceDocument sourceDocument) {
    final reversedCount = sourceDocument.reversedLineCount;
    final activeCount = widget.controller.state.returnCartLineItems.length;
    final lineLabel = activeCount > 0
        ? '$activeCount selected'
        : reversedCount > 0
            ? '$reversedCount returned'
            : '${sourceDocument.itemCount} source lines';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('VOUCHER CONTEXT'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.shellBorder),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildProfileChip(
                Icons.swap_horiz_rounded,
                widget.controller.state.operationType.ledgerLabel,
              ),
              _buildProfileChip(
                Icons.receipt_long_rounded,
                sourceDocument.type.label,
              ),
              _buildProfileChip(
                Icons.calendar_today_rounded,
                _formatDate(sourceDocument.documentDate),
              ),
              _buildProfileChip(Icons.inventory_2_rounded, lineLabel),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentSelector() {
    final documents = _voucherCtrl.availableOutputDocuments;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('DOCUMENT TO ISSUE'),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.shellBorder),
          ),
          child: Column(
            children: [
              for (final entry in documents.indexed) ...[
                _DocumentChoiceSurface(
                  icon: _documentChoiceIcon(entry.$2),
                  title: _documentChoiceTitle(entry.$2),
                  subtitle: _documentChoiceSubtitle(entry.$2),
                  selected: _voucherCtrl.selectedOutputDocument == entry.$2,
                  enabled: _voucherCtrl.isOutputDocumentEnabled(entry.$2),
                  onTap: () => _voucherCtrl.selectOutputDocument(entry.$2),
                ),
                if (entry.$1 != documents.length - 1)
                  const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceMetalScope() {
    if (!_voucherCtrl.showsInvoiceMetalScope) {
      return const SizedBox.shrink();
    }
    final metals = _voucherCtrl.availableInvoiceMetals;
    if (metals.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('INVOICE METAL'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.shellBorder),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InvoiceMetalChip(
                label: 'All',
                selected: _voucherCtrl.selectedInvoiceMetal == null,
                enabled: metals.length > 1,
                onTap: () => _voucherCtrl.selectInvoiceMetalScope(null),
              ),
              for (final metal in metals)
                _InvoiceMetalChip(
                  label: metal.displayName,
                  selected: _voucherCtrl.selectedInvoiceMetal == metal,
                  enabled: true,
                  onTap: () => _voucherCtrl.selectInvoiceMetalScope(metal),
                ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _documentChoiceIcon(ReturnReversalOutputDocumentKind kind) {
    return switch (kind) {
      ReturnReversalOutputDocumentKind.returnVoucher =>
        Icons.assignment_return_rounded,
      ReturnReversalOutputDocumentKind.originalSalesInvoice =>
        Icons.receipt_long_rounded,
      ReturnReversalOutputDocumentKind.updatedSalesInvoice =>
        Icons.price_check_rounded,
    };
  }

  String _documentChoiceTitle(ReturnReversalOutputDocumentKind kind) {
    if (kind == ReturnReversalOutputDocumentKind.returnVoucher) {
      return _voucherCtrl.selectedOutputDocumentLabel;
    }
    return kind.label;
  }

  String _documentChoiceSubtitle(ReturnReversalOutputDocumentKind kind) {
    if (!_voucherCtrl.isOutputDocumentEnabled(kind)) {
      return 'Available only when source is a sales invoice';
    }
    if (kind == ReturnReversalOutputDocumentKind.returnVoucher) {
      return _voucherCtrl.selectedOutputDocumentSubtitle;
    }
    return kind.subtitle;
  }
}
