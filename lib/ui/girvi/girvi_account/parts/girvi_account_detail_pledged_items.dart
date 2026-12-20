part of '../girvi_account_detail_screen.dart';

extension _GirviAccountDetailPledgedItems on _GirviAccountDetailScreenState {
  Widget _buildPledgedItemPanel(GirviLoanWithCustomer account) {
    final loan = account.loan;
    final detailedItems =
        _controller.details?.items ?? const <GirviLoanItemDetails>[];
    final itemCount =
        detailedItems.isEmpty ? loan.itemCount : detailedItems.length;
    return _AccountSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AccountSectionHeader(
            icon: GirviIcons.itemDetails,
            color: GirviColors.brandGold,
            title: 'Pledged Item Details',
            subtitle: itemCount > 1 ? '$itemCount pledged items' : null,
          ),
          const SizedBox(height: 14),
          if (detailedItems.isNotEmpty)
            _buildStructuredPledgedItemCards(detailedItems)
          else
            _AccountInfoGrid(
              rows: [
                _AccountInfoRowData('Item Name', loan.itemDescription),
                if (loan.itemCount > 1)
                  _AccountInfoRowData('Item Count', loan.itemCount.toString()),
                _AccountInfoRowData(
                  'Metal / Purity',
                  '${loan.metalTypeEnum.displayName} / ${loan.metalPurity}',
                ),
                if (loan.stoneWeight > 0.001 ||
                    (loan.grossWeight - loan.netWeight).abs() > 0.001)
                  _AccountInfoRowData(
                    'Gross Weight',
                    _weight(loan.grossWeight),
                  ),
                if (loan.stoneWeight > 0.001)
                  _AccountInfoRowData('Less Weight', _weight(loan.stoneWeight)),
                _AccountInfoRowData('Net Weight', _weight(loan.netWeight)),
                if ((loan.huidNumber ?? '').trim().isNotEmpty)
                  _AccountInfoRowData('HUID', loan.huidNumber!.trim()),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStructuredPledgedItemCards(List<GirviLoanItemDetails> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final safeWidth = constraints.maxWidth <= 0
            ? MediaQuery.sizeOf(context).width
            : constraints.maxWidth;
        final useTwoColumns = items.length > 1 && safeWidth >= 940;
        const spacing = 12.0;
        final cardWidth = useTwoColumns ? (safeWidth - spacing) / 2 : safeWidth;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final itemDetails in items)
              SizedBox(
                width: cardWidth,
                child: _PledgedItemDetailRow(
                  showSerial: items.length > 1,
                  serialNo: itemDetails.item.serialNo,
                  itemName: itemDetails.item.itemName,
                  metal: itemDetails.item.metalType,
                  purity: itemDetails.item.purity,
                  pieceLabel: itemDetails.item.pieces > 1
                      ? '${itemDetails.item.pieces} pieces'
                      : null,
                  grossWeight: itemDetails.item.lessWeight > 0.001 ||
                          (itemDetails.item.grossWeight -
                                      itemDetails.item.netWeight)
                                  .abs() >
                              0.001
                      ? _weight(itemDetails.item.grossWeight)
                      : null,
                  lessWeight: itemDetails.item.lessWeight > 0.001
                      ? _weight(itemDetails.item.lessWeight)
                      : null,
                  netWeight: _weight(itemDetails.item.netWeight),
                  huid: itemDetails.item.huidNumber,
                  photoPaths: itemDetails.photos
                      .map((photo) => photo.filePath)
                      .toList(growable: false),
                  color: _metalColor(itemDetails.item.metalType),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLoanTermsPanel(GirviLoanWithCustomer account) {
    final loan = account.loan;
    final disbursements =
        _controller.details?.disbursements ?? const <GirviDisbursement>[];
    final closure = _controller.recoveryClosure;
    final loanEnd = closure?.closedAt ?? loan.releaseDate ?? DateTime.now();
    final periodEnd =
        loanEnd.isBefore(loan.startDate) ? loan.startDate : loanEnd;
    final currentPeriod =
        GirviLoanModel.elapsedPeriodBetween(loan.startDate, periodEnd);
    final chargeableMonths =
        GirviLoanModel.chargeableMonthsBetween(loan.startDate, periodEnd);
    final singleDisbursement =
        disbursements.length == 1 ? disbursements.single : null;
    final disbursementLabel = singleDisbursement == null
        ? '${_money(account.originalPrincipal)} via ${loan.disbursementMode.trim().isEmpty ? 'Mode not recorded' : loan.disbursementMode.trim()}'
        : '${_money(singleDisbursement.amount)} via ${singleDisbursement.displayLabel}';
    return _AccountSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AccountSectionHeader(
            icon: GirviIcons.dates,
            color: GirviColors.info,
            title: 'Loan Terms',
            subtitle: 'Amount, dates, interest and disbursement',
          ),
          const SizedBox(height: 14),
          _AccountInfoGrid(
            rows: [
              _AccountInfoRowData(
                'Original Principal',
                _money(account.originalPrincipal),
              ),
              _AccountInfoRowData(
                'Monthly Interest Rate',
                '${loan.interestRate.toStringAsFixed(2)}%',
              ),
              _AccountInfoRowData('Pledge Date', _date(loan.startDate)),
              _AccountInfoRowData('Maturity Date', _date(loan.maturityDate)),
              _AccountInfoRowData(
                'Original Loan Period',
                '${loan.durationMonths} month${loan.durationMonths == 1 ? '' : 's'}',
              ),
              _AccountInfoRowData(
                closure == null && loan.releaseDate == null
                    ? 'Current Loan Period'
                    : 'Loan Period at Settlement',
                currentPeriod.displayLabel,
              ),
              _AccountInfoRowData('Chargeable Months', '$chargeableMonths'),
              if (closure == null && account.netInterestDue > 0.01)
                _AccountInfoRowData(
                  'Unpaid Interest Period',
                  loan.unpaidInterestElapsedPeriod.displayLabel,
                ),
              if (loan.lastInterestPaidDate != null)
                _AccountInfoRowData(
                  'Interest Paid Through',
                  _date(loan.lastInterestPaidDate),
                ),
              if (disbursements.length <= 1)
                _AccountInfoRowData('Disbursed', disbursementLabel),
              if (singleDisbursement?.referenceNo?.trim().isNotEmpty ?? false)
                _AccountInfoRowData(
                  'Disbursement Reference',
                  singleDisbursement!.referenceNo!.trim(),
                ),
              if (loan.deliveredAt != null)
                _AccountInfoRowData(
                    'Delivered On', _dateTime(loan.deliveredAt)),
              if (loan.deliveredAt == null && loan.expectedDeliveryDate != null)
                _AccountInfoRowData(
                  'Expected Pickup Date',
                  _date(loan.expectedDeliveryDate),
                ),
              if ((loan.notes ?? '').trim().isNotEmpty)
                _AccountInfoRowData('Notes', loan.notes!.trim()),
            ],
          ),
          if (disbursements.length > 1) ...[
            const SizedBox(height: 16),
            _buildDisbursementBreakdown(disbursements),
          ],
        ],
      ),
    );
  }

  String _customerAddress(GirviLoanWithCustomer account) {
    final address = account.customerAddress.trim();
    if (address.isNotEmpty) return address;

    final city = account.customerCity?.trim();
    if (city != null && city.isNotEmpty) return city;
    return 'Address not available';
  }

  String _customerInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'NA';
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.first
        .substring(0, parts.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }

  Color _metalColor(String metal) {
    switch (metal.trim().toLowerCase()) {
      case 'gold':
        return GirviColors.brandGold;
      case 'silver':
        return const Color(0xFF64748B);
      case 'diamond':
        return GirviColors.info;
      case 'platinum':
        return const Color(0xFF0F766E);
      default:
        return GirviColors.textDark;
    }
  }
}
