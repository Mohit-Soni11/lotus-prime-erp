part of 'return_reversal_invoice_summary_panel.dart';

class _SummaryActions extends StatelessWidget {
  final ReturnReversalController controller;

  const _SummaryActions({required this.controller});

  String get _buttonLabel {
    return controller.state.operationType ==
            ReturnReversalOperationType.salesReturn
        ? 'Process Return'
        : 'Process Cancellation';
  }

  String _voucherButtonLabel(ReturnReversalState state) {
    if (state.selectedSourceDocument == null) {
      return state.operationType.isBookingCancellation
          ? 'Select Booking First'
          : 'Select Source First';
    }
    if (!state.hasReturnCartLineItems &&
        !state.invoiceLineItems.any((lineItem) => lineItem.isReversed) &&
        state.lastProcessResult == null) {
      return state.operationType.isBookingCancellation
          ? 'Prepare Cancellation First'
          : 'Add Return Item First';
    }
    return state.operationType.isBookingCancellation
        ? 'Generate Cancellation Voucher'
        : 'Generate Return Voucher';
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final document = state.selectedSourceDocument;
    final purchase =
        document?.type == ReturnReversalSourceDocumentType.customerPurchase;
    final canProcess = state.hasReturnCartLineItems &&
        !state.isProcessing &&
        (!purchase ||
            (document!.reversedLineCount == 0 &&
                state.returnCartLineItems.length == document.lineItems.length));
    final hasReturnedLines =
        state.invoiceLineItems.any((lineItem) => lineItem.isReversed);
    final canGenerateVoucher =
        (!purchase || state.lastProcessResult != null || hasReturnedLines) &&
            state.selectedSourceDocument != null &&
            !state.isProcessing &&
            (state.hasReturnCartLineItems ||
                hasReturnedLines ||
                state.lastProcessResult != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.processMessage != null) ...[
          _ProcessMessageBar(
            message: state.processMessage!,
            success: true,
          ),
          const SizedBox(height: 10),
        ],
        if (state.errorMessage != null) ...[
          _ProcessMessageBar(
            message: state.errorMessage!,
            success: false,
          ),
          const SizedBox(height: 10),
        ],
        if (purchase && !hasReturnedLines)
          const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                  'Old metal purchases are final. For an exception, select every original item and confirm full recovery before handover.',
                  style: TextStyle(
                      color: SalesPosColors.textDark,
                      fontWeight: FontWeight.bold))),
        if (!purchase &&
            state.operationType == ReturnReversalOperationType.salesReturn &&
            state.selectedSourceDocument != null &&
            state.lastProcessResult == null) ...[
          CheckboxListTile(
            value: controller.customerRequestedReturn,
            onChanged: state.isProcessing
                ? null
                : (value) =>
                    controller.setCustomerRequestedReturn(value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: SalesPosColors.brandGold,
            title: Text(
              'Customer requested return',
              style: SalesPosStyles.bodyText.copyWith(
                color: SalesPosColors.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Text(
              'Mark only when the customer initiated it.',
              style: SalesPosStyles.bodyText.copyWith(
                color: SalesPosColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
        _PrimarySummaryButton(
          label: purchase ? 'Verify full recovery' : _buttonLabel,
          enabled: canProcess,
          isProcessing: state.isProcessing,
          onPressed: () async {
            if (!purchase) {
              await controller.processReturn();
              return;
            }
            final recovery = await showDialog<_RecoveryConfirmation>(
                context: context, builder: (_) => _RecoveryDialog(document!));
            if (!context.mounted ||
                recovery == null ||
                controller.state.selectedSourceDocument != document) {
              return;
            }
            await controller.processReturn(
                confirmedRecovery: recovery.amount,
                recoveryAccountId: recovery.account,
                mode: recovery.mode,
                reason: recovery.reason);
          },
        ),
        const SizedBox(height: 10),
        _SecondarySummaryButton(
          label: _voucherButtonLabel(state),
          enabled: canGenerateVoucher,
          onPressed: () {
            ReturnReversalVoucherPreviewScreen.push(
              context,
              controller: controller,
            );
          },
        ),
      ],
    );
  }
}
