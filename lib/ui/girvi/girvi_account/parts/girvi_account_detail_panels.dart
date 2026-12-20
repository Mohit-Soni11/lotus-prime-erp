part of '../girvi_account_detail_screen.dart';

extension _GirviAccountDetailPanels on _GirviAccountDetailScreenState {
  Widget _buildAccountHero(GirviLoanWithCustomer account) {
    final statusColor = _accountStatusColor(account);
    final actionEnabled = _canOpenSettlementAction(account);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: GirviColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE8E3DA)),
        boxShadow: const [
          BoxShadow(
            color: GirviColors.shadowLight,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 980;
              final identity = _buildAccountIdentity(account, statusColor);
              final documents = _buildAccountDocuments(account, actionEnabled);

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    const Divider(height: 1, color: GirviColors.cardBorder),
                    documents,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: identity),
                  Container(
                    width: 1,
                    constraints: const BoxConstraints(minHeight: 190),
                    color: const Color(0xFFE8E3DA),
                  ),
                  SizedBox(width: 390, child: documents),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccountIdentity(
    GirviLoanWithCustomer account,
    Color statusColor,
  ) {
    final loan = account.loan;
    final address = _customerAddress(account);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AccountCustomerAvatar(
                initials: _customerInitials(account.customerName),
                statusColor: statusColor,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: GirviColors.textDark,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _AccountMetaChip(
                          icon: Icons.phone_rounded,
                          label: account.customerMobile,
                          color: GirviColors.info,
                        ),
                        _AccountMetaChip(
                          icon: Icons.location_on_rounded,
                          label: address,
                          color: GirviColors.textHint,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _AccountMetaChip(
                          icon: Icons.confirmation_number_rounded,
                          label: 'Ticket ${loan.ticketNo}',
                          color: GirviColors.brandGold,
                        ),
                        _AccountStatusBadge(
                          label: _accountStatusLabel(account),
                          color: statusColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildAccountStatusOverview(account),
        ],
      ),
    );
  }

  Widget _buildAccountStatusOverview(GirviLoanWithCustomer account) {
    final loan = account.loan;
    if (loan.girviStatus == GirviStatus.auctioned) {
      return _AccountStatusBadge(
        label: switch (_controller.recoveryClosure?.disposition) {
          'MELTED' => 'MELTED · ACCOUNT CLOSED',
          'SOLD' => 'SOLD · ACCOUNT CLOSED',
          _ => 'RECOVERY · ACCOUNT CLOSED',
        },
        color: GirviColors.danger,
      );
    }
    if (loan.girviStatus == GirviStatus.released || loan.deliveredAt != null) {
      return _AccountStatusBadge(
        label: loan.deliveredAt != null
            ? 'DELIVERED · ACCOUNT CLOSED'
            : 'RELEASED · ACCOUNT CLOSED',
        color: GirviColors.statusReleased,
      );
    }

    final settled = GirviAccountLifecycleSummary.isSettlementComplete(account);
    final delivered =
        loan.deliveredAt != null || loan.girviStatus == GirviStatus.released;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _AccountStatusBadge(
          label: settled ? 'Settlement Complete' : 'Payment Pending',
          color: settled ? GirviColors.success : GirviColors.warning,
        ),
        _AccountStatusBadge(
          label: delivered
              ? 'Item Delivered'
              : settled
                  ? 'Ready for Pickup'
                  : 'Delivery Pending',
          color: delivered
              ? GirviColors.success
              : settled
                  ? GirviColors.info
                  : GirviColors.textBody,
        ),
      ],
    );
  }

  Widget _buildFinancialOverview(GirviLoanWithCustomer account) {
    final closure = _controller.recoveryClosure;
    if (account.loan.girviStatus == GirviStatus.auctioned && closure != null) {
      return _buildRecoveryClosureOverview(account, closure);
    }
    final interestQuote = account.interestQuoteAt();
    final principalReceived =
        account.principalPaidTotal + account.legacyPrincipalRepaidTotal;
    final totalReceived = principalReceived + account.interestPaidTotal;
    final totalDiscount =
        account.principalDiscountTotal + account.interestDiscountTotal;
    final amountToCollect = interestQuote.totalPayable;
    final grossTotal = account.originalPrincipal + interestQuote.grossInterest;
    final principalCard = _AccountBalanceCard(
      title: 'Original Principal',
      amount: _money(account.originalPrincipal),
      icon: Icons.account_balance_rounded,
      color: GirviColors.info,
      compact: true,
      note: 'Loan amount at pledge',
    );
    final interestCard = _AccountBalanceCard(
      title: 'Total Interest Accrued',
      amount: _money(interestQuote.grossInterest),
      icon: GirviIcons.interestRate,
      color: GirviColors.warning,
      compact: true,
      note:
          '${interestQuote.interestType} · ${interestQuote.chargeableMonths} chargeable months',
    );
    final grossCard = _AccountBalanceCard(
      title: 'Gross Total',
      amount: _money(grossTotal),
      icon: Icons.calculate_rounded,
      color: GirviColors.textDark,
      compact: true,
      note: 'Principal + interest before payments and discounts',
    );
    final balanceCard = _AccountBalanceCard(
      title: amountToCollect <= 0.01 ? 'Account Settled' : 'Amount to Collect',
      amount: _money(amountToCollect),
      icon: amountToCollect <= 0.01
          ? Icons.verified_rounded
          : Icons.request_quote_rounded,
      color: amountToCollect <= 0.01 ? GirviColors.success : GirviColors.danger,
      note: amountToCollect <= 0.01 ? 'No remaining balance' : null,
      lines: [
        if (interestQuote.principalDue > 0.01)
          _AccountBalanceLine(
              'Principal Due', _money(interestQuote.principalDue)),
        if (interestQuote.interestOutstanding > 0.01)
          _AccountBalanceLine(
            'Interest Due',
            _money(interestQuote.interestOutstanding),
          ),
      ],
    );
    final receivedCard = _AccountBalanceCard(
      title: 'Total Received',
      amount: _money(totalReceived),
      icon: GirviIcons.cash,
      color: GirviColors.success,
      lines: [
        if (account.interestPaidTotal > 0.01)
          _AccountBalanceLine(
            'Interest Received',
            _money(account.interestPaidTotal),
            color: GirviColors.success,
          )
        else if (interestQuote.interestOutstanding > 0.01)
          _AccountBalanceLine(
            'Interest Due',
            _money(interestQuote.interestOutstanding),
            color: GirviColors.danger,
          ),
        if (principalReceived > 0.01)
          _AccountBalanceLine(
            'Principal Received',
            _money(principalReceived),
            color: GirviColors.success,
          )
        else if (interestQuote.principalDue > 0.01)
          _AccountBalanceLine(
            'Principal Due',
            _money(interestQuote.principalDue),
            color: GirviColors.danger,
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final safeWidth = maxWidth <= 0 ? 320.0 : maxWidth;
        final columns = safeWidth >= 960
            ? 3
            : safeWidth >= 680
                ? 2
                : 1;
        const spacing = 12.0;
        final cardWidth = (safeWidth - (columns - 1) * spacing) / columns;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 10),
              child: Text(
                'Financial Overview',
                style: GirviStyles.sectionTitle,
              ),
            ),
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in [principalCard, interestCard, grossCard])
                  SizedBox(width: cardWidth, child: card),
              ],
            ),
            const SizedBox(height: spacing),
            Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in [receivedCard, balanceCard])
                  SizedBox(
                    width: (safeWidth - (safeWidth >= 680 ? spacing : 0)) /
                        (safeWidth >= 680 ? 2 : 1),
                    child: card,
                  ),
              ],
            ),
            if (totalDiscount > 0.01 ||
                interestQuote.advanceInterestCredit > 0.01) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (totalDiscount > 0.01)
                    _AccountMetaChip(
                      icon: Icons.local_offer_rounded,
                      label: 'Discount applied ${_money(totalDiscount)}',
                      color: GirviColors.warning,
                    ),
                  if (interestQuote.advanceInterestCredit > 0.01)
                    _AccountMetaChip(
                      icon: Icons.savings_rounded,
                      label:
                          'Advance interest credit ${_money(interestQuote.advanceInterestCredit)}',
                      color: GirviColors.info,
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
