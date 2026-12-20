part of '../../pos_invoice_preview_screen.dart';

extension _PosInvoiceHubControls on _PosInvoicePreviewScreenState {
  Widget _buildTemplateSelector() {
    return PosInvoiceTemplateSelector(
      selectedTemplateId: _invCtrl.selectedTemplateId,
      documentType: PrintTemplateDocumentType.salesInvoice,
      title: 'INVOICE DESIGN',
      onChanged: (templateId) => _invCtrl.selectPrintTemplate(templateId),
    );
  }

  Widget _buildCategorizedCustomization() {
    if (_invCtrl.selectedFormat != PrintFormat.a4) return const SizedBox();

    final metals = _invCtrl.presentMetals;
    final billingModeLabel =
        widget.billingCtrl.billingMode == BillingMode.wholesale ? 'B2B' : 'B2C';
    final billTypeLabel = widget.billingCtrl.billType == BillType.gst
        ? 'GST Invoice'
        : 'Sales Invoice';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BILL CONTEXT',
          style: TextStyle(
            color: SalesPosColors.shellTextMuted,
            fontSize: SalesPosStyles.fontCaption,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.shellBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildProfileChip(Icons.storefront_rounded, billingModeLabel),
                  _buildProfileChip(Icons.receipt_long_rounded, billTypeLabel),
                  _buildProfileChip(
                    Icons.category_rounded,
                    metals.isEmpty
                        ? 'No Metal Items'
                        : metals.map((metal) => metal.displayName).join(' + '),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'METAL INVOICE SETTINGS',
          style: TextStyle(
            color: SalesPosColors.shellTextMuted,
            fontSize: SalesPosStyles.fontCaption,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        if (metals.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SalesPosColors.shellPanelBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SalesPosColors.shellBorder),
            ),
            child: const Text(
              'Add sale items to load metal-wise invoice controls.',
              style: TextStyle(
                color: SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
              ),
            ),
          )
        else ...[
          _buildMetalInvoiceSelector(metals),
          const SizedBox(height: 12),
          if (_invCtrl.effectiveActiveMetal != null)
            _buildMetalBillingSetupCard(_invCtrl.effectiveActiveMetal!),
        ],
        const SizedBox(height: 12),
        _buildShopPrintSetupCard(),
      ],
    );
  }

  Widget _buildProfileChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: SalesPosColors.shellBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SalesPosColors.shellBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: SalesPosColors.brandGold),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: SalesPosColors.shellTextTitle,
              fontSize: SalesPosStyles.fontCaption,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetalInvoiceSelector(List<MetalType> metals) {
    if (metals.length <= 1) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: metals.map(_buildMetalInvoiceButton).toList(),
    );
  }

  Widget _buildMetalInvoiceButton(MetalType metal) {
    final isSelected = _invCtrl.effectiveActiveMetal == metal;
    final color = _metalColor(metal);

    return InkWell(
      key: ValueKey('invoice-display-selector-${metal.name}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => _invCtrl.setActivePrintMetal(metal),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.16)
              : SalesPosColors.shellPanelBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : SalesPosColors.shellBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 15,
              color: isSelected ? color : SalesPosColors.shellTextMuted,
            ),
            const SizedBox(width: 7),
            Text(
              '${metal.displayName} Settings',
              style: TextStyle(
                color: isSelected ? color : SalesPosColors.shellTextTitle,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetalBillingSetupCard(MetalType metal) {
    return PosInvoiceMetalSetupCard(
      key: ValueKey('invoice-display-profile-${metal.name}'),
      metal: metal,
      controller: _invCtrl,
      accentColor: _metalColor(metal),
    );
  }

  Widget _buildShopPrintSetupCard() {
    return PosInvoiceShopPrintSetupCard(controller: _invCtrl);
  }

  Color _metalColor(MetalType metal) {
    switch (metal) {
      case MetalType.gold:
        return SalesPosColors.brandGold;
      case MetalType.silver:
        return SalesPosColors.brandSilver;
      case MetalType.platinum:
        return SalesPosColors.brandPlatinum;
      case MetalType.diamond:
        return SalesPosColors.brandDiamond;
    }
  }
}
