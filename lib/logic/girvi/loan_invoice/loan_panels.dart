part of '../girvi_invoice_pdf_service.dart';

LotusPrintablePanel _printableCustomerPanel(
  GirviInvoiceDraft draft,
  GirviBillingModel settings,
) {
  return LotusPrintablePanel(
    title: 'CUSTOMER DETAILS',
    details: [
      LotusPrintableDetail(
        iconKey: 'customer',
        label: 'Customer',
        value: _fallback(draft.customerName, 'Walk-in Customer'),
        highlight: true,
      ),
      if (settings.showCustomerMobile)
        LotusPrintableDetail(
          iconKey: 'phone',
          label: 'Mobile',
          value: _fallback(draft.customerMobile, '--'),
        ),
      if (settings.showCustomerCity)
        LotusPrintableDetail(
          iconKey: 'location',
          label: 'Address',
          value: draft.displayCustomerAddress,
          multiline: true,
        ),
    ],
  );
}

extension _LoanPanels on GirviInvoicePdfService {
  LotusPrintablePanel _printableLoanPanel(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    return LotusPrintablePanel(
      title: 'LOAN DETAILS',
      details: [
        LotusPrintableDetail(
          iconKey: 'invoice',
          label: 'Invoice No.',
          value: draft.ticketNo,
          highlight: true,
        ),
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: _documentDateLabel(draft),
          value: _documentDateValue(draft),
        ),
        if (settings.showStartDate)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Start Date',
            value: GirviInvoicePdfService._dateFormat.format(draft.startDate),
          ),
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Maturity Date',
          value: GirviInvoicePdfService._dateFormat.format(draft.maturityDate),
          danger: true,
          highlight: true,
        ),
        if (draft.isReleaseReceipt && draft.releaseDate != null)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Release Date',
            value:
                GirviInvoicePdfService._dateFormat.format(draft.releaseDate!),
            danger: true,
            highlight: true,
          ),
        if (settings.showInterestRate)
          LotusPrintableDetail(
            iconKey: 'amount',
            label: 'Monthly Interest Rate',
            value: '${draft.interestRate.toStringAsFixed(2)}%',
          ),
        if (draft.lastInterestPaidDate != null)
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Interest Paid Till',
            value: GirviInvoicePdfService._dateFormat
                .format(draft.lastInterestPaidDate!),
          ),
      ],
    );
  }

  LotusPrintableTable _printableItemTable(
    List<GirviInvoiceItemDraft> items,
    GirviBillingModel settings,
  ) {
    final itemSettings = _combinedItemSettings(items, settings);
    final columns = [
      ..._visibleColumns(itemSettings),
    ];

    return LotusPrintableTable(
      title: 'PLEDGED ITEMS',
      headers: columns.map((column) => column.header).toList(growable: false),
      rows: [
        for (final item in items)
          [
            for (final column in columns) column.value(item),
          ],
      ],
    );
  }

  List<LotusPrintablePanel> _printableSettlementPanels(
    GirviInvoiceDraft draft,
    GirviBillingModel settings,
  ) {
    final totalDisbursed =
        draft.payments.fold<double>(0, (sum, payment) => sum + payment.amount);
    final hasPaymentBreakdown = draft.payments.isNotEmpty;
    final disbursementSummary = draft.disbursementSummary.trim();
    final hasDisbursementSummary = disbursementSummary.isNotEmpty;
    final pledgedItemPhotoPath = _firstPledgedItemPhotoPath(draft, settings);
    final panels = <LotusPrintablePanel>[
      LotusPrintablePanel(
        title: 'LOAN DISBURSEMENT SUMMARY',
        photoPath: pledgedItemPhotoPath,
        photoLabel: 'Pledged Item Photo',
        extractPhotoProof: false,
        alignPhotoTitleWithPanel: true,
        compactDetailDividers: true,
        details: [
          if (settings.showLoanAmount)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Loan Amount',
              value: _amount(draft.loanAmount),
              highlight: true,
            ),
          if (hasPaymentBreakdown)
            ...draft.payments.map(
              (payment) => LotusPrintableDetail(
                iconKey: 'payment',
                label: _paidLabel(payment.label),
                value: _amount(payment.amount),
              ),
            )
          else if (hasDisbursementSummary)
            LotusPrintableDetail(
              iconKey: 'payment',
              label: 'Payment Mode',
              value: disbursementSummary,
              multiline: true,
            ),
          if (hasPaymentBreakdown || hasDisbursementSummary)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Total Disbursed',
              value: _amount(
                hasPaymentBreakdown ? totalDisbursed : draft.loanAmount,
              ),
              highlight: true,
            ),
          LotusPrintableDetail(
            iconKey: 'status',
            label: 'Loan Tenure',
            value: '${draft.durationMonths} months',
          ),
          LotusPrintableDetail(
            iconKey: 'calendar',
            label: 'Maturity Date',
            value:
                GirviInvoicePdfService._dateFormat.format(draft.maturityDate),
            danger: true,
            highlight: true,
          ),
          if (settings.showMonthlyInterest)
            LotusPrintableDetail(
              iconKey: 'amount',
              label:
                  'Monthly ${draft.interestQuote.currentMonthlyInterestType} Interest',
              value: _amount(draft.interestQuote.currentMonthlyInterest),
            ),
          if (settings.showTotalInterest)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Total Interest',
              value: _amount(draft.totalInterest),
            ),
          if (settings.showTotalDue && draft.isReleaseReceipt)
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Accrued Principal + Interest',
              value: _amount(draft.totalDue),
              highlight: true,
            ),
        ],
      ),
    ];

    if (draft.isInterestReceipt && draft.lastInterestPaidDate != null) {
      panels.add(
        LotusPrintablePanel(
          title: 'INTEREST STATUS',
          details: [
            LotusPrintableDetail(
              iconKey: 'calendar',
              label: 'Interest Paid Till',
              value: GirviInvoicePdfService._dateFormat
                  .format(draft.lastInterestPaidDate!),
              highlight: true,
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Principal Outstanding',
              value: _amount(draft.principalOutstanding ?? draft.loanAmount),
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Estimated Interest Outstanding',
              value: _amount(draft.interestOutstanding ?? draft.totalInterest),
            ),
            LotusPrintableDetail(
              iconKey: 'amount',
              label: 'Estimated Total Outstanding',
              value: _amount(draft.totalOutstanding),
              highlight: true,
            ),
          ],
        ),
      );
    }

    if (draft.isReleaseReceipt) {
      panels.add(
        LotusPrintablePanel(
          title: 'RELEASE SETTLEMENT',
          details: [
            if (draft.releaseDate != null)
              LotusPrintableDetail(
                iconKey: 'calendar',
                label: 'Release Date',
                value: GirviInvoicePdfService._dateFormat
                    .format(draft.releaseDate!),
                highlight: true,
              ),
            if ((draft.releasePrincipal ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Principal Settled',
                value: _amount(draft.releasePrincipal!),
              ),
            if ((draft.releaseInterest ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Interest Settled',
                value: _amount(draft.releaseInterest!),
              ),
            if ((draft.releasePenalty ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Penalty / Charges',
                value: _amount(draft.releasePenalty!),
              ),
            if ((draft.releaseDiscount ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Discount Allowed',
                value: _amount(draft.releaseDiscount!),
              ),
            if ((draft.releaseTotalAmount ?? 0) > 0)
              LotusPrintableDetail(
                iconKey: 'amount',
                label: 'Total Received',
                value: _amount(draft.releaseTotalAmount!),
                highlight: true,
              ),
            if ((draft.releasePaymentMode ?? '').trim().isNotEmpty)
              LotusPrintableDetail(
                iconKey: 'payment',
                label: 'Release Payment Mode',
                value: draft.releasePaymentMode!.trim(),
              ),
            if ((draft.releasedBy ?? '').trim().isNotEmpty)
              LotusPrintableDetail(
                iconKey: 'customer',
                label: 'Released By',
                value: draft.releasedBy!.trim(),
              ),
          ],
        ),
      );
    }

    final custodyDetails = <LotusPrintableDetail>[
      if (draft.expectedDeliveryDate != null)
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Expected Delivery',
          value: GirviInvoicePdfService._dateFormat
              .format(draft.expectedDeliveryDate!),
        ),
      if (draft.deliveredAt != null)
        LotusPrintableDetail(
          iconKey: 'calendar',
          label: 'Delivered At',
          value: GirviInvoicePdfService._dateFormat.format(draft.deliveredAt!),
          highlight: true,
        ),
      if ((draft.releaseNotes ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'notes',
          label: 'Release Notes',
          value: draft.releaseNotes!.trim(),
          multiline: true,
        ),
    ];
    if (custodyDetails.isNotEmpty) {
      panels.add(
        LotusPrintablePanel(
          title: 'DELIVERY & CUSTODY',
          details: custodyDetails,
        ),
      );
    }

    final complianceDetails = <LotusPrintableDetail>[
      if (settings.showKycDetails &&
          (draft.idProofType ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'customer',
          label: 'ID Proof',
          value: draft.idProofType!.trim(),
        ),
      if (settings.showKycDetails &&
          (draft.idProofNumber ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'invoice',
          label: 'Document No',
          value: draft.idProofNumber!.trim(),
        ),
      if (settings.showNotes && (draft.notes ?? '').trim().isNotEmpty)
        LotusPrintableDetail(
          iconKey: 'notes',
          label: 'Remarks',
          value: draft.notes!.trim(),
          multiline: true,
        ),
    ];
    if (complianceDetails.isNotEmpty ||
        (settings.showKycPhoto && (draft.idProofImagePath ?? '').isNotEmpty)) {
      panels.add(
        LotusPrintablePanel(
          title: 'KYC & REMARKS',
          photoPath: settings.showKycPhoto ? draft.idProofImagePath ?? '' : '',
          photoLabel: 'KYC Document',
          details: complianceDetails,
        ),
      );
    }

    return panels;
  }
}
