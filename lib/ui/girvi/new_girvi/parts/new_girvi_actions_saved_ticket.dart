part of '../new_girvi_screen.dart';

extension _NewGirviActionsSavedTicket on _NewGirviScreenState {
  Future<void> _openGirviInvoiceHub() async {
    final draft = _buildGirviInvoiceDraft();
    final outcome = await GirviInvoiceHubScreen.push(
      context,
      draft: draft,
      onFinalize: () => _saveCurrentGirvi(invoiceGenerated: true),
      finalizedLoanIdResolver: () async => _ctrl.lastSavedLoanId,
    );
    if (!mounted) return;
    if (outcome == GirviInvoiceHubResult.printed ||
        outcome == GirviInvoiceHubResult.savedPrintOutput) {
      final loanId = _ctrl.lastSavedLoanId;
      if (_ctrl.isEditMode) {
        if (loanId != null) context.go(RoutePaths.girviAccountFor(loanId));
      } else {
        await _resetAll();
      }
      if (mounted) {
        AppFeedback.success(
          context,
          message: outcome == GirviInvoiceHubResult.savedPrintOutput
              ? _ctrl.isEditMode
                  ? 'Girvi print PDF updated and saved.'
                  : 'Girvi print PDF saved. Ready for the next ticket.'
              : _ctrl.isEditMode
                  ? 'Girvi invoice updated and printed.'
                  : 'Girvi invoice saved and printed. Ready for the next ticket.',
          duration: const Duration(seconds: 3),
        );
      }
      return;
    }
    if (outcome == GirviInvoiceHubResult.saved) {
      await _handleSavedTicket(invoiceGenerated: true);
    }
  }

  Future<void> _handleSavedTicket({required bool invoiceGenerated}) async {
    final loanId = _ctrl.lastSavedLoanId;
    final action = await _showSavedTicketDialog(
      invoiceGenerated: invoiceGenerated,
      canOpenAccount: loanId != null,
    );
    if (!mounted) return;

    switch (action) {
      case _SavedTicketAction.openAccount:
        if (loanId != null) {
          context.go(RoutePaths.girviAccountFor(loanId));
        }
        return;
      case _SavedTicketAction.newTicket:
        if (!_ctrl.isEditMode) {
          await _resetAll();
        }
        return;
      case _SavedTicketAction.stay:
      case null:
        return;
    }
  }

  Future<_SavedTicketAction?> _showSavedTicketDialog({
    required bool invoiceGenerated,
    required bool canOpenAccount,
  }) {
    final isEditMode = _ctrl.isEditMode;
    final title = invoiceGenerated
        ? 'Girvi Invoice Finalized'
        : isEditMode
            ? 'Girvi Ticket Updated'
            : 'Girvi Ticket Saved';
    final subtitle = invoiceGenerated
        ? 'Invoice, pledged item details and disbursement records are saved.'
        : 'The Girvi ticket is saved in the ledger with structured item records.';

    return showDialog<_SavedTicketAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        child: Container(
          width: 520,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: GirviColors.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: GirviColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: GirviColors.shadowMedium,
                blurRadius: 28,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: GirviColors.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: GirviColors.success.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Icon(
                      GirviIcons.markDone,
                      color: GirviColors.success,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.manrope(
                            color: GirviColors.textDark,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          style: GoogleFonts.inter(
                            color: GirviColors.textMuted,
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: GirviColors.inputBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: GirviColors.cardBorder),
                ),
                child: Column(
                  children: [
                    _SavedTicketSummaryRow(
                      label: 'Ticket Number',
                      value: _ctrl.ticketNo,
                    ),
                    const SizedBox(height: 10),
                    _SavedTicketSummaryRow(
                      label: 'Customer',
                      value:
                          _ctrl.selectedCustomer?.name ?? 'Selected customer',
                    ),
                    const SizedBox(height: 10),
                    _SavedTicketSummaryRow(
                      label: 'Loan Amount',
                      value: _formatSmartMoney(_ctrl.loanAmount),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                canOpenAccount
                    ? 'Open the account to review the ledger, payment history, notice status and delivery workflow.'
                    : 'Ticket saved. Account link will be available after the ledger refreshes.',
                style: GoogleFonts.inter(
                  color: GirviColors.textDark,
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(
                      isEditMode
                          ? _SavedTicketAction.stay
                          : _SavedTicketAction.newTicket,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: GirviColors.textDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: Text(isEditMode ? 'Stay Here' : 'New Ticket'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: canOpenAccount
                        ? () => Navigator.of(dialogContext)
                            .pop(_SavedTicketAction.openAccount)
                        : null,
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: const Text('Open Account'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: GirviColors.shellBg,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: GirviColors.inputBgLocked,
                      disabledForegroundColor: GirviColors.textMuted,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                      textStyle: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
