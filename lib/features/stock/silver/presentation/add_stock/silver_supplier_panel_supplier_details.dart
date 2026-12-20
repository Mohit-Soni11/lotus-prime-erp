part of 'silver_supplier_panel.dart';

extension _SilverSupplierPanelSupplierDetails
    on _AddSilverStockSupplierPanelState {
  Widget _buildHeader() {
    final showCreateCta = _notFound;

    final badge = showCreateCta
        ? _SilverPrimaryActionChip(
            title: SilverStockStrings.createSupplier,
            icon: SilverStockIcons.createSupplierIcon,
            onTap: _openCreateSupplier,
          )
        : widget.ctrl.hasLinkedSupplier
            ? const _SilverStatusBadge(
                label: SilverStockStrings.ledgerLinked,
              )
            : const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackHeader = constraints.maxWidth < 760;

        final titleBlock = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                SilverStockStrings.supplierProfileTitle,
                style: SilverStockStyles.pageTitle.copyWith(
                  fontSize: 18,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                SilverStockStrings.supplierProfileDesc,
                style: SilverStockStyles.caption.copyWith(
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
          ),
        );

        final leadingRow = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    SilverStockColors.gradientStart,
                    SilverStockColors.brandSilver,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color:
                        SilverStockColors.brandSilver.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                SilverStockIcons.supplierProfile,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            titleBlock,
          ],
        );

        if (stackHeader) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [leadingRow, const SizedBox(height: 12), badge],
          );
        }

        return Row(
          children: [
            Expanded(child: leadingRow),
            const SizedBox(width: 12),
            badge,
          ],
        );
      },
    );
  }

  Widget _buildInputsRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn = constraints.maxWidth < 760;

        if (singleColumn) {
          return Column(
            children: [
              CompositedTransformTarget(
                link: _mobileSuggestionLink,
                child: _buildInput(
                  label: SilverStockStrings.fieldMobileNumber,
                  hint: SilverStockStrings.hintSearchByPhone,
                  controller: widget.ctrl.supplierMobileCtrl,
                  isNumber: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  icon: SilverStockIcons.phone,
                ),
              ),
              const SizedBox(height: 12),
              CompositedTransformTarget(
                link: _nameSuggestionLink,
                child: _buildInput(
                  label: SilverStockStrings.fieldSupplierName,
                  hint: SilverStockStrings.hintSearchByName,
                  controller: widget.ctrl.supplierNameCtrl,
                  icon: SilverStockIcons.businessName,
                ),
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CompositedTransformTarget(
                link: _mobileSuggestionLink,
                child: _buildInput(
                  label: SilverStockStrings.fieldMobileNumber,
                  hint: SilverStockStrings.hintSearchByPhone,
                  controller: widget.ctrl.supplierMobileCtrl,
                  isNumber: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  icon: SilverStockIcons.phone,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CompositedTransformTarget(
                link: _nameSuggestionLink,
                child: _buildInput(
                  label: SilverStockStrings.fieldSupplierName,
                  hint: SilverStockStrings.hintSearchByName,
                  controller: widget.ctrl.supplierNameCtrl,
                  icon: SilverStockIcons.businessName,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStateCard() {
    if (_notFound) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SilverStockColors.warningBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: SilverStockColors.warning.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              SilverStockIcons.warning,
              color: SilverStockColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                SilverStockStrings.notFoundMessage,
                style: SilverStockStyles.caption.copyWith(
                  color: SilverStockColors.textDark,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final linked = widget.ctrl.linkedSupplier;
    if (linked == null) {
      return const SizedBox.shrink();
    }

    final supplierName = widget.ctrl.supplierDisplayName.trim().isEmpty
        ? SilverStockStrings.linkedSupplierFallback
        : widget.ctrl.supplierDisplayName;

    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          color: SilverStockColors.success,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            supplierName,
            style: SilverStockStyles.sectionTitle.copyWith(
              fontSize: 14,
              color: SilverStockColors.success,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
