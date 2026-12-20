part of 'purchase_customer_panel.dart';

extension _PurchaseCustomerPanelCustomerStatus on _PurchaseCustomerPanelState {
  Widget _buildHeader() {
    final bool showCreateCta = widget.ctrl.counterpartNotFound;
    final badge = showCreateCta
        ? _PrimaryActionChip(
            title: 'Quick Add',
            icon: Icons.flash_on_rounded,
            onTap: _quickCreateSeller,
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color:
                    PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: PurchaseEntryColors.purchaseAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.ctrl.hasSelectedCounterparty
                      ? 'Profile Linked'
                      : 'Lookup Ready',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: PurchaseEntryColors.purchaseAccentMid,
                  ),
                ),
              ],
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackHeader = constraints.maxWidth < 760;

        final titleBlock = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SELLER DETAILS',
                style: PurchaseEntryStyles.highVisHeader,
              ),
              const SizedBox(height: 2),
              Text(
                'Search or add a customer seller',
                style: PurchaseEntryStyles.subTitleMuted,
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
                    PurchaseEntryColors.purchaseAccent,
                    PurchaseEntryColors.purchaseAccentMid,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: PurchaseEntryColors.purchaseAccent
                        .withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                PurchaseEntryIcons.profile,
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
            children: [
              leadingRow,
              const SizedBox(height: 12),
              badge,
            ],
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

  Widget _buildActionRow() {
    final actions = [
      Expanded(
        child: _ActionButton(
          title: 'Create Seller',
          icon: PurchaseEntryIcons.newSeller,
          isPrimary: true,
          onTap: _openCreateFlow,
        ),
      ),
    ];

    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 156,
        child: Row(children: actions),
      ),
    );
  }

  Widget _buildStatusCard() {
    if (widget.ctrl.counterpartNotFound) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PurchaseEntryColors.warning.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: PurchaseEntryColors.warning.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: PurchaseEntryColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No matching seller profile was found. Use Quick Add for instant save, or Create Seller for the full customer form.',
                style: PurchaseEntryStyles.subTitleMuted.copyWith(
                  color: PurchaseEntryColors.textMain,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final title = widget.ctrl.nameCtrl.text.trim().isEmpty
        ? 'Linked Record'
        : widget.ctrl.nameCtrl.text.trim();
    final detailParts = [
      widget.ctrl.mobileCtrl.text.trim(),
      widget.ctrl.cityCtrl.text.trim(),
    ].where((value) => value.isNotEmpty).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: PurchaseEntryColors.success.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: PurchaseEntryColors.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: PurchaseEntryColors.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PurchaseEntryStyles.inputText.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.ctrl.selectedCounterpartyCaption ?? 'Linked record',
                  style: PurchaseEntryStyles.subTitleMuted.copyWith(
                    color: PurchaseEntryColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detailParts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    detailParts.join(' | '),
                    style: PurchaseEntryStyles.subTitleMuted.copyWith(
                      color: PurchaseEntryColors.textMain,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
