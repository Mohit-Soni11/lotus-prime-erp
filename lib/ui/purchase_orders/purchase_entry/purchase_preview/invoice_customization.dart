part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _InvoiceCustomization
    on _CustomerMetalPurchaseInvoicePreviewScreenState {
  Widget _billContextPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BILL CONTEXT',
          style: TextStyle(
            color: PurchaseEntryColors.shellMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: PurchaseEntryColors.shellPanel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PurchaseEntryColors.shellBorder),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildProfileChip(
                Icons.move_to_inbox_rounded,
                'Customer Metal',
              ),
              _buildProfileChip(
                Icons.receipt_long_rounded,
                'Purchase Invoice',
              ),
              _buildProfileChip(
                Icons.category_rounded,
                _presentMetalLabel(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PurchaseEntryColors.shellBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: PurchaseEntryColors.purchaseAccent),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: PurchaseEntryColors.shellTitle,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String _presentMetalLabel() {
    final metals = widget.controller.items
        .where((item) => item.hasContent)
        .map((item) => item.metal.displayName)
        .toSet()
        .toList(growable: false);
    return metals.isEmpty ? 'No Metal Items' : metals.join(' + ');
  }

  Widget _businessPrintProfileSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'BUSINESS PRINT PROFILE',
          style: TextStyle(
            color: PurchaseEntryColors.shellMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        _PurchaseBusinessPrintProfileCard(
          state: _shopPrintState,
          isLoading: _isLoadingShopPrintProfile,
          onConfigure: _showShopPrintProfileDrawer,
          onReload: _loadShopPrintInformationSetup,
        ),
      ],
    );
  }

  void _showShopPrintProfileDrawer() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close business print profile editor',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: _PurchaseShopPrintProfileDrawer(
              stateProvider: () => _shopPrintState,
              onFieldChanged: _setShopPrintFieldEnabled,
              onMissingFieldTap: _showMissingShopPrintFieldGuidance,
              onReload: _loadShopPrintInformationSetup,
              onSave: _saveShopPrintInformationSetup,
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

  Widget _invoiceDisplaySection() {
    if (_selectedFormat != PrintFormat.a4) return const SizedBox.shrink();

    final presentMetals = _presentMetalKeys();
    final activeSettings = _activePurchaseBillingSettings();
    final fields = PurchaseBillingMetalProfiles.fieldsFor(activeSettings.metal);
    final activeFieldCount =
        PurchaseBillingMetalProfiles.activeFieldCount(activeSettings);
    final accent = _metalAccent(activeSettings.metal);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'INVOICE DISPLAY',
          style: TextStyle(
            color: PurchaseEntryColors.shellMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        if (presentMetals.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final metal in presentMetals) _metalDisplayButton(metal),
            ],
          ),
          const SizedBox(height: 12),
        ],
        _PurchaseDisplayProfileCard(
          model: activeSettings,
          accentColor: accent,
          activeFieldCount: activeFieldCount,
          totalFieldCount: fields.length,
          isLoading: _isLoadingDisplaySettings,
          onConfigure: () => _showPurchaseDisplayDrawer(activeSettings),
          onReload: _restoreActivePurchaseBillingSetup,
        ),
      ],
    );
  }

  Widget _metalDisplayButton(String metal) {
    final selected = _activeMetalKey() == metal;
    final accent = _metalAccent(metal);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _selectDisplayMetal(metal),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.16)
              : PurchaseEntryColors.shellPanel,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? accent : PurchaseEntryColors.shellBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 15,
              color: selected ? accent : PurchaseEntryColors.shellMuted,
            ),
            const SizedBox(width: 7),
            Text(
              '${_metalLabel(metal)} Invoice',
              style: TextStyle(
                color: selected ? accent : PurchaseEntryColors.shellTitle,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPurchaseDisplayDrawer(PurchaseBillingModel model) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close purchase billing display editor',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: _PurchaseDisplayProfileDrawer(
              model: model,
              accentColor: _metalAccent(model.metal),
              onFieldChanged: _togglePurchaseDisplayField,
              onPolicyPrintChanged: _togglePurchasePolicyPrintOption,
              onReload: _restorePurchaseBillingSetup,
              onSave: _savePurchaseBillingSetup,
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

  Color _metalAccent(String metal) {
    switch (metal) {
      case 'gold':
        return PurchaseEntryColors.metalGold;
      case 'silver':
        return PurchaseEntryColors.metalSilver;
      case 'platinum':
        return PurchaseEntryColors.metalPlatinum;
      case 'diamond':
        return PurchaseEntryColors.metalDiamond;
      default:
        return PurchaseEntryColors.purchaseAccent;
    }
  }

  String _metalLabel(String metal) {
    switch (metal) {
      case 'gold':
        return 'GOLD';
      case 'silver':
        return 'SILVER';
      case 'platinum':
        return 'PLATINUM';
      case 'diamond':
        return 'DIAMOND';
      default:
        return metal.toUpperCase();
    }
  }

  String _printRunSummary({
    required int copies,
    required int? totalPages,
  }) {
    final copyLabel = LotusPdfPageCounter.copyLabel(copies);
    if (totalPages == null) return '$copyLabel selected';
    return '$copyLabel selected - ${LotusPdfPageCounter.pageLabel(totalPages)} to print';
  }

  String _copyControlSubtitle({
    required int? totalPages,
    required int? pagesPerCopy,
  }) {
    if (totalPages == null || pagesPerCopy == null) {
      return 'Maximum 5 copies per print run';
    }
    return '${LotusPdfPageCounter.pageLabel(pagesPerCopy)} per copy - ${LotusPdfPageCounter.pageLabel(totalPages)} total';
  }
}
