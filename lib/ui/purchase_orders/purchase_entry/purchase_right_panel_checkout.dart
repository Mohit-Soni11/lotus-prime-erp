part of 'purchase_right_panel.dart';

extension _PurchaseRightPanelCheckout on _PurchaseRightPanelState {
  Widget _buildSummaryBoard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHead(
            icon: PurchaseEntryIcons.invoiceOutline,
            title: PurchaseEntryStrings.purchaseSummary,
            subtitle: 'Review assessed metal value and seller payable amount',
          ),
          if (widget.ctrl.totalGoldValue > 0)
            _subtleRow(
              'Gold (${widget.ctrl.totalGoldFine.toStringAsFixed(3)} g)',
              widget.ctrl.totalGoldValue,
              color: PurchaseEntryColors.metalGold,
            ),
          if (widget.ctrl.totalSilverValue > 0)
            _subtleRow(
              'Silver (${widget.ctrl.totalSilverFine.toStringAsFixed(3)} g)',
              widget.ctrl.totalSilverValue,
              color: PurchaseEntryColors.metalSilver,
            ),
          if (widget.ctrl.totalPlatinumValue > 0)
            _subtleRow(
              'Platinum (${widget.ctrl.totalPlatinumFine.toStringAsFixed(3)} g)',
              widget.ctrl.totalPlatinumValue,
              color: PurchaseEntryColors.metalPlatinum,
            ),
          if (widget.ctrl.totalDiamondValue > 0)
            _subtleRow(
              'Diamond (${widget.ctrl.totalDiamondFine.toStringAsFixed(3)} ct)',
              widget.ctrl.totalDiamondValue,
              color: PurchaseEntryColors.metalDiamond,
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: PurchaseEntryColors.bodyBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: PurchaseEntryColors.bodyBorder,
                width: 1.5,
              ),
            ),
            child: _pillarRow(
              'Assessed Metal Value',
              widget.ctrl.grossPurchaseAmount,
            ),
          ),
          const SizedBox(height: 12),
          _pillarRow(
            'Seller Payable',
            widget.ctrl.netPurchaseAmount,
            isMid: true,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentHub() {
    final isEmpty = widget.ctrl.grandTotal == 0.0;
    final isDue = widget.ctrl.balanceDue > 0.005;
    final isOverpaid = widget.ctrl.balanceDue < -0.005;
    final isSettled = !isDue && !isOverpaid && !isEmpty;

    final balanceColor = isSettled || isOverpaid
        ? PurchaseEntryColors.success
        : PurchaseEntryColors.purchaseAccent;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHead(
            icon: PurchaseEntryIcons.cashPay,
            title: PurchaseEntryStrings.paymentDisburse,
            subtitle: 'Record payout released against customer metal purchase',
          ),
          _paymentInput(
              'Cash Payout', widget.ctrl.cashCtrl, PurchaseEntryIcons.cashPay),
          const SizedBox(height: 12),
          _paymentInput('UPI / Bank Payout', widget.ctrl.upiCtrl,
              PurchaseEntryIcons.upiPay),
          if (widget.ctrl.upiPaid > 0) ...[
            const SizedBox(height: 8),
            ActiveBankAccountPicker(
              selectedId: widget.ctrl.upiBankAccountId,
              onSelected: widget.ctrl.setUpiBankAccount,
              label: 'UPI payout from',
            ),
          ],
          const SizedBox(height: 12),
          _paymentInput(
              'Card Payout', widget.ctrl.cardCtrl, PurchaseEntryIcons.cardPay),
          if (widget.ctrl.cardPaid > 0) ...[
            const SizedBox(height: 8),
            ActiveBankAccountPicker(
              selectedId: widget.ctrl.cardBankAccountId,
              onSelected: widget.ctrl.setCardBankAccount,
              label: 'Card payout from',
            ),
          ],
          const SizedBox(height: 18),
          if (isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: PurchaseEntryColors.bodyBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: PurchaseEntryColors.bodyBorder,
                  width: 1.5,
                ),
              ),
              child: const Center(
                child: Text(
                  'NO CUSTOMER METAL RECORDED',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: PurchaseEntryColors.textMain,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            )
          else
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: balanceColor.withValues(alpha: 0.10),
                border: Border.all(
                  color: balanceColor.withValues(alpha: 0.60),
                  width: 2.0,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOverpaid
                            ? 'PAYOUT EXCESS'
                            : isSettled
                                ? 'PAYOUT SETTLED'
                                : 'PENDING SELLER PAYOUT',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: balanceColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currency(widget.ctrl.balanceDue.abs()),
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: balanceColor,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    isSettled || isOverpaid
                        ? PurchaseEntryIcons.settledVerified
                        : PurchaseEntryIcons.dueWarning,
                    color: balanceColor,
                    size: 32,
                  ),
                ],
              ),
            ),
          if (widget.ctrl.hasPendingSellerPayout) ...[
            const SizedBox(height: 14),
            _payoutCommitmentDateField(),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final isCredit = widget.ctrl.grandTotal < 0;
    final canGenerateInvoice = _hasInvoiceItems && !widget.ctrl.isSaving;
    const totalColor = PurchaseEntryColors.purchaseAccent;

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: totalColor.withValues(alpha: 0.10),
              border: Border.all(
                color: totalColor.withValues(alpha: 0.50),
                width: 2.0,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCredit ? 'PAYOUT CREDIT' : 'SELLER PAYABLE',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: PurchaseEntryColors.textMain,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${isCredit ? '- ' : ''}${_currency(widget.ctrl.grandTotal.abs())}',
                      style: PurchaseEntryStyles.grandTotalText,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.ctrl.saveErrorMessage != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PurchaseEntryColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: PurchaseEntryColors.danger.withValues(alpha: 0.20),
                ),
              ),
              child: Text(
                widget.ctrl.saveErrorMessage!,
                style: const TextStyle(
                  color: PurchaseEntryColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: widget.ctrl.isSaving
                        ? null
                        : () async {
                            final saved = await widget.ctrl.savePurchase();
                            if (!mounted) {
                              return;
                            }
                            AppFeedback.show(
                              context,
                              type: saved
                                  ? AppFeedbackType.success
                                  : AppFeedbackType.error,
                              message: saved
                                  ? 'Customer metal purchase saved successfully.'
                                  : widget.ctrl.saveErrorMessage ??
                                      'The purchase could not be saved. Review the details and try again.',
                            );
                          },
                    icon: widget.ctrl.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            PurchaseEntryIcons.saveVoucher,
                            color: Colors.white,
                            size: 20,
                          ),
                    label: Text(
                      widget.ctrl.isSaving
                          ? 'SAVING...'
                          : PurchaseEntryStrings.saveBtn,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PurchaseEntryColors.success,
                      disabledBackgroundColor:
                          PurchaseEntryColors.success.withValues(alpha: 0.55),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: canGenerateInvoice ? _generateInvoice : null,
                    icon: const Icon(Icons.receipt_long_rounded, size: 18),
                    label: const Text(
                      'GENERATE INVOICE',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 0.8,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PurchaseEntryColors.purchaseAccent,
                      disabledForegroundColor:
                          PurchaseEntryColors.shellMuted.withValues(alpha: 0.7),
                      side: BorderSide(
                        color: PurchaseEntryColors.purchaseAccent
                            .withValues(alpha: 0.45),
                        width: 1.6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
