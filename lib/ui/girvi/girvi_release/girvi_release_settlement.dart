part of 'girvi_release_screen.dart';

extension _GirviReleaseSettlement on _GirviReleaseScreenState {
  // â”€â”€ LOAN SUMMARY CARD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildLoanSummaryCard(GirviLoanModel loan) {
    return Container(
      decoration: BoxDecoration(
        color: GirviColors.shellBg,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: GirviColors.brandGold.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: GirviColors.brandGold.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border:
                  Border(bottom: BorderSide(color: GirviColors.shellBorder)),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: GirviColors.brandGoldLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(GirviIcons.ticket,
                    color: GirviColors.brandGold, size: 18),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loan.ticketNo, style: GirviStyles.ticketNumber),
                  Text(widget.customerName,
                      style: GoogleFonts.inter(
                          color: GirviColors.shellTextTitle,
                          fontSize: 14,
                          fontWeight: FontWeight.w600)),
                ],
              ),
              const Spacer(),
              // Status
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: loan.statusBgColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: loan.statusColor.withValues(alpha: 0.4)),
                ),
                child: Text(loan.statusLabel,
                    style: GirviStyles.statusBadge
                        .copyWith(color: loan.statusColor)),
              ),
            ]),
          ),
          // Detail grid
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _DetailRow('Item', loan.itemDescription, null),
              const SizedBox(height: 8),
              _DetailRow(
                  'Metal',
                  '${loan.metalType} ${loan.metalPurity} Â· ${loan.netWeight.toStringAsFixed(2)}g',
                  null),
              const SizedBox(height: 8),
              _DetailRow('Loan Amount', 'â‚¹ ${_fmt.format(loan.loanAmount)}',
                  GirviColors.brandGold),
              const SizedBox(height: 8),
              _DetailRow('Start Date', _dateFmt.format(loan.startDate), null),
              _DetailRow(
                  'Maturity',
                  loan.maturityDate != null
                      ? _dateFmt.format(loan.maturityDate!)
                      : 'N/A',
                  loan.isOverdue ? GirviColors.danger : null),
              const SizedBox(height: 8),
              _DetailRow(
                  'Interest Rate',
                  '${loan.interestRate}% / month (${(loan.interestRate * 12).toStringAsFixed(0)}% p.a.)',
                  null),
              _DetailRow(
                  'Duration',
                  '${loan.daysElapsed} days (${loan.monthsElapsed.toStringAsFixed(1)} months)',
                  null),
            ]),
          ),
        ],
      ),
    );
  }

  // â”€â”€ SETTLEMENT BREAKDOWN â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildSettlementCard() {
    return GirviSectionCard(
      icon: GirviIcons.loanTerms,
      title: GirviStrings.secRelease,
      subtitle: GirviStrings.descRelease,
      accent: GirviColors.success,
      child: Column(children: [
        // Principal
        _SettlementLine(
          label: 'Principal (Loan Amount)',
          amount: _ctrl.principal,
          color: GirviColors.textDark,
          icon: GirviIcons.loanTerms,
        ),
        const SizedBox(height: 8),
        // Interest
        _SettlementLine(
          label:
              'Accrued Interest (${widget.loan.monthsElapsed.toStringAsFixed(1)} months)',
          amount: _ctrl.interest,
          color: GirviColors.warning,
          icon: GirviIcons.interestRate,
        ),
        const SizedBox(height: 8),

        // Penalty (editable)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(GirviIcons.overdue,
                  color: GirviColors.danger, size: 14),
              const SizedBox(width: 8),
              Text('Penalty / Overdue Charges',
                  style: GirviStyles.fieldLabel
                      .copyWith(color: GirviColors.danger)),
              const Spacer(),
              if (widget.loan.isOverdue)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: GirviColors.dangerBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('OVERDUE',
                      style: GoogleFonts.inter(
                          color: GirviColors.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800)),
                ),
            ]),
            const SizedBox(height: 6),
            Container(
              height: 48,
              decoration: GirviStyles.inputNormal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                Text('â‚¹ ',
                    style: GirviStyles.fieldInput
                        .copyWith(color: GirviColors.textMuted)),
                Expanded(
                  child: TextFormField(
                    controller: _penaltyCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                    ],
                    style: GirviStyles.fieldInput
                        .copyWith(color: GirviColors.danger),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '0.00',
                      hintStyle: GirviStyles.fieldHint,
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),

        const SizedBox(height: 16),
        Container(height: 1, color: GirviColors.divider),
        const SizedBox(height: 16),

        // TOTAL
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                GirviColors.success.withValues(alpha: 0.08),
                GirviColors.success.withValues(alpha: 0.03),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: GirviColors.successBorder),
          ),
          child: Row(children: [
            const Icon(GirviIcons.cash, color: GirviColors.success, size: 20),
            const SizedBox(width: 12),
            Text('Total Release Amount',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: GirviColors.textDark)),
            const Spacer(),
            Text('â‚¹ ${_fmt.format(_ctrl.total)}',
                style: GirviStyles.amountLarge
                    .copyWith(color: GirviColors.success)),
          ]),
        ),
      ]),
    );
  }

  // â”€â”€ PAYMENT + NOTES â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildPaymentSection() {
    return GirviSectionCard(
      icon: GirviIcons.cash,
      title: 'Payment Mode',
      subtitle: 'How will customer pay?',
      accent: GirviColors.accentInterest,
      child: Column(children: [
        _PaymentModeSelector(
          selected: _ctrl.paymentMode,
          onChanged: _ctrl.setPaymentMode,
        ),
        const SizedBox(height: 16),
        GirviInputField(
          label: 'Release Notes (Optional)',
          hint: 'e.g. Customer paid in full, no disputes...',
          icon: GirviIcons.notes,
          controller: _notesCtrl,
          maxLines: 2,
        ),
      ]),
    );
  }
}
