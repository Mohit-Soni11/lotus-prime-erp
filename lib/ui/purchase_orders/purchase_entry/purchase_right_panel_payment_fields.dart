part of 'purchase_right_panel.dart';

extension _PurchaseRightPanelPaymentFields on _PurchaseRightPanelState {
  Widget _sectionHead({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              color: PurchaseEntryColors.purchaseAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    letterSpacing: 1.2,
                    color: PurchaseEntryColors.textMain,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: PurchaseEntryStyles.subTitleMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subtleRow(String label, double amount, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: PurchaseEntryColors.textMain,
            ),
          ),
          Text(
            _currency(amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: color ?? PurchaseEntryColors.textMain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillarRow(String label, double amount, {bool isMid = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isMid ? 13 : 14,
            fontWeight: FontWeight.w800,
            color: PurchaseEntryColors.textMain,
          ),
        ),
        Text(
          _currency(amount),
          style: TextStyle(
            fontSize: isMid ? 15 : 16,
            fontWeight: FontWeight.w900,
            color: PurchaseEntryColors.textMain,
          ),
        ),
      ],
    );
  }

  Widget _payoutCommitmentDateField() {
    final hasDate = widget.ctrl.payoutCommitmentDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PAYOUT COMMITMENT DATE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: PurchaseEntryColors.textMain,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 46,
          child: TextField(
            controller: widget.ctrl.payoutCommitmentDateCtrl,
            readOnly: true,
            onTap: _pickPayoutCommitmentDate,
            style: PurchaseEntryStyles.inputText.copyWith(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Select seller payout date',
              prefixIcon: const Icon(
                PurchaseEntryIcons.calendarDate,
                size: 18,
                color: PurchaseEntryColors.purchaseAccent,
              ),
              suffixIcon: hasDate
                  ? IconButton(
                      tooltip: 'Clear payout commitment date',
                      onPressed: widget.ctrl.clearPayoutCommitmentDate,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: PurchaseEntryColors.textMain,
                      ),
                    )
                  : const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: PurchaseEntryColors.textMain,
                    ),
              hintStyle: PurchaseEntryStyles.subTitleMuted.copyWith(
                fontSize: 13,
              ),
              filled: true,
              fillColor: PurchaseEntryColors.bodyBg,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: PurchaseEntryColors.bodyBorder,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: PurchaseEntryColors.bodyBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: PurchaseEntryColors.purchaseAccent,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Scheduled date to release the remaining seller payout.',
          style: PurchaseEntryStyles.subTitleMuted.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  Widget _paymentInput(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: PurchaseEntryColors.textMain,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 44,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            style: PurchaseEntryStyles.inputText.copyWith(fontSize: 14),
            decoration: InputDecoration(
              hintText: '0.00',
              prefixText: 'Rs. ',
              prefixIcon: Icon(
                icon,
                size: 18,
                color: PurchaseEntryColors.textMuted,
              ),
              hintStyle:
                  PurchaseEntryStyles.subTitleMuted.copyWith(fontSize: 13),
              filled: true,
              fillColor: PurchaseEntryColors.formInputBg,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: PurchaseEntryColors.bodyBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: PurchaseEntryColors.bodyBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: PurchaseEntryColors.purchaseAccent,
                  width: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
